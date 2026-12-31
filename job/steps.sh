export OUT; U="python3 ui.py"
S() { $U shot en_$P$1; $U text en_$P$1; mkdir -p $OUT/$W; mv $OUT/shots/en_$P$1.png $OUT/$W/; mv $OUT/text-en_$P$1.txt $OUT/$W/; }
down() { adb shell input swipe 540 1700 540 700 600; sleep 1.5; }
up() { for i in 1 2 3 4 5 6; do adb shell input swipe 540 700 540 2000 120; done; sleep 1.5; }
run() { W=$1; P=""; adb shell date 010406452027.00; adb shell am start -n $PKG/.ui.MainActivity >/dev/null; sleep 9; S empty
 $U tap "Add your first alarm"; sleep 1; S ed1; down; S ed2; $U tap "Shift rota"; sleep 1; S shift; $U tap "Once"; sleep 1; S once; $U tap "Days of the week"; $U tap "News or podcast"; sleep 1; S podcast; $U tap "Radio station"; $U tap "Choose a station"; sleep 6; S pick
 $U tap "Search by name, town or genre"; adb shell input text "Classic%sFM"; sleep 3; adb shell input keyevent 111; sleep 2; S search; $U tap "Classic FM" last; sleep 5; for i in 1 2 3 4 5; do down; S ed_s$i; done; $U tap "Save alarm"; sleep 6; S alarms; $U tap More; sleep 1; S menu; $U tap Duplicate; sleep 1; S alarms2
 $U tap Stations; sleep 2; $U tap UK; sleep 5; S st_uk; $U tap Genres; sleep 4; S st_genres; $U tap Countries; sleep 3; S st_countries; $U tap Stats; sleep 1; S stats
 $U tap Settings; sleep 1; S set1; $U tap "Wake-up puzzles"; $U tap "UK bank holidays"; sleep 1; S set2; down; S set3; down; S set4; down; S set5; $U tap "See the dates"; sleep 1; S holidays; adb shell input keyevent 4; sleep 1; $U tap "How Radio Alarm works"; sleep 1; S help1; down; S help2; down; S help3; adb shell input keyevent 4; sleep 1; $U tap About; sleep 1; S about; adb shell input keyevent 4; sleep 1; up; $U tap "Alarm health"; sleep 1; S health1; down; S health2; down; S health3; adb shell input keyevent 4; sleep 1; up; $U tap Light; sleep 1; S light_set; $U tap Alarms; sleep 1; S light_alarms; $U tap Settings; $U tap Dark; $U tap Alarms; $U tap More; $U tap "Test in 10 seconds"; adb shell input keyevent 3; sleep 22; S ring; $U tap Stop; sleep 2; }
size 1080x2340 480; adb shell settings put system time_12_24 12; adb shell settings put global auto_time 0; adb shell settings put global auto_time_zone 0; adb shell setprop persist.sys.timezone Europe/London
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; run live; adb uninstall $PKG
adb install -r app.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; run new
adb logcat -d -b crash | tail -30 > $OUT/crash-$API.txt
