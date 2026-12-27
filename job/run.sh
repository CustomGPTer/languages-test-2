#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; P=uk.jj.swarmpro; L=$OUT/log.txt
T() { timeout 90 adb "$@"; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device; T shell getprop ro.build.version.release >> $L
T shell settings put global window_animation_scale 0; T shell settings put global transition_animation_scale 0; T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
sudo ip addr add 203.0.113.5/32 dev lo
case $NAME in *old2*) OLD=1.9.2;; *) OLD=1.9.3;; esac; export OLD
curl -sL -o old.apk https://github.com/CustomGPTer/swarm-pro/releases/download/v$OLD/SwarmPro.apk; cat new.apk.part* > new.apk; sha256sum old.apk new.apk >> $L
pip install -q uv > $OUT/up.out 2>&1; S=links.py; case $NAME in vpn*) S=vpn.py;; tour*) S=tour.py;; esac; [ $OLD = 1.9.2 ] && S=held.py; timeout 2300 uv run --no-project --python 3.13 --with libtorrent python $S > $OUT/up2.out 2>&1; tail -5 $OUT/up2.out
cat $L
