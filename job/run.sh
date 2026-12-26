#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); mkdir -p out; O=out
cat job/app.apk.part-* > app.apk; P=uk.jj.antwars
adb root; sleep 3; adb wait-for-device; adb logcat -G 16M; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true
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
CODE=$(adb shell cat /data/data/$P/files/room/room.json | grep -oE '"code" *: *"[A-Z0-9]+"' | head -1 | grep -oE '[A-Z0-9]{4,}'); echo code $CODE
python3 phone.py $API "$CODE" 2>&1 | tail -20 | tee $O/$API-phone.txt
adb shell dumpsys meminfo $P | grep -E "TOTAL|Graphics|Native Heap" | head -4 | tee -a $O/$API-phone.txt; adb shell top -b -n 1 | grep antwars | head -2 | tee -a $O/$API-phone.txt
# in German and Chinese
for L in de zh fr; do
  adb shell am force-stop $P; printf "<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n<boolean name=\"seenOpening\" value=\"true\" />\n<boolean name=\"showFps\" value=\"true\" />\n<string name=\"lang\">$L</string>\n</map>\n" > a.xml
  adb push a.xml /data/data/$P/shared_prefs/antwars.xml >/dev/null; adb shell "chown \$(stat -c %u:%g /data/data/$P/files) /data/data/$P/shared_prefs/antwars.xml; chmod 660 /data/data/$P/shared_prefs/antwars.xml; restorecon /data/data/$P/shared_prefs/antwars.xml"
  adb shell am start -n $P/.MainActivity >/dev/null; sleep 14; shot 20-$L-home; PID=$(adb shell pidof $P | tr -d '\r'); (for i in 1 2 3 4 5 6; do adb shell "date +%T; top -H -b -n 1 -p $PID | head -14 | tail -8"; sleep .6; done > $O/$API-$L-threads.txt) & key 23; sleep 3.5; adb shell kill -3 $PID; sleep 1; adb shell dumpsys activity activities | grep -iE "ResumedActivity" >> $O/$API-top.txt; shot 21-$L-battle; key 23; sleep 16; key 23; sleep 5; shot 22-$L-play; key 4; sleep 2; shot 23-$L-guns; key 4; sleep 1; key 82; sleep 2; shot 24-$L-pause
done
mkdir -p $O/anr; adb pull /data/anr $O/anr >/dev/null 2>&1; adb shell dumpsys dropbox --print data_app_anr > $O/$API-anr.txt 2>&1; adb logcat -d > $O/$API-all.txt; adb shell dumpsys activity exit-info $P > $O/$API-exit.txt 2>&1
adb logcat -d -b crash > $O/$API-crash.txt; adb logcat -d | grep -E "antwars|AndroidRuntime" | grep -E " E | F |ANR" | head -40 > $O/$API-errors.txt; wc $O/$API-crash.txt $O/$API-errors.txt; ls $O
