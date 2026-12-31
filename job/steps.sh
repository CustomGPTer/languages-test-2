export OUT; U="python3 ui.py"
prefs() { adb shell cat /data/data/$PKG/shared_prefs/preferences.xml > $OUT/prefs-$1-$API.txt; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $OUT/prefs-$1-$API.txt; adb shell ls -la /data/data/$PKG/files/documents /data/data/$PKG/files/queue >> $OUT/prefs-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
back() { adb shell input keyevent 4; sleep 1.5; }
size 1080x2340 420
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r old.apk
go 12; $U text old-first-$API; grep -q "Got it" $OUT/text-old-first-$API.txt && { $U tap "Got it"; sleep 2; }; $U text old-home-$API; $U tap Settings; $U tap "Protect screen"; $U tap "Theme"; $U tap "Light" last; $U tap "Reduce animations"; $U shot $API-old-settings; $U text old-settings-$API
$U tap "Scan" last; $U tap "Mode ·"; $U tap "Screenshot"; $U tap "Try sample"; sleep 60; $U shot $API-old-scan; $U text old-scan-$API
$U tap "‹ Documents"; sleep 2; $U shot $API-old-docs; $U text old-docs-$API; prefs old; adb shell am force-stop $PKG
adb install -r app.apk; go 12; $U text new-first-$API; grep -q "Got it" $OUT/text-new-first-$API.txt && { $U tap "Got it"; sleep 2; }; $U shot $API-new-home; $U text new-home-$API; $U tap Documents last; sleep 2; $U shot $API-new-docs; $U text new-docs-$API; $U tap "Open document"; sleep 4; $U shot $API-new-doc; $U text new-doc-$API
back; $U tap Settings last; $U shot $API-new-settings; $U text new-settings-$API; prefs new
P="App language"
for N in "Deutsch|App-Sprache|Dokumente|Scan|Beispiel|Einstellungen|Dokument öffnen" "Русский|Язык приложения|Документы|Скан|Пример|Настройки|Открыть документ"; do
 IFS='|' read T NP D S X G O <<< "$N"; $U tap "$P"; $U shot $API-$T-list; $U tap "$T" last; sleep 2; $U shot $API-$T-settings; $U text lang-$T-settings-$API
 $U tap "$S" last; sleep 1; $U shot $API-$T-home; $U text lang-$T-home-$API; $U tap "$X"; sleep 45; $U shot $API-$T-scan; $U text lang-$T-scan-$API
 back; sleep 1; $U shot $API-$T-docs; $U text lang-$T-docs-$API; $U tap "$G" last; P=$NP
done
prefs ru; adb shell am force-stop $PKG; go 10; $U shot $API-ru-again; $U text ru-again-$API; $U tap "Настройки" last; $U tap "$P"; $U tap "Автоматически" last; sleep 2; $U shot $API-auto-settings; $U text auto-settings-$API; prefs auto
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales hi; sleep 6; $U shot $API-phone-hindi; $U text phone-hindi-$API; adb shell cmd locale set-app-locales $PKG --locales ""; sleep 6; $U text phone-back-$API; fi
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
