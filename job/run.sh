#!/bin/bash
# run.sh <app>... : opens each game on the slow test TV and keeps pressing the remote, as somebody would who's waiting for the menu
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_EMULATOR_HOME=$HOME/.android; mkdir -p out; O=out
A() { timeout ${W:-40} adb "$@"; }
up() { [ "$(timeout 15 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; }
setup() { A logcat -G 16M; A shell settings put global hide_error_dialogs 1; A shell svc power stayon true; sleep 60; }
again() { echo "test TV died, starting it again"; pkill -9 -f qemu-system; pkill -9 -f 'emulator -avd'; sleep 5; rm -f $ANDROID_AVD_HOME/test.avd/*.lock; nohup emulator -avd test -port 5554 -no-metrics -no-window -gpu ${GPU:-swiftshader_indirect} -noaudio -no-boot-anim -no-snapshot -camera-back none -camera-front none >> out/emulator2.log 2>&1 & 
  for i in $(seq 1 90); do sleep 3; up && break; done; setup; }
setup; n=0
for i in "$@"; do n=$((n+1)); a=${i%%+*}; P=$(awk -v a=$a '$1==a{print $2}' job/apps.txt); T=$(printf %02d $n)-$i
  up || again
  A uninstall $P >/dev/null 2>&1
  if [ "$i" != "$a" ] && [ -n "$OVER" ]; then W=150 A install -r apks/$a.apk | tail -1; A shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; sleep 25; A shell am force-stop $P; echo "$T from $(A shell dumpsys package $P | grep -m1 versionName)" | tee -a $O/over.txt; fi
  W=150 A install -r apks/$i.apk | tail -1 | tee -a $O/over.txt; echo "$T now $(A shell dumpsys package $P | grep -m1 versionName)" | tee -a $O/over.txt; sleep 4; A logcat -c
  A shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1
  (W=60 A shell 'sleep 5; for k in 20 19 20 19 20 19 20 19 23 23 20 23 23 22 23 23 20 23 23; do input keyevent $k; sleep 1; done') &
  J=$!; for s in 1 2 3; do sleep 9; A exec-out screencap -p > $O/$T-$s.png; done; wait $J; A exec-out screencap -p > $O/$T-4.png
  A logcat -d -v threadtime > $O/$T.log; A shell dumpsys activity exit-info $P | grep -E "reason=|description" > $O/$T.exit
  up || { echo "died" >> $O/$T.exit; echo "$T: the test TV died"; }
  grep -c "ANR in $P" $O/$T.log | sed "s/^/$T frozen: /"; gzip -f $O/$T.log; A shell am force-stop $P; A uninstall $P >/dev/null 2>&1; sleep 4
done
W=60 A shell dumpsys dropbox --print data_app_anr > $O/anr.txt 2>&1; ls $O
