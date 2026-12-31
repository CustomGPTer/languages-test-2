export OUT; T="python3 tvui.py"
for k in "global device_provisioned" "secure user_setup_complete" "secure tv_user_setup_complete"; do adb shell settings put $k 1; done
go() { adb shell am force-stop $PKG; sleep 1; adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-14}; }
alive() { adb shell pidof $PKG >/dev/null && echo "alive $1" >> $OUT/alive-$API.txt || echo "NOT RUNNING $1" >> $OUT/alive-$API.txt; }
adb install -r old.apk > $OUT/install-$API.txt 2>&1; go 20; $T shot old-$API-1; $T text old-$API; alive old; adb shell am force-stop $PKG
adb logcat -c; adb install -r app.apk >> $OUT/install-$API.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 > $OUT/pkg-$API.txt; go 20; $T shot new-$API-1; $T text new-$API; alive new
$T keys ok; sleep 6; $T shot new-$API-2; $T text new-$API-2; $T keys ok; sleep 6; $T shot new-$API-3; $T keys ok ok down ok; sleep 5; $T shot new-$API-4; alive play
if [ $API -ge 33 ]; then for l in de ru hi zh-Hans; do adb shell cmd locale set-app-locales $PKG --locales $l; sleep 2; go 14; $T shot $l-$API; $T text $l-$API; alive $l; done; adb shell cmd locale set-app-locales $PKG --locales en; fi
go 10; $T to Settings down 10; $T ok; sleep 3; $T shot settings-$API; $T text settings-$API; $T to Language down 25; sleep 1; $T shot settings-lang-$API; $T keys right; sleep 3; $T shot settings-lang2-$API; $T text settings-lang2-$API
go 8; for s in 11 22; do for i in $(seq 60); do k=$(( (RANDOM % 6) )); case $k in 0) c=19;; 1) c=20;; 2) c=21;; 3) c=22;; *) c=23;; esac; adb shell input keyevent $c; done; alive keys$s; $T shot keys-$API-$s; go 8; done
adb logcat -d -b crash | tail -80 > $OUT/crash-$API.txt; adb logcat -d | grep -E "ANR in|FATAL EXCEPTION|Fatal signal" | tail -20 >> $OUT/crash-$API.txt
