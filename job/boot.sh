#!/bin/bash
# boot.sh <api> <image> : starts the test phone
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin
export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_EMULATOR_HOME=$HOME/.android; mkdir -p $ANDROID_AVD_HOME out; A=x86_64; DEV=pixel_6; case $2 in *tv*) A=${ABI:-x86}; DEV=tv_1080p;; esac; I="system-images;android-$1;$2;$A"; date
yes | sdkmanager --install emulator platform-tools "$I" > out/sdk.log 2>&1; tail -c 300 out/sdk.log; date
echo no | avdmanager create avd --force -n test --package "$I" --device "${3:-$DEV}" >> out/sdk.log 2>&1
printf 'hw.cpu.ncore=2\nhw.ramSize=3072\ndisk.dataPartition.size=6G\nhw.keyboard=yes\n' >> ~/.android/avd/test.avd/config.ini
(while sleep 10; do echo "mem $(date +%T) $(free -m | awk "/Mem/{print \$3,\$7}") $(ps -C qemu-system-x86_64-headless,qemu-system-x86_64 -o rss=,pcpu= | tr "\n" " ")"; done) &
nohup emulator -avd test -port 5554 -no-metrics -no-window -gpu swiftshader_indirect -noaudio -no-boot-anim -no-snapshot -camera-back none -camera-front none > out/emulator.log 2>&1 &
sed -i "/hw.ramSize=[0-9]*[A-Z]*$/!b" $ANDROID_AVD_HOME/test.avd/config.ini; for i in $(seq 1 120); do sleep 2; pgrep -f emulator >/dev/null || break; [ "$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; done
date; adb devices; [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { tail -40 out/emulator.log; free -m; exit 1; }
