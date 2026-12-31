export OUT; U="python3 ui.py"; D=/data/data/$PKG
size 1080x2340 420
if [ $API -lt 30 ]; then
  # this phone image has no ARM support: try copies without the photo-reading library, which the app only needs for photos
  B=$(ls -d $ANDROID_HOME/build-tools/* | tail -1); keytool -genkeypair -keystore t.ks -storepass android -keypass android -alias t -keyalg RSA -validity 999 -dname CN=t >/dev/null 2>&1
  for f in old app; do zip -qd $f.apk 'lib/*' 'META-INF/*'; $B/zipalign -f 4 $f.apk $f.z.apk; $B/apksigner sign --ks t.ks --ks-pass pass:android --out $f.apk $f.z.apk; done
fi
adb root; sleep 3
keep() { { echo "== settings"; adb shell cat $D/shared_prefs/settings.xml | grep -v 'awardsSeen'; echo "== games"; adb shell "cd $D/files/games && md5sum *.json"; echo "== stats"; adb shell cat $D/files/stats.json | head -c 1500; echo; echo "== language"; adb shell cat $D/shared_prefs/language.xml; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; } > $OUT/keep-$1.txt 2>&1; adb exec-out "cat $D/files/games/*.json" | python3 -c "
import sys,re
t=sys.stdin.read(); print([(a,b,c) for a,b,c in re.findall(r'\"kind\":\"(\w+)\",\"level\":\"(\w+)\",\"number\":(\d+)',t)]); print(re.findall(r'\"givens\":\[([\d,]+)\]',t)); print(re.findall(r'\"values\":\[([\d,]+)\]',t))" > $OUT/puzzles-$1.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 16; $U shot old-welcome; $U tap "Get started"; $U tap Next; $U tap "I play often"; sleep 3
$U tap Hint; $U tap Next; $U tap Next; $U tap "Show me"; sleep 1; $U shot old-game; $U tap Home; sleep 2
$U tap Settings; $U tap "Colour-blind safe"; $U tap "Handwritten notes"; $U tap "Left-handed layout"; $U shot old-settings; adb shell input keyevent 4; sleep 2
$U tap "Daily challenge"; sleep 2; $U shot old-daily; $U tap Play; sleep 3; $U shot old-dailygame; $U tap Home; sleep 2; $U shot old-home; $U text old-home; keep old; adb shell am force-stop $PKG
adb install -r app.apk; go 12; $U shot new-home; $U text new-home; keep new
$U tap Settings; sleep 1; $U shot new-settings; $U text new-settings; $U tap Automatic; sleep 1; $U shot new-list; $U text new-list; $U tap Deutsch; sleep 4; $U shot de-settings; $U text de-settings
$U tap "Zurück"; sleep 2; $U shot de-home; $U text de-home; $U tap Weiter; sleep 3; $U shot de-game; $U tap Tipp; sleep 1; $U shot de-hint; $U text de-hint; $U tap "Schließen"; $U tap Startseite; sleep 2; keep de
adb shell am force-stop $PKG; go 12; $U shot de-again; $U text de-again
$U tap Einstellungen; $U tap Deutsch; sleep 1; $U tap "Русский"; sleep 4; $U shot ru-settings; $U text ru-settings; $U tap "Назад"; sleep 2; $U shot ru-home; $U text ru-home
$U tap "Настройки"; $U tap "Русский"; sleep 1; $U tap "Автоматически"; sleep 4; $U shot auto-settings; $U text auto-settings; $U tap Back; sleep 2; $U shot auto-home; keep after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --user 0 --locales hi-IN; sleep 1; go 10; $U shot sys-hi-home; $U text sys-hi-home; fi
adb logcat -d -b crash | tail -40 > $OUT/crash.txt
