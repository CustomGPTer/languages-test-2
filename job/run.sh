#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); mkdir -p out; O=out
cat job/new.apk.part-* > new.apk; cat job/old.apk.part-* > old.apk; curl -sSL -o bomber.apk https://github.com/CustomGPTer/bomber85tv/releases/latest/download/Bomber85TV.apk; ls -la *.apk
adb logcat -G 16M; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; sleep 20
n=0
one() { n=$((n+1)); local P=$2 T=$n-$1; adb uninstall $P >/dev/null 2>&1; adb install -r $1.apk | tail -1; sleep 3; adb logcat -c
  adb shell am start -n $P/.MainActivity >/dev/null; sleep 14; adb exec-out screencap -p > $O/$T-1home.png &
  for k in 1 2 3 4; do adb shell input keyevent 23; sleep 6; adb exec-out screencap -p > $O/$T-2ok$k.png; done
  { echo "== $T"; adb shell dumpsys activity activities | grep -m1 -E "topResumedActivity" ; adb logcat -d | grep -E "Skipped|ANR in" | grep -E "$(adb shell pidof $P | tr -d '\r')|ANR" | cut -c1-140; adb shell dumpsys activity exit-info $P | grep -E "reason=|description" | cut -c1-230; adb shell cat /proc/pressure/cpu; } | tee -a $O/$API-table.txt; adb shell am force-stop $P; sleep 4; }
B=uk.jj.bomber85tv; A=uk.jj.antwars
one old $A; one new $A; one bomber $B; one new $A; one old $A; one bomber $B; one old $A; one new $A
adb shell dumpsys dropbox --print data_app_anr > $O/$API-anr.txt 2>&1; ls $O
