export OUT; s() { adb exec-out screencap -p > $OUT/shots/$1.png; }
go() { adb shell am force-stop $PKG; adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-12}; }
size 1080x2340 420
adb install -r old.apk > $OUT/install-$API.txt 2>&1; go 16; s 1-old; adb shell am force-stop $PKG; adb logcat -c; adb install -r app.apk >> $OUT/install-$API.txt 2>&1; go 16; s 2-new
for k in 11 22; do timeout 150 adb shell monkey -p $PKG -s $k --throttle 120 --pct-syskeys 0 --pct-appswitch 2 --kill-process-after-error 700 2>&1 | tail -3 >> $OUT/monkey-$API.txt; go 8; adb shell pidof $PKG && echo alive $k >> $OUT/alive.txt; s 7-m$k; done
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
