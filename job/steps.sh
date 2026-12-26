export OUT; U="python3 ui.py"
data() { { adb shell ls -l /data/data/$PKG/files; echo "== settings"; adb shell cat /data/data/$PKG/files/settings.json; echo; echo "== styles"; adb shell cat /data/data/$PKG/files/styles.json; echo; echo "== language"; adb shell cat /data/data/$PKG/shared_prefs/language.xml; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; } > $OUT/data-$1.txt 2>&1; }
go() { adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-7}; }
setup() { read W H <<< $(python3 - <<'P'
import subprocess
from io import BytesIO
b=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
print(int.from_bytes(b[16:20],'big'),int.from_bytes(b[20:24],'big'))
P
); X=$((W - H*17/100)); Y=$((H*86/100)); [ -n "$1" ] || adb shell input swipe $X $Y $X $((H*30/100)) 600; sleep 2; }
rail() { for i in 1 2 3; do adb shell input swipe 250 900 250 250 300; sleep 1; done; }
size 1080x2340 420
adb install -r old.apk; go 10; $U tap Skip; sleep 2; setup; rail; $U tap Access; sleep 1; $U tap "Left-handed"; sleep 1; data old; adb shell am force-stop $PKG
adb install -r app.apk; go 9; data new; $U shot new-pad; adb shell input swipe $((H*17/100)) $Y $((H*17/100)) $((H*30/100)) 600; sleep 2; $U shot new-setup; rail; $U tap Access; sleep 1; $U shot new-access; $U text new-access
for N in "Deutsch" "Русский" "简体中文" "Español" "Português (Brasil)" "हिन्दी" "English" "Français"; do $U tap "$N"; sleep 4; $U shot "lang-${N%% *}"; $U text "lang-${N%% *}"; done
adb shell am force-stop $PKG; go 9; $U shot restart-fr; $U text restart-fr; data after
adb logcat -d -b crash | grep -A12 "Process: $PKG" | head -40 > $OUT/crash.txt
