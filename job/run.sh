#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); mkdir -p out; O=out
cat job/app.apk.part-* > app.apk; P=uk.jj.antwars
adb logcat -G 16M; sleep 2; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true
adb install -r app.apk | tail -1
shot() { adb exec-out screencap -p > $O/$API-$1.png; }
key() { for k in "$@"; do adb shell input keyevent $k; sleep 0.7; done; }
adb shell am start -n $P/.MainActivity; sleep 3; shot 01-opening; sleep 3; shot 02-opening; sleep 9; shot 03-home
cat > phone.py <<'PY'
import sys,time,json,subprocess
from playwright.sync_api import sync_playwright
API=sys.argv[1]; O='out/'; code=sys.argv[2]
def adb(*a): return subprocess.run(['adb',*a],capture_output=True).stdout
def tv(n): open(f'{O}{API}-{n}.png','wb').write(adb('exec-out','screencap','-p'))
def key(*k):
    for x in k: adb('shell','input','keyevent',str(x)); time.sleep(.7)
with sync_playwright() as p:
    b=p.chromium.launch(channel='chrome'); c=b.new_context(viewport=dict(width=844,height=390),device_scale_factor=2,has_touch=True,is_mobile=True); g=c.new_page(); errs=[]
    g.on('pageerror',lambda e:errs.append(str(e))); g.add_init_script("localStorage.setItem('ant-full','0')")
    g.goto(f'http://127.0.0.1:8697/?r={code}'); time.sleep(3); g.screenshot(path=f'{O}{API}-p1.png'); g.fill('#nm','Jon'); g.tap('#joinBtn'); time.sleep(2); g.screenshot(path=f'{O}{API}-p2.png'); tv('04-joined')
    # the remote starts a battle
    key(23); time.sleep(4); tv('05-battle'); key(23)
    t=time.time(); turns=0; shots=0; seen=set(); vid=subprocess.Popen(['adb','shell','screenrecord','--size','1280x720','--bit-rate','8000000','--time-limit','170','/sdcard/play.mp4'])
    while time.time()-t<165:
        P_=g.evaluate("P&&({live:P.live,phase:P.phase,ant:P.ant,mode:P.mode})")
        if P_: seen.add(P_['phase'])
        if P_ and P_['live'] and P_['phase']=='turn':
            turns+=1; r=g.evaluate("(()=>{const r=document.querySelector('#fire').getBoundingClientRect(),c=document.querySelector('#cross').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2,c.left+c.width*.85,c.top+c.height/2]})()")
            if turns==1: tv('06-turn'); g.screenshot(path=f'{O}{API}-p3.png')
            g.mouse.move(r[2],r[3]); g.mouse.down(); time.sleep(.9); g.mouse.up(); time.sleep(.3)
            g.mouse.move(r[0],r[1]); g.mouse.down(); time.sleep(.75); g.mouse.up(); time.sleep(.6); tv(f'07-shot{turns}'); time.sleep(1); tv(f'08-after{turns}'); shots+=1; time.sleep(4)
        else: time.sleep(.4)
    print('phases',seen,'turns',turns,'errors',errs); vid.wait(); subprocess.run(['adb','pull','/sdcard/play.mp4',f'{O}{API}-play.mp4'])
    key(4); time.sleep(1); tv('09-back'); key(82); time.sleep(1.5); tv('10-pause'); g.screenshot(path=f'{O}{API}-p4.png'); b.close()
PY
pip install -q playwright 2>&1 | tail -1; adb forward tcp:8697 tcp:8697
pip install -q opencv-python-headless 2>&1 | tail -1
cat > qr.py <<'PY'
import cv2,sys,re
t,_,_=cv2.QRCodeDetector().detectAndDecode(cv2.imread(sys.argv[1])); m=re.search(r'r=([A-Z0-9]+)',t or ''); print(m.group(1) if m else '')
PY
sleep 4; shot 03-home2; CODE=$(python3 qr.py $O/$API-03-home2.png); echo code $CODE
python3 phone.py $API "$CODE" 2>&1 | tail -20 | tee $O/$API-phone.txt
adb shell dumpsys meminfo $P | grep -E "TOTAL|Graphics|Native Heap" | head -4 | tee -a $O/$API-phone.txt; adb shell top -b -n 1 | grep antwars | head -2 | tee -a $O/$API-phone.txt
for L in de hi; do
  adb shell am force-stop $P; adb shell cmd locale set-app-locales $P --user 0 --locales $L; adb shell am start -n $P/.MainActivity >/dev/null; sleep 20; shot 20-$L-home; key 23; sleep 3; shot 21-$L-battle; key 23; sleep 16; key 23; sleep 5; shot 22-$L-play; key 4; sleep 2; shot 23-$L-guns; key 4; sleep 1; key 82; sleep 2; shot 24-$L-pause
done
adb logcat -d > $O/$API-all.txt; adb shell dumpsys activity exit-info $P > $O/$API-exit.txt 2>&1
adb logcat -d -b crash > $O/$API-crash.txt; adb logcat -d | grep -E "antwars|AndroidRuntime" | grep -E " E | F |ANR" | head -40 > $O/$API-errors.txt; wc $O/$API-crash.txt $O/$API-errors.txt; ls $O
