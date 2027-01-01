#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt; N=$(cat app.txt | cut -d'|' -f1); P=$(cat app.txt | cut -d'|' -f2)
T() { timeout 90 adb "$@" </dev/null; }
adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API" >> $L
for k in window_animation_scale transition_animation_scale; do T shell settings put global $k 0; done
T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
shot() { T exec-out screencap -p > $OUT/shots/$1.png; }
U() { echo "> $*" >> $OUT/steps.txt; python3 ui.py "$@" >> $OUT/steps.txt 2>&1; }
start() { T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
alive() { T shell pidof $P | tr -d '\r'; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|Force finishing activity.*$P|Input dispatching timed out.*$P" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  CRASH/ANR at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; else echo "  ok $1 pid=$(alive)" >> $L; fi; T logcat -c; T logcat -b crash -c; }
T shell pm grant $P android.permission.POST_NOTIFICATIONS 2>/dev/null
timeout 300 adb install -r live.apk >> $L 2>&1; T logcat -c; T logcat -b crash -c; start; sleep 9; shot 00-live; crash live-open
. ./pre.sh; crash live-steps; T shell am force-stop $P
timeout 300 adb install -r new.apk >> $L 2>&1
T shell dumpsys package $P | grep -E "versionName|versionCode|firstInstall|lastUpdate" | head -4 >> $L
T logcat -c; T logcat -b crash -c; start; sleep 1; shot 10-open1s; sleep 9; shot 11-open; crash new-open
. ./post.sh; crash new-steps
T shell input keyevent 3; sleep 2; start; sleep 5; crash warm; T shell am force-stop $P; start; sleep 9; crash cold
timeout 160 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --pct-majornav 0 --throttle 120 -s 7 -v 600 > $OUT/monkey.txt 2>&1; tail -2 $OUT/monkey.txt | tr '\n' ' ' >> $L; echo >> $L; T shell cmd statusbar collapse; crash monkey; T shell am force-stop $P
if [ "$API" -ge 33 ]; then for l in fr es it pt-BR ru tr hi id zh-Hans ""; do T shell cmd locale set-app-locales $P --user 0 --locales "$l"; start; sleep 8; shot "30-lang-$l"; U list; crash "lang-$l"; T shell am force-stop $P; done; fi
timeout 200 adb uninstall $P >/dev/null; timeout 300 adb install new.apk >> $L 2>&1; start; sleep 9; shot 40-fresh; U list; crash fresh-install
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((900,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
