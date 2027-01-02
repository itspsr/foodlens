"""Exercise a disposable release emulator only. Keep real devices untouched."""
import os, re, subprocess, time
from xml.etree import ElementTree as ET

app='com.itspsr.foodlens'
def adb(*args):
    return subprocess.check_output(['adb', *args],timeout=35)
def shell(*args):
    return adb('shell', *args)
if os.getenv('GITHUB_ACTIONS')!='true' or shell('getprop','ro.kernel.qemu').strip()!=b'1':
    raise RuntimeError('Requires disposable Actions emulator')
def start():
    shell('am','force-stop',app)
    shell('am','start','-W','-n',app+'/.MainActivity')
    time.sleep(4)
def find(label,scroll=False,tap=False,exact=False):
    for n in range(9):
        time.sleep(1.8)
        try:
            shell('uiautomator','dump','/sdcard/view.xml')
            tree=ET.fromstring(adb('exec-out','cat','/sdcard/view.xml'))
        except (ET.ParseError,subprocess.CalledProcessError):
            continue
        labels=[]
        for node in tree.iter():
            if node.get('package')!=app: continue
            values=[node.get(k,'').strip() for k in ('content-desc','text')]
            labels.extend(v for v in values if v)
            if not any((label==v if exact else label in v) for v in values): continue
            x,y,r,b=map(int,re.findall(r'\d+',node.get('bounds')))
            if b-y<30: continue
            if tap: shell('input','tap',str((x+r)//2),str((y+b)//2))
            print('Found',label,flush=True)
            return
        if scroll and n>0: shell('input','swipe','500','1410','500','780','420')
    raise AssertionError((label,locals().get('labels')))
adb('install','-r','app-release.apk')
shell('wm','size','1080x1920')
shell('wm','density','400')
shell('wm','dismiss-keyguard')
shell('svc','wifi','disable')
shell('svc','data','disable')
start()
find('Get started',tap=True)
find('Search offline foods',True,True)
find('Roti / chapati',tap=True)
find('Report wrong or offensive AI result',True,True)
find('Only the category')
find('Cancel',tap=True)
find('Save meal',tap=True)
time.sleep(3)
start()
find('297 kcal')
find('Delete meal',True,True)
find('Delete meal?')
find('Delete',tap=True,exact=True)
time.sleep(3)
start()
find('0 kcal')
find('Saved meals will appear here',True)
find('Settings',tap=True)
find('বাংলা',True,True)
find('সেটিংস')
start()
find('আজ কী খেলেন')
