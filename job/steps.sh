export OUT; U="python3 ui.py"; D=/data/data/$PKG
prefs() { (adb shell ls -lR $D/files; adb shell "cat $D/shared_prefs/*.xml"; adb shell "cat $D/files/recordings/*/project.json") > $OUT/prefs-$1-$API.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode|primaryCpuAbi' >> $OUT/prefs-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1-$API; $U text $1-$API; }
bk() { adb shell input keyevent 4; sleep 2; }
dn() { adb shell input swipe 1900 880 1900 330 400; sleep 1; }
adb shell settings put secure immersive_mode_confirmations confirmed
size 1080x2340 420
adb shell getprop ro.product.cpu.abilist > $OUT/abi-$API.txt
if [ $API -lt 30 ]; then
  # this phone image has no ARM support: try copies without the sound engine, which the app allows for
  B=$(ls -d $ANDROID_HOME/build-tools/* | tail -1); keytool -genkeypair -keystore t.ks -storepass android -keypass android -alias t -keyalg RSA -validity 999 -dname CN=t >/dev/null 2>&1
  for f in old app; do zip -qd $f.apk 'lib/*' 'META-INF/*'; $B/zipalign -f 4 $f.apk $f.z.apk; $B/apksigner sign --ks t.ks --ks-pass pass:android --out $f.apk $f.z.apk; done
fi
adb root; sleep 3; adb install -r old.apk > $OUT/install-old-$API.txt 2>&1; adb shell pm grant $PKG android.permission.RECORD_AUDIO
mid() { adb shell input swipe 1170 760 1170 330 400; sleep 1; }
go 20; see old-home
$U tap Settings; sleep 2; $U tap "Reduced motion"; sleep 1; dn; dn; $U tap "Do Re Mi"; see old-settings; bk
$U tap Songs last; sleep 3; $U tap "Hot Cross Buns"; sleep 2; $U tap Favourite last; sleep 1; see old-song; $U tap Close; sleep 1; bk
$U tap Recordings last; sleep 2; $U tap "New recording"; sleep 2; $U tap "New recording"; sleep 2; see old-rec; bk
$U tap Practice last; sleep 2; $U tap "Daily plan"; sleep 2; $U tap "Customise routine"; sleep 2; mid; $U tap "Remove task"; sleep 1; see old-plan; bk; see old-home2; prefs old
adb shell am force-stop $PKG; adb install -r app.apk > $OUT/install-new-$API.txt 2>&1; go 16; see new-home
$U tap Recordings last; sleep 2; see new-rec; bk; $U tap Practice last; sleep 2; $U tap "Daily plan"; sleep 2; see new-plan; bk
$U tap Songs last; sleep 3; $U tap "Hot Cross Buns"; sleep 2; see new-song; $U tap Close; sleep 1; bk
$U tap Settings; sleep 2; see new-settings; prefs new
$U tap Language; sleep 2; see langlist; $U tap Deutsch; sleep 7; see de-settings; bk; see de-home
$U tap Aufnahmen last; sleep 2; see de-rec; $U tap "Aufnahme 1"; sleep 3; see de-rec1; bk; $U tap "Üben" last; sleep 2; $U tap Tagesplan; sleep 2; see de-plan; bk; prefs de
$U tap Spielen; sleep 9; see de-play; bk
$U tap Optionen; sleep 2; $U tap Sprache; sleep 2; mid; mid; mid; see langlist2; $U tap "हिन्दी"; sleep 7; see hi-settings
adb shell am force-stop $PKG; go 16; see hi-restart; $U tap "गाने" last; sleep 3; see hi-songs; bk
$U tap "सेटिंग"; sleep 2; $U tap "भाषा"; sleep 2; $U tap "अपने-आप"; sleep 7; see auto; bk; see auto-home; prefs after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; adb shell am force-stop $PKG; go 14; see sys-ru; adb shell cmd locale set-app-locales $PKG --locales ""; fi
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
