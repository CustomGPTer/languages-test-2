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
shots() { adb shell cat $X | grep -o 'name="match.WORLD.1">[^<]*' | sed 's/&#124;/|/g' | cut -d'|' -f6; }
fresh() { adb shell input keyevent 3; sleep 3; adb shell am force-stop $PKG; go; }
mid() { a=$(shots); $U tap Shoot; sleep ${2:-0.4}; adb shell input keyevent 3; sleep 6; b=$(shots); adb shell am force-stop $PKG; go; $U tap "Resume"; sleep 9; $U tap "3D"; sleep 2; c=$(shots); log "$1: shots saved before $a, after leaving mid-shot $b, after opening again $c"; }
adb install old.apk; go 16; adb shell input keyevent 3; sleep 2; edit int:delivery:2 boolean:offered14:true boolean:motion:true
go; $U tap "Choose a game"; sleep 2; $U tap "English 8-Ball · World"; sleep 2; $U tap "Pass and play"; sleep 1; see a-setup; $U tap "New game" last; sleep 9; $U tap "Pinch to zoom"; see a-table; shoot; sleep 20; adb shell input keyevent 3; sleep 4; log "after the break: $(shots)"; adb shell am force-stop $PKG; go; $U tap Resume; sleep 9
mid "1.14.1"; mid "1.14.1 again"; adb shell input keyevent 3; sleep 2; adb shell am force-stop $PKG
adb install -r app.apk; adb shell dumpsys package $PKG | grep versionName >> $OUT/log.txt; go; $U tap Resume; sleep 9; see b-resumed
mid "1.14.2"; mid "1.14.2 again"; mid "1.14.2 third"; see b-after
fresh; $U tap "Choose a game"; sleep 2; $U tap Blackball; sleep 2; see c-setup; $U tap "Pass and play"; sleep 1; $U tap "New game" last; sleep 9; see c-table; adb shell input keyevent 4; sleep 2; see c-pause; $U tap Rules; sleep 3; see c-rules
fresh; $U tap "Choose a game"; sleep 2; $U tap "English pub pool"; sleep 2; see p-setup; $U tap "New game" last; sleep 9; see p-table; adb shell input keyevent 4; sleep 2; $U tap Rules; sleep 3; see p-rules
fresh; $U tap About; sleep 3; see d-about; $U tap "Check for updates"; sleep 10; see d-checked; adb shell svc wifi disable; adb shell svc data disable; sleep 5; $U tap "up to date"; sleep 14; see d-offline; adb shell svc wifi enable; adb shell svc data enable; sleep 4
fresh; adb logcat -b events -c; adb shell settings put system font_scale 1.3; sleep 4; $U shot e-large-4s; sleep 15; see e-large-20s; log "home, larger text: rebuilt $(made)"; adb shell settings put system font_scale 1.0; sleep 12
adb shell am force-stop $PKG; adb shell cat $X > c.xml; python3 - <<'P'
import re
s=open('c.xml',encoding='utf-8').read();s=re.sub(r'\s*<string name="language"[^>]*(/>|>.*?</string>)','',s);s=s.replace('</map>','    <string name="language">de</string>\n</map>');open('c.xml','w',encoding='utf-8').write(s)
P
adb push c.xml /data/local/tmp/c.xml >/dev/null; adb shell "cat /data/local/tmp/c.xml > $X"; go; see g-home; $U tap Info; sleep 2; $U tap "Nach Updates suchen"; sleep 10; see g-checked
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt; adb logcat -d | grep -iE "ANR in|FATAL" | tail -20 >> $OUT/crash-$API.txt; cat $OUT/log.txt; true
