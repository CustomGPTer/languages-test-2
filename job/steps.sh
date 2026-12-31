export OUT; U="python3 ui.py"
adb shell settings put secure immersive_mode_confirmations confirmed
prefs() { adb shell cat /data/data/$PKG/files/fairdraw.json > $OUT/data-$1.json 2>&1; (adb shell ls -lR /data/data/$PKG/files /data/data/$PKG/shared_prefs; adb shell cat /data/data/$PKG/shared_prefs/language.xml; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2) > $OUT/prefs-$1.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
back() { adb shell input keyevent 4; sleep 2; }
# the three round buttons at the top of the home screen: lists 696, history 838, settings 980, level with the app name
top() { Y=$(python3 - <<'P'
import sys; sys.argv=['x']; sys.path.insert(0,'.')
import importlib.util; s=importlib.util.spec_from_file_location('ui','ui.py'); u=importlib.util.module_from_spec(s); s.loader.exec_module(u)
n=[b for t,b in u.nodes() if t=='Fairdraw']; print((n[0][1]+n[0][3])//2 if n else 147)
P
); adb shell input tap $1 $Y; sleep 3; }
size 1080x2340 420
adb install -r app.apk
go 14; $U tap Skip; sleep 2; top 980; $U tap Language; sleep 2; $U tap "हिन्दी"; sleep 4; $U shot 1-hi; $U tap "भाषा"; sleep 4; $U scroll up; $U scroll up; $U shot 2-list; $U tap "अपने-आप"; sleep 4; $U shot 2-auto; $U text auto; prefs auto
adb shell cmd locale get-app-locales $PKG > $OUT/locale.txt; adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; adb shell am force-stop $PKG; go 10; $U shot 3-sys-ru; $U text sys-ru; adb shell cmd locale get-app-locales $PKG >> $OUT/locale.txt
top 980; $U shot 4-ru-settings; $U text ru-settings
adb logcat -d -b crash | tail -40 > $OUT/crash.txt
