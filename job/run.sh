#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); mkdir -p out; O=out; P=uk.jj.antwars
cat job/old.apk.part-* > old.apk; adb logcat -G 16M; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; sleep 15
adb install -r old.apk | tail -1; adb shell appops set $P REQUEST_INSTALL_PACKAGES allow
shot() { adb exec-out screencap -p > $O/$API-$1.png; }
ver() { adb shell dumpsys package $P | grep -m1 versionName; }
ver | tee $O/$API-ver.txt; adb shell am start -n $P/.MainActivity >/dev/null; sleep 25; shot 1-home; sleep 10; shot 2-box
adb shell input keyevent 23; for i in 3 4 5 6 7 8 9; do sleep 7; shot $i; ver | tee -a $O/$API-ver.txt; done
# the TV's own Install screen, if it shows
adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; adb pull /sdcard/u.xml $O/$API-u.xml >/dev/null 2>&1; adb shell dumpsys activity activities | grep -m1 topResumedActivity | tee -a $O/$API-ver.txt
adb shell input keyevent 23; sleep 12; shot 10; ver | tee -a $O/$API-ver.txt; adb shell am start -n $P/.MainActivity >/dev/null; sleep 25; shot 11; ver | tee -a $O/$API-ver.txt
adb logcat -d | grep -iE "antwars" | grep -iE "PackageInstaller|install|updat|AndroidRuntime" | cut -c1-240 | tail -40 > $O/$API-log.txt; ls $O
