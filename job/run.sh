# Runs an app through timed, dash cam, size-limited and audio sessions, then checks every file it left.
export PATH=$ANDROID_HOME/platform-tools:$PATH; APP=$1; GROUPS_=$2; N=${3:-6}; LEN=${4:-75}; O=$PWD/out; mkdir -p $O; cd job
case $APP in qvrlite*) P=uk.co.qvr.lite; D=QVRLite; SCH=1;; *) P=uk.co.qvr.offline; D="QVR Offline"; SCH=2;; esac
adb root >/dev/null; sleep 4; adb wait-for-device; adb install -r $APP.apk >> $O/install.txt 2>&1; adb logcat -G 16M
for p in CAMERA RECORD_AUDIO POST_NOTIFICATIONS; do adb shell pm grant $P android.permission.$p >/dev/null 2>&1; done
U=$(adb shell stat -c %u /data/data/$P | tr -d '\r')
prefs(){ # time size repeat dash mode secs mb
cat > p.xml <<X
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map><int name="settings_schema" value="$SCH" /><string name="resolution">1280x720</string><int name="fps" value="30" /><string name="encoder">h264</string><boolean name="audio" value="true" /><boolean name="hide_system" value="false" /><boolean name="complete_notice" value="true" /><boolean name="time_on" value="$1" /><int name="clip_seconds" value="$6" /><boolean name="size_on" value="$2" /><int name="clip_mb" value="$7" /><boolean name="repeat" value="$3" /><int name="repeat_count" value="0" /><boolean name="dashcam" value="$4" /><int name="dashcam_keep" value="500" /><string name="capture_mode">$5</string></map>
X
adb shell am force-stop $P; sleep 1; adb push p.xml /data/local/tmp/p.xml >/dev/null
adb shell "mkdir -p /data/data/$P/shared_prefs; cp /data/local/tmp/p.xml /data/data/$P/shared_prefs/qvr.xml; chown -R $U:$U /data/data/$P/shared_prefs; chmod 660 /data/data/$P/shared_prefs/qvr.xml; restorecon -R /data/data/$P/shared_prefs"; }
going(){ adb shell dumpsys activity services $P 2>/dev/null | grep -q 'isForeground=true'; }
sq(){ adb shell "ls /data/data/$P/files/staging 2>/dev/null | grep -c part$" | tr -d '\r'; }
saved(){ adb shell "find '/sdcard/DCIM/$D' '/sdcard/Music/$D' -type f 2>/dev/null | grep -vc pending" | tr -d '\r'; }
say(){ adb shell "grep -o 'last_status\">[^<]*' /data/data/$P/shared_prefs/qvr.xml" | tr -d '\r' | cut -c14-; }
for g in $GROUPS_; do
 case $g in time) prefs true false true false video 10 300;; dash) prefs true false false true video 10 300;; size) prefs false true true false video 600 3;; audio) prefs true false true false audio 10 300;; both) prefs true true true false video 10 300;; dashsize) prefs false true false true video 600 3;; esac
 for i in $(seq $N); do
  adb logcat -c; b=$(saved); q=$(sq); adb shell am start -W -n $P/.MainActivity >/dev/null; sleep 2
  adb shell am start-foreground-service -n $P/.RecordingService -a $P.TOGGLE --es preset main >/dev/null; s=$(date +%s); sleep 5; own=no
  while [ $(( $(date +%s)-s )) -lt $LEN ]; do going || { own=yes; break; }; sleep 1; done; t=$(( $(date +%s)-s ))
  [ $own = no ] && { adb shell am startservice -n $P/.RecordingService -a $P.STOP >/dev/null; for k in $(seq 15); do going || break; sleep 1; done; }
  sleep 2; dead=$(adb logcat -d | grep -cE 'media server died|IMediaDeathNotifier.*died|mediaserver.*died'); fatal=$(adb logcat -b crash -d | grep -cE '^.*(Fatal signal|FATAL EXCEPTION)')
  echo "$g $i | ran ${t}s | stopped by itself: $own | saved $(( $(saved)-b )) | kept unsaved $(( $(sq)-q )) | media service died $dead | crashes $fatal | $(say)"
  adb logcat -d | grep -E 'MediaRecorder|MPEG4Writer|StagefrightRecorder|MediaDeath|QVR|Watchdog|CHECK|Fatal' | tail -60 > $O/log-$g-$i.txt; [ $fatal != 0 ] && adb logcat -b crash -d > $O/crash-$g-$i.txt
 done; done 2>&1 | tee $O/drive.txt
mkdir -p $O/v $O/s; adb pull "/sdcard/DCIM/$D" $O/v >/dev/null 2>&1; adb pull "/sdcard/Music/$D" $O/v >/dev/null 2>&1; adb pull /data/data/$P/files/staging $O/s >/dev/null 2>&1; adb shell cat /data/data/$P/shared_prefs/qvr.xml > $O/prefs.xml
adb shell am start -W -n $P/.MainActivity >/dev/null; sleep 2; adb exec-out screencap -p > $O/main.png
sudo apt-get install -y -qq ffmpeg >/dev/null 2>&1
chk(){ find "$1" -type f \( -name '*.mp4' -o -name '*.m4a' -o -name '*.part' \) | sort | while read f; do d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>&1 | head -1 | sed 's/.*: //'); e=$(ffmpeg -nostdin -v error -i "$f" -f null - 2>&1 | wc -l); echo "$2 $(basename "$f") size=$(stat -c %s "$f") length=$d decode_errors=$e"; done; }
{ chk $O/v SAVED; chk $O/s UNSAVED; } > $O/clips.txt; cat $O/clips.txt; echo "saved $(grep -c ^SAVED $O/clips.txt) playable $(grep ^SAVED $O/clips.txt | grep -c 'length=[0-9.]* decode_errors=0$') unsaved $(grep -c ^UNSAVED $O/clips.txt) of which playable $(grep ^UNSAVED $O/clips.txt | grep -c 'length=[0-9.]* decode_errors=0$')" | tee -a $O/drive.txt
rm -rf $O/v $O/s; exit 0
