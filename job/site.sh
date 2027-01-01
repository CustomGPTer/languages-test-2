#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots $OUT/full; L=$OUT/log.txt; P=uk.jj.fakegps
T() { timeout 120 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API" >> $L
for k in window_animation_scale transition_animation_scale; do T shell settings put global $k 0; done
T shell settings put secure immersive_mode_confirmations confirmed; T shell settings put global hide_error_dialogs 1; T shell svc power stayon true; T shell input keyevent 82; [ -z "$KEEP" ] && { T shell wm size 1080x2340; T shell wm density 420; }
cat app.apk.part-* > app.apk; sha256sum app.apk >> $L
full() { T exec-out screencap -p > $OUT/full/$1.png; echo "  $(date +%T) picture $1" >> $L; }
U() { echo "# $*" >> $OUT/steps.txt; python3 ui.py "$@" >> $OUT/steps.txt 2>&1; local r=$?; [ $r -ne 0 ] && echo "  ?? $* (not found)" >> $L; return $r; }
start() { T shell am start -n $P/.MainActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER >/dev/null 2>&1; }
alive() { T shell pidof $P | tr -d '\r'; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|FATAL EXCEPTION|Input dispatching timed out.*$P" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  CRASH/ANR at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; for f in $(adb shell ls /data/anr 2>/dev/null </dev/null | tr -d "\r" | tail -3); do T shell "cat /data/anr/$f" | head -4000 | grep -A45 -E "^\"main\"|DefaultDispatcher" | head -260 >> $OUT/crash-$1.txt; done; T shell rm -rf "/data/anr/*"; else echo "  ok $1 pid=$(alive)" >> $L; fi; T logcat -d | grep -iE "mbgl|fakegps|FakeService|ActivityTaskManager: START|FATAL" | tail -60 >> $OUT/log-$1.txt; T logcat -c; T logcat -b crash -c; }
# what the system itself says each source last gave out, whoever asks
where() { echo "  == $1" >> $L; T shell dumpsys location > $OUT/loc-$1.txt; grep -aE "last (coarse )?location|last location=|Location\[" $OUT/loc-$1.txt | grep -aE "gps|network|fused|passive" | sort -u | head -8 | cut -c1-170 | sed 's/^/     /' >> $L; grep -aE "\[mock\]|mock provider|MockProvider|mocked" $OUT/loc-$1.txt | head -4 | cut -c1-120 | sed 's/^/     /' >> $L; }
T logcat -c; T logcat -b crash -c
adb emu geo fix -0.14189 51.50140 50 >/dev/null 2>&1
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
restart() { T shell appops write-settings; home; T shell sync; adb reboot </dev/null; sleep 20; for i in $(seq 1 90); do sleep 2; [ "$(adb shell getprop sys.boot_completed 2>/dev/null </dev/null | tr -d '\r')" = 1 ] && break; done; T root >/dev/null 2>&1; sleep 25; adb wait-for-device; wake; T shell settings put global hide_error_dialogs 1; T shell svc power stayon true; adb emu geo fix -0.14189 51.50140 50 >/dev/null 2>&1; echo "  back on at $(T shell date | tr -d '\r'): pid=$(alive)" >> $L; }
clockto() { T shell "date $1" > /dev/null; sleep 1; echo "  the clock says $(T shell date | tr -d '\r')" >> $L; }
T shell appwidget grantbind --package uk.jj.probe --user 0 >/dev/null 2>&1; T shell settings put global development_settings_enabled 1; T shell appops set $P android:mock_location allow; T shell pm grant $P android.permission.ACCESS_FINE_LOCATION; T shell pm grant $P android.permission.ACCESS_COARSE_LOCATION; [ "$API" -ge 33 ] && T shell pm grant $P android.permission.POST_NOTIFICATIONS; T shell dumpsys deviceidle whitelist +$P >/dev/null; T shell appops set $P SYSTEM_ALERT_WINDOW allow
begin() { start; sleep 8; U tap '^Get started'; sleep 2; U tap 'I understand my IP'; sleep 1; U tap '^Continue$'; sleep 2; U tap '^Set it up$'; sleep 3; full begin; U list; U seek '^Go to the map$' || T shell input keyevent 4; sleep 5; }
turn() { T shell settings put system accelerometer_rotation 0; T shell settings put system user_rotation $1; if [ "$API" -ge 31 ]; then T shell wm user-rotation lock $1; else T shell wm set-user-rotation lock $1; fi; sleep 3; echo "  turned: $(T shell dumpsys window displays | grep -oE ' cur=[0-9x]+' | sort -u | tr '\n' ' ')" >> $L; }
demo() { T shell settings put global sysui_demo_allowed 1; D='am broadcast -a com.android.systemui.demo -e command'; T shell "$D enter; $D clock -e hhmm 0941; $D battery -e level 100 -e plugged false; $D network -e wifi show -e level 4 -e fully true; $D network -e mobile show -e datatype none -e level 4; $D notifications -e visible false; $D status -e location hide" >/dev/null 2>&1; }
demo; for k in 0 1 2 3 4; do T shell am force-stop $P; T shell pm clear $P >/dev/null; T shell appops set $P android:mock_location allow; T shell am start -n $P/.MainActivity >/dev/null 2>&1; sleep $(python3 -c "print(2.4+$k*.7)"); full op$k; done
T shell appops set $P android:mock_location allow; T shell pm grant $P android.permission.ACCESS_FINE_LOCATION; T shell pm grant $P android.permission.ACCESS_COARSE_LOCATION; T shell pm grant $P android.permission.POST_NOTIFICATIONS; T shell appops set $P SYSTEM_ALERT_WINDOW allow; T shell appops set $P GET_USAGE_STATS allow
T shell cmd uimode night yes; T shell am force-stop $P; start; sleep 8; full s00-welcome; U tap '^Get started'; sleep 2; U tap 'I understand my IP'; sleep 1; full s01-ip; U tap '^Continue$'; sleep 2; full s02-before; U tap '^Set it up$'; sleep 3; full s03-setup; U seek '^Go to the map$'; sleep 7; full s04-map
find() { python3 ui.py has "$3" >/dev/null 2>&1 || U tap '^Back$'; sleep 1; U tap "$3"; sleep 2; python3 ui.py has '^Clear$' >/dev/null 2>&1 && U tap '^Clear$'; T shell input text "$1"; sleep 2; U tap 'Search for streets and addresses'; sleep 7; U list; U tap "$2"; sleep 6; }
find 'Eiffel%sTower' 'France$' 'Search any place'; U tap 'Add to favourites'; sleep 3; full s05-eiffel
find 'Times%sSquare%sNew%sYork' 'United States$' 'Search any place'; U tap 'Add to favourites'; sleep 3; full s06-times
find 'Sydney%sOpera%sHouse' 'Australia$' 'Search any place'; U tap 'Add to favourites'; sleep 3; full s07-sydney
find 'Shibuya%sCrossing' 'Japan$' 'Search any place'; U tap 'Add to favourites'; sleep 3; full s08-shibuya
find 'Eiffel%sTower' 'France$' 'Search any place'; U tap '^Zoom in$'; sleep 3; U tap '^Start$'; sleep 5; demo; full s09-on; U tap '^Check$'; sleep 2; U tap '^Test it now$'; sleep 9; full s10-check; T shell input swipe 540 1700 540 700 400; sleep 2; full s11-check2
U tap '^Places$'; sleep 2; full s12-places; U tap 'Edit '; sleep 2; full s13-edit; T shell input keyevent 4; sleep 1
U tap '^Map$'; sleep 1; U tap '^Stop$'; sleep 3; U tap '^Routes$'; sleep 2; full s14-routes; U tap '^Plan a route$'; sleep 3; find 'Tower%sof%sLondon' 'United Kingdom$' 'Find a place to add'; find 'Buckingham%sPalace' 'United Kingdom$' 'Find a place to add'; sleep 9; U tap '^See all of it$'; sleep 3; full s15-plan; U tap '^Cycle$'; sleep 7; full s16-plan-cycle; U tap '^Save$'; sleep 2; full s17-name; U tap '^Save$' 1 || U tap '^Save$'; sleep 3; full s18-routes; U list; U tap '^Start Tower|^Start .*Palace'; sleep 4; U tap '^Map$'; sleep 40; demo; full s19-moving; home; T shell cmd statusbar expand-notifications; sleep 3; full s20-shade; T shell cmd statusbar collapse; sleep 1
start; sleep 3; U tap '^Joystick$'; sleep 2; full s21-stick-page; U tap '^Show the joystick$|^Start here and show it$'; sleep 4; full s22-stick; W=1 U tap 'Close the joystick'; sleep 1; U tap '^Stop$'; sleep 3
U tap '^Settings$'; sleep 2; full s23-settings; U tap '^Schedules$'; sleep 2; for x in 'Eiffel Tower' 'Times Square'; do U tap '^New schedule$'; sleep 2; U tap 'Choose a place or route'; sleep 2; U tap "^$x"; sleep 1; U tap '^Weekdays$'; sleep 1; full s24-edit; U seek '^Save$'; sleep 2; done; full s25-schedules; top; U tap '^Settings$'; sleep 1; U tap '^Start with chosen apps$'; sleep 2; U tap 'Start when a chosen app opens'; sleep 2; for x in Calendar Camera Clock; do U tap '^Choose an app$|^Add another app$'; sleep 3; U tap "^$x\$"; sleep 2; U tap 'Eiffel Tower|Sydney Opera'; sleep 2; done; full s26-apps; U tap 'Start when a chosen app opens'; top; U tap '^Settings$'; sleep 1; U tap '^Home Screen widgets$'; sleep 2; full s27-widgets; top
U tap '^Settings$'; sleep 1; U tap '^Tasker and testing$'; sleep 2; full s28-commands; top; U tap '^Settings$'; sleep 1; U seek '^App lock$'; sleep 2; full s29-lock; top; U tap '^Settings$'; sleep 1; U seek '^Language$'; sleep 2; full s30-language; T shell input keyevent 4; sleep 1
T shell am start -n uk.jj.probe/.Home >/dev/null 2>&1; sleep 6; full s31-home
start; sleep 2; U tap '^Settings$'; sleep 1; for c in 1 2 3 4 5 6; do T shell input swipe 540 900 540 1900 200; done; U seek '^Light$'; sleep 2; full s32-light-settings; U tap '^Map$'; sleep 6; full s33-light-map; U tap '^Start$'; sleep 5; full s34-light-on; U tap '^Places$'; sleep 2; full s35-light-places; U tap '^Map$'; sleep 1; U tap '^Stop$'; U tap '^Settings$'; sleep 1; U seek '^Dark$'; sleep 2
T shell wm size 2560x1600; T shell wm density 320; sleep 5; start; sleep 3; demo; U tap '^Map$'; sleep 6; U tap '^Start$'; sleep 5; full s40-tablet-on; U tap '^Routes$'; sleep 2; U tap '^Plan a route$'; sleep 3; find 'Tower%sof%sLondon' 'United Kingdom$' 'Find a place to add'; find 'Buckingham%sPalace' 'United Kingdom$' 'Find a place to add'; sleep 9; U tap '^See all of it$'; sleep 3; full s41-tablet-plan; T shell input keyevent 4; sleep 1; U tap '^Leave$'; sleep 1; U tap '^Check$'; sleep 2; U tap '^Test it now$'; sleep 9; full s42-tablet-check; crash site
pip3 install -q pillow >/dev/null 2>&1; python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/full/*.png'):
    try: i=Image.open(f).convert('RGB'); i.save('../out/shots/'+os.path.basename(f)[:-4]+'.webp',quality=94); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
