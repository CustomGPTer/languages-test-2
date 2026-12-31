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
adb install old.apk; go 16; see old-0; adb shell input keyevent 3; sleep 2; edit int:delivery:2 boolean:offered14:true boolean:motion:true
go; see old-1-home; match "English 8-Ball · World" old-2; shoot; sleep 22; see old-3-broken; save old-broken
adb logcat -b events -c; b=$(made); adb shell cmd uimode night yes; sleep 9; log "1.14.1 dark mode: screens rebuilt $(made)"; see old-4-dark; adb shell cmd uimode night no; sleep 9
leave; see old-5-home; save old
adb shell am force-stop $PKG; adb install -r app.apk; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/log.txt
go; see new-1-home; $U tap Resume; sleep 8; see new-2-resumed; save new-resumed; sleep 14; see new-2b
P1=$(adb shell pidof $PKG); adb logcat -b events -c; adb shell cmd uimode night yes; sleep 9; log "1.14.2 dark mode: screens rebuilt $(made) same process $([ "$P1" = "$(adb shell pidof $PKG)" ] && echo yes || echo no)"; see new-3-dark
adb logcat -b events -c; adb shell settings put system font_scale 1.3; sleep 10; log "1.14.2 larger text: screens rebuilt $(made)"; see new-4-large; adb shell settings put system font_scale 1.0; sleep 9
save before-leave; for i in 1 2 3; do shoot; sleep 1.2; adb shell input keyevent 3; sleep 5; save leave-$i; adb shell am force-stop $PKG; go; $U tap Resume; sleep 9; see new-5-return-$i; save return-$i; sleep 16; done
leave; match Blackball new-6; shoot; sleep 20; see new-7-blackball; adb shell input keyevent 4; sleep 2; $U tap Rules; sleep 3; see new-8-rules; adb shell input keyevent 4; sleep 2; $U tap Home; sleep 4; see new-9-home
$U tap About; sleep 3; see new-10-about; $U tap "Check for updates"; sleep 9; see new-11-checked; adb shell svc wifi disable; adb shell svc data disable; sleep 5; $U tap "up to date"; sleep 12; see new-12-offline; adb shell svc wifi enable; adb shell svc data enable; adb shell input keyevent 4; sleep 2
adb shell am force-stop $PKG; edit string:x:y; adb shell cat $X > c.xml; python3 - <<'P'
import re
s=open('c.xml',encoding='utf-8').read();s=re.sub(r'\s*<string name="(x|language)"[^>]*(/>|>.*?</string>)','',s);s=s.replace('</map>','    <string name="language">de</string>\n</map>');open('c.xml','w',encoding='utf-8').write(s)
P
adb push c.xml /data/local/tmp/c.xml >/dev/null; adb shell "cat /data/local/tmp/c.xml > $X"; go; see de-1-home; adb shell input keyevent 3; sleep 2
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt; adb logcat -d | grep -iE "ANR in|FATAL" | tail -20 >> $OUT/crash-$API.txt; cat $OUT/log.txt; true
