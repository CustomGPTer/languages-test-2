set -e
mkdir -p /tmp/avd; export ANDROID_AVD_HOME=/tmp/avd; API=$1; IMG=$2; export PATH=$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH
yes | sdkmanager --licenses >/dev/null 2>&1 || true
sdkmanager "emulator" "platform-tools" "system-images;android-$API;$IMG;x86_64" >/dev/null
echo no | avdmanager create avd -n t -k "system-images;android-$API;$IMG;x86_64" -d pixel_5 --force >/dev/null
printf 'hw.camera.back=emulated\nhw.camera.front=emulated\nhw.ramSize=3072\ndisk.dataPartition.size=6G\n' >> /tmp/avd/t.avd/config.ini
(emulator -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -camera-back emulated -camera-front emulated > emu.log 2>&1 &)
timeout 420 adb wait-for-device; for i in $(seq 200); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 2; done
adb shell settings put global window_animation_scale 0; adb shell settings put global transition_animation_scale 0; adb shell settings put global animator_duration_scale 0; adb shell settings put system screen_off_timeout 1800000; sleep 20
