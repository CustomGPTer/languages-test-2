export PATH=$ANDROID_HOME/platform-tools:$PATH; mkdir -p out; cd job; for a in watch drive; do adb install -r $a.apk; done
adb shell mkdir -p /data/local/tmp/p /data/local/tmp/out; adb push p/. /data/local/tmp/p/ >/dev/null; adb push ls.sh prefs.sh /data/local/tmp/ >/dev/null
timeout 2000 adb shell am instrument -w uk.co.qvr.drive/.Soak | tee ../out/drive.txt; exit 0
