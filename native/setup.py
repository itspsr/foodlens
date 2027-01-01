from pathlib import Path
from shutil import copyfile
root=Path("android/app/src/main")
package=root/"kotlin/com/itspsr/foodlens"
package.mkdir(parents=True,exist_ok=True)
copyfile("native/MainActivity.kt",package/"MainActivity.kt")
manifest=root/"AndroidManifest.xml"
s=manifest.read_text()
if "FoodWidget" not in s:
 s=s.replace('<application', '''<uses-permission android:name="android.permission.USE_BIOMETRIC"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.health.READ_STEPS"/>
    <queries><intent><action android:name="android.speech.action.RECOGNIZE_SPEECH"/></intent></queries>
    <application''',1).replace('</application>','''<receiver android:name=".Reminder" android:exported="false"/>
        <receiver android:name=".FoodWidget" android:exported="false">
          <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>
          <meta-data android:name="android.appwidget.provider" android:resource="@xml/food_widget"/>
        </receiver>
        <activity-alias android:name=".PermissionUsageActivity" android:targetActivity=".MainActivity" android:exported="true" android:permission="android.permission.START_VIEW_PERMISSION_USAGE">
          <intent-filter>
           <action android:name="android.intent.action.VIEW_PERMISSION_USAGE"/>
           <category android:name="android.intent.category.HEALTH_PERMISSIONS"/>
          </intent-filter>
        </activity-alias>
    </application>''')
 manifest.write_text(s)
for filename,xml in {
 'xml/food_widget.xml':'<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android" android:minWidth="180dp" android:minHeight="70dp" android:updatePeriodMillis="1800000" android:initialLayout="@layout/today_widget" android:resizeMode="horizontal|vertical" android:widgetCategory="home_screen"/>',
 'layout/today_widget.xml':'<TextView xmlns:android="http://schemas.android.com/apk/res/android" android:id="@+id/today" android:layout_width="match_parent" android:layout_height="match_parent" android:padding="16dp" android:gravity="center_vertical" android:background="#105441" android:textColor="#FFFFFF" android:textSize="16sp" android:text="FoodLens"/>'
 }.items():
 p=root/'res'/filename
 p.parent.mkdir(exist_ok=True)
 p.write_text(xml)
gradle=Path("android/app/build.gradle.kts")
if 'image-labeling-custom' not in gradle.read_text():
 with gradle.open('a') as f:
  f.write('''
dependencies {
    implementation("com.google.mlkit:image-labeling:17.0.9")
    implementation("com.google.mlkit:image-labeling-custom:17.0.3")
    implementation("com.google.mlkit:text-recognition:16.0.1")
    implementation("com.google.mlkit:barcode-scanning:17.3.0")
    implementation("androidx.health.connect:connect-client:1.1.0")
}
''')
