export OUT; U="python3 ui.py"; D=/data/data/$PKG
prefs() { (adb shell cat $D/shared_prefs/audio-split.xml; for f in project.json mix.json state.json; do adb shell "for p in $D/files/projects/*; do echo; echo $f; cat \$p/$f; done"; done; adb shell "ls -la $D/files/projects/*/stems"; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2) > $OUT/prefs-$1-$API.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1-$API; $U text $1-$API; }
size 1080x2340 420
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r old.apk; adb shell pm grant $PKG android.permission.RECORD_AUDIO; [ $API -ge 33 ] && adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 14; see old-intro; $U tap SKIP; sleep 1; adb shell "mkdir -p $D/files/projects; cp -r /sdcard/Download/p1 $D/files/projects/; chown -R \$(stat -c %u:%g $D) $D/files; restorecon -R $D/files"; see old-home
adb shell am force-stop $PKG; adb shell "for p in $D/files/projects/*; do mkdir -p \$p/stems; for t in Vocals Drums Bass Other; do cp \$p/original.wav \$p/stems/\$t.wav; done; chown -R \$(stat -c %u:%g $D) \$p/stems; restorecon -R \$p; done"
adb shell sh /sdcard/Download/setp.sh; go 10; $U tap Maximum; $U tap "2 stems"; sleep 1; see old-home2; $U tap Mixer last; sleep 2; $U tap M; sleep 1; see old-mixer; $U tap Settings last; sleep 1; $U tap "Process only while charging"; $U tap Amber; sleep 1; see old-settings; sleep 1; prefs old
adb shell am force-stop $PKG; adb install -r app.apk; go 12; see new-home; $U tap Mixer last; sleep 2; $U tap M; sleep 1; $U tap M; sleep 1; see new-mixer; $U tap Settings last; sleep 1; see new-settings; prefs new
$U tap Language; sleep 1; see langlist; $U tap Deutsch; sleep 2; see de-settings; $U tap Projekte last; sleep 2; see de-projects; $U tap Mixer last; sleep 2; see de-mixer; $U tap Start last; sleep 1; see de-home
$U tap "Vorschau (15"; sleep 6; see de-preview; adb shell dumpsys notification --noredact 2>/dev/null | grep -E "mId='separation'" | head -2 > $OUT/channel-de-$API.txt
$U tap Einstellungen last; sleep 1; $U tap Sprache; sleep 1; $U tap "हिन्दी"; sleep 2; see hi-settings; $U tap "प्रोजेक्ट" last; sleep 2; see hi-projects; prefs hi
adb shell am force-stop $PKG; go 12; see hi-restart; $U tap "सेटिंग्स" last; sleep 1; $U tap "भाषा"; sleep 1; $U tap "अपने-आप"; sleep 2; see auto; adb shell dumpsys notification --noredact 2>/dev/null | grep -E "mId='separation'" | head -2 > $OUT/channel-auto-$API.txt; prefs after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; adb shell am force-stop $PKG; go 12; see sys-ru; fi
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
