package com.itspsr.foodlens

import android.app.*
import android.appwidget.*
import android.content.*
import android.graphics.BitmapFactory
import android.os.Build
import android.speech.RecognizerIntent
import android.widget.RemoteViews
import android.content.pm.PackageManager
import android.view.WindowManager
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.StepsRecord
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.lifecycle.lifecycleScope
import kotlinx.coroutines.launch
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import com.google.mlkit.vision.label.custom.CustomImageLabelerOptions
import com.google.mlkit.common.model.LocalModel
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Calendar
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

private fun openApp(c:Context):PendingIntent = PendingIntent.getActivity(c,0,Intent(c,MainActivity::class.java),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
private fun day()=java.text.SimpleDateFormat("yyyy-MM-dd",java.util.Locale.ROOT).format(java.util.Date())

class FoodWidget: AppWidgetProvider(){
 override fun onUpdate(c:Context,m:AppWidgetManager,ids:IntArray){
  val v=RemoteViews(c.packageName,R.layout.today_widget)
  val prefs=c.getSharedPreferences("widget",0)
  val line=if(prefs.getString("day","")==day())prefs.getString("text","") else ""
  v.setTextViewText(R.id.today,"FoodLens\n"+line.orEmpty().ifBlank{"Open your journal"})
  v.setOnClickPendingIntent(R.id.today,openApp(c))
  ids.forEach {m.updateAppWidget(it,v)}
 }
}
class Reminder:BroadcastReceiver(){
 override fun onReceive(c:Context,i:Intent){
  val nm=requireNotNull(c.getSystemService(NotificationManager::class.java))
  val builder=if(Build.VERSION.SDK_INT>=26){
   nm.createNotificationChannel(NotificationChannel("meals","Meal reminders",NotificationManager.IMPORTANCE_DEFAULT))
   Notification.Builder(c,"meals")
  }else Notification.Builder(c)
  if(Build.VERSION.SDK_INT<33 || c.checkSelfPermission("android.permission.POST_NOTIFICATIONS")==PackageManager.PERMISSION_GRANTED)
   nm.notify(10,builder.setSmallIcon(android.R.drawable.ic_menu_today).setContentTitle("FoodLens").setContentText("Ready to log your meal?").setContentIntent(openApp(c)).setAutoCancel(true).build())
 }
}

class MainActivity:FlutterFragmentActivity(){
 private var reply:MethodChannel.Result?=null
 private var bytes:ByteArray?=null
 private var reminderTime=0
 private fun finishReply(value:Any?){val r=reply;reply=null;bytes=null;r?.success(value)}
 private fun schedule(minutes:Int){
  val alarm=requireNotNull(getSystemService(AlarmManager::class.java))
  val pending=PendingIntent.getBroadcast(this,7,Intent(this,Reminder::class.java),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
  alarm.cancel(pending)
  if(minutes>=0){
   val time=Calendar.getInstance().apply{
    set(Calendar.HOUR_OF_DAY,minutes/60);set(Calendar.MINUTE,minutes%60);set(Calendar.SECOND,0)
    if(timeInMillis<=System.currentTimeMillis())add(Calendar.DATE,1)
   }
   alarm.setInexactRepeating(AlarmManager.RTC_WAKEUP,time.timeInMillis,AlarmManager.INTERVAL_DAY,pending)
  }
 }
 private fun steps(){
  lifecycleScope.launch{
   try{
    val hc=HealthConnectClient.getOrCreate(this@MainActivity)
    val metric=StepsRecord.COUNT_TOTAL
    val start=LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant()
    val response=hc.aggregate(androidx.health.connect.client.request.AggregateRequest(setOf(metric),TimeRangeFilter.between(start,Instant.now())))
    finishReply(response[metric])
   }catch(e:Exception){finishReply(null)}
  }
 }
 override fun onRequestPermissionsResult(requestCode:Int,permissions:Array<out String>,grantResults:IntArray){
  super.onRequestPermissionsResult(requestCode,permissions,grantResults)
  if(requestCode==863||requestCode==864){
   if(grantResults.firstOrNull()!=PackageManager.PERMISSION_GRANTED){finishReply(null);return}
   if(requestCode==863)steps() else {schedule(reminderTime);finishReply(true)}
  }
 }
 override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?){
  super.onActivityResult(requestCode,resultCode,data)
  if(requestCode !in 860..862)return
  if(resultCode!=RESULT_OK||data==null){finishReply(null);return}
  try{
   when(requestCode){
    860->finishReply(data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull())
    861->{contentResolver.openOutputStream(data.data!!,"wt")!!.use{it.write(bytes!!)};finishReply(true)}
    862->contentResolver.openInputStream(data.data!!)!!.use {stream->
      val out=java.io.ByteArrayOutputStream()
      val buffer=ByteArray(32768)
      while(true){val n=stream.read(buffer);if(n<0)break;require(out.size()+n<=16000000);out.write(buffer,0,n)}
      finishReply(out.toByteArray())
    }
   }
  }catch(e:Exception){finishReply(null)}
 }
 override fun configureFlutterEngine(engine:FlutterEngine){
  super.configureFlutterEngine(engine)
  MethodChannel(engine.dartExecutor.binaryMessenger,"foodlens/device").setMethodCallHandler{call,r->
   if(reply!=null){r.error("busy","Finish the open action first",null);return@setMethodCallHandler}
   try{
    val model=File(filesDir,"food.tflite")
    when(call.method){
     "pdf"->{
      val lines=(call.arguments as List<*>).map{it as String}
      Thread {
       try {
        val bytes=renderPdf(lines)
        runOnUiThread { r.success(bytes) }
       }catch(e:Exception){runOnUiThread{r.error("pdf","Could not create document",null)}}
      }.start()
     }
     "privacy"->r.success(intent.action=="android.intent.action.VIEW_PERMISSION_USAGE")
     "protect"->{if(call.arguments==true)window.addFlags(WindowManager.LayoutParams.FLAG_SECURE) else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE);r.success(true)}
     "widget"->{
      getSharedPreferences("widget",0).edit().putString("day",day()).putString("text",call.arguments as String).apply()
      val m=AppWidgetManager.getInstance(this)
      FoodWidget().onUpdate(this,m,m.getAppWidgetIds(ComponentName(this,FoodWidget::class.java)))
      r.success(true)
     }
     "steps"->{
      if(Build.VERSION.SDK_INT<34||HealthConnectClient.getSdkStatus(this)!=HealthConnectClient.SDK_AVAILABLE){r.success(null);return@setMethodCallHandler}
      reply=r
      val permission=HealthPermission.getReadPermission(StepsRecord::class)
      if(checkSelfPermission(permission)==PackageManager.PERMISSION_GRANTED)steps() else requestPermissions(arrayOf(permission),863)
     }
     "remind"->{
      reminderTime=call.arguments as Int
      if(reminderTime>=0 && Build.VERSION.SDK_INT>=33 && checkSelfPermission("android.permission.POST_NOTIFICATIONS")!=PackageManager.PERMISSION_GRANTED){
       reply=r;requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"),864)
      }else{schedule(reminderTime);r.success(true)}
     }
     "voice"->{reply=r;startActivityForResult(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM).putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE,true),860)}
     "save"->{bytes=call.arguments as ByteArray;reply=r;startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("application/octet-stream").putExtra(Intent.EXTRA_TITLE,"FoodLens.flb"),861)}
     "restore"->{reply=r;startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"),862)}
     "model"->{val a=call.arguments as ByteArray
       if(a.isEmpty())model.delete() else {
        require(a.size>8&&String(a,4,4,Charsets.US_ASCII)=="TFL3")
        val tmp=File(filesDir,"download.tmp");tmp.writeBytes(a);check(tmp.renameTo(model))
       };r.success(model.exists())}
     "labels","barcode","ocr"->{
      val a=call.arguments as ByteArray
      val b=BitmapFactory.decodeByteArray(a,0,a.size)?:error("bad photo")
      val input=InputImage.fromBitmap(b,0)
      when(call.method){
       "ocr"->{val scanner=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        scanner.process(input).addOnSuccessListener{r.success(it.text)}.addOnFailureListener{r.error("ocr","Could not read text",null)}.addOnCompleteListener{scanner.close()}}
       "barcode"->{val scanner=BarcodeScanning.getClient()
        scanner.process(input).addOnSuccessListener{r.success(it.firstOrNull()?.rawValue)}.addOnFailureListener{r.error("barcode","Could not read code",null)}.addOnCompleteListener{scanner.close()}}
       else->{
        val labeler=if(model.exists())ImageLabeling.getClient(CustomImageLabelerOptions.Builder(LocalModel.Builder().setAbsoluteFilePath(model.absolutePath).build()).setMaxResultCount(5).build()) else ImageLabeling.getClient(ImageLabelerOptions.DEFAULT_OPTIONS)
        labeler.process(input).addOnSuccessListener{results->r.success(results.take(8).map{it.text})}.addOnFailureListener{r.error("model","Labeling failed",null)}.addOnCompleteListener{labeler.close()}
       }
      }
     }
     else->r.notImplemented()
    }
   }catch(e:Exception){reply=null;bytes=null;r.error("unavailable","Device action unavailable",null)}
  }
 }
}

private fun renderPdf(lines:List<String>):ByteArray {
 val doc=android.graphics.pdf.PdfDocument()
 var count=0
 fun page()=doc.startPage(android.graphics.pdf.PdfDocument.PageInfo.Builder(595,842,++count).create())
 var current=page()
 var y=42
 try {
  for((index,text) in lines.withIndex()){
   val paint=android.text.TextPaint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
    textSize=if(index==0) 21f else 12f
    color=if(index==0) 0xff155542.toInt() else 0xff192e27.toInt()
    isFakeBoldText=index<2
   }
   val layout=android.text.StaticLayout.Builder.obtain(text,0,text.length,paint,511).build()
   for(i in 0 until layout.lineCount){
    val top=layout.getLineTop(i)
    val height=layout.getLineBottom(i)-top
    if(y+height>800){doc.finishPage(current);current=page();y=42}
    current.canvas.apply {
     save()
     translate(42f,y.toFloat())
     clipRect(0,0,511,height)
     translate(0f,-top.toFloat())
     layout.draw(this)
     restore()
    }
    y+=height
   }
   y+=12
  }
  doc.finishPage(current)
  return java.io.ByteArrayOutputStream().use { doc.writeTo(it);it.toByteArray() }
 }finally{doc.close()}
}
