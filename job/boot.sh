#!/bin/bash
# boot.sh <api> <image> : starts the test phone (CAM=emulated in job/config.env gives it a working back camera)
[ -f job/config.env ] && . job/config.env
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin
export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_EMULATOR_HOME=$HOME/.android; mkdir -p $ANDROID_AVD_HOME out; I="system-images;android-$1;$2;x86_64"; date
yes | sdkmanager --install emulator platform-tools "$I" > out/sdk.log 2>&1; tail -c 300 out/sdk.log; date
echo no | avdmanager create avd --force -n test --package "$I" --device "${3:-pixel_6}" >> out/sdk.log 2>&1
printf 'hw.cpu.ncore=2\nhw.ramSize=3072\ndisk.dataPartition.size=6G\nhw.keyboard=yes\n' >> ~/.android/avd/test.avd/config.ini
nohup emulator -avd test -port 5554 -no-metrics -no-window -gpu swiftshader_indirect -noaudio -no-boot-anim -no-snapshot -camera-back ${CAM:-none} -camera-front none > out/emulator.log 2>&1 &
sed -i "/hw.ramSize=[0-9]*[A-Z]*$/!b" $ANDROID_AVD_HOME/test.avd/config.ini; for i in $(seq 1 120); do sleep 2; pgrep -f emulator >/dev/null || break; [ "$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; done
date; adb devices; [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { tail -40 out/emulator.log; free -m; exit 1; }
