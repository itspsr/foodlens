import 'provider.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'meal.dart';

const notice='Estimates only, not medical advice.';
const green=Color(0xff155542);
const base=String.fromEnvironment('API_URL');
const policy='https://itspsr.github.io/foodlens/privacy.html';
void main()=>runApp(const FoodLens());
class FoodLens extends StatelessWidget {
 const FoodLens({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(
 debugShowCheckedModeBanner:false,title:'FoodLens',
 theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:green,primary:green),
 scaffoldBackgroundColor:const Color(0xfffaf9ef),
 inputDecorationTheme:const InputDecorationTheme(border:OutlineInputBorder())),
 home:const Journal());
}

Uint8List compress(Uint8List data){
 final image=img.bakeOrientation(img.decodeImage(data)!);
 final clean=img.Image(width:image.width,height:image.height);
 img.compositeImage(clean,image);
 return img.encodeJpg(clean,quality:80);
}
class Journal extends StatefulWidget{
 const Journal({super.key});
 @override State<Journal> createState()=>_JournalState();
}
class _JournalState extends State<Journal>{
 ProviderConfig? provider;
 String get destination=>provider?.endpoint.authority??'FoodLens';
 Future<void> connect()async{
 final url=TextEditingController(text:provider?.endpoint.toString()??'https://api.openai.com/v1');
 final model=TextEditingController(text:provider?.model??'gpt-6.3-astra');
 final token=TextEditingController();
 String warning='';
 final result=await showDialog<Object>(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
 title:const Text('Connect your AI'),
 content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('Choose a trusted OpenAI-compatible provider. Photos need vision and JSON support. Your provider can retain inputs and charge your account.'),
 Wrap(children:[
 for(final p in [('OpenAI','https://api.openai.com/v1','gpt-6.3-astra'),('Meta','https://api.meta.ai/v1','muse-spark-1.3'),('Custom','','')])
 TextButton(onPressed:(){url.text=p.$2;model.text=p.$3;token.clear();},child:Text(p.$1))]),
 TextField(controller:url,autocorrect:false,enableSuggestions:false,onChanged:(_)=>token.clear(),decoration:const InputDecoration(labelText:'HTTPS base URL',helperText:'App adds /chat/completions')),
 const SizedBox(height:12),
 TextField(controller:model,autocorrect:false,enableSuggestions:false,decoration:const InputDecoration(labelText:'Model ID')),
 const SizedBox(height:12),
 TextField(controller:token,obscureText:true,enableSuggestions:false,autocorrect:false,enableIMEPersonalizedLearning:false,decoration:const InputDecoration(labelText:'API key if required')),
 const SizedBox(height:10),
 const Text('Session only. Settings and key are cleared on disconnect or app process exit. Use a restricted key. No sign-in test is performed.'),
 if(warning.isNotEmpty)Text(warning,style:const TextStyle(color:Colors.red))
 ])),
 actions:[
 if(provider!=null)TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Disconnect')),
 TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
 FilledButton(onPressed:(){
 try{final value=ProviderConfig(Uri.parse(url.text.trim()),model.text.trim(),token.text.trim());Navigator.pop(c,value);}
 catch(_){refresh(()=>warning='Check the HTTPS base URL, model ID and key format.');}
 },child:const Text('Use for session'))])));
 if(mounted&&result!=null)setState((){provider=result is ProviderConfig?result:null;error='';});
 }
 final prefs=SharedPreferences.getInstance();
 List<Json> items=[],history=[];
 String report='',error='';
 bool busy=false;
 int revision=0;
 @override void initState(){super.initState();load();}
 Future<void> load()async{
 try{
 final saved=(await prefs).getString('meals');
 if(mounted && saved!=null)setState(()=>history=List<Json>.from(jsonDecode(saved)));
 }catch(_){message('Could not read saved meals.');}
 }
 void message(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<void> run(Future<void> Function() action)async{
 if(busy)return;
 setState((){busy=true;error='';});
 try{await action();}catch(e){
 if(mounted)setState(()=>error=e is String?e:'Could not complete this action. Check connectivity, permissions or storage and retry.');
 }finally{if(mounted)setState(()=>busy=false);}
 }
 Future<Json> post(String path,Object data)async{
 if(provider!=null&&path!='feedback')return provider!.request(data);
 if(!base.startsWith('https://'))throw 'Online analysis is not configured. Enter a meal manually.';
 final photo=data is Uint8List;
 final r=await http.post(Uri.parse('$base/$path'),headers:{'Content-Type':photo?'image/jpeg':'application/json'},body:photo?data:jsonEncode(data)).timeout(const Duration(seconds:95));
 if(r.statusCode==429)throw 'Too many requests. Try again in a minute.';
 if(r.statusCode!=200)throw 'Service unavailable or invalid input. Check the meal and retry.';
 return jsonDecode(utf8.decode(r.bodyBytes));
 }
 Future<bool> confirm(String title,String text,String button) async=>await showDialog<bool>(
 context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(text),actions:[
 TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
 FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(button))]))??false;
 void scan(ImageSource source)=>run(()async{
 if(provider==null&&base.isEmpty){await connect();if(!mounted||provider==null)return;}
 if(!await confirm('Analyze a meal?','The selected photo goes to ${provider==null?'FoodLens and OpenAI':destination} for estimates. Provider charges may apply. Avoid people and private details. A successful scan replaces the current unsaved meal.','Choose photo'))return;
 final file=await ImagePicker().pickImage(source:source,maxWidth:1440,maxHeight:1440,requestFullMetadata:false);
 if(file==null)return;
 final result=await post('scan',await compute(compress,await file.readAsBytes()));
 if(result['status']=='non_food')throw 'No food detected. Choose a meal photo.';
 if(result['status']!='food')throw 'Unclear photo. Try daylight and include the whole plate.';
 items=List<Json>.from(result['items']);revision++;report='';
 });
 Future<void> persist(List<Json> next)async{
 final store=await prefs;
 final ok=next.isEmpty?await store.remove('meals'):await store.setString('meals',jsonEncode(next));
 if(!ok)throw "Storage unavailable.";
 history=next;
 }
 void edit([int? index])async{
 final old=index==null?null:items[index];
 final form=GlobalKey<FormState>();
 final draft=<String,dynamic>{...?old};
 final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
 title:Text(old==null?'Add food':'Edit food'),
 content:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
 for(final k in ['name','grams',...fields])Padding(padding:const EdgeInsets.symmetric(vertical:6),child:TextFormField(
 initialValue:old?[k]?.toString(),decoration:InputDecoration(labelText:k=='name'?'Food name':k=='grams'?'Portion (g)':'$k / 100 g'),
 keyboardType:k=='name'?TextInputType.text:const TextInputType.numberWithOptions(decimal:true),
 validator:(s){
 final v=s?.trim()??'';
 if(k=='name')return v.isEmpty||v.length>70?'Use 1–70 characters':null;
 final n=double.tryParse(v);
 final max=k=='grams'?5000:k=='calories'?900:100;
 return n==null||!n.isFinite||n<0||n>max||(k=='grams'&&n==0)?'Check value (max $max)':null;
 },onSaved:(s)=>draft[k]=k=='name'?s!.trim():double.parse(s!)) ),
 const Text('Use values per 100 g. When changing the dish, update its nutrients too.'),
 ]))),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
 FilledButton(onPressed:(){if(form.currentState!.validate()){form.currentState!.save();Navigator.pop(c,true);}},child:const Text('Apply'))]));
 if(ok==true&&mounted)setState((){
 if(old==null||draft['name']!=old['name']||fields.any((k)=>draft[k]!=old[k]))draft['confidence']=null;
 if(index==null){items.add(draft);}else{items[index]=draft;}report='';revision++;
 });
 }
 void feedback()=>run(()async{
 final reason=await showDialog<String>(context:context,builder:(c)=>SimpleDialog(title:Text(base.isEmpty?'Open a public GitHub report with only the category? Review and submit on GitHub. Never include private data.':'Send current items and report for review? No photo. Kept for up to 30 days.'),children:[
 for(final r in ['Wrong','Offensive'])SimpleDialogOption(onPressed:()=>Navigator.pop(c,r),child:Text('Report as ${r.toLowerCase()}')),
 SimpleDialogOption(onPressed:()=>Navigator.pop(c),child:const Text('Cancel'))]));
 if(reason==null)return;
 if(base.isEmpty){
 final link=Uri.https('github.com','/itspsr/foodlens/issues/new',{'title':'FoodLens AI feedback – $reason','body':'I encountered a ${reason.toLowerCase()} AI result. Please review this category. No private meal details attached.'});
 if(!await launchUrl(link,mode:LaunchMode.inAppBrowserView))throw 'Unable to open GitHub.';
 return;
 }
 final result=await post('feedback',{'items':items,'report':report,'reason':reason});
 message('Report received. Reference ${result["id"]}');
 });
 void share()=>run(()async{
 final doc=pw.Document();
 doc.addPage(pw.MultiPage(build:(c)=>[pw.Header(text:'FoodLens'),pw.Text(summary(items)),pw.SizedBox(height:16),
 for(final i in items)pw.Paragraph(text:'${i["name"]}  ${i["grams"]} g  |  ${summary([i])}'),
 pw.Paragraph(text:report),pw.Text(notice)]));
 await Printing.sharePdf(bytes:await doc.save(),filename:'FoodLens.pdf');
 });
 @override Widget build(BuildContext context){
 final title=Theme.of(context).textTheme.titleLarge;
 final energy=[total(items,'protein')*4,total(items,'carbs')*4,total(items,'fat')*9];
 final sum=energy.reduce((a,b)=>a+b);
 return Scaffold(appBar:AppBar(leading:Padding(padding:const EdgeInsets.all(10),child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.asset('play/icon.png'))),titleSpacing:0,title:const Text('FoodLens',style:TextStyle(fontWeight:FontWeight.bold,color:green)),actions:[
 TextButton(onPressed:()=>launchUrl(Uri.parse(policy)),child:const Text('Privacy'))]),
 body:SafeArea(child:AbsorbPointer(absorbing:busy,child:ListView(padding:const EdgeInsets.all(18),children:[
 if(busy)const LinearProgressIndicator(),
 const Text('What’s on your plate?',style:TextStyle(fontSize:32,fontWeight:FontWeight.w800,letterSpacing:-1)),
 const Text(notice),const SizedBox(height:18),
 Wrap(spacing:8,children:[
 FilledButton.icon(onPressed:()=>scan(ImageSource.camera),icon:const Icon(Icons.camera_alt),label:const Text('Camera')),
 OutlinedButton.icon(onPressed:()=>scan(ImageSource.gallery),icon:const Icon(Icons.photo),label:const Text('Gallery')),
 TextButton(onPressed:items.length<20?()=>edit():null,child:const Text('Enter manually'))]),
 ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.tune,color:green),
 title:Text(provider==null?'Connect your AI':destination),
 subtitle:Text(provider?.model??(base.isEmpty?'Use your own model or API key':'Optional provider override')),
 trailing:const Icon(Icons.chevron_right),onTap:connect),
 if(error.isNotEmpty)Text(error,style:const TextStyle(color:Colors.red)),
 if(items.isNotEmpty)...[
 Card(color:green,child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text('${total(items,"calories").round()} kcal',style:const TextStyle(fontSize:34,color:Colors.white,fontWeight:FontWeight.bold)),
 if(sum>0)Row(children:[for(int j=0;j<3;j++)if(energy[j]>0)Expanded(flex:1+(energy[j]/sum*1000).round(),child:Container(height:12,color:const [Color(0xff9deac5),Color(0xffffcc51),Color(0xffff8c62)][j]))]),
 const SizedBox(height:10),
 for(int j=0;j<3;j++)Text('${fields[j+1]}   ${total(items,fields[j+1]).toStringAsFixed(1)} g   ${sum==0?"":"${(100*energy[j]/sum).round()}% of macro energy"}',style:TextStyle(color:const [Color(0xff9deac5),Color(0xffffcc51),Color(0xffffaa88)][j])),
 ]))),
 for(int j=0;j<items.length;j++)food(j),
 if(report.isNotEmpty)SelectableText(report),
 Wrap(spacing:8,children:[
 FilledButton(onPressed:()=>run(()async{if(provider==null&&base.isEmpty){await connect();if(!mounted||provider==null)return;}if(await confirm('Generate report?','Send the listed foods and nutrients to ${provider==null?'FoodLens and Meta':destination} for a written summary. Provider charges may apply.','Send'))report=(await post('report',{'items':items}))['report'];}),child:const Text('AI report')),
 OutlinedButton(onPressed:share,child:const Text('Share PDF')),
 OutlinedButton(onPressed:()=>run(()async{
 await persist([{'date':DateTime.now().toLocal().toString().split('.').first,'items':jsonDecode(jsonEncode(items)),'report':report},...history]);message('Saved on this device.');
 }),child:const Text('Save meal')),
 TextButton(onPressed:feedback,child:const Text('Report wrong or offensive AI result')),
 TextButton(onPressed:()=>setState((){items=[];report='';revision++;}),child:const Text('Clear current meal'))])],
 const Divider(),Text('Meal history',style:title),
 if(history.isEmpty)const Padding(padding:EdgeInsets.only(top:8),child:Text('Saved meals will appear here, even offline.')),
 if(history.isEmpty && items.isEmpty)Container(
 margin:const EdgeInsets.only(top:24),padding:const EdgeInsets.all(20),
 decoration:BoxDecoration(color:const Color(0xffdfedda),borderRadius:BorderRadius.circular(24)),
 child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Icon(Icons.center_focus_strong,size:36,color:green),SizedBox(height:12),
 Text('For a clearer estimate',style:TextStyle(fontSize:20,color:green,fontWeight:FontWeight.bold)),
 SizedBox(height:8),Text('Photograph the whole plate from above in good light. Keep each dish visible.'),
 SizedBox(height:14),Text('Check portions in grams. A photo can miss ingredients like oil or ghee.'),
 ])),
 for(final h in history)ListTile(title:Text(h['date']),subtitle:Text(summary(List<Json>.from(h['items']))),
 onTap:()=>setState((){items=List<Json>.from(jsonDecode(jsonEncode(h['items'])));report=h['report'];revision++;}),
 trailing:IconButton(tooltip:'Delete meal',onPressed:()=>run(()async{if(await confirm('Delete meal?',h['date'],'Delete'))await persist([...history]..remove(h));}),icon:const Icon(Icons.delete_outline))),
 if(history.isNotEmpty||items.isNotEmpty)TextButton(onPressed:()=>run(()async{
 if(await confirm('Delete local data?','Remove all meals and the current report. Shared copies and submitted feedback are separate.','Delete all')){
 await persist([]);items=[];report='';revision++;
 }}),child:const Text('Delete all local meals')),
 ]))));
 }
 Widget food(int j){
 final i=items[j];
 return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Row(children:[Expanded(child:Text(i['name'],style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),
 IconButton(tooltip:'Edit food',onPressed:()=>edit(j),icon:const Icon(Icons.edit_outlined)),
 IconButton(tooltip:'Remove',onPressed:()=>setState((){items.removeAt(j);report='';revision++;}),icon:const Icon(Icons.close))]),
 Text(i['confidence']==null?'Manual entry':'AI confidence ${(i["confidence"]*100).round()}%'),
 const SizedBox(height:8),
 TextFormField(key:ValueKey('$revision-$j'),initialValue:i['grams'].toString(),keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Grams'),
 autovalidateMode:AutovalidateMode.onUserInteraction,
 validator:(s)=>valid(s)==null?'Use 0–5000 g, above zero. Last valid portion retained.':null,
 onChanged:(s){final n=valid(s);if(n!=null)setState((){i['grams']=n;report='';});}),
 Text(summary([i]))])));
 }
 double? valid(String? s){final n=double.tryParse(s??'');return n!=null&&n>0&&n<=5000?n:null;}
}
