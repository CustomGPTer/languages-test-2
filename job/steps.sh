export OUT; U="python3 ui.py"
info() { adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 > $OUT/pkg-$1-$API.txt; adb shell ls -lR /data/data/$PKG/shared_prefs /data/data/$PKG/files | head -60 >> $OUT/pkg-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-10}; }
alive() { adb shell pidof $PKG >/dev/null && echo "alive $1" >> $OUT/alive-$API.txt || echo "NOT RUNNING $1" >> $OUT/alive-$API.txt; }
size 1080x2340 420
adb shell getprop ro.product.cpu.abilist > $OUT/abi-$API.txt
adb install -r old.apk > $OUT/install-$API.txt 2>&1
for p in POST_NOTIFICATIONS RECORD_AUDIO READ_MEDIA_AUDIO READ_EXTERNAL_STORAGE BLUETOOTH_CONNECT; do adb shell pm grant $PKG android.permission.$p >/dev/null 2>&1; done
go 16; $U shot old-$API-1; $U text old-$API; alive old; info old; adb shell am force-stop $PKG
adb logcat -c; adb install -r app.apk >> $OUT/install-$API.txt 2>&1; go 16; $U shot new-$API-1; $U text new-$API; alive new; info new
$U tap Settings; sleep 3; $U shot new-$API-settings; $U text new-$API-settings; $U tap Language; sleep 2; $U shot new-$API-lang; $U text new-$API-lang; $U tap Deutsch last; sleep 5; $U shot de-$API; $U text de-$API; alive de
adb shell am force-stop $PKG; go 12; $U shot de-$API-restart; $U text de-$API-restart; alive de-restart
if [ $API -ge 33 ]; then for l in ru-RU hi-IN zh-Hans; do adb shell cmd locale set-app-locales $PKG --locales $l; sleep 2; adb shell am force-stop $PKG; go 11; $U shot $l-$API; $U text $l-$API; alive $l; done; adb shell cmd locale set-app-locales $PKG --locales en; fi
adb shell am force-stop $PKG; go 9
for s in 11 22 33; do adb shell monkey -p $PKG -s $s --throttle 120 --pct-syskeys 0 --pct-appswitch 2 --kill-process-after-error 900 2>&1 | tail -6 >> $OUT/monkey-$API.txt; go 7; alive monkey$s; $U shot monkey-$API-$s; done
adb logcat -d -b crash | tail -80 > $OUT/crash-$API.txt; adb logcat -d | grep -E "ANR in|FATAL EXCEPTION|Fatal signal" | tail -20 >> $OUT/crash-$API.txt
