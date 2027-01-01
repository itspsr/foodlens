#!/bin/bash
set -eu
mkdir -p captures
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell wm size 1080x1920
adb shell wm density 440
adb shell am start -W -n com.itspsr.foodlens/.MainActivity
sleep 10
adb shell uiautomator dump /sdcard/home.xml
adb pull /sdcard/home.xml /tmp/home.xml
adb exec-out screencap -p >captures/home.png
python3 - <<'PY'
import xml.etree.ElementTree as ET,re,subprocess
tree=ET.parse('/tmp/home.xml')
button=next(b for b in tree.iter() if "Enter manually" in str(b.attrib))
x,y,r,b=map(int,re.findall(r'\d+',button.get('bounds')))
subprocess.run(['adb','shell','input','tap',str((x+r)//2),str((y+b)//2)],check=True)
PY
sleep 2
adb shell uiautomator dump /sdcard/editor.xml
adb pull /sdcard/editor.xml /tmp/editor.xml
grep -q 'Add food' /tmp/editor.xml
adb exec-out screencap -p >captures/editor.png
