export OUT; U="python3 ui.py"
state() { (adb shell ls -lR /data/data/$PKG/files; adb shell cat /data/data/$PKG/shared_prefs/settings.xml; adb shell "cat /data/data/$PKG/files/sessions/*/meta.json" | cut -c1-700) > $OUT/state-$1.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/state-$1.txt; adb shell dumpsys notification | grep -A2 -i "NotificationChannel{.*\(recording\|threshold\)" | cut -c1-240 >> $OUT/state-$1.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
nav() { adb shell input tap $((108+216*$1)) 2160; sleep 2; }
save() { $U tap "$1"; sleep 1; $U tap "$2"; sleep 4; $U shot picker-$3; $U tap "SAVE" last; sleep 5; $U shot saved-$3; }
size 1080x2340 420
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; adb install -r walk.apk
walk old plan.txt 1; state old; adb logcat -d -b crash | tail -30 > $OUT/crash-old.txt
go 7; nav 2; $U text old-recordings; save Export "CSV" old-csv
adb shell am force-stop $PKG; adb install -r app.apk; state updated
walk new plan-new.txt 1; state new; adb pull /sdcard/de-note.png $OUT/shots/de-note.png
go 7; nav 4; $U text auto-settings; $U tap "Choose language"; sleep 1; $U tap Deutsch; sleep 4; $U shot de-live; $U text de-live
nav 2; $U text de-recordings; save Exportieren "CSV" de-csv; save Exportieren "PDF" de-pdf
$U tap "Sensor-Lab-CSV importieren"; sleep 4; $U shot importpick; $U text importpick; F=$(adb shell ls -t /sdcard/Download | tr -d '\r' | grep -i csv | tail -1); echo "$F" > $OUT/importfile.txt; $U tap "$F"; sleep 5; $U shot de-imported; $U text de-imported
adb shell ls -l /sdcard/Download > $OUT/downloads.txt; mkdir -p $OUT/files; adb pull /sdcard/Download/. $OUT/files >/dev/null
adb shell am force-stop $PKG; go 7; nav 4; $U text de-restart; $U shot de-restart; $U tap "Sprache wählen"; sleep 1; $U tap "हिन्दी"; sleep 4; $U shot hi-live; $U text hi-live; $U tap "भाषा चुनें"; sleep 1; $U tap "अपने-आप"; sleep 4; $U shot auto-live; $U text auto-live; state after
adb shell cmd locale set-app-locales $PKG --locales tr-TR; sleep 2; adb shell am force-stop $PKG; go 7; $U shot sys-tr-home; nav 4; $U shot sys-tr; $U text sys-tr; state tr
adb logcat -d -b crash | tail -40 > $OUT/crash-new.txt
