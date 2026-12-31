export OUT API PKG
adb install -r app.apk
timeout 2400 python3 steps.py > $OUT/log-$API.txt 2>&1
adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
