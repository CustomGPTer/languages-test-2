export OUT; U="python3 ui.py"
prefs() { adb shell cat /data/data/$PKG/shared_prefs/pool_master.xml | cut -c1-600 | sort | head -120 > $OUT/prefs-$1.txt 2>&1; adb shell ls -lR /data/data/$PKG/files | head -40 >> $OUT/prefs-$1.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/prefs-$1.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1; $U text $1; }
up() { adb shell input swipe 1170 820 1170 ${1:-330} 500; sleep 1; }
back() { adb shell input keyevent 4; sleep 2; }
size 1080x2340 420; adb shell settings put system user_rotation 1; sleep 3
adb root; sleep 3; adb install -r old.apk; go 14; see old-1-home
$U tap Settings; sleep 1; $U tap "ADAPTIVE OPPONENT"; $U tap "SLOW MOTION REPLAY"; $U tap "SHOT CONTROL"; $U tap "CUE BALL"; $U tap "Always spotted"; $U tap "GAME AUDIO"; $U tap "Richer audio"; $U tap Apply; see old-2-settings
$U tap "LOCAL PROFILE"; $U tap "Edit local player names"; sleep 1; $U shot old-3-names; adb shell input keyevent 123; for i in $(seq 1 12); do adb shell input keyevent 67; done; for i in $(seq 1 12); do adb shell input keyevent 112; done; adb shell input text Harriet; sleep 1; $U shot old-3-names2; $U tap Save; sleep 1; see old-4-settings; back
$U tap "Play with friends"; $U tap "Pass"; sleep 1; see old-5-setup; $U tap "START MATCH"; sleep 6; see old-6-table; adb shell input keyevent 66; sleep 16; see old-7-broken; back; see old-8-pause; $U tap "Leave game"; sleep 2; see old-9-home; $U tap "Resume match"; sleep 4; see old-9a-resumed; adb shell input keyevent 66; sleep 16; see old-9b-shot; adb shell input keyevent 66; sleep 16; see old-9c-shot; back; $U tap "Leave game"; sleep 2
$U tap "Training"; sleep 1; $U tap "Free practice"; sleep 6; adb shell input keyevent 66; sleep 14; see old-10-practice; back; $U tap "Leave game"; sleep 2; $U tap "Your stats"; sleep 1; see old-11-stats; back; sleep 1; prefs old
adb shell input keyevent 3; sleep 2; adb shell am force-stop $PKG; adb install -r app.apk; go 14; see new-1-home; prefs new; $U tap "Resume match"; sleep 4; see new-2-match; back; see new-3-pause; $U tap "Leave game"; sleep 2
$U tap "Your stats"; sleep 1; see new-4-stats; back; $U tap Settings; sleep 1; see new-5-settings
$U tap "LANGUAGE"; sleep 1; see list; $U tap Deutsch; sleep 2; see de-1-settings; back; see de-2-home; $U tap "Match fortsetzen"; sleep 4; see de-3-match; adb shell input keyevent 66; sleep 16; see de-4-shot; adb shell input keyevent 66; sleep 16; see de-4b-shot; back; see de-5-pause; $U tap "Spiel verlassen"; sleep 2; $U tap "Regel"; sleep 1; $U tap Blackball; sleep 1; see de-6-guide; back; back
$U tap Einstellungen; sleep 1; $U tap "SPRACHE"; sleep 1; $U tap हिन्दी; sleep 2; see hi-1-settings; back; see hi-2-home
adb shell am force-stop $PKG; go 14; see hi-3-restart; $U tap सेटिंग्स; sleep 1; $U tap "भाषा"; sleep 1; see hi-4-list; adb shell input swipe 1170 330 1170 900 400; sleep 1; adb shell input swipe 1170 330 1170 900 400; sleep 1; $U tap "अपने-आप"; sleep 2; see auto-1-settings; back; see auto-2-home; $U tap "Resume match"; sleep 4; see auto-3-match; back; $U tap "Leave game"; sleep 2; $U tap "Resume practice"; sleep 4; see auto-4-practice; back; $U tap "Leave game"; sleep 2; prefs after
adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 3; see sys-0; adb shell am force-stop $PKG; go 14; see sys-ru
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
