#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); N=${NAME#dc-}; P=$(grep "^$N " apps.txt | cut -d' ' -f2); L=$OUT/log.txt
T() { timeout 60 adb "$@"; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
T shell settings put global window_animation_scale 0; T shell settings put global transition_animation_scale 0; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0
T shell wm size 1080x2340; T shell wm density 420
go() { T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-8}; }
see() { timeout 60 adb exec-out screencap -p > $OUT/shots/$N-$1.png; echo "$1 pid=$(T shell pidof $P | tr -d '\r')" >> $L; }
crash() { echo "crashes after $1: $(T logcat -d -b crash | tee $OUT/crash-$1.txt | grep -c 'FATAL EXCEPTION')" >> $L; }
T logcat -c -b crash; timeout 200 adb install -r $N-old.apk | tail -1 >> $L; T shell pm grant $P android.permission.POST_NOTIFICATIONS 2>/dev/null
go 11; see 0-old; [ $N = bandit ] && { T shell input tap 540 1315; sleep 4; see 0-old-in; }; [ $N = batchimagedownload ] && { T shell input tap 540 1580; sleep 3; see 0-old-in; }
T shell am force-stop $P; echo "update $(timeout 200 adb install -r $N-new.apk | tail -1)" >> $L; T shell dumpsys package $P | grep -E 'versionName|versionCode' | tr -s ' ' >> $L
go 11; see 1-new-en; T shell cmd locale get-app-locales $P >> $L; crash update
for l in fr de es it pt-BR ru tr hi id zh-Hans; do T shell cmd locale set-app-locales $P --locales $l; T shell am force-stop $P; go 8; see 2-$l; done; crash languages
T shell cmd locale set-app-locales $P --locales ""; T shell am force-stop $P; go 8; see 3-automatic; T shell cmd locale set-app-locales $P --locales hi; sleep 2
timeout 240 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --throttle 60 -s 7 --ignore-security-exceptions 1500 > $OUT/monkey.txt 2>&1; echo "random taps: $(grep -c CRASH $OUT/monkey.txt) crashes, $(grep -o 'Events injected: [0-9]*' $OUT/monkey.txt)" >> $L; crash taps; see 4-after
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((640,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
