export OUT; U="python3 ui.py"; D=/data/data/$PKG
prefs() { (adb shell cat $D/shared_prefs/loadwise.xml; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2) > $OUT/prefs-$1-$API.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-8}; }
see() { $U shot $1-$API; $U text $1-$API; }
back() { adb shell input keyevent 4; sleep 1.5; }
size 1080x2340 420
adb install -r old.apk; go 12; $U tap Clear; for k in 1 2 "Decimal point" 5; do $U tap "$k"; done; $U tap RATE; for k in 4 0 "Decimal point" 5; do $U tap "$k"; done; see old-typed
$U tap JOB; $U tap JOB; $U tap "Take-off"; sleep 1; see old-job; back; $U tap Settings; sleep 1; $U tap Sunlight; $U tap "Imperial units"; sleep 1; see old-settings; prefs old
adb shell am force-stop $PKG; adb install -r app.apk; go 10; see new-typed; $U tap "Take-off"; sleep 1; see new-job; back; $U tap Settings; sleep 1; see new-settings; prefs new
$U tap Language; sleep 1; see langlist; $U tap Deutsch; sleep 3; see de-settings; back; see de-typed; $U tap "Alles löschen"; for k in 3 "Dezimalzeichen" 7 5; do $U tap "$k"; done; $U tap MENGE; sleep 1; see de-rate
$U tap LISTE; $U tap Materialaufstellung; sleep 1; see de-job; back; $U tap Einstellungen; sleep 1; $U tap "Standard-Schichtdicke"; sleep 1; $U tap 150; sleep 1; adb shell input keyevent 123; adb shell input keyevent 67 67 67 67; adb shell input text "62,5"; sleep 1; see de-dialog; $U tap Speichern; sleep 1; see de-depth; prefs de
$U scroll up; $U scroll up; $U tap Sprache; sleep 1; $U tap "हिन्दी"; sleep 3; see hi-settings; back; see hi-conv; prefs hi
adb shell am force-stop $PKG; go 10; see hi-restart; $U tap "सेटिंग्स"; sleep 1; $U tap "भाषा"; sleep 1; $U tap "अपने-आप"; sleep 3; see auto; back; see auto-conv; prefs after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; adb shell am force-stop $PKG; go 10; see sys-ru; fi
adb logcat -d -b crash | grep -E "Cmdline|Process:|pid:|FATAL|loadwise" | tail -40 > $OUT/crash-$API.txt
