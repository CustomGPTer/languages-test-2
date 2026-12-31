export OUT; U="python3 ui.py"
prefs() { adb shell cat /data/data/$PKG/shared_prefs/pool_master.xml | cut -c1-600 | sort | head -120 > $OUT/prefs-$1.txt 2>&1; adb shell ls -lR /data/data/$PKG/files | head -40 >> $OUT/prefs-$1.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/prefs-$1.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1; $U text $1; }
back() { adb shell input keyevent 4; sleep 2; }
watch() { sleep 22; for i in $(seq 10 33); do $U shot $1-$i; sleep 0.6; done; $U text $1; }
size 1080x2340 420; adb shell settings put system user_rotation 1; sleep 3
adb root; sleep 3; adb install -r old.apk; go 14; see old-1-home
$U tap Settings; sleep 1; $U tap "SLOW MOTION REPLAY"; $U tap "GAME AUDIO"; $U tap "Richer audio"; $U tap Apply; $U tap "LOCAL PROFILE"; $U tap "Edit local player names"; sleep 1; adb shell input keyevent 123; for i in $(seq 1 12); do adb shell input keyevent 67; done; for i in $(seq 1 12); do adb shell input keyevent 112; done; adb shell input text Harriet; sleep 1; $U tap Save; sleep 1; see old-2-settings; back
$U tap "Play with friends"; $U tap "Pass"; sleep 1; $U tap "SHOT CLOCK"; sleep 1; $U tap "30 seconds"; $U tap Apply; sleep 1; see old-3-setup; $U tap "START MATCH"; sleep 6; adb shell input keyevent 66; sleep 16; see old-4-table; back; $U tap "Leave game"; sleep 2; see old-5-home; prefs old
adb shell input keyevent 3; sleep 2; adb shell am force-stop $PKG; adb install -r app.apk; go 14; see new-1-home; prefs new; $U tap Settings; sleep 1; see new-2-settings
$U tap "LANGUAGE"; sleep 1; $U tap Deutsch; sleep 2; see de-1-settings; back; see de-2-home; $U tap "Match fortsetzen"; watch de-time; back; $U tap "Spiel verlassen"; sleep 2
$U tap Einstellungen; sleep 1; $U tap "SPRACHE"; sleep 1; $U tap Русский; sleep 2; see ru-1-settings; back; adb shell am force-stop $PKG; go 14; see ru-2-home; $U tap "Продолжить матч"; watch ru-time; back; see ru-3-pause; $U tap "Выйти из игры"; sleep 2; see ru-4-home; prefs after
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
