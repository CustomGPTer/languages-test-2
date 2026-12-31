export OUT; U="python3 ui.py"; s() { adb exec-out screencap -p > $OUT/shots/$1.png; }
go() { adb shell am force-stop $PKG; adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-12}; }
size 1080x2340 420
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r old.apk > $OUT/install-$API.txt 2>&1; go 16; s $API-1-old; adb shell am force-stop $PKG; adb logcat -c; adb install -r app.apk >> $OUT/install-$API.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $OUT/install-$API.txt; go 16; s $API-2-new; adb shell pidof $PKG && echo "alive new" >> $OUT/alive-$API.txt
if [ $API -ge 33 ]; then
about() { timeout 60 $U tap "$2"; sleep 2; timeout 60 $U tap "$3" last; sleep 2; for i in 1 2 3 4 5 6 7 8 9; do timeout 40 $U text $API-$1; grep -q "1\.0\." $OUT/text-$API-$1.txt && break; timeout 30 $U scroll; done; s $API-3-$1; }
timeout 60 $U text $API-home; about en MENU Settings
adb shell cmd locale set-app-locales $PKG --locales de; sleep 2; go 12; timeout 60 $U text $API-dehome; about de MENÜ Einstellungen
adb shell cmd locale set-app-locales $PKG --locales hi; sleep 2; go 12; timeout 60 $U text $API-hihome; s $API-4-hi; adb shell cmd locale set-app-locales $PKG --locales en; go 9; fi
for k in 11 22; do timeout 150 adb shell monkey -p $PKG -s $k --throttle 120 --pct-syskeys 0 --pct-appswitch 2 --kill-process-after-error 700 2>&1 | tail -2 >> $OUT/monkey-$API.txt; go 8; adb shell pidof $PKG && echo "alive $k" >> $OUT/alive-$API.txt; s $API-5-m$k; done
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
