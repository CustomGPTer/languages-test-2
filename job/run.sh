export PATH=$ANDROID_HOME/platform-tools:$PATH; mkdir -p out; cd job
for a in watch control drive vwatch vcontrol; do adb install -r $a.apk >> ../out/install.txt 2>&1; done
adb shell mkdir -p /data/local/tmp/p /data/local/tmp/out; adb push p/. /data/local/tmp/p/ >/dev/null; adb push ls.sh prefs.sh /data/local/tmp/ >/dev/null
adb shell am instrument -w uk.co.qvr.validation.watch/uk.co.qvr.validation.Smoke | tee ../out/smoke.txt; adb shell am instrument -w uk.co.qvr.validation.control/uk.co.qvr.validation.Smoke | tee -a ../out/smoke.txt
adb shell am force-stop uk.co.qvr.watch; adb shell am force-stop uk.co.qvr.watchcontrol
adb logcat -G 16M; adb logcat -c
timeout 1200 adb shell am instrument -w uk.co.qvr.drive/.Drive | tee ../out/drive.txt
adb pull /data/local/tmp/out ../out/shots >/dev/null; adb logcat -d > ../out/log.txt; adb logcat -b crash -d > ../out/crash.txt; adb pull "/sdcard/Movies/QVR Watch" ../out/clips >/dev/null 2>&1
sudo apt-get install -y -qq ffmpeg >/dev/null 2>&1; for f in ../out/clips/*.mp4; do echo "$(basename "$f") $(ffprobe -v error -show_entries format=duration,size:stream=codec_name,width,height -of csv=p=0 "$f" 2>&1 | tr '\n' ' ')"; done | tee ../out/clips.txt; rm -rf ../out/clips
exit 0
