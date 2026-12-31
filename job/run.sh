#!/bin/bash
# Runs on the test machine inside the emulator action. Reads job/config.env and job/plan*.txt.
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; which adb || exit 1
cd job; source config.env; OUT=../out; mkdir -p $OUT/shots; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r')
adb root >/dev/null 2>&1; sleep 2; adb wait-for-device
adb shell settings put global window_animation_scale 0; adb shell settings put global transition_animation_scale 0; adb shell settings put global animator_duration_scale ${ANIM:-0}
adb shell settings put secure show_ime_with_hard_keyboard 0; adb shell settings put system accelerometer_rotation 0; adb shell cmd uimode night ${NIGHT:-no} >/dev/null
adb shell settings put global hide_error_dialogs 1; adb shell settings put global hidden_api_policy 1; adb shell svc power stayon true; adb shell input keyevent 82
[ -f app.apk ] || cat app.apk.part-* > app.apk
[ -f old.apk ] || { ls old.apk.part-* >/dev/null 2>&1 && cat old.apk.part-* > old.apk; }
for f in plan*.txt; do adb push $f /data/local/tmp/$f >/dev/null; done
[ -d push ] && adb push push/. ${PUSHTO:-/sdcard/Download/} >/dev/null
walk() { # tag plan shots
  timeout ${LIMIT:-400} adb shell am instrument -r -w -e tag "$1" -e plan "/data/local/tmp/$2" -e shots "$3" -e scale "${SCALE:-0.5}" $4 ${WPKG:-uk.jj.walk}/uk.jj.walk.Walker > run.txt 2>&1
  grep -a 'INSTRUMENTATION_STATUS: w=' run.txt | sed 's/^INSTRUMENTATION_STATUS: w=//' >> $OUT/walk-$API.txt
  grep -aq 'INSTRUMENTATION_CODE: -1' run.txt || { echo "ERROR|$1 did not finish" >> $OUT/walk-$API.txt; tail -30 run.txt >> $OUT/fail-$API.txt; adb logcat -d -b crash | tail -40 >> $OUT/fail-$API.txt; }
}
size() { adb shell wm size $1; adb shell wm density $2; adb shell settings put system user_rotation ${3:-0}; adb shell settings put system font_scale ${4:-1.0}; sleep 3; }
grab() { adb pull /sdcard/Android/data/$PKG/files/walk/. $OUT/shots/ >/dev/null 2>&1 || adb pull /storage/emulated/0/Android/data/$PKG/files/walk/. $OUT/shots/ >/dev/null 2>&1; }
source steps.sh
grab; ls $OUT/shots | wc -l; cat $OUT/fail-$API.txt 2>/dev/null | head -60; true
