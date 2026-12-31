export OUT; U="python3 ui2.py"
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
prefs() { { echo "== settings"; adb exec-out cat /data/data/$PKG/files/datastore/wikime_settings.preferences_pb | strings -n 3 | paste -sd' '; echo "== language"; adb exec-out cat /data/data/$PKG/shared_prefs/language.xml 2>/dev/null; echo "== kept files"; adb shell "cd /data/data/$PKG/files; ls -l vault/*; md5sum vault/*/*"; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode'; adb shell dumpsys notification | grep -E "mId='read_aloud'"; } > $OUT/prefs-$1-$API.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1; $U text $1; }
size 1080x2340 420
adb install -r old.apk > $OUT/install-old-$API.txt 2>&1; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS 2>/dev/null
go 25; see old-first
$U tap Settings last; sleep 2; $U tap Sepia; sleep 1; $U tap Sans; sleep 1; $U tap Airy; sleep 1; $U tap "Data saver"; sleep 1; $U tap "Wikipedia language"; sleep 2; $U tap "Français"; sleep 3; see old-settings
$U tap "Hide from recent apps"; sleep 1; $U tap "90 days"; sleep 1; $U tap "Play opening animation"; sleep 1; see old-settings2
$U tap Saved last; sleep 2; $U tap "New list"; sleep 2; adb shell input text "Space"; sleep 1; $U tap Done; sleep 2; see old-saved
$U tap Search last; sleep 3; adb shell input text "Terre"; sleep 6; adb shell input keyevent 66; sleep 8; see old-search
$U tap "Planète" ; sleep 14; see old-article; $U tap "Save for offline"; sleep 20; see old-savesheet; $U tap "Space"; sleep 2; adb shell input keyevent 4; sleep 2; see old-article2; $U tap "Back"; sleep 3; $U tap Saved last; sleep 2; see old-saved2; $U tap History last; sleep 2; see old-history; prefs old
adb shell am force-stop $PKG; adb install -r app.apk > $OUT/install-new-$API.txt 2>&1; go 20; see new-first; prefs new
$U tap Saved last; sleep 2; see new-saved; adb shell svc wifi disable; adb shell svc data disable; sleep 3; $U tap "Terre"; sleep 9; see new-savedarticle; adb shell input keyevent 4; sleep 3; adb shell svc wifi enable; adb shell svc data enable; sleep 6; $U tap History last; sleep 2; see new-history; $U tap Settings last; sleep 2; see new-settings
$U tap "App language"; sleep 2; see langlist; $U tap "Türkçe"; sleep 5; see tr-settings; prefs tr; $U tap "Keşfet"; sleep 5; see tr-explore; $U tap "Kayıtlı" last; sleep 2; see tr-saved; $U tap "Geçmiş" last; sleep 2; see tr-history
$U tap "Ayarlar" last; sleep 2; $U tap "Uygulama dili"; sleep 2; $U tap "Русский"; sleep 5; see ru-settings; $U tap "Поиск"; sleep 3; see ru-search; $U tap "Настройки" last; sleep 2; $U tap "PIN-код"; sleep 2; see ru-pin
adb shell input text 4821; sleep 1; $U tap "Тот же PIN-код ещё раз"; adb shell input text 4821; sleep 1; $U tap "Задать PIN-код"; sleep 4; see ru-pinset
$U scroll up; $U scroll up; $U scroll up; $U scroll up; $U tap "Язык приложения"; sleep 2; $U tap "Deutsch"; sleep 6; see de-notlocked; adb shell input keyevent 3; sleep 3; go 8; see de-locked
for k in 4 8 2 1; do $U tap $k; done; $U tap "Entsperren"; sleep 4; see de-unlocked; prefs de
$U tap "Optionen" last; sleep 2; $U tap "App-Sprache"; sleep 2; $U tap "Automatisch"; sleep 5; see auto; prefs after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales hi-IN; sleep 2; adb shell am force-stop $PKG; go 14; see sys-hi; adb shell cmd locale set-app-locales $PKG --locales ""; sleep 2; fi
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
