#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); U="python3 ui.py"
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
for k in window_animation_scale transition_animation_scale; do adb shell settings put global $k 0; done
adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; adb shell input keyevent 82; adb shell settings put system accelerometer_rotation 0
adb shell wm size 1080x2340; adb shell wm density 420
go() { adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-8}; }
see() { $U shot $API-$N-$1; $U text $API-$N-$1; echo "$1 pid=$(adb shell pidof $P | tr -d '\r') top=$(adb shell dumpsys activity activities | grep -m1 -E 'ResumedActivity' | grep -oE "[a-z.]+/[A-Za-z.]+" | head -1)" >> $OUT/log-$API-$N.txt; }
crash() { adb logcat -d -b crash > $OUT/crash-$API-$N-$1.txt; echo "crash-$1 $(grep -c 'FATAL EXCEPTION' $OUT/crash-$API-$N-$1.txt)" >> $OUT/log-$API-$N.txt; }
while read -u 9 N P; do
  date; echo "== $N"; adb logcat -c -b crash
  adb install -r $N-old.apk 2>&1 | tail -1 > $OUT/log-$API-$N.txt
  adb shell pm grant $P android.permission.POST_NOTIFICATIONS 2>/dev/null
  go 9; see old; for b in "Got it" "Get started" "Continue" "I understand" "Skip" "Start"; do $U text p; grep -qxF "$b" $OUT/text-p.txt && { $U tap "$b"; sleep 2; }; done; see old2
  (adb shell "cd /data/data/$P && find . -type f -path '*files*' -o -type f -path '*shared_prefs*' -o -type f -path '*databases*' | sort | xargs md5sum") > $OUT/data-$API-$N-old.txt 2>&1
  adb shell am force-stop $P; crash old
  echo "update: $(adb install -r $N-new.apk 2>&1 | tail -1)" >> $OUT/log-$API-$N.txt
  adb shell dumpsys package $P | grep -E 'versionName|versionCode' | tr -s ' ' >> $OUT/log-$API-$N.txt
  go 9; see new-en
  (adb shell "cd /data/data/$P && find . -type f -path '*files*' -o -type f -path '*shared_prefs*' -o -type f -path '*databases*' | sort | xargs md5sum") > $OUT/data-$API-$N-new.txt 2>&1
  $U text p; for s in Settings SETTINGS "Open settings"; do grep -qxF "$s" $OUT/text-p.txt && { $U tap "$s" last; sleep 2; break; }; done; see new-settings
  $U tap Language; sleep 2; see new-langs; $U tap Deutsch; sleep 5; see pick-de; adb shell am force-stop $P; go 8; see pick-de-restart; crash pick
  if [ "$API" -ge 33 ]; then for l in fr es it pt-BR ru tr hi id zh-Hans en; do adb shell cmd locale set-app-locales $P --locales $l; adb shell am force-stop $P; go 6; see sys-$l; done; adb shell cmd locale get-app-locales $P >> $OUT/log-$API-$N.txt
    adb shell cmd locale set-app-locales $P --locales ru; sleep 1; fi
  crash sys
  adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --throttle 60 -s 7 --ignore-security-exceptions 1200 > $OUT/monkey-$API-$N.txt 2>&1; echo "monkey: $(tail -1 $OUT/monkey-$API-$N.txt) $(grep -c 'CRASH' $OUT/monkey-$API-$N.txt)" >> $OUT/log-$API-$N.txt; crash monkey; see after-monkey
  adb shell am force-stop $P; adb uninstall $P >/dev/null; adb shell input keyevent 3; adb shell settings put system user_rotation 0; adb shell cmd statusbar collapse
done 9< apps.txt
python3 - <<'P'
import glob
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((640,900)); i.save(f[:-4]+'.jpg',quality=80)
    except Exception as e: print(f,e)
P
ls $OUT/shots/*.jpg >/dev/null 2>&1 && rm -f $OUT/shots/*.png
cat $OUT/log-*.txt
