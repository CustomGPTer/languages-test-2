#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); U="python3 ui.py"
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
adb shell settings put global window_animation_scale 0; adb shell settings put global transition_animation_scale 0; adb shell svc power stayon true; adb shell input keyevent 82; adb shell settings put system accelerometer_rotation 0
adb shell wm size 1080x2340; adb shell wm density 420
go() { adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $API-$N-$1; $U text $API-$N-$1; echo "$N $1 pid=$(adb shell pidof $P | tr -d '\r')" >> $OUT/log.txt; }
has() { $U text p; grep -qF "$1" $OUT/text-p.txt; }
sw() { adb shell input swipe $1 $2 $3 $4 350; sleep 1; }
find_() { for i in 1 2 3 4 5 6 7 8 9 10 11 12; do has "$1" && return 0; sw $2 $3 $4 $5; done; echo "$N no $1" >> $OUT/log.txt; return 1; }
start() { N=$1; P=$2; adb logcat -c -b crash; adb install -r $N-new.apk | tail -1; go 9; }
end() { see de; adb shell am force-stop $P; go 9; see de-restart; echo "$N crashes $(adb logcat -d -b crash | grep -c 'FATAL EXCEPTION')" >> $OUT/log.txt; adb shell am force-stop $P; adb uninstall $P >/dev/null; }
start air-hockey uk.jj.airhockey; $U tap Settings last; sleep 2; find_ Language 1170 800 1170 350; see s; adb shell input tap 0 0; $U tap Language; sleep 2; see langs; find_ Deutsch 1170 800 1170 450; $U tap Deutsch; sleep 5; end
start bandit uk.jj.bandit; $U tap "I'm 18"; sleep 4; see lobby; if has Settings; then $U tap Settings; else adb shell input tap 987 75; fi; sleep 3; see s; find_ Language 540 1800 540 700; sw 540 1500 540 1000; $U tap Language; sleep 2; see langs; find_ Deutsch 540 1700 540 1000; $U tap Deutsch; sleep 5; end
start batchimagedownload uk.jj.batchimagedownload; $U tap Settings last; sleep 2; for i in 1 2 3 4 5 6 7; do sw 540 1800 540 500; done; $U tap Language; sleep 2; for i in 1 2 3; do sw 540 1800 540 700; done; see langs; Y=$(python3 -c "
import ui
b=[b for t,b in ui.nodes() if t in('English','Automatic')]; print((b[-1][1]+b[-1][3])//2 if b else 1700)"); find_ Deutsch 900 $Y 400 $Y; see chips; $U tap Deutsch; sleep 5; end
start simplecalc uk.jj.simplecalc; $U tap Menu; sleep 2; see menu; $U tap Settings; sleep 2; see s; has Language || $U tap General; sleep 2; find_ Language 540 1800 540 900; $U tap Language; sleep 2; see langs; find_ Deutsch 540 1700 540 1000; $U tap Deutsch; sleep 5; end
start retropong uk.jj.retropong; adb shell input tap 977 2215; sleep 3; see s; find_ Language 540 1800 540 700; sw 540 1500 540 1100; $U tap Language; sleep 2; see langs; find_ Deutsch 540 1700 540 1100; $U tap Deutsch; sleep 5; end
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'): i=Image.open(f).convert('RGB'); i.thumbnail((640,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
Q
cat $OUT/log.txt
