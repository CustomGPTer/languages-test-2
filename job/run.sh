#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; V=${NAME##*-}; P=uk.jj.bandit; L=$OUT/log.txt
T() { timeout 60 adb "$@"; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
see() { timeout 60 adb exec-out screencap -p > $OUT/shots/$1.png; echo "$1 pid=$(T shell pidof $P | tr -d '\r') $(date +%T)" >> $L; }
timeout 200 adb install -r bandit-$V.apk | tail -1 >> $L; T logcat -c; date +%T >> $L
T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; for i in 1 2 3 4 5 6; do sleep 6; see open$i; done
T shell input tap 540 1315; sleep 6; see lobby; T shell dumpsys gfxinfo $P | grep -E 'Total frames|Janky|percentile' >> $L
T shell input tap 540 2170; sleep 8; see machine; T shell input tap 900 2170; sleep 6; see spin
timeout 400 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --throttle 100 -s 7 --ignore-security-exceptions 1500 > $OUT/monkey.txt 2>&1; echo "monkey exit $? $(grep -c 'CRASH\|NOT RESPONDING' $OUT/monkey.txt) $(grep -o 'Events injected: [0-9]*' $OUT/monkey.txt)" >> $L; see after
timeout 60 adb logcat -d | grep -E "ANR in|am_kill|Killing.*bandit|FATAL|lowmemorykiller.*bandit|has died" | tail -15 >> $L; T shell dumpsys activity exit-info $P | grep -E "reason|description" | head -8 >> $L
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((640,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
