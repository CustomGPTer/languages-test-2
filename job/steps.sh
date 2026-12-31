export OUT; U="python3 ui.py"
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
look() { $U shot $1-$API; $U text $1-$API; }
typ() { adb shell input text "$1"; sleep 1; adb shell input keyevent 111; sleep 1; }
nav() { adb shell input tap $((72+144*$1)) 1400; sleep 2; }
size 720x1560 320
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global auto_time 0; adb shell date 010510002027.00
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 12; look old-start; $U tap "Set up my diary"; $U tap "Your name"; typ Jade; $U tap "Business name"; typ "Hair%sby%sJade"; $U tap "Home address"; typ "12%sElm%sGrove"; look old-salon
for i in 1 2 3 4; do $U tap Continue; done; $U tap "Open my diary"; sleep 3
tour() { nav 1; look $1-clients; nav 2; look $1-timeoff; nav 3; look $1-takings; nav 4; look $1-settings; $U tap "Working hours"; sleep 2; look $1-hours; adb shell input keyevent 4; sleep 1; }
tour a
adb shell am force-stop $PKG; adb install -r app.apk; go 10; tour b
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
