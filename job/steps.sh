export OUT; T="python3 tvui.py"; G="python3 guest.py"
k() { for x in "$@"; do adb shell input keyevent $x; sleep 0.8; done; sleep 1.2; }
UP=19 DOWN=20 LEFT=21 RIGHT=22 OK=23 BACK=4 MENU=82 PLAY=85
go() { adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-22}; }
stop() { adb shell input keyevent HOME; sleep 3; adb shell am force-stop $PKG; sleep 1; }
see() { $T shot $1; $T text $1; }
ver() { adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; adb shell dumpsys package $PKG | grep -E 'firstInstallTime|lastUpdateTime'; }
code() { adb shell cat /data/data/$PKG/shared_prefs/tv.xml | grep -oE 'name="code">[A-Z0-9]+' | sed 's/.*>//' | tr -d ' \r\n' > code.txt; echo "code $1 $(cat code.txt)" >> $OUT/codes.txt; }
D=/data/data/$PKG; state() { { for f in $(adb shell "cd $D; ls shared_prefs/*.xml files/room/*" | tr -d '\r'); do echo "== $f"; adb shell cat $D/$f | head -c 9000; echo; done; } > $OUT/state-$1.txt 2>&1; }
lang() { k $UP $OK; k $UP; k $UP; k $OK; }   # home > Settings (the last row) > up past About > Language
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device; adb shell settings put secure immersive_mode_confirmations confirmed
for x in "global device_provisioned" "secure user_setup_complete" "secure tv_user_setup_complete"; do adb shell settings put $x 1; done
{ adb shell getprop ro.build.characteristics; adb shell getprop ro.build.version.release; adb shell wm size; adb shell wm density; adb shell id -u; } > $OUT/device.txt
# the version people have now: settings changed, a player, a match left on the table and a career event under way
adb install -r old.apk; go 50; see old-first; code old; k $UP $OK; see old-settings-before
k $RIGHT; k $DOWN $RIGHT; k $DOWN $DOWN $RIGHT; k $DOWN $RIGHT; k $DOWN $RIGHT; k $DOWN $DOWN $RIGHT; see old-settings
k $BACK; sleep 1; ($G old 110 &) ; sleep 8; see old-home-joined
k $DOWN $OK; sleep 2; see old-setup; k $PLAY; sleep 25; see old-game; sleep 50; see old-game2; k $MENU; see old-menu; k $UP $OK; sleep 6; see old-home-saved
k $DOWN $OK; sleep 4; see old-career; k $OK; sleep 6; see old-draw; k $BACK; sleep 5; see old-home; ver > $OUT/version-old.txt; stop; go; see old-home-kept; state old; stop
# the new one over it
adb install -r app.apk > $OUT/install.txt 2>&1; ver > $OUT/version-new.txt; state updated; go 28; see new-home; code new; k $UP $OK; see new-settings; k $BACK; state new; $G new 6; see new-home-joined
k $OK; k $UP; k $UP; k $OK; see new-language; k $DOWN $DOWN $DOWN $OK; sleep 1; see de-language; $G de 5; k $BACK; see de-settings; k $BACK; sleep 1; see de-home; stop
go; see de-restart; k $UP $UP $UP $UP $UP $UP; ($G de-game 45 &); sleep 4; see de-home-top; k $OK; sleep 22; see de-game; k $MENU; see de-menu; k $UP $OK; sleep 6; see de-left; stop
go; lang; k $DOWN $DOWN $DOWN $DOWN $DOWN $OK; sleep 1; see ru-language; k $BACK; see ru-settings; $G ru 5; k $BACK; sleep 1; see ru-home; k $UP $UP $UP; k $OK; sleep 4; see ru-career; k $BACK; stop
go; lang; k $UP $UP $UP $UP $UP $UP $UP $UP; k $OK; sleep 1; see auto-language; k $BACK; see auto-settings; k $BACK; sleep 1; see auto-home; $G auto 5; ver > $OUT/version-after.txt; stop; go; see auto-restart; stop; state after
adb logcat -d -b crash | tail -80 > $OUT/crash.txt; adb logcat -d | grep -iE "$PKG" | grep -iE "exception|fatal|ANR" | tail -40 > $OUT/log.txt
