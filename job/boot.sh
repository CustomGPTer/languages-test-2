#!/bin/bash
# boot.sh <api> <image> : starts the test phone
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin
export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_EMULATOR_HOME=$HOME/.android; mkdir -p $ANDROID_AVD_HOME out; I="system-images;android-$1;$2;x86_64"; date
case $2 in *tv*) sudo rm -rf /usr/share/dotnet /usr/local/lib/android/sdk/ndk /opt/hostedtoolcache/CodeQL; sudo mkdir -p /mnt/avd; sudo chown $USER /mnt/avd; [ $(df --output=avail -m /mnt | tail -1) -gt 12000 ] && rmdir ~/.android/avd && ln -s /mnt/avd ~/.android/avd; df -h / /mnt;; esac
yes | sdkmanager --install emulator platform-tools "$I" > out/sdk.log 2>&1; tail -c 300 out/sdk.log; date
echo no | avdmanager create avd --force -n test --package "$I" --device "${3:-$(case $2 in *tv*) echo tv_1080p;; *) echo pixel_6;; esac)}" >> out/sdk.log 2>&1
D=6G; case $2 in *tv*) D=2G; sed -i "/disk.dataPartition.size/d" ~/.android/avd/test.avd/config.ini;; esac; printf "hw.cpu.ncore=2\nhw.ramSize=3072\ndisk.dataPartition.size=$D\nhw.keyboard=yes\n" >> ~/.android/avd/test.avd/config.ini
nohup emulator -avd test -port 5554 -no-metrics -no-window -gpu swiftshader_indirect -noaudio -no-boot-anim -no-snapshot -camera-back none -camera-front none > out/emulator.log 2>&1 &
sed -i "/hw.ramSize=[0-9]*[A-Z]*$/!b" $ANDROID_AVD_HOME/test.avd/config.ini; for i in $(seq 1 150); do sleep 2; pgrep -f emulator >/dev/null || break; case $i in 50|80|110) adb devices | grep -q "emulator-5554.*device" || { adb kill-server; sleep 1; adb start-server; adb connect localhost:5555; adb disconnect localhost:5555; };; esac; [ "$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; done
sleep 6; for i in $(seq 1 40); do [ "$(timeout 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 3; done
date; adb devices; [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { tail -40 out/emulator.log; free -m; exit 1; }
