"""Google Play konum beyanı için tanıtım videosu: gerçek uygulama, sanal telefon."""
import os, re, subprocess, sys, time
import xml.etree.ElementTree as ET
P='com.simsek.datex'; HOME='28.98510 41.03700'; AWAY='28.99600 41.05200'
os.makedirs('video',exist_ok=True); T0=time.time(); n=0
def sh(*a,t=60):
    try: return subprocess.run(['adb',*a],capture_output=True,text=True,timeout=t).stdout
    except subprocess.TimeoutExpired: return ''
def log(*a): print(f'{time.time()-T0:7.1f}',*a,flush=True)
def shot(name):
    global n; n+=1
    with open(f'video/{n:02d}_{name}.png','wb') as f: subprocess.run(['adb','exec-out','screencap','-p'],stdout=f)
def fix(ll,k=3):
    for _ in range(k): sh('emu','geo','fix',*ll.split()); time.sleep(1)
def nodes():
    sh('shell','uiautomator','dump','/sdcard/u.xml'); x=sh('exec-out','cat','/sdcard/u.xml')
    try: return list(ET.fromstring(x[x.index('<?xml'):]).iter('node'))
    except Exception: return []
def find(pat):
    for e in reversed(nodes()):
        s=' | '.join(e.get(k) or '' for k in ('text','content-desc','hint','resource-id','tooltip-text'))
        if re.search(pat,s,re.I):
            b=list(map(int,re.findall(r'-?\d+',e.get('bounds'))))
            if b[2]>b[0] and b[3]>b[1]: return ((b[0]+b[2])//2,(b[1]+b[3])//2)
def wait(pat,sec=40):
    end=time.time()+sec
    while time.time()<end:
        p=find(pat)
        if p: return p
        time.sleep(.5)
    shot('YOK'); log('BULUNAMADI',pat)
    for e in nodes(): print('   ',e.get('text'),'|',e.get('content-desc'),'|',e.get('resource-id'),e.get('bounds'))
    sys.exit(1)
def tap(pat,sec=40):
    p=wait(pat,sec); sh('shell','input','tap',*map(str,p)); log('dokun',pat,p); time.sleep(1.5)
rec=None
def start(name):
    global rec; rec=(name,subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--size','720x1600','--time-limit','175',f'/sdcard/{name}.mp4'])); log('KAYIT',name)
def stop():
    sh('shell','pkill','-INT','screenrecord'); rec[1].wait(20); time.sleep(2); sh('pull',f'/sdcard/{rec[0]}.mp4',f'video/{rec[0]}.mp4'); log('KAYIT BITTI',rec[0])

sh('install','-r',sys.argv[1],t=200)
sh('shell','pm','grant',P,'android.permission.POST_NOTIFICATIONS')
sh('shell','settings','put','system','show_touches','1')
open('/tmp/F.xml','w').write("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map><string name=\"flutter.app_language\">en</string></map>\n")
sh('push','/tmp/F.xml','/data/local/tmp/F.xml')
sh('shell',f"run-as {P} mkdir -p shared_prefs; cat /data/local/tmp/F.xml | run-as {P} sh -c 'cat > shared_prefs/FlutterSharedPreferences.xml'")
fix(HOME)
sh('shell','am','start','-W','-n',f'{P}/.MainActivity',t=90)
wait('PIN',90); shot('pin')
for i in range(2):
    e=[x for x in nodes() if x.get('class')=='android.widget.EditText']
    b=list(map(int,re.findall(r'\d+',e[i].get('bounds')))); sh('shell','input','tap',str((b[0]+b[2])//2),str(b[1]+60)); time.sleep(3); sh('shell','input','text','1234'); time.sleep(2)
shot('pin2')
tap('^Save|\\| Save'); time.sleep(4); shot('ana')
wait('Remind me at a place'); fix(HOME)
start('a'); time.sleep(2)
tap('Remind me at a place'); tap('Add area'); wait('Why is location needed'); shot('aciklama'); time.sleep(5)
tap('Continue'); wait('permission_allow_foreground_only_button'); shot('izin'); time.sleep(2)
tap('permission_allow_foreground_only_button'); wait('Area size')
for _ in range(6): fix(HOME,1)
time.sleep(4); shot('harita')
tap('\\| Save|^Save'); wait('Every time'); time.sleep(1)
sh('shell','input','text','Take%sout%sthe%strash'); time.sleep(1); shot('gorev'); sh('shell','input','keyevent','4'); time.sleep(1.5)
if not find('Every time'): log('pencere kapandi')
tap('\\| Save|^Save'); wait('Allow all the time'); shot('herzaman'); time.sleep(2.5)
tap('Continue'); time.sleep(2); shot('ayar'); tap('allow_always|^Allow all the time'); time.sleep(2); shot('ayar2')
sh('shell','input','keyevent','4'); wait('Take out the trash'); time.sleep(3); shot('liste')
stop()
sh('shell','am','start-foreground-service','-n',f'{P}/.DebugGps'); time.sleep(2)
sh('shell','input','keyevent','3'); time.sleep(2)
pid=sh('shell','pidof',P).strip()
if pid: sh('shell','run-as',P,'kill','-9',pid)
log('ana surec:',sh('shell','pidof',P).strip() or 'kapali')
def state(): return sh('shell','run-as',P,'cat','shared_prefs/dartex_places.xml')
for _ in range(60):
    fix(AWAY,2)
    if re.search('name="s_\\d+">exit',state()): break
log('disarida'); time.sleep(2); start('b'); time.sleep(3)
for _ in range(60):
    fix(HOME,2)
    if 'Take out the trash' in sh('shell','dumpsys','notification','--noredact'): log('BILDIRIM GELDI'); break
else: log('BILDIRIM GELMEDI')
time.sleep(1); shot('bildirim'); time.sleep(5); shot('bildirim2')
sh('shell','cmd','statusbar','expand-notifications'); time.sleep(3); shot('panel'); time.sleep(1); stop()
print(state())
