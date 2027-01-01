#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
KEEP=1; cd job; export OUT=../out; mkdir -p $OUT/shots $OUT/full; L=$OUT/log.txt; P=uk.jj.fakegps
T() { timeout 120 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API" >> $L
for k in window_animation_scale transition_animation_scale; do T shell settings put global $k 0; done
T shell settings put secure immersive_mode_confirmations confirmed; T shell settings put global hide_error_dialogs 1; T shell svc power stayon true; T shell input keyevent 82; [ -z "$KEEP" ] && { T shell wm size 1080x2340; T shell wm density 420; }
cat app.apk.part-* > app.apk; sha256sum app.apk >> $L
full() { T exec-out screencap -p 2>/dev/null | python3 -c "import sys;b=sys.stdin.buffer.read();i=b.find(b'\x89PNG');sys.stdout.buffer.write(b[max(i,0):])" > $OUT/full/$1.png; echo "  $(date +%T) picture $1" >> $L; }
U() { echo "# $*" >> $OUT/steps.txt; python3 ui.py "$@" >> $OUT/steps.txt 2>&1; local r=$?; [ $r -ne 0 ] && echo "  ?? $* (not found)" >> $L; return $r; }
start() { T shell am start -n $P/.MainActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER >/dev/null 2>&1; }
alive() { T shell pidof $P | tr -d '\r'; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|FATAL EXCEPTION|Input dispatching timed out.*$P" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  CRASH/ANR at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; for f in $(adb shell ls /data/anr 2>/dev/null </dev/null | tr -d "\r" | tail -3); do T shell "cat /data/anr/$f" | head -4000 | grep -A45 -E "^\"main\"|DefaultDispatcher" | head -260 >> $OUT/crash-$1.txt; done; T shell rm -rf "/data/anr/*"; else echo "  ok $1 pid=$(alive)" >> $L; fi; T logcat -d | grep -iE "mbgl|fakegps|FakeService|ActivityTaskManager: START|FATAL" | tail -60 >> $OUT/log-$1.txt; T logcat -c; T logcat -b crash -c; }
# what the system itself says each source last gave out, whoever asks
where() { echo "  == $1" >> $L; T shell dumpsys location > $OUT/loc-$1.txt; grep -aE "last (coarse )?location|last location=|Location\[" $OUT/loc-$1.txt | grep -aE "gps|network|fused|passive" | sort -u | head -8 | cut -c1-170 | sed 's/^/     /' >> $L; grep -aE "\[mock\]|mock provider|MockProvider|mocked" $OUT/loc-$1.txt | head -4 | cut -c1-120 | sed 's/^/     /' >> $L; }
T logcat -c; T logcat -b crash -c
adb emu geo fix -2.29010 53.48760 50 >/dev/null 2>&1
timeout 400 adb install app.apk >> $L 2>&1
timeout 200 adb install -g probe.apk >> $L 2>&1
probe() { echo "  -- another app, $1" >> $L; T shell am start -n uk.jj.probe/.Look --es tag $1 >/dev/null 2>&1; sleep ${2:-9}; T logcat -d -s PROBE:I | grep "PROBE" | grep " $1 " | sed 's/.*PROBE *: /     /' >> $L; }
home() { T shell input keyevent 3; sleep 1; }
C() { local a=$1; shift; R=$(T shell "am broadcast -n $P/.mock.CommandReceiver -a uk.jj.fakegps.$a $*" | tr -d '\r' | tail -1); echo "  command $a $(echo "$*" | sed "s/$KEY/KEY/"): $R" >> $L; }
note() { T shell dumpsys notification --noredact | grep -A30 "pkg=$P" | grep -E "android.title=|android.text=" | sed 's/^ */     note /' | sort -u | head -6 >> $L; }
top() { for i in 1 2 3 4; do python3 ui.py has '^Places$' >/dev/null 2>&1 && return; U tap '^Back$' || { sleep 3; python3 ui.py has '^Places$' >/dev/null 2>&1 && return; T shell input keyevent 4; }; sleep 1; done; }
till() { for i in $(seq 1 ${2:-15}); do python3 ui.py has "$1" >/dev/null 2>&1 && return 0; sleep 1; done; echo "  ?? waited for $1" >> $L; return 1; }
go() { for i in 1 2 3 4 5 6 7 8; do start; sleep 3; python3 ui.py has '^Places$|^Back$|is locked' >/dev/null 2>&1 && break; done; top; U tap "^$1\$"; sleep 2; }
die() { T shell "kill -9 \$(pidof $P)" >/dev/null 2>&1; sleep 1; }
wake() { T shell input keyevent 224; T shell wm dismiss-keyguard; T shell input keyevent 82; sleep 1; }
restart() { T shell appops write-settings; home; T shell sync; adb reboot </dev/null; sleep 20; for i in $(seq 1 90); do sleep 2; [ "$(adb shell getprop sys.boot_completed 2>/dev/null </dev/null | tr -d '\r')" = 1 ] && break; done; T root >/dev/null 2>&1; sleep 25; adb wait-for-device; wake; T shell settings put global hide_error_dialogs 1; T shell svc power stayon true; adb emu geo fix -2.29010 53.48760 50 >/dev/null 2>&1; echo "  back on at $(T shell date | tr -d '\r'): pid=$(alive)" >> $L; }
clockto() { T shell "date $1" > /dev/null; sleep 1; echo "  the clock says $(T shell date | tr -d '\r')" >> $L; }
T shell settings put global development_settings_enabled 1; T shell appops set $P android:mock_location allow; T shell pm grant $P android.permission.ACCESS_FINE_LOCATION; T shell pm grant $P android.permission.ACCESS_COARSE_LOCATION; [ "$API" -ge 33 ] && T shell pm grant $P android.permission.POST_NOTIFICATIONS; T shell dumpsys deviceidle whitelist +$P >/dev/null; T shell appops set $P SYSTEM_ALERT_WINDOW allow
begin() { start; sleep 8; U tap '^Get started'; sleep 2; U tap 'I understand my IP'; sleep 1; U tap '^Continue$'; sleep 2; U tap '^Set it up$'; sleep 3; full begin; U list; U seek '^Go to the map$' || T shell input keyevent 4; sleep 5; }
turn() { T shell settings put system accelerometer_rotation 0; T shell settings put system user_rotation $1; if [ "$API" -ge 31 ]; then T shell wm user-rotation lock $1; else T shell wm set-user-rotation lock $1; fi; sleep 3; echo "  turned: $(T shell dumpsys window displays | grep -oE ' cur=[0-9x]+' | sort -u | tr '\n' ' ')" >> $L; }
echo "  size $(T shell wm size | tr '\n' ' ') $(T shell wm density | tr '\n' ' ')" >> $L; T shell cmd device_state print-states >> $L 2>&1; T shell cmd device_state state >> $L 2>&1
T shell settings put global animator_duration_scale 0; begin; crash begin; full p0
pose() { adb emu posture $1 >> $L 2>&1; sleep 5; echo "  posture $1: $(T shell cmd device_state state | tr '\n' ' ' | cut -c1-160)" >> $L; T shell dumpsys activity activities | grep -m1 -oE 'WindowLayoutInfo[^}]*\}[^}]*\}' >> $L; }
U tap '^Start$'; sleep 3; pose 3; full p1-open; pose 2; full p2-half; U list; U tap '^Routes$'; sleep 1; U tap '^Plan a route$'; sleep 3; full p3-half-plan; U tap '^Back$'; U tap '^Settings$'; sleep 2; full p4-half-settings; U tap '^Map$'; sleep 2; turn 1; full p5-half-turned; U list; turn 0; pose 1; sleep 2; wake; full p55-just-shut; start; sleep 1; full p56-shut-1; sleep 2; full p57-shut-3; sleep 4; full p6-shut; U list; pose 3; sleep 2; full p7-open-again; U tap '^Settings$'; sleep 1; U tap '^Schedules$'; sleep 2; full p8-page; pose 1; wake; start; sleep 3; full p9-page-shut; pose 3; sleep 2; full p10-page-open; T shell settings put global animator_duration_scale 1; U tap "^Map$"; for k in 1 2 3; do pose 1; wake; start; sleep 2; full q$k-shut; sleep 3; full q$k-shut5; pose 3; full q$k-open; sleep 3; full q$k-open4; done; crash fold
pip3 install -q pillow >/dev/null 2>&1; python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/full/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1400,1400)); i.save('../out/shots/'+os.path.basename(f)[:-4]+'.jpg',quality=84); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
