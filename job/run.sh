#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; REAL=$(which adb); adb() { timeout ${T:-60} $REAL "$@" </dev/null; }
API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); mkdir -p out; O=out; P=uk.jj.towerdefensetv; cat job/old.apk.part-* > old.apk; cat job/new.apk.part-* > new.apk; adb logcat -G 16M; adb shell settings put global hide_error_dialogs 1; adb shell svc power stayon true; sleep 10
note() { echo "$(date +%T) $*" | tee -a $O/notes.txt; }
shot() { adb exec-out screencap -p > $O/$1.png; note "picture $1"; }
k() { for x in "$@"; do adb shell input keyevent $x; sleep .9; done; }
hold() { adb shell input keyevent --longpress 23; sleep 1.2; }
ver() { adb shell dumpsys package $P | grep -E "versionName|versionCode|firstInstall" | tr -d '\r' | tr -s ' ' | tr '\n' ' '; }
open() { adb shell am start -n $P/.MainActivity >/dev/null; }
bad() { if adb logcat -d | grep -E "FATAL EXCEPTION|ANR in $P" | head -3 | grep .; then note "FAULT at $1"; adb logcat -d | grep -A25 "FATAL EXCEPTION" | head -60 >> $O/faults.txt; else note "ok $1 pid $(adb shell pidof $P | tr -d '\r')"; fi; adb logcat -c; }
sha256sum old.apk new.apk | tee -a $O/notes.txt; adb logcat -c
note "== 1.0.1 with a game left, then the new one over it"; note "$(T=400 adb install -r old.apk | tail -1) $(ver)"; open; sleep 36; shot a0-old-home; k 23; sleep 5; k 23; sleep 5; k 23; sleep 14; k 23; sleep 1; k 23; sleep 1; shot a1-old-built; hold; shot a2-old-orders; k 23; sleep 9; shot a3-old-wave; k 3; sleep 4; adb shell am force-stop $P; bad old
note "$(T=400 adb install -r new.apk | tail -1) $(ver)"; open; sleep 36; shot b0-home; k 23; sleep 14; shot b1-carried-on; k 4; sleep 2; shot b2-paused; k 4; sleep 2; bad upgrade; adb shell am force-stop $P
note "== new, from nothing: the lesson with the remote"; adb uninstall $P >/dev/null; note "$(T=400 adb install new.apk | tail -1) $(ver)"; open; sleep 12; shot c0-opening; sleep 26; shot c1-home; k 23; sleep 5; shot c2-map; k 23; sleep 5; shot c3-level; k 23; sleep 9; shot c4-build
k 23; sleep 1; shot c5-ring; k 23; sleep 2; shot c6-beside; k 20; sleep 1; shot c7-moved; k 23; sleep 1; k 22; shot c8-ring; k 23; sleep 2; shot c9-start; hold; shot d0-orders; k 23; sleep 5; shot d1-wave; sleep 14; shot d2-upgrade; k 4; sleep 2; shot d3-paused; k 4; sleep 1; bad lesson; adb shell am force-stop $P
note "== the lesson from a phone"; adb shell pm clear $P >/dev/null; open; sleep 38; adb forward tcp:8693 tcp:8693; python3 job/phone.py up 2>&1 | tee -a $O/notes.txt; curl -s "http://127.0.0.1:8693/" | grep -c "Tap the glowing spot" | sed 's/^/phone page has the new tips: /' | tee -a $O/notes.txt; timeout 700 python3 job/phone.py lesson $O/e 2>&1 | tail -20 | tee -a $O/notes.txt; shot f0-after; bad phone; adb shell am force-stop $P
note "== losing, and the easier go"; adb shell pm clear $P >/dev/null; open; sleep 38; k 23; sleep 5; k 23; sleep 5; k 23; sleep 10; hold; k 23; for i in $(seq 1 30); do sleep 6; hold; k 23; done; sleep 8; shot g0-lost; k 23; sleep 12; shot g1-easier; bad lost
k 3; sleep 3; open; sleep 6; shot h0-back; bad back; adb shell am force-stop $P; open; sleep 34; T=200 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --pct-touch 0 --pct-motion 0 --pct-nav 60 --pct-majornav 40 --throttle 150 -s 5 600 2>&1 | tail -2 | tee -a $O/notes.txt; shot h1-keys; bad keys
if [ "$API" -ge 33 ]; then for l in de ru hi zh-Hans; do adb shell am force-stop $P; adb shell pm clear $P >/dev/null; adb shell cmd locale set-app-locales $P --user 0 --locales $l; open; sleep 38; k 23; sleep 5; k 23; sleep 5; k 23; sleep 10; shot j-$l; bad $l; done; fi
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('out/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1280,720)); i.save(f[:-4]+'.jpg',quality=84); os.remove(f)
    except Exception as e: print(f,e)
Q
exit 0
