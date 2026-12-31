#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; cd job; OUT=$(realpath ../out); export OUT; mkdir -p $OUT/shots; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); PKG=uk.jj.poolmaster; U="python3 ui.py"
adb root; sleep 3; adb wait-for-device
adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; adb shell input keyevent 82; adb shell wm size 1080x2340; adb shell wm density 420
log() { echo "$(date +%T) $*" >> $OUT/log.txt; }
X=/data/data/$PKG/shared_prefs/pool_master.xml
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-12}; }
see() { $U shot $1; $U text $1; }
shots() { adb shell cat $X > s.xml; python3 - <<'P'
import re,html
s=open('s.xml',encoding='utf-8').read();m=re.search(r'name="checkpoint_state">([^<]+)<',s);print(html.unescape(m[1]).split('|')[5] if m else 'none')
P
}
mid() { a=$(shots); adb shell input keyevent 66; sleep 1.5; adb shell input keyevent 66; sleep $3; adb shell input keyevent 3; sleep 7; b=$(shots); adb shell am force-stop $PKG; go; $U tap "Resume match"; sleep 5; c=$(shots); $U shot $2; log "$1, left $3 s after pressing Shoot: shots saved before $a, on leaving $b, after opening again $c"; }
adb shell settings put secure immersive_mode_confirmations confirmed; adb install old.apk; go 14; see a-home; $U tap "Play with friends"; sleep 1; $U tap "Pass"; sleep 1; see a-setup; $U tap "START MATCH"; sleep 7; see a-table; adb shell input keyevent 66; sleep 1.5; adb shell input keyevent 66; sleep 18; see a-broken; adb shell input keyevent 4; sleep 2; $U tap "Leave game"; sleep 3; log "after the break $(shots)"; $U tap "Resume match"; sleep 5
mid 1.2.2 o1 1.0; mid 1.2.2 o2 1.0; adb shell input keyevent 3; sleep 3; adb shell am force-stop $PKG
adb install -r app.apk; adb shell dumpsys package $PKG | grep versionName >> $OUT/log.txt; go; see b-home; $U tap "Resume match"; sleep 5; $U shot b-table
mid 1.2.3 n1 1.0; mid 1.2.3 n2 1.0; mid 1.2.3 n3 2.0
adb shell input keyevent 4; sleep 2; see c-pause; adb shell input keyevent 4; sleep 2; adb shell input keyevent 66; sleep 1; adb shell input keyevent 3; sleep 4; go 6; see c-back; $U tap "Leave game"; sleep 3; see c-home; $U tap Settings; sleep 2; see c-settings
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt; adb logcat -d | grep -iE "ANR in|FATAL" | tail -20 >> $OUT/crash-$API.txt; cat $OUT/log.txt; true
