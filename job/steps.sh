export OUT; U="python3 ui.py"
go() { adb shell am start -n $PKG/.MainActivity 2>&1 | tail -1 >> $OUT/ver.txt; sleep 15; $U until "$1" 240; sleep 2; }
k() { for x in "$@"; do adb shell input keyevent KEYCODE_$x; sleep 1; done; }
ver() { adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $OUT/ver.txt; }
size 1920x1080 320
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r old.apk; ver; go SETTINGS; $U shot old-home
# a game of Classic, left through the pause page, so there is something saved to come back to
$U tap CLASSIC; sleep 3; $U shot old-classic0; $U text old-classic0; $U tap "NEW GAME"; sleep 14; $U shot old-game; k BACK; sleep 3; $U shot old-pause; $U text old-pause; $U tap "END THE GAME"; sleep 1; $U tap "SURE? OK TO END"; sleep 6; $U shot old-after; $U text old-after
adb shell am force-stop $PKG; sleep 2; go SETTINGS; $U tap CLASSIC; sleep 3; $U shot old-classic; $U text old-classic; k BACK; sleep 3
$U tap SETTINGS; sleep 2
k DPAD_LEFT DPAD_LEFT DPAD_DOWN DPAD_LEFT DPAD_DOWN DPAD_RIGHT DPAD_DOWN DPAD_RIGHT DPAD_DOWN DPAD_LEFT DPAD_DOWN DPAD_RIGHT DPAD_DOWN DPAD_RIGHT DPAD_DOWN DPAD_RIGHT DPAD_DOWN DPAD_RIGHT DPAD_DOWN DPAD_RIGHT; sleep 2; $U shot old-settings; $U text old-settings; k BACK; sleep 3; adb shell am force-stop $PKG; sleep 2
adb install -r app.apk; ver; go SETTINGS; $U shot new-home; $U text new-home; $U tap CLASSIC; sleep 3; $U shot new-classic; $U text new-classic; k BACK; sleep 3
$U tap SETTINGS; sleep 2; $U shot new-settings; $U text new-settings
$U tap Automatic; $U shot new-lang; $U press DPAD_RIGHT OPTIONEN 12; $U shot de-settings; $U text de-settings; $U press DPAD_RIGHT НАСТРОЙКИ 12; $U shot ru-settings; $U text ru-settings
k BACK; sleep 3; $U shot ru-home; $U text ru-home; $U tap КЛАССИКА; sleep 3; $U shot ru-classic; $U text ru-classic; $U tap "НОВАЯ ИГРА"; sleep 2; $U shot ru-ask; $U text ru-ask; sleep 12; $U shot ru-game1; sleep 5; $U shot ru-game2; k BACK; sleep 3; $U shot ru-pause; $U text ru-pause; adb shell am force-stop $PKG; sleep 2
go НАСТРОЙКИ; $U shot ru-again; $U text ru-again
adb logcat -d -b crash | tail -40 > $OUT/crash.txt
