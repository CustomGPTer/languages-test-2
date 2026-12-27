#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt
T() { timeout 90 adb "$@"; }
T root >/dev/null 2>&1; sleep 4; adb wait-for-device; T shell getprop ro.build.version.release >> $L; T shell getprop ro.product.cpu.abilist >> $L
T shell settings put global window_animation_scale 0; T shell settings put global transition_animation_scale 0; T shell settings put global animator_duration_scale 0; T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
sudo ip addr add 203.0.113.5/32 dev lo
curl -sL -o old.apk https://github.com/CustomGPTer/seederpro/releases/download/v1.0.1/SeederPro.apk; sha256sum old.apk new.apk >> $L
case $NAME in *arm64*) export ABI=arm64-v8a;; *arm32*) export ABI=armeabi-v7a;; esac
S=seed.py; case $NAME in pic*) S=sharepic.py;; shareold*) S=share.py; export WHICH=old.apk;; share*) S=share.py;; pick*) S=pick.py;; *vpnold*) S=vpncheck.py; export WHICH=old.apk;; *vpnnew*) S=vpncheck.py; export WHICH=new.apk;; esac; pip install -q uv > $OUT/up.out 2>&1; timeout 2300 uv run --no-project --python 3.13 --with libtorrent --with pillow python $S > $OUT/up2.out 2>&1; tail -5 $OUT/up2.out
cat $L
