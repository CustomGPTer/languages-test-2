export PATH=$ANDROID_HOME/platform-tools:$PATH; mkdir -p out; cd job; for a in watch drive; do adb install -r $a.apk; done
adb shell mkdir -p /data/local/tmp/p /data/local/tmp/out; adb push p/. /data/local/tmp/p/ >/dev/null; adb push ls.sh prefs.sh /data/local/tmp/ >/dev/null
timeout 1500 adb shell am instrument -w uk.co.qvr.drive/.Soak | tee ../out/drive.txt
adb shell sh /data/local/tmp/ls.sh | tr -d '\r' > ../out/saved.txt; adb pull "/sdcard/Movies/QVR Watch" ../out/clips >/dev/null 2>&1; sudo apt-get install -y -qq ffmpeg >/dev/null 2>&1
while read f; do echo "$f $(ffprobe -v error -show_entries format=duration -of csv=p=0 "../out/clips/$f" 2>&1 | tail -1 | cut -c1-60)"; done < ../out/saved.txt | tee ../out/clips.txt; rm -rf ../out/clips; exit 0
