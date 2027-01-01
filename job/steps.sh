export OUT; U="python3 ui.py"; DE=/data/user_de/0/$PKG
L=$OUT/log-$API.txt; say() { echo "[$(adb shell date '+%T' | tr -d '\r')] $*" | tee -a $L; }
DAY=3
alive() { [ "$(adb get-state 2>/dev/null | tr -d '\r')" = device ] || { say "LOST THE TEST PHONE"; exit 0; }; }
put() { alive # json of extra fields for the alarm
  DAY=$((DAY+1)); P=$(adb shell pidof $PKG | tr -d '\r'); [ -n "$P" ] && adb shell kill -9 $P; sleep 1
  echo "{\"alarms\":[{\"id\":1,\"label\":\"Work\",\"hour\":7,\"minute\":0,\"repeat\":{\"days\":[1,2,3,4,5,6,7]},\"stationName\":\"Test\",\"fadeSec\":0,\"tone\":6,\"skipHolidays\":false$1}],\"nextId\":2,\"swept\":true}" > a.json
  adb push a.json /data/local/tmp/a.json >/dev/null; adb shell "cat /data/local/tmp/a.json > $DE/files/alarms.json; rm -f $DE/files/alarms.json.bak; chown \$(stat -c %u:%g $DE/files) $DE/files/alarms.json; restorecon $DE/files/alarms.json"; }
clock() { adb shell date $(printf '01%02d%s2027.%s' $DAY $1 $2) >/dev/null; sleep 4; }   # HHMM SS: moving the clock makes the app set its alarms again
off() { adb shell svc power stayon false; adb shell input keyevent 223; sleep 3; say "   screen: $(adb shell dumpsys power | grep -m1 -oE 'mWakefulness=[A-Za-z]+') locked: $(adb shell dumpsys window | grep -m1 -oE 'isKeyguardShowing=[a-z]+|mDreamingLockscreen=[a-z]+|showing=[a-z]+')"; }
top() { adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | head -1 | grep -oE 'uk\.jj[^ }]*|com\.[^ }]*' | head -1; }
onring() { adb shell dumpsys activity activities | grep -E "topResumedActivity|mResumedActivity" | grep -q RingActivity; }
sounding() { adb shell dumpsys audio | grep -E 'USAGE_ALARM' | grep -c 'state:started'; }
watch() { # name, longest wait : did it sound, did the screen come up
  R=no; for i in $(seq 1 $(( $2 / 2 ))); do [ "$(adb shell dumpsys activity services $PKG | grep -c RingService)" -gt 0 ] && [ "$(sounding)" -gt 0 ] && break; sleep 2; done; sleep 5; onring && R=YES
  say "$1: sounding=$(sounding) RINGING SCREEN OPEN=$R top=$(top) $(adb shell dumpsys power | grep -m1 -oE 'mWakefulness=[A-Za-z]+')"; $U shot $1-$V; }
