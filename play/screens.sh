#!/bin/bash
set -euo pipefail
mkdir -p captures
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell wm size 1080x1920
adb shell wm density 440
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
sleep 15
adb shell am start -W -n com.itspsr.foodlens/.MainActivity
sleep 10
python3 - <<'PY'
import xml.etree.ElementTree as ET,re,subprocess,time,pathlib
def adb(*args):
    return subprocess.check_output(['adb',*args])
def tap(node):
    x,y,r,b=map(int,re.findall(r'\d+',node.get('bounds')))
    adb('shell','input','tap',str((x+r)//2),str((y+b)//2))
def capture(label,name):
    for attempt in range(10):
        time.sleep(3)
        try:
            adb('shell','uiautomator','dump','/sdcard/screen.xml')
            root=ET.fromstring(adb('exec-out','cat','/sdcard/screen.xml'))
        except (ET.ParseError,subprocess.CalledProcessError):
            continue
        nodes=list(root.iter())
        labels=[n.get('text','')+' '+n.get('content-desc','') for n in nodes]
        print(labels)
        if any('Quickstep' in t for t in labels):
            button=next((n for n,t in zip(nodes,labels) if 'Close app' in t),None)
            if button is not None: tap(button)
            continue
        button=next((n for n,t in zip(nodes,labels) if label in t and n.get('package')=='com.itspsr.foodlens'),None)
        if button is not None:
            if name not in ("journal","connection"): pathlib.Path('captures/'+name+'.png').write_bytes(adb('exec-out','screencap','-p'))
            return button
    raise RuntimeError('Could not verify '+label)
tap(capture('Get started','welcome'))
tap(capture('Enter manually','home'))
capture('Add food','editor')
adb("shell","input","keyevent","4")
time.sleep(2)
tap(capture("Connect your AI","journal"))
capture("Choose a provider","connection")
adb("shell","input","keyevent","4")
tap(capture("Progress","journal"))
capture("Your progress","progress")
PY
