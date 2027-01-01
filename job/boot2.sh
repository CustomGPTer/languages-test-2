#!/bin/bash
# boot2.sh <api for the hub> <api for the phone> : two test phones side by side
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin
export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_EMULATOR_HOME=$HOME/.android; mkdir -p $ANDROID_AVD_HOME out; date
I="system-images;android-$1;google_apis;x86_64"; J="system-images;android-$2;google_apis;x86_64"; yes | sdkmanager --install emulator platform-tools "$I" "$J" > out/sdk.log 2>&1; tail -c 300 out/sdk.log
for k in "hub|$I|5554" "phone|$J|5556"; do IFS='|' read n i p <<< "$k"; echo no | avdmanager create avd --force -n $n --package "$i" --device pixel_4 >> out/sdk.log 2>&1
  printf 'hw.cpu.ncore=2\nhw.ramSize=2560\ndisk.dataPartition.size=6G\nhw.keyboard=yes\nhw.lcd.density=280\nhw.lcd.width=720\nhw.lcd.height=1520\n' >> ~/.android/avd/$n.avd/config.ini
  nohup emulator -avd $n -port $p -no-metrics -no-window -gpu swiftshader_indirect -noaudio -no-boot-anim -no-snapshot -camera-back none -camera-front none > out/emulator-$n.log 2>&1 &
  sleep 5; done
for p in 5554 5556; do for i in $(seq 1 150); do sleep 2; [ "$(adb -s emulator-$p shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; done; echo "$p up: $(adb -s emulator-$p shell getprop sys.boot_completed)"; done; date; adb devices; free -m | head -2
