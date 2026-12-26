export OUT; U="python3 ui.py"
prefs() { (adb shell ls -lR /data/data/$PKG/files; adb shell cat /data/data/$PKG/shared_prefs/*.xml) > $OUT/prefs-$1-$API.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/prefs-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1; $U text $1; }
have() { $U text probe; grep -qxF "$1" $OUT/text-probe.txt; }
t() { if have "$1"; then $U tap "$1" $2; else echo "missing: $1" >> $OUT/ui-missing.txt; fi; }
side() { adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation $1; sleep 4; }
ex() { for i in 1 2 3 4 5 6 7 8 9; do if have "$2"; then $U tap "$2"; sleep 3; return; fi; if [ "$1" = 1 ]; then adb shell input swipe 1170 540 1170 290 400; else adb shell input swipe 540 1500 540 900 400; fi; sleep 1; done; echo "Export not found $1 $2" >> $OUT/ui-missing.txt; }
size 1080x2340 420
adb root; sleep 3; adb install -r app.apk > $OUT/install-old-$API.txt 2>&1; for p in POST_NOTIFICATIONS CAMERA RECORD_AUDIO; do adb shell pm grant $PKG android.permission.$p; done
go 16; $U tap HELLO; sleep 1
side 1; ex 1 Export; t Text; sleep 4; t Save; sleep 6; t SAVE; sleep 6; see saved
adb shell input swipe 1170 330 1170 560 400; sleep 1; adb shell input swipe 1170 330 1170 560 400; sleep 1; see top; have Video && $U tap Video; $U shot making; $U text making; for i in 1 2 3 4 5 6 7 8 9 10 11 12; do sleep 6; if grep -q "Save" <($U text w; cat $OUT/text-w.txt); then break; fi; done; see video; t Save; sleep 6; see video-picker
adb logcat -d -b crash | grep -E 'Process:|pid:|FATAL' | sort | uniq -c > $OUT/crash-$API.txt
