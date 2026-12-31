#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots $OUT/full; L=$OUT/log.txt; P=uk.jj.towerdefense; N=td
T() { timeout 90 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API" >> $L
for k in window_animation_scale transition_animation_scale; do T shell settings put global $k 0; done
T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
cat old.apk.part-* > old.apk; cat new.apk.part-* > new.apk; sha256sum old.apk new.apk >> $L
full() { T exec-out screencap -p > $OUT/full/$1.png; echo "  $(date +%T) picture $1" >> $L; }
U() { echo "# $*" >> $OUT/steps.txt; python3 ui.py "$@" >> $OUT/steps.txt 2>&1; }
start() { T shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
alive() { T shell pidof $P | tr -d '\r'; }
ver() { T shell dumpsys package $P | grep -E "versionName|versionCode|firstInstall" | head -3 | tr -s ' ' | tr '\n' ' ' >> $L; echo >> $L; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|FATAL EXCEPTION|Force finishing activity.*$P|Input dispatching timed out.*$P" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  CRASH/ANR at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; else echo "  ok $1 pid=$(alive)" >> $L; fi; T logcat -c; T logcat -b crash -c; }
I() { T shell input tap $1 $2; sleep 2; }
B() { x=$1; y=$2; I $x $y; m=$y; [ $m -lt 323 ] && m=323; [ $m -gt 626 ] && m=626; [ -n "$4" ] && full $4-ring; case $3 in 0) I $x $((m-231));; 1) I $((x+200)) $((m-115));; 2) I $((x+200)) $((m+115));; 3) I $x $((m+231));; 4) I $((x-200)) $((m+115));; 5) I $((x-200)) $((m-115));; esac; [ -n "$4" ] && full $4-tower; U gold 0 150 2340 940; sleep 1; }
S=0; [ "$API" -lt 34 ] && S=-62
level() { U tap 'Campaign'; sleep 3; U tap 'Lantern Vale'; sleep 3; U tap 'First Light'; sleep 3; }
T logcat -c; T logcat -b crash -c
echo "== a game started on 1.0.1 and carried on in the new one" >> $L
timeout 400 adb install -r old.apk >> $L 2>&1; ver; start; sleep 16; full a1-old-home; level; U tap '^START$'; sleep 12; I 2010 174; B $((1130+S)) 422 0; B $((1232+S)) 562 3; I 2107 1015; sleep 9; full a2-old-battle; crash old
T shell input keyevent 3; sleep 3; T shell am force-stop $P
timeout 400 adb install -r new.apk >> $L 2>&1; ver; start; sleep 3; full b0-opening; sleep 14; full b1-home; U list; U tap '^Continue'; sleep 9; full b2-carried-on; crash upgrade; sleep 12; full b3-later; U list
T uninstall $P >> $L
echo "== a new game, by the lesson" >> $L
timeout 400 adb install new.apk >> $L 2>&1; start; sleep 5; full c0-op5; sleep 2; full c0-op7; sleep 10; full c1-home; level; full c2-mission; U tap '^START$'; sleep 10; full c3-lesson; U list; crash battle
B $((1130+S)) 422 0 c4; sleep 2; full c5-beside; B $((1232+S)) 562 3 c6; sleep 2; full c7-start; I 2107 1015; sleep 9; full c8-wave1; sleep 9; full c9-wave1b; crash wave1
# upgrade the first tower when it's asked for, then a Flare and a Barrier
I $((1130+S)) 422; full d1-tower; U gold 0 150 2340 940; sleep 1; U gold 0 150 2340 940; sleep 1; full d2-upgraded; crash upgrade1
for w in 2 3 4 5 6 7; do case $w in 2) B $((1418+S)) 392 0;; 3) B $((1468+S)) 544 3;; 4) B $((886+S)) 556 0; B $((1620+S)) 658 0;; 5) I $((1232+S)) 562; U gold 0 150 2340 940; sleep 1; U gold 0 150 2340 940;; 6) B $((1000+S)) 640 0;; esac; sleep 2; I 2107 1015; sleep 7; full e$w-wave; [ $w = 3 ] && { U list; }; sleep 9; full e$w-wave-b; crash wave$w; done
sleep 45; full f1-end; U list; crash end; sleep 5; full f2-end
T shell am force-stop $P; start; sleep 16; full f3-home; crash cold
echo "== losing on Hard, then the easier go" >> $L
level; U tap 'Difficulty'; sleep 1; full g0-mission; U list; U tap '^START$'; sleep 10; full g1-hard; for i in $(seq 1 22); do I 2107 1015; sleep 5; done; full g2-lost; U list; U tap '^TRY ON'; sleep 10; full g3-easier; U list; crash lost
for p in 'HOW TO PLAY' AWARDS SETTINGS ABOUT Daily Endless; do T shell am force-stop $P; start; sleep 15; U tap "^$p$"; sleep 3; full "h-$(echo $p | tr -dc A-Za-z)"; done; crash pages
T shell input keyevent 3; sleep 2; start; sleep 5; full i1-warm; crash warm
T shell am force-stop $P; start; sleep 12; timeout 200 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 0 --pct-majornav 0 --throttle 120 -s 7 -v 700 > $OUT/monkey.txt 2>&1; tail -2 $OUT/monkey.txt | tr '\n' ' ' >> $L; echo >> $L; T shell cmd statusbar collapse; full i2-monkey; crash monkey
if [ "$API" -ge 33 ]; then for l in de ru hi zh-Hans fr es pt-BR id tr it; do T shell am force-stop $P; T shell pm clear $P >/dev/null; T shell cmd locale set-app-locales $P --user 0 --locales $l; start; sleep 16; T shell input tap 400 700; sleep 3; T shell input tap 560 420; sleep 3; T shell input tap 560 420; sleep 3; full j-$l-mission; T shell input tap 1700 470; sleep 9; full j-$l-lesson; crash lang-$l; done; fi
T shell am force-stop $P; T shell dumpsys package $P | grep -E "android.permission" | sort -u > $OUT/perms.txt
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/full/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1400,1400)); i.save('../out/shots/'+os.path.basename(f)[:-4]+'.jpg',quality=82); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
