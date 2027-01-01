#!/bin/bash
# What the second check found: Google's service restarting, the permission given late, chosen apps switched off while one is on, things opened again from the recent apps, a widget's timer, the phone's region
cd job; . ./lib.sh; . ./lib2.sh; [ -n "$OLD" ] && { T uninstall $P >/dev/null; timeout 400 adb install old.apk >> $L 2>&1; }
T shell dumpsys package $P | grep versionName >> $L
T shell appwidget grantbind --package uk.jj.probe --user 0 >/dev/null 2>&1; T shell settings put global development_settings_enabled 1; T shell appops set $P android:mock_location allow; [ "$API" -ge 33 ] && T shell pm grant $P android.permission.POST_NOTIFICATIONS; T shell dumpsys deviceidle whitelist +$P >/dev/null; T shell appops set $P GET_USAGE_STATS allow
begin; crash begin; full map
star() { U tap 'Search any place'; sleep 2; T shell input text "$1"; sleep 2; U tap "$2"; sleep 4; U tap 'Add to favourites'; sleep 1; }; star 'Kyoto' 'Japan'
go Settings; U tap '^Tasker and testing$'; sleep 2; U tap '^Accept commands'; sleep 2; KEY=$(python3 ui.py list | grep -oE " [A-Z2-9]{10}$" | head -1 | tr -d ' '); echo "  key has ${#KEY} letters" >> $L; top; U tap '^Map$'; sleep 2
echo "== no location permission, then given while it's on" >> $L
C START --es key $KEY --es lat 35.6595 --es lon 139.7006; sleep 6; probe none; home
T shell pm grant $P android.permission.ACCESS_FINE_LOCATION; T shell pm grant $P android.permission.ACCESS_COARSE_LOCATION; sleep 25; echo "  given now: pid=$(alive)" >> $L; probe given; home
echo "== Google's own service restarting" >> $L
for n in com.google.android.gms.persistent com.google.android.gms; do for q in $(T shell pidof $n | tr -d '\r'); do T shell kill -9 $q; done; done; sleep 35; echo "  its pids now: $(T shell pidof com.google.android.gms.persistent com.google.android.gms | tr -d '\r')" >> $L; probe restarted; home; sleep 15; probe restarted2; C STATUS --es key $KEY; crash google
echo "== the app's own test" >> $L
go Check; U tap '^Test it now$'; sleep 12; full check-test; python3 ui.py list | grep -iE "fake place|answer|away|real place|region" | cut -d' ' -f6- | sed 's/^/     /' >> $L; C STOP --es key $KEY
echo "== a timer on a widget" >> $L
T shell am start -n uk.jj.probe/.Home >/dev/null 2>&1; sleep 5; C START --es key $KEY --es lat 35.6595 --es lon 139.7006 --es minutes 5; sleep 6; full timer-1; echo "  now: $(python3 ui.py list | grep -oE 'Stops in.*' | sort -u | tr '\n' '|')" >> $L; sleep 130; full timer-2; echo "  two minutes on: $(python3 ui.py list | grep -oE 'Stops in.*' | sort -u | tr '\n' '|')" >> $L; C STOP --es key $KEY; home; crash widget
echo "== chosen apps switched off while one is on" >> $L
go Settings; U tap '^Start with chosen apps$'; sleep 2; U tap 'Start when a chosen app opens'; sleep 3; U tap '^Choose an app$'; sleep 4; U tap '^Search|^Find|^Choose an app$'; sleep 1; T shell input text Probe; sleep 2; U tap '^Probe$' 1; sleep 3; U tap '^Kyoto$'; sleep 3; full apps-chosen; U list; home; sleep 3
T shell am start -n uk.jj.probe/.Look --es tag opened >/dev/null 2>&1; sleep 7; C STATUS --es key $KEY; go Settings; U tap '^Start with chosen apps$'; sleep 2; C STATUS --es key $KEY; U tap '^Start when a chosen app opens'; sleep 3; echo "  switched off:" >> $L; C STATUS --es key $KEY; full apps-off
U tap '^Start when a chosen app opens'; sleep 3; home; T shell am start -n uk.jj.probe/.Look --es tag opened2 >/dev/null 2>&1; sleep 7; C STATUS --es key $KEY; go Settings; U tap '^Start with chosen apps$'; sleep 2; U tap '^Probe$'; sleep 2; U list; full apps-menu; U tap '^Remove$|^Take out'; sleep 3; echo "  taken out:" >> $L; C STATUS --es key $KEY; note; C STOP --es key $KEY; crash apps
echo "== opened again from the recent apps" >> $L
T shell "am start -n $P/.MainActivity -a android.intent.action.VIEW -d 'geo:0,0?q=48.85837,2.29448(Eiffel)'" >/dev/null 2>&1; sleep 6; echo "  shared: $(python3 ui.py list | grep -c Eiffel)" >> $L; full shared; go Places; U tap '^.*Kyoto$'; sleep 6; full kyoto; T shell am force-stop $P; sleep 1; T shell "am start -f 0x10100000 -n $P/.MainActivity -a android.intent.action.VIEW -d 'geo:0,0?q=48.85837,2.29448(Eiffel)'" >/dev/null 2>&1; sleep 9; full recents; echo "  from the recent apps (should be Kyoto): $(python3 ui.py list | grep -oE 'Eiffel|Kyoto' | sort -u | tr '\n' ' ')" >> $L; crash recents
echo "== a height in feet, kept" >> $L
go Settings; U seek '^Automatic, in'; sleep 1; T shell input text 1200; sleep 1; T shell input keyevent 4; sleep 1; U tap '^Map$'; sleep 1; U tap '^Settings$'; sleep 1; for i in $(seq 1 12); do python3 ui.py has '^[0-9]{2,5}$' >/dev/null 2>&1 && break; T shell input swipe 540 1500 540 1050 300; sleep 1; done; full height; echo "  it says: $(python3 ui.py list | grep -E 'EditText' | cut -c1-90)" >> $L
if [ "$API" -ge 33 ]; then echo "== the phone's region with another language picked" >> $L; go Check; T shell cmd locale set-app-locales $P --user 0 --locales fr; sleep 4; start; sleep 4; for i in 1 2 3; do T shell input swipe 540 1700 540 700 300; sleep 1; done; full region; echo "  $(python3 ui.py list | grep -iE 'région|region' | cut -d' ' -f6- | tr '\n' '|')" >> $L; crash region; fi
pip3 install -q pillow >/dev/null 2>&1; python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/full/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1400,1400)); i.save('../out/shots/'+os.path.basename(f)[:-4]+'.jpg',quality=84); os.remove(f)
    except Exception as e: print(e)
Q
