export OUT; U="python3 ui.py"
go() { adb shell cmd statusbar collapse; adb shell am start -W -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-8}; }
put() { $U tap "$1"; adb shell input text "$2"; sleep 1; }
back() { adb shell input keyevent 4; sleep 2; }
size 1080x2340 420
adb install -r old.apk; go 12; $U text old-first; grep -q "Not now" $OUT/text-old-first.txt && $U tap "Not now"; $U text old-home
$U tap Settings; $U tap "Search engine"; $U tap "Brave Search"; sleep 1; $U text old-a; grep -q "Local history" $OUT/text-old-a.txt || $U tap Settings; $U tap "Local history"; $U tap "Turn on history"; sleep 1; $U text old-b; grep -q "ad blocking" $OUT/text-old-b.txt || $U tap Settings; $U tap "Website ad blocking"; sleep 1; $U text old-c; grep -q "ad blocking" $OUT/text-old-c.txt || $U tap Settings; $U text old-set; back
$U tap Favourites; $U tap "Add a favourite"; put Name News; put "Web address" bbc.co.uk; $U tap "Save favourite"; sleep 2; $U text old-fav; grep -q "Browse the web" $OUT/text-old-fav.txt || back
$U tap "Search or enter address"; adb shell input text example.com; sleep 1; $U tap Go; sleep 12; $U text old-page; $U shot old-page
adb shell dumpsys package $PKG | grep -E 'versionName|versionCode|permission\.' | sort -u > $OUT/pkg-old.txt; adb shell am force-stop $PKG
adb install -r app.apk; go 12; $U text new-first; grep -q "Not now" $OUT/text-new-first.txt && $U tap "Not now"; $U text new-home; $U shot new-home; $U tap Settings; $U text new-set; $U tap "View browsing history"; $U text new-hist; back; $U text new-home2
adb shell dumpsys package $PKG | grep -E 'versionName|versionCode|permission\.' | sort -u > $OUT/pkg-new.txt
$U tap "Search or enter address"; adb shell input text example.com; sleep 1; $U tap Go; sleep 12; $U text new-page; $U tap Menu; $U tap Settings; $U tap Language; sleep 1; $U text picker; $U tap Deutsch; sleep 3; $U text de-set; $U shot de-set; back; $U text de-page; $U shot de-page
$U tap Start; sleep 2; $U text de-home; $U tap Einstellungen; $U tap Sprache; sleep 1; $U tap Русский; sleep 3; $U text ru-set; back; $U text ru-home; $U tap "Вкладки"; $U text ru-tabs; adb shell am force-stop $PKG; go 12; $U text ru-restart; $U shot ru-restart
$U tap Настройки; $U tap Язык; sleep 1; $U tap Автоматически; sleep 3; $U text auto; adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales fr; go 12; $U text sys-fr
adb logcat -d -b crash | grep -A12 "$PKG" | tail -40 > $OUT/crash-$API.txt
