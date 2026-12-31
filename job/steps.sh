export OUT API PKG
size 1080x2340 420
timeout 2700 python3 steps.py > $OUT/log-$API.txt 2>&1
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
