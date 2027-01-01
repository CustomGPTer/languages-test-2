#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; cd job; export OUT=../out; mkdir -p $OUT/shots; PKG=uk.jj.networkcam
[ -f only-ring ] && exec bash ring.sh
[ -f only-watch ] && exec bash watch.sh
U="python3 ui.py"; say() { echo "$(date +%T) $*" | tee -a $OUT/log.txt; }
adb root >/dev/null 2>&1; adb logcat -G 16M; sleep 2; adb wait-for-device; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; adb shell input keyevent 82; adb shell settings put secure show_ime_with_hard_keyboard 0
adb shell cmd uimode night yes >/dev/null; adb shell ip -4 addr | grep inet | tee -a $OUT/log.txt
cat app.apk.part-* > app.apk; adb install -g app.apk | tee -a $OUT/log.txt
has() { $U text t >/dev/null; if grep -q "$1" $OUT/text-t.txt; then say "PASS $2"; else say "FAIL $2 (wanted: $1) saw: $(tr '\n' ';' < $OUT/text-t.txt | head -c 500)"; fi; }
nokeys() { [ "$(adb shell getprop ro.build.version.sdk | tr -d "\r")" -ge 31 ] && adb shell dumpsys input_method | grep -q "mInputShown=true" && adb shell input keyevent 4; sleep 1.5; }
live() { # two pictures a moment apart must differ
  adb exec-out screencap -p > /tmp/a.png; sleep 1.2; adb exec-out screencap -p > /tmp/b.png; python3 - "$1" <<'P' | tee -a $OUT/log.txt
import sys,zlib,struct
def px(f):
    b=open(f,'rb').read(); w,h=struct.unpack('>II',b[16:24]); i=8; d=b''
    while i<len(b):
        n=struct.unpack('>I',b[i:i+4])[0]
        if b[i+4:i+8]==b'IDAT': d+=b[i+8:i+8+n]
        i+=12+n
    return w,h,zlib.decompress(d)
a,b=px('/tmp/a.png'),px('/tmp/b.png'); n=sum(1 for x,y in zip(a[2][::97],b[2][::97]) if x!=y); t=len(a[2][::97])
print(('PASS' if n>t*.01 else 'FAIL'),sys.argv[1],'moving:',round(100*n/t,1),'% of the screen changed')
P
}
for s in window_animation_scale transition_animation_scale animator_duration_scale; do adb shell settings put global $s 0; done; sleep 2
adb shell am force-stop $PKG; adb shell am start -W -n $PKG/.MainActivity >/dev/null; sleep 3; has "All your cameras" "welcome shows"
$U tap "Next"; $U tap "Next"; $U shot 1-welcome3; $U tap "Find my cameras"; sleep 3
API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); if [ $API -lt 33 ]; then [ $(adb exec-out screencap -p | wc -c) -lt 90000 ] && say "PASS pictures are blocked while hiding is on" || say "FAIL pictures not blocked"; $U tap "Settings"; sleep 1; $U tap "Hide in recent apps"; sleep 1; $U tap "Find"; sleep 2; fi
$U shot 2-finding; sleep 20; $U shot 3-found; has "camera found" "search finds the camera"; cp $OUT/text-t.txt $OUT/text-found.txt
$U tap "10.0.2.2"; sleep 1; $U tap "Add 1 camera"; sleep 3; $U shot 4-login; $U tap "Password"; adb shell input text secret1; sleep 1; $U tap "Connect"; sleep 14; $U shot 5-added; has "LIVE" "the camera is live on the wall"; live "wall"
for l in "rtsp://10.0.2.2:8554/h265|Lab" "http://10.0.2.2:1984/api/stream.mjpeg?src=mjpeg|Old cam" "rtsp://10.0.2.2:8554/front_sub|Yard"; do
  $U tap "Find"; sleep 2; $U tap "Add by address"; sleep 2; $U tap "Address or link"; adb shell input text "'${l%|*}'"; sleep 1; $U tap "Name"; adb shell input text "'$(echo "${l#*|}" | sed 's/ /%s/g')'"; sleep 1; $U tap "Connect"; sleep 9; has "${l#*|}" "added ${l#*|}"
done
$U tap "Find"; sleep 2; $U tap "Add by address"; sleep 2; $U tap "Address or link"; adb shell input text "'10.0.2.2:8899'"; sleep 1; $U tap "Username"; adb shell input text admin; $U tap "Password"; adb shell input text wrongpass; sleep 1; $U tap "Connect"; sleep 8; $U shot 5-wrong; has "login didn" "a wrong password is explained"; for n in 1 2; do $U text t; grep -q "Address or link" $OUT/text-t.txt && { adb shell input keyevent 4; sleep 2; }; done; $U tap "Live"
sleep 6; $U shot 6-wall4; live "wall of four"; cp $OUT/text-t.txt $OUT/text-wall.txt
adb shell "cat /proc/net/tcp /proc/net/tcp6" > $OUT/ports.txt; adb shell "ps -A -o USER,PID,NAME | grep -i nc" > $OUT/ps.txt
$U tap "Front Door"; sleep 7; $U shot 7-camera; has "Hold to talk" "camera screen opens"; live "camera screen"
WH=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${WH%x*}; H=${WH#*x}; python3 ui.py text t; Y=$(python3 ui.py at "Move the camera"); adb shell input swipe $((W*38/100)) $Y $((W*55/100)) $Y 1500
curl -s http://127.0.0.1:19841/ | tee -a $OUT/log.txt; echo >> $OUT/log.txt
$U tap "Photo"; sleep 3; $U tap "Record"; sleep 8; $U shot 8-recording; $U twice "Stop"; sleep 9; has "Stop" "stopping and starting again at once keeps recording"; $U tap "Stop"; sleep 10; has "Record" "and that one stops too"; adb shell input keyevent 4; sleep 2; $U tap "History"; sleep 3; $U shot 9-saved; has "Front Door" "photo and recording are listed"
adb shell 'ls -la "/sdcard/Movies/Network Cam" "/sdcard/Pictures/Network Cam"' | tee -a $OUT/log.txt; adb pull "/sdcard/Movies/Network Cam" $OUT/films >/dev/null 2>&1; adb pull "/sdcard/Pictures/Network Cam" $OUT/films >/dev/null 2>&1
for f in $OUT/films/*.mp4; do ffprobe -v error -show_entries stream=codec_name,width,height,duration -of csv "$f" | tee -a $OUT/log.txt; done
curl -s http://127.0.0.1:19841/ | grep -q "Stop" && say "PASS the camera was told to stop moving" || say "FAIL no stop sent"
$U tap "Live"; sleep 5; $U tap "Lab"; sleep 6; $U shot 10-h265; live "H265 camera"
adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; sleep 7; $U shot 10-turned; live "turned on its side"; adb shell settings put system user_rotation 0; sleep 5; adb shell input keyevent 4; sleep 2; $U tap "Old cam"; sleep 5; $U shot 11-mjpeg; adb shell input keyevent 4; sleep 1
# signing in to makers, against pretend services
$U tap "Live"; $U tap "Find"; sleep 2; $U tap "Sign in to a maker"; sleep 1; $U shot 20-makers; $U tap "eufy"; sleep 1; $U shot 21-eufy; $U tap "Continue"; sleep 1
$U tap "Email"; adb shell input text me@x.uk; $U tap "Password"; adb shell input text hunter2; $U tap "Country"; adb shell input keyevent 123 67 67 67; adb shell input text GB; sleep 1; $U shot 22-eufy-form; nokeys; $U tap "Sign in"; sleep 6; has "Type what you see" "eufy picture question"; $U shot 23-captcha
$U tap "Enter the code"; adb shell input text 7xk2; sleep 1; nokeys; $U tap "Continue"; sleep 5; has "has sent you a code" "eufy code"; $U tap "Enter the code" last; adb shell input text 123456; sleep 1; nokeys; $U tap "Continue"; sleep 6; has "1 camera found" "signed in to eufy"; $U shot 24-pick
$U tap "Add 1 camera"; sleep 4; has "Tap to watch" "battery camera stays asleep on the wall"; $U shot 25-wall; $U tap "Side gate"; sleep 10; $U shot 26-eufy-live; has "LIVE" "eufy camera is live"; live "eufy camera"; $U tap "Record"; sleep 7; $U tap "Stop"; sleep 8; adb shell input keyevent 4; sleep 3; grep -q "told to stop" ../out/pretend.log && say "PASS eufy camera told to stop" || say "FAIL eufy camera left awake"
$U tap "Side gate"; sleep 16; $U shot 27-eufy-mute; grep -q "watching true" ../out/pretend.log && say "PASS opened again with no sound sent" || say "FAIL not opened again"; live "camera that promises sound and sends none"; $U tap "Record"; sleep 7; $U tap "Stop"; sleep 8; adb shell input keyevent 4; sleep 3
$U tap "Find"; sleep 2; $U tap "Sign in to a maker"; sleep 1; $U tap "Blink"; sleep 1; $U tap "Continue"; sleep 8; $U shot 27-blink-page; $U text t; sleep 2; has "Pretend Blink" "Blink page opens"; $U tap "Log in now"; sleep 8; has "2 cameras found" "signed in to Blink"; $U shot 28-blink-pick
$U tap "Hall"; $U tap "Add 1 camera"; sleep 4; $U tap "Garden"; sleep 10; $U shot 29-blink-live; has "LIVE" "Blink camera is live"; live "Blink camera"; $U tap "Record"; sleep 7; $U tap "Stop"; sleep 8; adb shell input keyevent 4; sleep 2; rm -rf $OUT/films2; adb pull "/sdcard/Movies/Network Cam" $OUT/films2 >/dev/null 2>&1; for f in $OUT/films2/Garden*.mp4 $OUT/films2/Side*.mp4; do ffprobe -v error -show_entries stream=codec_name,width,height,duration -of csv "$f" | sed "s|^|film $(basename "$f") |" | tee -a $OUT/log.txt; done
$U tap "Settings"; sleep 1; $U tap "Sign in to a maker"; sleep 1; $U shot 30-accounts; $U tap "Sign out" last; sleep 1; $U shot 31-signout; $U tap "Sign out" last; sleep 2; $U tap "Back"; sleep 1; $U tap "Live" last; sleep 2; $U text t; $U shot 32-after
adb shell input keyevent 3; sleep 4; adb shell am start -W -n $PKG/.MainActivity >/dev/null; sleep 8; has "LIVE" "comes back live after going home"; $U shot 12-back
adb shell am force-stop $PKG; sleep 1; adb shell "ps -A | grep ncengine" && say "FAIL engine left running" || say "PASS engine stops with the app"
adb shell am start -W -n $PKG/.MainActivity >/dev/null; sleep 9; has "Front Door" "cameras remembered after a restart"
adb shell "strings /data/data/$PKG/files/cameras.nc" 2>/dev/null | grep -ci "secret1\|10.0.2.2\|hunter2\|again[0-9]\|token[0-9]" | sed 's/^/readable secrets in the saved file: /' | tee -a $OUT/log.txt; adb shell "grep -rlE 'secret1|hunter2' /data/data/$PKG" 2>/dev/null | sed 's/^/FAIL password found in /' | tee -a $OUT/log.txt
$U tap "Settings"; sleep 2; $U shot 13-settings; $U tap "Light"; sleep 1; $U shot 14-light
# opening screen at normal speed
for s in window_animation_scale transition_animation_scale animator_duration_scale; do adb shell settings put global $s 1; done; $U tap "Dark"; adb shell input keyevent 3; sleep 2; adb shell am force-stop $PKG; sleep 2
(adb shell screenrecord --bit-rate 12000000 --time-limit 16 /sdcard/open.mp4) & sleep 2; adb shell am start -W -n $PKG/.MainActivity | grep TotalTime | sed 's/^/opening /' | tee -a $OUT/log.txt; wait $!; sleep 3; adb pull /sdcard/open.mp4 $OUT/open.mp4 >/dev/null 2>&1; mkdir -p $OUT/open; ffmpeg -v error -i $OUT/open.mp4 -vf "fps=8,scale=300:-1" $OUT/open/%03d.png
adb logcat -d | grep -cE "secret1|hunter2|token[0-9]" | sed 's/^/times the password shows in the phone log: /' | tee -a $OUT/log.txt
adb logcat -d -b crash | tail -60 > $OUT/crash.txt; adb logcat -d | grep -iE -A12 "film not tidied" | head -40 > $OUT/film.txt; adb logcat -d | grep -iE "AndroidRuntime|networkcam|ncengine|ExoPlayer|NetworkCam" | tail -2500 > $OUT/logcat.txt; adb shell dumpsys meminfo $PKG | grep -E "TOTAL" | head -2 | tee -a $OUT/log.txt; true

# then the watching checks, on a fresh copy
cp $OUT/logcat.txt $OUT/logcat1.txt; cp $OUT/crash.txt $OUT/crash1.txt; adb uninstall $PKG >/dev/null; adb shell settings put system accelerometer_rotation 0; say "---- watching ----"; bash watch.sh
