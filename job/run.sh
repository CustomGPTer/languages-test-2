#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; cd job; mkdir -p ../out
cat new.apk.part-* > new.apk; cat before.apk.part-* > before.apk; curl -sSL -o old.apk https://github.com/CustomGPTer/callguard/releases/download/v1.0.5/CallGuard.apk
adb root >/dev/null 2>&1; sleep 2; adb wait-for-device
python3 calls.py 2>&1 | tee ../out/log.txt; true
