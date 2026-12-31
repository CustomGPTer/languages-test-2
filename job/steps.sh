export OUT; U="python3 ui.py"
state() { { adb shell dumpsys package $PKG | grep -E 'versionName|versionCode'; adb shell ls -lR /data/data/$PKG/files; adb shell "sha256sum /data/data/$PKG/files/*.dat"; adb shell "cat /data/data/$PKG/shared_prefs/*.xml"; adb shell dumpsys notification | grep -o "NotificationChannel{mId='[a-z]*', mName=[^,]*" | sort -u; } > $OUT/state-$1-$API.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
look() { $U shot $1-$API; $U text $1-$API; }
typ() { adb shell input text "$1"; sleep 1; adb shell input keyevent 111; sleep 1; }
nav() { adb shell input tap $((108+216*$1)) 2130; sleep 2; }
size 1080x2340 420
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global auto_time 0; adb shell date 010510002027.00; adb shell date > $OUT/date-$API.txt
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 12; look old-start; $U tap "Set up my diary"; $U tap "Your name"; typ Jade; $U tap "Business name"; typ "Hair%sby%sJade"; $U tap "Home address"; typ "12%sElm%sGrove"; look old-salon
for i in 1 2 3 4; do $U tap Continue; done; look old-ready; $U tap "Open my diary"; sleep 3
$U tap "New booking"; sleep 2; $U tap "Name"; typ "Anna%sBell"; $U tap "Mobile number"; typ 07700900123; $U tap "Cut and blow dry"; look old-booking; $U tap "My home"; $U tap "11am"; $U tap "Book it"; sleep 3; look old-booked; adb shell input keyevent 4; sleep 2; look old-diary
nav 4; $U tap "10 min"; $U tap Dark; look old-settings; nav 1; look old-clients; nav 3; look old-takings; adb shell am force-stop $PKG; state old
adb install -r app.apk; state updated; go 12; look new-start; nav 1; look new-clients; nav 3; look new-takings; nav 4; look new-settings; $U scroll; $U scroll; $U scroll; $U tap Language; sleep 2; look new-languages
$U tap Deutsch; sleep 5; look de-settings; nav 0; look de-diary; nav 1; look de-clients; $U tap "Anna Bell"; sleep 2; look de-client; adb shell input keyevent 4; sleep 2; nav 2; look de-timeoff; nav 3; look de-takings
nav 4; $U scroll; $U scroll; $U scroll; $U tap Sprache; sleep 2; $U tap "हिन्दी"; sleep 5; look hi-settings; nav 0; look hi-diary
adb shell am force-stop $PKG; go 10; look hi-restart; nav 4; $U scroll; $U scroll; $U scroll; $U tap "भाषा"; sleep 2; $U tap "अपने आप"; sleep 5; look auto-settings; nav 0; look auto-diary; adb shell am force-stop $PKG; state new
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; go 10; look sys-ru; adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales ""; sleep 1; go 8; look sys-off; fi
adb shell am force-stop $PKG; state after
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
