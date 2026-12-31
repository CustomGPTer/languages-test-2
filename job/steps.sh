export OUT; U="python3 ui.py"
go() { adb shell am force-stop $PKG; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
size 1080x2340 420; adb shell settings put secure immersive_mode_confirmations confirmed; adb logcat -c
adb install -r -g old.apk; go 14; $U shot old-home; $U text old-home; adb install -r -g app.apk; go 14; $U shot new-home; $U text new-home
D=/data/data/$PKG/shared_prefs; for L in de tr hi zh-Hans none; do adb shell am force-stop $PKG; adb shell "mkdir -p $D; [ -s $D/psx2_preferences.xml ] || echo '<map></map>' > $D/psx2_preferences.xml; sed -i -e '/app_language/d' $D/psx2_preferences.xml; grep -q '</map>' $D/psx2_preferences.xml || echo '<map></map>' > $D/psx2_preferences.xml"
[ $L != none ] && adb shell "sed -i 's|</map>|<string name=\"app_language\">$L</string>\n</map>|' $D/psx2_preferences.xml"; adb shell "chown -R \$(stat -c %u:%g /data/data/$PKG) $D; restorecon -R $D; cat $D/psx2_preferences.xml" >> $OUT/prefs-log.txt; go 9; $U shot lang-$L; $U text lang-$L; adb shell pidof $PKG >> $OUT/alive.txt || echo "$L NOT RUNNING" >> $OUT/alive.txt; done
adb logcat -d -b crash | head -80 > $OUT/crash.txt; adb shell cat /data/data/$PKG/shared_prefs/psx2_preferences.xml > $OUT/prefs.txt
