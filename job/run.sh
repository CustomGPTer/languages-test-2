#!/bin/bash
# run.sh <app>... : opens each game on the slow test TV and keeps pressing the remote, as somebody would who's waiting for the menu
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; mkdir -p out; O=out
adb logcat -G 16M; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; sleep 60
n=0
for i in "$@"; do n=$((n+1)); a=${i%%+*}; P=$(awk -v a=$a '$1==a{print $2}' job/apps.txt); T=$(printf %02d $n)-$i
  adb uninstall $P >/dev/null 2>&1; adb install -r apks/$i.apk | tail -1; sleep 4; adb logcat -c; adb shell dumpsys activity exit-info $P > /dev/null
  t0=$(date +%s); adb shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1
  sleep 8; k=0
  for key in 20 19 20 19 23 23 20 23 23 22 23 23; do k=$((k+1)); timeout 20 adb shell input keyevent $key; [ $k = 3 ] || [ $k = 5 ] || [ $k = 8 ] || [ $k = 12 ] && adb exec-out screencap -p > $O/$T-$k.png; sleep 2.6; done
  adb logcat -d -v threadtime > $O/$T.log; adb logcat -b events -d > $O/$T.ev; adb shell dumpsys activity exit-info $P | grep -E "reason=|description" > $O/$T.exit; adb shell cat /proc/pressure/cpu > $O/$T.cpu
  grep -c "ANR in $P" $O/$T.log | sed "s/^/$T frozen: /"; gzip -f $O/$T.log; adb shell am force-stop $P; adb uninstall $P >/dev/null 2>&1; sleep 4
done
adb shell dumpsys dropbox --print data_app_anr > $O/anr.txt 2>&1; ls $O
