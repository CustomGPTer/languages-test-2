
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
UPS="$UP $UP $UP $UP $UP $UP $UP $UP $UP $UP $UP"
adb install -r old.apk; go 32; k $MENU; code old; k $BACK; ($G old 170 &) ; sleep 8
k $OK; sleep 2; k $UPS; k $RIGHT $RIGHT $RIGHT; sleep 1; see old-world-setup
k $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN; see old-to-table; k $OK; sleep 6; see old-world-break; sleep 50; see old-world-table; k $BACK; sleep 2; see old-pause; stop; go 22; see old-home-saved; stop; state old
adb install -r app.apk > $OUT/install.txt 2>&1; ver > $OUT/version-new.txt; go 28; see new-home; ($G new 90 &); sleep 6
k $OK; sleep 8; see new-world-table; sleep 45; see new-world-later; k $BACK; sleep 2; see new-pause; stop; go 22; see new-home-saved
($G new2 90 &); sleep 6; k $DOWN $OK; sleep 2; see new-world-setup; k $OK; sleep 6; see new-world-break; sleep 40; see new-world-play; stop; state new
adb logcat -d -b crash | tail -80 > $OUT/crash.txt; adb logcat -d | grep -iE "$PKG" | grep -iE "exception|fatal|ANR" | tail -40 > $OUT/log.txt
