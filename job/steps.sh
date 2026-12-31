export OUT; U="python3 ui2.py"
prefs() { (adb shell "cat /data/data/$PKG/shared_prefs/*.xml"; adb shell "sqlite3 /data/data/$PKG/databases/reading.db 'select name,url,folder,category,favourite,layout,error from following; select count(*),sum(isread),sum(saved) from stories; select title,board,tags,saved,isread from stories where saved=1 or isread=1; select name from boards'") > $OUT/prefs-$1-$API.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/prefs-$1-$API.txt; adb shell dumpsys notification | grep -A3 -E "$PKG|mId='reading'" | grep -E "mName|mId=" | sort -u | head >> $OUT/prefs-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1; $U text $1; }
size 1080x2340 420
adb install -r old.apk > $OUT/install-old-$API.txt 2>&1; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 20; see old-first; $U tap "Choose my sources"; sleep 3; $U tap "FOLLOW SELECTED"; sleep 25; see old-refreshed; $U tap "CONTINUE IN BACKGROUND"; sleep 8; see old-today
$U tap "Save "; sleep 3; see old-saved1; $U tap Saved last; sleep 2; $U tap Add; sleep 2; adb shell input text "Holiday%sideas"; sleep 1; $U tap CONTINUE; sleep 3; see old-boards
$U tap Settings last; sleep 2; $U tap Theme; sleep 1; $U tap Light; sleep 2; $U tap "Article layout"; sleep 1; $U tap Compact; sleep 2; $U tap Edition; sleep 2; $U tap "Reading order"; sleep 1; $U tap "Unread first"; sleep 2; see old-settings
$U along Edition; $U along Storage; $U tap Notifications; sleep 1; $U tap "Enable notifications"; sleep 2; see old-notif; prefs old
adb shell am force-stop $PKG; adb install -r app.apk > $OUT/install-new-$API.txt 2>&1; go 14; see new-today; $U tap Saved last; sleep 2; see new-saved; $U tap Settings last; sleep 2; see new-settings; prefs new
$U tap Appearance; sleep 2; $U tap Language; sleep 2; see langlist; $U tap Türkçe; sleep 4; see tr-settings; $U tap Bugün; sleep 3; see tr-today; $U tap Keşfet; sleep 4; see tr-discover; $U tap Kayıtlı last; sleep 2; see tr-saved
$U tap Ayarlar last; sleep 2; $U tap "Dil"; sleep 2; $U tap "Русский"; sleep 4; see ru-settings; $U tap "Тема"; sleep 2; see ru-theme; $U tap "Тёмное"; sleep 3; see ru-dark; $U tap "Сегодня"; sleep 3; see ru-today; prefs ru
adb shell am force-stop $PKG; go 12; see ru-restart; $U tap "Опции" last; sleep 2; $U tap "Язык"; sleep 2; $U tap "Автоматически"; sleep 4; see auto; prefs after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales hi-IN; sleep 2; adb shell am force-stop $PKG
else adb shell "setprop persist.sys.locale hi-IN; setprop sys.boot_completed 0; setprop ctl.restart zygote"; sleep 15; for i in $(seq 40); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 3; done; sleep 15; adb shell input keyevent 82; fi
go 14; see sys-hi; $U tap "खोजें" last; sleep 4; see hi-discover; prefs hi
[ $API -ge 33 ] && adb shell cmd locale set-app-locales $PKG --locales ""; sleep 2; adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
