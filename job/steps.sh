start
export OUT; T="python3 tvui.py"; G="python3 guest.py"
k() { for x in "$@"; do adb shell input keyevent $x; sleep 0.8; done; sleep 1; }
UP=19 DOWN=20 LEFT=21 RIGHT=22 OK=23 BACK=4 MENU=82
go() { adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-20}; }
stop() { adb shell input keyevent HOME; sleep 2; adb shell am force-stop $PKG; sleep 1; }
see() { $T shot $1; $T text $1; }
ver() { adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; adb shell dumpsys package $PKG | grep -E 'firstInstallTime|lastUpdateTime'; }
code() { adb shell cat /data/data/$PKG/shared_prefs/poolmastertv.xml | grep -oE 'name="code">[A-Z]+' | sed 's/.*>//' | tr -d ' \r\n' > code.txt; echo "code $1 $(cat code.txt)" >> $OUT/codes.txt; }
D=/data/data/$PKG; state() { { for f in shared_prefs/poolmastertv.xml $(adb shell "cd $D; ls files/room/*" | tr -d '\r'); do echo "== $f"; adb shell cat $D/$f | head -c 6000; echo; done; } > $OUT/state-$1.txt 2>&1; }
adb shell settings put secure immersive_mode_confirmations confirmed
for x in "global device_provisioned" "secure user_setup_complete" "secure tv_user_setup_complete"; do adb shell settings put $x 1; done
{ adb shell getprop ro.build.characteristics; adb shell getprop ro.build.version.release; adb shell wm size; adb shell wm density; adb shell id -u; } > $OUT/device.txt
# the version people have now: settings changed, a player, a game left on the table
adb install -r old.apk; go 32; see old-first; k $MENU; see old-settings-before; code old-settings-before
k $DOWN $RIGHT $RIGHT; k $DOWN $RIGHT; k $DOWN $DOWN $DOWN $DOWN $LEFT; k $DOWN $DOWN $DOWN $RIGHT; k $DOWN $DOWN $RIGHT; see old-settings
k $BACK; sleep 1; ($G old 100 &) ; sleep 8; see old-home-joined
k $OK; sleep 2; see old-setup; k $OK; sleep 25; see old-game; sleep 55; k $BACK; sleep 2; see old-pause; stop; go 22; see old-home-saved
k $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $OK; sleep 2; see old-players; k $BACK; ver > $OUT/version-old.txt; stop; go 22; see old-home; k $MENU; see old-settings-kept; stop; state old
# the new one over it
adb install -r app.apk > $OUT/install.txt 2>&1; ver > $OUT/version-new.txt; state updated; go 28; see new-home; k $MENU; see new-settings; k $BACK
k $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $OK; sleep 2; see new-players; k $BACK; state new; $G new 6; see new-home-joined
# Settings, then up to the language
k $MENU; k $UP; see new-language; k $RIGHT $RIGHT $RIGHT; sleep 1; see de-settings; $G de 5; k $BACK; see de-home; stop
go 22; see de-restart; k $OK; ($G de-game 40 &); sleep 16; see de-game; k $BACK; sleep 2; see de-pause; stop
for l in es fr it pt; do go 20; k $MENU $UP; k $RIGHT; see $l-settings; k $BACK; see $l-home; k $OK; sleep 9; k $BACK; sleep 1; see $l-pause; stop; done
go 22; k $MENU $UP; k $RIGHT; sleep 1; see ru-settings; $G ru 5; k $BACK; see ru-home; k $DOWN $OK; sleep 2; see ru-setup; stop
go 22; see ru-restart; k $MENU $UP; k $RIGHT $RIGHT; see hi-settings; k $BACK; see hi-home; k $MENU $UP; k $RIGHT $RIGHT; see auto-settings; $G auto 5; k $BACK; see auto-home; stop
go 22; see auto-restart; k $OK; sleep 12; see auto-game; stop; go 20; k $MENU; see auto-settings-after; ver > $OUT/version-after.txt; stop; state after
adb logcat -d -b crash | tail -80 > $OUT/crash.txt; adb logcat -d | grep -iE "$PKG" | grep -iE "exception|fatal|ANR" | tail -40 > $OUT/log.txt
