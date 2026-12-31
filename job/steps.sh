export OUT; U="python3 ui.py"
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-10}; }
size 1080x2340 420
adb install -r app.apk > $OUT/install-$API.txt 2>&1; for p in POST_NOTIFICATIONS RECORD_AUDIO; do adb shell pm grant $PKG android.permission.$p >/dev/null 2>&1; done
go 16; $U tap "More options"; sleep 2; $U shot a-menu; $U tap Settings; sleep 3; $U shot b-settings; $U tap Language; sleep 2; $U shot c-lang; $U text lang; $U tap Deutsch last; sleep 5; $U shot d-de; $U text de; adb shell am force-stop $PKG; go 12; $U shot e-de-restart; $U text de-restart
$U tap "Aufnehmen" last; sleep 6; $U shot f-rec; $U text rec; adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
