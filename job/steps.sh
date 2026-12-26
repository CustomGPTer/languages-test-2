export OUT; U="python3 ui.py"; D=/data/data/$PKG
data() { { adb shell cat $D/shared_prefs/settings.xml; adb shell "cat $D/shared_prefs/language.xml 2>/dev/null"; adb shell "find $D/files -type f | grep -v profile | sort | xargs md5sum"; adb shell "find $D/files -name '*.json' | xargs cat"; echo; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; } > $OUT/data-$1.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-8}; }
back() { adb shell input keyevent 4; sleep 2; }
size 1080x2400 420
for f in site p1 p2 p3; do adb push $f.jpg /sdcard/Pictures/$f.jpg; done; adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null; sleep 4
adb install -r old.apk; go 14; $U shot old-first; $U text old-first
$U tap Library; sleep 2; $U shot old-lib; $U text old-lib; $U tap Templates; sleep 3; $U shot old-templates; $U text old-templates; python3 - <<'P'
import subprocess,time; subprocess.run(['adb','shell','input','tap','205','700']); time.sleep(5)
P
$U shot old-sheet; $U tap "Change the words"; sleep 5; $U shot old-editor; $U text old-editor; $U tap Save; sleep 4; $U shot old-saved; $U text old-saved; back; go 4; $U shot old-back; $U text old-back
$U tap Settings; sleep 2; $U shot old-settings; $U text old-settings; $U tap Light; sleep 2; $U shot old-settings2; $U text old-settings2; data old; adb shell am force-stop $PKG
adb install -r app.apk; data new0; go 14; $U shot new-home; $U text new-home; $U tap Library; sleep 2; $U shot new-lib; $U text new-lib; $U tap Settings; sleep 2; $U shot new-settings; $U text new-settings; data new
$U scroll; $U scroll; $U scroll; $U tap Language; sleep 2; $U shot chooser; $U text chooser; $U tap Deutsch; sleep 4; $U shot de-settings; $U text de-settings; $U tap Bibliothek; sleep 2; $U shot de-lib; $U text de-lib
$U tap Einstellungen; sleep 2; $U scroll; $U scroll; $U scroll; $U tap Sprache; sleep 2; $U tap हिन्दी; sleep 4; $U shot hi-settings; $U text hi-settings; adb shell am force-stop $PKG; go 12; $U shot hi-home; $U text hi-home; $U tap सेटिंग; sleep 2; $U scroll; $U scroll; $U scroll; $U tap भाषा; sleep 2; $U tap अपने-आप; sleep 4; $U shot auto-settings; $U text auto-settings
adb shell cmd locale set-app-locales $PKG --user 0 --locales ru; sleep 3; go 12; $U shot ru-home; $U text ru-home; $U tap Библиотека; sleep 2; $U shot ru-lib; $U text ru-lib; $U tap Шаблоны; sleep 3; $U shot ru-templates; $U text ru-templates
data end; adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
