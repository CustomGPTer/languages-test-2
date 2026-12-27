#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; P=uk.jj.swarmpro; L=$OUT/log.txt; U="python3 ui.py"
T() { timeout 90 adb "$@"; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device; T shell getprop ro.product.cpu.abilist >> $L
T shell settings put global window_animation_scale 0; T shell settings put global transition_animation_scale 0; T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
curl -sL -o old.apk https://github.com/CustomGPTer/swarm-pro/releases/download/v1.9.2/SwarmPro.apk; cat new.apk.part* > new.apk; sha256sum old.apk new.apk >> $L
go() { T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-12}; }
see() { timeout 60 adb exec-out screencap -p > $OUT/shots/$1.png; timeout 60 $U text $1; echo "$1 pid=$(T shell pidof $P | tr -d '\r')" >> $L; }
crash() { echo "crashes after $1: $(T logcat -d -b crash | tee $OUT/crash-$1.txt | grep -c 'FATAL EXCEPTION\|Fatal signal')" >> $L; }
pub() { echo "public folders $1:" >> $L; T shell "find /sdcard/Download /sdcard/Movies /sdcard/Music /sdcard/Pictures -iname '*swarm*' 2>/dev/null; echo done" >> $L; }
T logcat -c -b crash; echo "old $(timeout 300 adb install -r old.apk 2>&1 | tail -1)" >> $L; T shell pm grant $P android.permission.POST_NOTIFICATIONS 2>/dev/null
go 18; see 0-old; for b in "Not now" "Skip" "Continue" "I understand" "OK" "Got it" "Skip for now" "Start"; do timeout 60 $U text p; grep -qxF "$b" $OUT/text-p.txt && { timeout 90 $U tap "$b"; sleep 3; see "0-old-$(echo $b | tr -d ' ')"; }; done
T shell "mkdir -p '/sdcard/Download/Swarm Pro' '/sdcard/Movies/Swarm Pro'; echo keep > '/sdcard/Movies/Swarm Pro/mine.txt'"; pub before
crash old; T shell am force-stop $P; echo "update $(timeout 300 adb install -r new.apk 2>&1 | tail -1)" >> $L; T shell dumpsys package $P | grep -E 'versionName|versionCode' | tr -s ' ' >> $L
go 18; see 1-new; crash update; for b in "Not now" "Skip" "Continue" "I understand" "OK" "Got it"; do timeout 60 $U text p; grep -qxF "$b" $OUT/text-p.txt && { timeout 90 $U tap "$b"; sleep 3; }; done; see 1-new2; pub after-update
for t in Search Library Files Vault Settings Torrents Browser Home; do timeout 60 $U text p; grep -qxF "$t" $OUT/text-p.txt && { timeout 90 $U tap "$t" last; sleep 4; see "2-$t"; }; done; crash screens
T shell am start -a android.intent.action.VIEW -d "magnet:?xt=urn:btih:08ada5a7a6183aae1e09d831df6748d566095a10\&dn=Sintel" $P >> $L 2>&1; sleep 12; see 3-magnet; crash magnet
timeout 200 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --throttle 80 -s 7 --ignore-security-exceptions 1000 > $OUT/monkey.txt 2>&1; echo "random taps: $(grep -c CRASH $OUT/monkey.txt) crashes, $(grep -o 'Events injected: [0-9]*' $OUT/monkey.txt)" >> $L; crash taps; see 4-after; pub end
T shell am force-stop $P; go 15; see 5-restart; crash restart
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((640,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