why() { adb logcat -d | grep -iE "NO_FSI|FSI_|suppressive|No FullScreen|FullScreen:|Launching full ?screen|fullScreenIntent|full screen intent" | cut -c1-240 | sort -u | head -5 >> $L; adb logcat -d | grep -c 'RingActivity.*BAL_BLOCK' | sed 's/^/   opened from the background and refused: /' >> $L; adb logcat -c; }
quit() { adb shell am startservice -n $PKG/.alarm.RingService -a stop >/dev/null 2>&1; sleep 2; }
end() { if onring; then $U tap Stop; sleep 2; say "   Stop tapped on the ringing screen: sounding=$(sounding)"; else quit; say "   no ringing screen to tap, stopped another way: sounding=$(sounding)"; fi; }
unlock() { adb shell input keyevent 224; sleep 1; adb shell wm dismiss-keyguard; sleep 1; [ -n "$PIN" ] && { adb shell input text $PIN; adb shell input keyevent 66; sleep 2; }; adb shell input keyevent 3; sleep 1; }
one() { V=$1; say "===== $V $(adb shell dumpsys package $PKG | grep -m1 -oE 'versionName=[0-9.]+') android $API, full screen allowed: $(adb shell cmd appops get $PKG USE_FULL_SCREEN_INTENT 2>/dev/null | tail -1 | tr -d '\r')"; adb logcat -c
 for S in $SET; do case $S in
  none) ;;
  diag) adb logcat -G 16M; say "heads up setting: $(adb shell settings get global heads_up_notifications_enabled) zen: $(adb shell settings get global zen_mode) provisioned: $(adb shell settings get global device_provisioned) setup: $(adb shell settings get secure user_setup_complete) perm: $(adb shell dumpsys package $PKG | grep -m2 USE_FULL | tr -d '\r' | tr '\n' ' ')"
   # a phone's own Clock app first, to see whether this test phone opens any alarm screen
   CK=$(adb shell pm list packages | grep -oE 'com\.(google\.)?android\.deskclock' | head -1); say "clock app: $CK"; unlock; adb shell pm grant $CK android.permission.POST_NOTIFICATIONS; adb shell am start -a android.intent.action.SET_TIMER --ei android.intent.extra.alarm.LENGTH 25 --ez android.intent.extra.alarm.SKIP_UI true | tail -1; sleep 3; adb shell input keyevent 3; off; sleep 30
   say "Clock timer, screen off: top=$(adb shell dumpsys activity activities | grep -E 'topResumedActivity' | head -1 | cut -c1-120) $(adb shell dumpsys power | grep -m1 -oE 'mWakefulness=[A-Za-z]+')"; $U shot clock-timer; adb shell am force-stop $CK; adb logcat -c
   for M in off busy; do unlock; put; clock 0659 15; [ $M = off ] && off; adb logcat -c; watch diag-$M 70; adb shell dumpsys notification --noredact > $OUT/notif-$M-$API.txt; adb logcat -d > $OUT/log-$M-$API.txt; adb shell dumpsys activity service com.android.systemui > $OUT/sysui-$M-$API.txt 2>/dev/null; $U text diag-$M; quit; done; gzip $OUT/log-*-$API.txt $OUT/sysui-*.txt;;
  lock) unlock; put; clock 0659 15; off; watch lock 70; why; end;;
  pin) unlock; adb shell locksettings set-pin 1234 >/dev/null; PIN=1234; put; clock 0659 15; off; watch pin 70; why; end;;
  busy) unlock; put; clock 0659 15; adb shell input keyevent 3; watch busy 70; $U text busy-$V; why; end;;
  sunrise) unlock; put ',"sunrise":true,"sunriseMin":10'; clock 0649 15; off; for i in $(seq 1 35); do onring && break; sleep 2; done; sleep 3; say "sunrise: SCREEN OPEN=$(onring && echo YES || echo no) top=$(top)"; $U shot sunrise-$V; $U text sunrise-$V; why; clock 0659 30; watch sunrise-then-ring 60; end;;
  snooze) unlock; put ',"snoozeMin":1'; clock 0659 15; off; watch snooze-first 70; $U tap Snooze; sleep 2; say "   snoozed: sounding=$(sounding)"; off; watch snooze-again 90; why; end;;
  check) unlock; put ',"wakeCheck":true,"wakeCheckMin":1'; clock 0659 15; off; watch check-ring 70; end; off; for i in $(seq 1 45); do onring && break; sleep 2; done; sleep 2; say "check: SCREEN OPEN=$(onring && echo YES || echo no) top=$(top)"; $U shot check-$V; $U text check-$V; why; $U tap "I'm up"; sleep 2; say "   after I'm up: sounding=$(sounding)";;
  swipe) unlock; put; clock 0659 15; off; watch swipe-first 70; adb shell input keyevent 3; sleep 1; adb shell input keyevent 223; sleep 12; say "   screen put off while ringing: sounding=$(sounding) $(adb shell dumpsys power | grep -m1 -oE 'mWakefulness=[A-Za-z]+')"; adb shell input keyevent 224; sleep 2; $U shot swipe-woken-$V; end;;
  reboot) unlock; adb shell locksettings set-pin 1234 >/dev/null 2>&1; PIN=1234; put; clock 0657 00; sleep 2; adb reboot; sleep 20; adb wait-for-device; for i in $(seq 1 90); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 2; done; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device; adb shell settings put global auto_time 0; clock 0640 00; sleep 6; quit; clock 0659 15; say "restarted, $(adb shell dumpsys user | grep -m1 -oE 'State: [A-Z_]+')"; off; adb logcat -c; watch reboot 80; why; end; say "   $(adb shell dumpsys user | grep -m1 -oE 'State: [A-Z_]+')"; unlock;;
 esac; done; }
adb shell settings put system time_12_24 24; adb shell settings put global auto_time 0; adb shell settings put global auto_time_zone 0; adb shell setprop persist.sys.timezone Europe/London; adb shell settings put secure immersive_mode_confirmations confirmed; adb shell settings put system screen_off_timeout 600000
start() { adb install -r $1 | tail -1; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS 2>/dev/null; adb shell am start -n $PKG/.ui.MainActivity >/dev/null; sleep 10; adb shell input keyevent 3; }
if [ -n "$BOTH" ]; then start old.apk; SET2="$SET"; SET="${OLDSET:-lock}"; one old; SET="$SET2"; unlock; start app.apk; one new; else start app.apk; one live; fi
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt; cat $L
