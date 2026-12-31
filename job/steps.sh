export OUT; U="python3 ui.py"
go() { adb shell am force-stop $PKG; adb shell monkey -p $PKG -c ${CAT:-android.intent.category.LAUNCHER} 1 >/dev/null 2>&1; sleep ${1:-9}; }
if [ -n "$TVSIZE" ]; then size 1920x1080 320; else size 1080x2340 420; fi
adb shell settings put secure immersive_mode_confirmations confirmed
adb logcat -c; ls -la old.apk app.apk
[ -f old.apk ] && { adb install -r -g old.apk; go 14; $U shot old-home; $U text old-home; adb shell ls -laR /data/data/$PKG/shared_prefs /data/data/$PKG/files /data/data/$PKG/databases > $OUT/files-old.txt 2>&1; }
adb install -r -g app.apk; adb shell dumpsys package $PKG | grep -E 'versionName' | head -1 > $OUT/version.txt
go 14; $U shot new-home; $U text new-home; adb shell ls -laR /data/data/$PKG/shared_prefs /data/data/$PKG/files /data/data/$PKG/databases > $OUT/files-new.txt 2>&1
for L in de ru hi zh-CN tr id it es fr pt-BR; do adb shell cmd locale set-app-locales $PKG --user 0 --locales $L; go 9; $U shot lang-$L; $U text lang-$L; adb shell pidof $PKG >> $OUT/alive.txt || echo "$L NOT RUNNING" >> $OUT/alive.txt; done
adb shell cmd locale set-app-locales $PKG --user 0 --locales ""; go 9; $U shot auto; $U text auto
adb logcat -d -b crash | grep -A25 "$PKG" | head -80 > $OUT/crash.txt
