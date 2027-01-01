#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots $OUT/full; L=$OUT/log.txt; P=uk.jj.fakegps
T() { timeout 120 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API" >> $L
for k in window_animation_scale transition_animation_scale; do T shell settings put global $k 0; done
T shell settings put secure immersive_mode_confirmations confirmed; T shell settings put global hide_error_dialogs 1; T shell svc power stayon true; T shell input keyevent 82; T shell wm size 1080x2340; T shell wm density 420
cat app.apk.part-* > app.apk; sha256sum app.apk >> $L
full() { T exec-out screencap -p > $OUT/full/$1.png; echo "  $(date +%T) picture $1" >> $L; }
U() { echo "# $*" >> $OUT/steps.txt; python3 ui.py "$@" >> $OUT/steps.txt 2>&1; local r=$?; [ $r -ne 0 ] && echo "  ?? $* (not found)" >> $L; return $r; }
start() { T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
alive() { T shell pidof $P | tr -d '\r'; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|FATAL EXCEPTION|Input dispatching timed out.*$P" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  CRASH/ANR at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; for f in $(adb shell ls /data/anr 2>/dev/null </dev/null | tr -d "\r" | tail -3); do T shell "cat /data/anr/$f" | head -4000 | grep -A45 -E "^\"main\"|DefaultDispatcher" | head -260 >> $OUT/crash-$1.txt; done; T shell rm -rf "/data/anr/*"; else echo "  ok $1 pid=$(alive)" >> $L; fi; T logcat -d | grep -iE "mbgl|fakegps|FakeService|ActivityTaskManager: START|FATAL" | tail -60 >> $OUT/log-$1.txt; T logcat -c; T logcat -b crash -c; }
# what the system itself says each source last gave out, whoever asks
where() { echo "  == $1" >> $L; T shell dumpsys location > $OUT/loc-$1.txt; grep -aE "last (coarse )?location|last location=|Location\[" $OUT/loc-$1.txt | grep -aE "gps|network|fused|passive" | sort -u | head -8 | cut -c1-170 | sed 's/^/     /' >> $L; grep -aE "\[mock\]|mock provider|MockProvider|mocked" $OUT/loc-$1.txt | head -4 | cut -c1-120 | sed 's/^/     /' >> $L; }
T logcat -c; T logcat -b crash -c
adb emu geo fix -2.29010 53.48760 50 >/dev/null 2>&1
timeout 400 adb install old.apk >> $L 2>&1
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
echo "== first run" >> $L
start; for i in 1 2 3 4 5; do full a0-op$i; done; sleep 6; full a1-welcome; crash first
U tap '^Get started'; sleep 2; full a2-ip; U tap 'I understand my IP'; sleep 1; U tap '^Continue$'; sleep 2; full a3-before; U tap '^Set it up$'; sleep 2; full a4-setup; crash welcome
T shell settings put global development_settings_enabled 1; sleep 2; full a5-dev-on
U tap '^Open Developer options$'; sleep 6; full a6-dev; U tap '^Select mock location app'; sleep 3; full a7-pick; U tap '^Fake GPS$'; sleep 2; T shell appops get $P android:mock_location >> $L
for i in 1 2 3; do T shell dumpsys window | grep -q "mCurrentFocus.*$P" && break; T shell input keyevent 4; sleep 2; done; sleep 2
T shell appops get $P android:mock_location | grep -q "allow" || { echo "  ** allowed by hand" >> $L; T shell appops set $P android:mock_location allow; sleep 2; }
U seek '^Allow location$'; sleep 3; full a9-perm; U tap 'While using the app'; sleep 2; if [ "$API" -ge 33 ]; then U seek '^Allow notifications$'; sleep 2; U tap '^Allow$'; sleep 2; fi; U seek '^Allow$'; sleep 2; full a9-awake; U tap '^Allow$'; sleep 2; full b0-ready; U seek '^Go to the map$' || T shell input keyevent 4; sleep 6; full b1-map; U list; crash setup
where real-before; probe real
watch() { echo "  -- another app listening, $1" >> $L; T shell am start -n uk.jj.probe/.Look --es tag $1 --ei watch ${2:-6} >/dev/null 2>&1; sleep ${2:-6}; sleep 1; T logcat -d -s PROBE:I | grep " $1 " | sed 's/.*PROBE *: /     /' | tail -${3:-10} >> $L; }
start; sleep 3

echo "== places, on the old version" >> $L
star() { U tap 'Search any place'; sleep 2; T shell input text "$1"; sleep 2; U tap "$2"; sleep 4; U tap 'Add to favourites'; sleep 1; }
star 'M5%s4WT' 'England'; star 'M1%s2PZ' 'England'; star 'Kyoto' 'Japan'
U tap '^Start$'; sleep 3; full c0-old-on; home; note
echo "== the update goes on while it's running" >> $L
timeout 400 adb install -r app.apk >> $L 2>&1; sleep 9; T shell dumpsys package $P | grep versionName >> $L; echo "  running after the update without being opened: pid=$(alive)" >> $L; note; probe after-update
start; sleep 5; full c1-new; U list; crash update
echo "== commands" >> $L
U tap '^Settings$'; sleep 2; full d0-settings; U tap '^Tasker and testing$'; sleep 2; U tap '^Accept commands'; sleep 2; full d1-commands; KEY=$(python3 ui.py list | grep -oE " [A-Z2-9]{10}$" | head -1 | tr -d ' '); echo "  key has ${#KEY} letters" >> $L
home; C STATUS --es key WRONG; C STATUS --es key $KEY; C START --es key $KEY --es lat 51.5014 --es lon -0.1419; sleep 2; probe commanded; C STATUS --es key $KEY; C START --es key $KEY --es place "'SW1A 1AA'" --es minutes 30; C START --es key $KEY --es place Salford --es height 250; sleep 2; note; C PAUSE --es key $KEY; C STOP --es key $KEY; sleep 5; C STATUS --es key $KEY; die; echo "  closed: pid=$(alive)" >> $L; C START --es key $KEY --es place Kyoto; sleep 3; C STATUS --es key $KEY; C STOP --es key $KEY; sleep 3; crash commands
echo "== the widgets, on a home screen" >> $L
T shell appwidget grantbind --package uk.jj.probe --user 0 >> $L 2>&1; T shell am start -n uk.jj.probe/.Home >/dev/null 2>&1; sleep 7; full e0-widgets; T logcat -d -s PROBE:I | grep widget | sed 's/.*PROBE *: /     /' >> $L; U list
U tap '^Start$'; sleep 4; full e1-widget-start; C STATUS --es key $KEY; U tap '^M1 2PZ$'; sleep 4; full e2-widget-row; C STATUS --es key $KEY; U tap '^Stop$'; sleep 4; full e3-widget-stop; C STATUS --es key $KEY
T shell cmd uimode night yes; sleep 4; full e4-widgets-night; T shell cmd uimode night no; sleep 2; crash widgets
echo "== a schedule" >> $L
go Settings; U tap '^Schedules$'; sleep 2; U tap '^New schedule$'; sleep 2; U tap 'Choose a place or route'; sleep 2; full f0-goal; U tap 'M1 2PZ'; sleep 1; U tap '^Every day$'; sleep 1; full f1-edit; U list; U seek '^Save$'; sleep 2; full f2-saved; U list
T shell dumpsys alarm | grep -A4 "$P" | grep -E "RTC|type=|window=|exactAllowReason|policyWhenElapsed" | head -4 | cut -c1-200 | sed 's/^/     /' >> $L
T shell settings put global auto_time 0; D=$(T shell date +%m%d | tr -d '\r'); Y=$(T shell date +%Y | tr -d '\r'); home; die; T shell svc power stayon false; T shell input keyevent 223; sleep 2; clockto ${D}0859$Y.35; T shell dumpsys deviceidle force-idle >> $L; echo "  asleep and closed: pid=$(alive)" >> $L; sleep 45; echo "  after nine: pid=$(alive) $(T shell date +%T | tr -d '\r')" >> $L; note; T shell dumpsys deviceidle unforce >/dev/null; wake; T shell svc power stayon true; C STATUS --es key $KEY; probe scheduled; where scheduled; go Map; sleep 4; full f3-map; home
clockto ${D}1659$Y.40; sleep 35; C STATUS --es key $KEY; note; probe schedule-over; where schedule-over; crash schedule
echo "== restarting the phone in the middle of it" >> $L
clockto ${D}1100$Y.00; sleep 6; C STATUS --es key $KEY; restart; note; C STATUS --es key $KEY; clockto ${D}1130$Y.00; sleep 9; echo "  clock put inside the schedule: pid=$(alive)" >> $L; C STATUS --es key $KEY; note; C STOP --es key $KEY; sleep 2; clockto ${D}1140$Y.00; sleep 5; echo "  after Stop it should stay off:" >> $L; C STATUS --es key $KEY; crash restart
echo "== starting with a chosen app" >> $L
T shell "date $(date -u +%m%d%H%M%Y.%S)" >/dev/null; T shell settings put global auto_time 1; sleep 3; echo "  the clock is put right: $(T shell date | tr -d '\r')" >> $L; T logcat -c
go Settings; U tap '^Schedules$'; sleep 2; U tap '^M1 2PZ$' ; sleep 1; U seek '^Remove$'; sleep 2; full g00-removed; top; U tap '^Settings$'; sleep 1; U tap '^Start with chosen apps$'; sleep 2; U tap 'Start when a chosen app opens'; sleep 2; full g0-ask; U tap '^Open Usage access$'; sleep 4; full g1-android; U tap 'Permit (access to app )?usage|^Allow usage'; sleep 6; full g2-back; T shell dumpsys window | grep mCurrentFocus | cut -c1-110 >> $L; T shell appops get $P GET_USAGE_STATS >> $L; T shell appops get $P GET_USAGE_STATS | grep -q allow || { echo "  ** allowed by hand" >> $L; T shell appops set $P GET_USAGE_STATS allow; }
start; sleep 3; python3 ui.py has '^Choose an app$' >/dev/null 2>&1 || { U tap 'Start when a chosen app opens'; sleep 2; }; U tap '^Choose an app$'; sleep 4; full g3-apps; U list; U tap '^Search|^Find|^Choose an app$'; sleep 1; T shell input text Probe; sleep 2; U list; U tap '^Probe$' 1; sleep 3; full g35-picked; U list; U tap '^Kyoto$'; sleep 3; full g4-chosen; U tap '^Stop straight away$'; sleep 1; U list; home; sleep 3; note; C STATUS --es key $KEY
T shell am start -n uk.jj.probe/.Look --es tag opened --ei watch 7 >/dev/null 2>&1; sleep 8; echo "  -- the chosen app, from the moment it opens" >> $L; T logcat -d -s PROBE:I | grep " opened " | sed 's/.*PROBE *: /     /' | grep gps | head -7 >> $L; C STATUS --es key $KEY; where app-open; note; T shell input keyevent 223; sleep 12; wake; T shell am start -n uk.jj.probe/.Look --es tag x >/dev/null 2>&1; sleep 2; echo "  after the screen was off for 12 seconds:" >> $L; C STATUS --es key $KEY; home; sleep 11; echo "  after leaving it:" >> $L; C STATUS --es key $KEY; note; adb emu geo fix -2.29010 53.48760 50 >/dev/null 2>&1; where app-left; home; sleep 11
T shell dumpsys usagestats | head -1 >/dev/null; T shell dumpsys cpuinfo | grep $P | head -2 >> $L; restart; note; T shell am start -n uk.jj.probe/.Look --es tag again --ei watch 7 >/dev/null 2>&1; sleep 9; echo "  -- the chosen app, after a restart" >> $L; T logcat -d -s PROBE:I | grep " again " | sed 's/.*PROBE *: /     /' | grep gps | head -5 >> $L; C STATUS --es key $KEY; home; go Settings; U tap '^Start with chosen apps$'; sleep 2; full g5-page; U list; U tap '^Start when a chosen app opens'; sleep 2; note; crash apps
echo "== the lock" >> $L
go Settings; U seek '^App lock$'; sleep 2; full h0-lock; U tap '^A PIN just for this app$'; sleep 2; for n in 2 5 8 0; do U tap "^$n\$"; done; full h1-pin; U tap '^Next$'; sleep 1; for n in 2 5 8 0; do U tap "^$n\$"; done; sleep 3; full h2-on; U tap '^Straight away$'; sleep 1; home; sleep 2; T shell input keyevent 187; sleep 3; full h3-recents; home; start; sleep 3; full h4-locked; U list; for n in 1 1 1 1; do U tap "^$n\$"; done; sleep 3; full h5-wrong; for n in 2 5 8 0; do U tap "^$n\$"; done; sleep 3; full h6-in
C START --es key $KEY --es place Kyoto; sleep 2; T shell am start -n uk.jj.probe/.Home >/dev/null 2>&1; sleep 6; full h7-widgets-private; note; U tap '^Stop$'; sleep 3; C STATUS --es key $KEY; U tap '^Open Fake GPS$|^Start$|^Open$'; sleep 4; full h8-widget-opens-lock; for n in 2 5 8 0; do U tap "^$n\$"; done; sleep 3
T shell locksettings set-pin 1379 >> $L; sleep 1; U list; U tap "phone's own lock"; sleep 3; full h9-android-lock; T shell input text 1379; T shell input keyevent 66; sleep 4; full i0-phone-lock; home; sleep 2; start; sleep 5; full i1-asks; T shell input text 1379; T shell input keyevent 66; sleep 4; full i2-in; U tap '^No lock$'; sleep 1; T shell locksettings clear --old 1379 >> $L; crash lock
echo "== backup" >> $L
go Settings; U seek '^Backup$'; sleep 2; full j0-backup; U list; U tap '^Save a backup$'; sleep 2; U tap '^Password$'; T shell input text 'blue%sduck%spond'; U tap '^The same again$'; T shell input text 'blue%sduck%spond'; sleep 1; full j1-password; U tap '^Save the file$'; sleep 6; full j2-picker; U list; U tap '^SAVE$|^Save$'; sleep 5; full j3-saved; T shell "ls -la /sdcard/Download /sdcard/Documents 2>/dev/null | grep fakegps" >> $L
go Places; U tap 'Edit Kyoto'; sleep 2; U seek '^Remove$'; sleep 2; full j4-removed; U tap '^Settings$'; sleep 1; U seek '^Backup$'; sleep 2; U tap '^Choose a backup$'; sleep 5; full j5-open; U list; U tap '^Fake GPS backup'; sleep 4; python3 ui.py has '^Open the backup$' >/dev/null 2>&1 || { T shell input keyevent 20; T shell input keyevent 20; T shell input keyevent 66; sleep 3; }; full j55-password; U tap '^Password$'; T shell input text 'wrong'; U tap '^Open$'; till "isn't the right|wrong|doesn't open|didn't open|not the password" 25; full j6-wrong; U tap '^Password$'; for i in 1 2 3 4 5; do T shell input keyevent 67; done; T shell input text 'blue%sduck%spond'; U tap '^Open$'; till "^Add to what's here$" 30; full j7-inside; U tap "^Add to what's here$"; sleep 2; full j8-back; go Places; full j9-places; U list; crash backup
echo "== as a Tasker plugin" >> $L
T shell am start -n uk.jj.probe/.Ask >/dev/null 2>&1; sleep 5; full k0-plugin; U tap 'Choose a place or route'; sleep 2; U tap 'M5 4WT'; sleep 1; full k1-plugin; U seek '^Save$'; sleep 5; T logcat -d -s PROBE:I | grep plugin | sed 's/.*PROBE *: /     /' >> $L; C STATUS --es key $KEY; C STOP --es key $KEY; crash plugin
echo "== a route and the joystick still work" >> $L
go Routes; U tap '^Plan a route$'; sleep 3; U tap 'Find a place to add'; sleep 2; T shell input text 'M5%s4WT'; sleep 2; U tap 'England' ; sleep 3; U tap 'Find a place to add'; sleep 2; T shell input text 'M1%s2PZ'; sleep 2; U tap 'England'; sleep 9; U tap '^Drive$'; sleep 7; U tap '^Save$'; sleep 2; U tap '^Save$' 1 || U tap '^Save$'; sleep 3; full l0-routes; U list; home; C ROUTE --es key $KEY --es name "'M5 4WT to M1 2PZ'"; sleep 9; C STATUS --es key $KEY; T shell am start -n uk.jj.probe/.Home >/dev/null 2>&1; sleep 5; full l1-widget-route; U tap '^Pause$'; sleep 3; C STATUS --es key $KEY; U tap '^Carry on$'; sleep 2; C STATUS --es key $KEY; full l2-widget-route; C STOP --es key $KEY
T shell appops set $P SYSTEM_ALERT_WINDOW allow; go Map; U tap '^Joystick$'; sleep 2; U tap '^Show the joystick$|^Start here and show it$'; sleep 3; full l3-stick; T shell dumpsys window windows | grep -c "Fake GPS joystick" | sed 's/^/  joystick windows: /' >> $L; where stick-before; T shell dumpsys window windows > $OUT/windows.txt; X=$(python3 - <<'Q'
import re
t=open('../out/windows.txt',errors='replace').read(); i=[m.start() for m in re.finditer('Window #[0-9]+ Window[^\n]*Fake GPS joystick',t)]
g=[list(map(int,m)) for m in re.findall(r'\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]',t[i[0]:i[0]+6000])] if i else []
g=[x for x in g if 200<x[2]-x[0]<800 and 200<x[3]-x[1]<1200]; print(*(g[0] if g else []))
Q
); echo "  joystick at $X" >> $L; set -- $X; [ -n "$4" ] && { CX=$((($1+$3)/2)); CY=$((($2+$4)/2)); T shell input swipe $CX $CY $CX $((CY-160)) 9000; }; sleep 2; full l4-stick; where stick-after; W=1 U tap 'Close the joystick'; U tap '^Stop$'; sleep 2; crash routes
echo "== the map comes and goes" >> $L
start; sleep 3; go Map; sleep 3; full r0-map
U tap '^Settings$'; sleep 2; U tap '^Map$'; full r1-back-at-once; sleep 2; full r2-back
U tap 'Search any place'; sleep 2; T shell input text 'Paris'; sleep 2; U tap 'France'; sleep 7; full r3-paris
U tap '^Places$'; sleep 1; U tap '^Map$'; sleep 2; full r4-paris-back
U tap '^Routes$'; sleep 1; U tap '^Plan a route$'; sleep 3; full r5-plan; U tap '^Back$'; sleep 1; U tap '^Map$'; sleep 2; full r6-map
home; sleep 3; start; sleep 3; full r7-after-home
U tap '^Zoom in$'; sleep 2; U tap '^Zoom in$'; sleep 3; full r8-zoomed
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do T shell input tap 960 2230; sleep 0.4; T shell input tap 120 2230; sleep 0.4; done; sleep 2; full r9-many; U tap '^Zoom out$'; sleep 3; full r10-out; U tap '^Routes$'; sleep 1; U tap '^Plan a route$'; sleep 3; U list; full r105-plan-again; U tap '^Back$'; sleep 1; U tap '^Map$'; sleep 2
T shell settings put system accelerometer_rotation 0; if [ "$API" -ge 31 ]; then T shell wm user-rotation lock 1; else T shell wm set-user-rotation lock 1; fi; sleep 4; full r11-side; if [ "$API" -ge 31 ]; then T shell wm user-rotation lock 0; else T shell wm set-user-rotation lock 0; fi; sleep 4; full r12-up
T shell cmd uimode night yes; sleep 5; full r13-night; T shell cmd uimode night no; sleep 3; crash mapback
T shell input keyevent 4; sleep 2; echo "  closed with Back: pid=$(alive)" >> $L; start; sleep 9; full r14-opened-again; crash reopened
start; sleep 3
echo "== sideways, and every new page" >> $L
turn() { T shell settings put system accelerometer_rotation 0; T shell settings put system user_rotation $1; if [ "$API" -ge 31 ]; then T shell wm user-rotation lock $1; else T shell wm set-user-rotation lock $1; fi; sleep 3; echo "  turned: $(T shell dumpsys window displays | grep -oE 'mCurrentRotation=[A-Z_0-9]+|mRotation=[A-Z_0-9]+| cur=[0-9x]+' | sort -u | tr '\n' ' ')" >> $L; }
# monkey turns the phone back upright, so the app is opened another way from here on
start() { T shell am start -n $P/.MainActivity -a android.intent.action.MAIN -c android.intent.category.LAUNCHER >/dev/null 2>&1; }
start; sleep 3; turn 1; full m-map; go Settings; full m-settings; for q in 'Schedules' 'Start with chosen apps' 'Tasker and testing' 'Home Screen widgets' 'App lock' 'Backup'; do U seek "^$q\$"; sleep 2; full m-$(echo $q | tr -d ' '); top; U tap '^Settings$'; sleep 1; done; go Places; full m-places; go Map; full m-map2; turn 0; crash sideways
for k in 11 47; do T shell am force-stop $P; start; sleep 9; timeout 300 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --pct-majornav 0 --pct-touch 70 --throttle 120 -s $k -v 1500 > $OUT/monkey$k.txt 2>&1; tail -2 $OUT/monkey$k.txt | tr '\n' ' ' >> $L; echo >> $L; T shell cmd statusbar collapse; full z$k-monkey; T shell dumpsys activity exit-info $P | grep -E 'reason=|timestamp' | head -4 | cut -c1-200 | sed 's/^/     /' >> $L; crash monkey$k; done
T shell dumpsys package $P | grep -E "android.permission" | sort -u > $OUT/perms.txt; T shell dumpsys meminfo $P | grep -E "TOTAL|Graphics|Native Heap" | head -4 >> $L
pip3 install -q pillow >/dev/null 2>&1; python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/full/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1400,1400)); i.save('../out/shots/'+os.path.basename(f)[:-4]+'.jpg',quality=84); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
