export OUT; U="python3 zx.py"; D=/data/data/$PKG
state() { (adb shell "for f in $D/shared_prefs/*.xml; do echo; echo == \$f; cat \$f; done"; adb shell "cd $D/files; ls -lR . | grep -v '^total'; find . -name '*.sna' -o -name '*.tap' | sort | xargs md5sum"; adb shell "cat $D/files/*.xml $D/files/*.opt* $D/files/usp* 2>/dev/null"; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode') > $OUT/state-$API-$1.txt 2>&1; }
S() { $U shot $API-$1; $U text $API-$1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-8}; }
menu() { $U tap "⋯"; sleep 2; }
got() { sleep 2; adb shell uiautomator dump /sdcard/g.xml >/dev/null 2>&1; adb shell cat /sdcard/g.xml | grep -q "Got it" && $U tap "Got it"; }
size 1080x2340 420; adb shell settings put secure immersive_mode_confirmations confirmed; adb shell settings put global policy_control "immersive.preconfirms=*"
turn() { adb shell settings put system user_rotation $1; adb shell wm user-rotation lock $1 >/dev/null 2>&1; adb shell wm set-user-rotation lock $1 >/dev/null 2>&1; sleep 5; }
# the live app: save a control layout, map a button, save a game
adb install -r old.apk; go; $U tap "Library"; sleep 1; $U tap "Dice Duel"; sleep 9; got; sleep 2
menu; $U tap "Save state"; sleep 2; $U tap "Slot 3"; sleep 3
menu; $U tap "Controller Studio"; sleep 2; $U tap "Rapid fire while holding FIRE"; $U tap "Graphite"; sleep 1; $U tap "Amber"; sleep 1; $U tap "Save as named layout"; sleep 1; adb shell input text Thumbs; sleep 1; S old-name; $U tap "Save"; sleep 2; S old-studio; $U tap "Apply"; sleep 2
menu; $U tap "Map physical controller"; sleep 1; $U tap "Fire"; sleep 1; adb shell input gamepad keyevent KEYCODE_BUTTON_X; sleep 2; S old-mapped
menu; $U tap "Return to library"; sleep 3; adb shell am force-stop $PKG; state old
# the new app over it, then German
adb install -r app.apk; go; state updated; $U tap "Settings"; sleep 1; $U tap "Language"; sleep 2; $U tap "Deutsch"; sleep 5
$U tap "Bibliothek"; sleep 1; $U tap "Dice Duel"; sleep 8
menu; $U tap "Controller-Studio"; sleep 2; S de-studio; $U tap "Layouts laden oder verwalten"; sleep 1; S de-layouts; $U tap "Thumbs"; sleep 1; S de-layout; $U tap "In den Editor laden"; sleep 2; S de-loaded-layout; $U tap "Anwenden"; sleep 2
menu; $U tap "Controllertasten belegen"; sleep 1; S de-map; $U tap "Links"; sleep 1; S de-press; adb shell input gamepad keyevent KEYCODE_BUTTON_X; sleep 1; $U shot $API-de-swap; sleep 2
menu; $U tap "Spielstand laden"; sleep 2; S de-slots; $U tap "Platz 3"; sleep 3; S de-loaded
turn 1; S de-land; menu; S de-land-menu; adb shell input keyevent 4; sleep 1; turn 0; S de-upright; adb shell wm user-rotation free >/dev/null 2>&1
menu; $U tap "Zurück zur Bibliothek"; sleep 3; $U tap "Tools"; sleep 1; S de-tools; state german
$U tap "Optionen"; sleep 1; $U tap "Sprache"; sleep 2; $U tap "Русский"; sleep 5; S ru-settings; $U tap "Язык"; sleep 2; $U tap "Автоматически"; sleep 5; S auto-settings; state after
adb logcat -d -b crash | tail -40 > $OUT/crash-$API-new.txt
