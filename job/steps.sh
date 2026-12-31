export OUT; U="timeout 60 python3 ui.py"; D=/data/data/$PKG; A="timeout 30 adb"
log() { echo "$(date +%T) $*" >> $OUT/steps.txt; }
alive() { log "$1 pid=$($A shell pidof $PKG | tr -d '\r') focus=$($A shell dumpsys window | grep -m1 mCurrentFocus | tr -d '\r')"; }
see() { $U shot $1 || log "shot $1 timed out"; $U text $1 || log "text $1 timed out"; alive $1; }
$A shell wm size 1080x2340; $A shell wm density 420; sleep 2; $A shell settings put secure immersive_mode_confirmations confirmed
timeout 120 adb install -r app.apk; $A shell pm grant $PKG android.permission.RECORD_AUDIO; $A shell dumpsys package $PKG | grep -m1 versionName >> $OUT/steps.txt; $A logcat -c
$A shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 14; see 1-intro
$U tap SKIP; log "skip $?"; sleep 1; $U tap "Record audio"; log "record tapped $?"; sleep 5; see 2-recording; $A shell "ls -la $D/cache" >> $OUT/steps.txt
$U tap "STOP & IMPORT"; log "stop tapped $?"; sleep 10; $U shot 3-after-stop; alive 3-after-stop
$A shell "ls -la $D/files/projects/*; cat $D/files/projects/*/project.json" >> $OUT/steps.txt; $A shell input tap 403 2124; log "projects tapped"; sleep 4; $U shot 4-projects; alive 4-projects; sleep 20; $U shot 5-later; alive 5-later
$A shell "ls /data/anr 2>/dev/null" >> $OUT/steps.txt; $A logcat -d -b crash | tail -40 > $OUT/crash.txt; $A logcat -d | grep -iE 'MediaRecorder|StagefrightRecorder|AudioRecord|MPEG4Writer|ANR in|uk.jj.audiosplit' | tail -120 > $OUT/logcat.txt; log end
