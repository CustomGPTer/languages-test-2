#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; cd job; OUT=$(realpath ../out); export OUT; mkdir -p $OUT/shots; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); PKG=uk.jj.poolmasterpro; U="python3 ui.py"
cat old.apk.part-* > old.apk; cat app.apk.part-* > app.apk; sha256sum old.apk app.apk > $OUT/sums.txt
adb root; sleep 3; adb wait-for-device
adb shell settings put secure show_ime_with_hard_keyboard 0; adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 0; adb shell cmd uimode night no; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; adb shell input keyevent 82; adb shell wm size 1080x2340; adb shell wm density 420
log() { echo "$(date +%T) $*" >> $OUT/log.txt; }
X=/data/data/$PKG/shared_prefs/club.xml
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-14}; }
see() { $U shot $1; $U text $1; }
save() { adb shell cat $X > $OUT/club-$1.xml; }
made() { adb logcat -b events -d | grep -E 'wm_on_create_called|wm_relaunch|am_relaunch|am_on_create' | grep -c "$PKG"; }
edit() { adb shell am force-stop $PKG; adb shell cat $X > c.xml; python3 - "$@" <<'P'
import sys,re
s=open('c.xml',encoding='utf-8').read()
for a in sys.argv[1:]:
    t,k,v=a.split(':');s=re.sub(r'\s*<%s name="%s"[^>]*/>'%(t,k),'',s);s=s.replace('</map>','    <%s name="%s" value="%s" />\n</map>'%(t,k,v))
open('c.xml','w',encoding='utf-8').write(s)
P
adb push c.xml /data/local/tmp/c.xml >/dev/null; adb shell "cat /data/local/tmp/c.xml > $X"; }
match() { $U tap "Choose a game"; sleep 2; $U tap "$1"; sleep 2; see $2-setup; $U tap "New game" last; sleep 8; see $2-table; }
shoot() { $U tap Shoot; }
leave() { adb shell input keyevent 4; sleep 2; $U tap Home; sleep 4; }
shots() { adb shell cat $X > s.xml; python3 - <<'P'
import re,html
s=open('s.xml',encoding='utf-8').read();m=re.search(r'name="match\.WORLD\.\d+">([^<]+)<',s);print(html.unescape(m[1]).split('|')[5] if m else 'none')
P
}
fire() { adb shell input tap 964 2128; }
stop() { adb shell input keyevent 3; sleep 4; adb shell am force-stop $PKG; sleep 1; }
load() { stop; adb push club.xml /data/local/tmp/c.xml >/dev/null; adb shell "cat /data/local/tmp/c.xml > $X"; }
resume() { go 12; python3 - <<'P'
import time,ui
for k in range(12):
    n=ui.nodes()
    if any(t=='Shoot' for t,_ in n):print('at the table');break
    c=[b for t,b in n if t.startswith('Resume')]
    if c:
        b=c[0];ui.adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2))
    time.sleep(4)
else:print('never reached the table',[t for t,_ in n][:12])
P
sleep 3; }
mid() { a=$(shots); fire; sleep $3; adb shell input keyevent 3; sleep 7; b=$(shots); adb shell am force-stop $PKG; resume; c=$(shots); $U shot $2; log "$1, left $3 s after pressing Shoot: shots saved before $a, on leaving $b, after opening again $c"; }
adb install old.apk; go 14; load; resume; $U shot o0; mid 1.14.1 o1 1.2; mid 1.14.1 o2 1.2
stop; adb install -r app.apk; adb shell dumpsys package $PKG | grep versionName >> $OUT/log.txt; load; resume; $U shot n0; mid 1.14.2 n1 1.2; mid 1.14.2 n2 1.2; mid 1.14.2 n3 2.0
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt; adb logcat -d | grep -iE "ANR in|FATAL" | tail -20 >> $OUT/crash-$API.txt; cat $OUT/log.txt; true
