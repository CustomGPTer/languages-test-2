#!/bin/bash
# For each app in apps.txt: name|package|live download (or -)|orientation
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt
T() { timeout 90 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API abis $(T shell getprop ro.product.cpu.abilist)" >> $L
for k in window_animation_scale transition_animation_scale; do T shell settings put global $k 0; done
T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
shot() { T exec-out screencap -p > $OUT/shots/$1.png; }
full() { mkdir -p $OUT/full; T exec-out screencap -p > $OUT/full/$1.png; cp $OUT/full/$1.png $OUT/shots/$1.png; }
U() { python3 ui.py "$@" >> $OUT/$N-steps.txt 2>&1; }
start() { T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
alive() { T shell pidof $P | tr -d '\r'; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|FATAL EXCEPTION|Force finishing activity.*$P|Input dispatching timed out.*$P" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  CRASH/ANR at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$N-$1.txt; else echo "  ok $1 pid=$(alive)" >> $L; fi; T logcat -c; T logcat -b crash -c; }
while IFS="|" read -r N P URL ORI <&3; do
  [ -z "$N" ] && continue
  echo "== $N $P" >> $L
  ls $N.apk.part* >/dev/null 2>&1 && cat $N.apk.part* > $N.apk
  sha256sum $N.apk >> $L
  T logcat -c; T logcat -b crash -c
  if [ "$URL" != "-" ]; then
    curl -sL -o old.apk "$URL"; timeout 300 adb install -r old.apk >> $L 2>&1; start; sleep 9; shot $N-0-live; crash live
    [ -f pre-$N.sh ] && { . ./pre-$N.sh; crash pre; }
    T shell am force-stop $P
  fi
  timeout 400 adb install -r $N.apk >> $L 2>&1
  T shell dumpsys package $P | grep -E "versionName|versionCode|firstInstall|lastUpdate" | head -4 >> $L
  T logcat -c; T logcat -b crash -c
  start; sleep 1; shot $N-1-open1s; sleep 2; shot $N-2-open3s; sleep 8; shot $N-3-open11s; crash open
  T shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; T pull /sdcard/u.xml $OUT/$N-ui.xml >/dev/null 2>&1
  [ -f steps-$N.sh ] && { . ./steps-$N.sh; crash steps; }
  # reopen from the recent list, then from cold
  T shell input keyevent 3; sleep 2; start; sleep 5; crash warm; T shell am force-stop $P; start; sleep 9; shot $N-4-again; crash cold
  # random taps
  timeout 200 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --pct-majornav 0 --throttle 120 -s 7 -v 700 > $OUT/monkey-$N.txt 2>&1; tail -2 $OUT/monkey-$N.txt | tr '\n' ' ' >> $L; echo >> $L; T shell cmd statusbar collapse; shot $N-5-monkey; crash monkey
  T shell am force-stop $P
  if [ "$API" -ge 33 ]; then for l in de ru hi zh-Hans; do T shell cmd locale set-app-locales $P --user 0 --locales $l; start; sleep 9; shot $N-6-$l; crash lang-$l; T shell am force-stop $P; done; T shell cmd locale set-app-locales $P --user 0 --locales ""; fi
  T shell am force-stop $P
  T shell dumpsys package $P | grep -E "android.permission.*granted" | sort -u > $OUT/$N-perms.txt
  [ -n "$KEEP" ] || T uninstall $P >/dev/null
done 3< apps.txt
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((900,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
