#!/bin/bash
# aw.sh <app> : tries to break one game: Back while it opens, the TV's settings changing mid-game, no internet, a full disk, force closing, and a lot of random presses
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; mkdir -p out; O=out; i=$1; a=${i%%+*}; P=$(awk -v a=$a '$1==a{print $2}' job/aw.txt)
A() { timeout ${W:-60} adb "$@"; }
S() { A exec-out screencap -p > $O/$1.png; }
K() { for k in "$@"; do A shell input keyevent $k; sleep 0.6; done; }
T() { A shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; A shell cat /sdcard/u.xml 2>/dev/null | grep -o 'text="[^"]*"' | sed 's/text=//' | grep -v '""' | tr '\n' ' ' | cut -c1-600; echo; }
top() { A shell dumpsys activity activities | grep -m1 -E "topResumedActivity|mResumedActivity" | grep -o "u0 [^ ]*"; }
go() { A shell am start -n $P/.MainActivity >/dev/null 2>&1; }
say() { echo "== $*" | tee -a $O/notes.txt; }
note() { tee -a $O/notes.txt; }
wait_home() { for q in $(seq 1 30); do sleep 2; T > /tmp/t.txt; grep -q "BATTLE" /tmp/t.txt && return; done; echo "never got to Home: $(cat /tmp/t.txt)" | note; }
A logcat -G 16M; A shell settings put global hide_error_dialogs 1; A shell svc power stayon true; A root >/dev/null 2>&1; sleep 4; A wait-for-device; say "root: $(A shell id | cut -c1-20)"; sleep 40
API=$(A shell getprop ro.build.version.sdk | tr -d '\r')
if [ -n "$OVER" ]; then
  say "released version first, with things to keep"; W=200 A install -r apks/$a.apk | tail -1 | note; A logcat -c; go; wait_home; K 23 23; sleep 25; S 00-old-battle; K 85; sleep 2; T | note; K 20 22 23; sleep 5; T | note
  # an island drawn on the TV: Battle, Island, Drawn by you, Draw, the tools, some hills, Save
  K 23; sleep 2; K 19 19 19 19 19 19 23; sleep 2; K 20 20 20 20 20 20 20 20 20 22; sleep 1; K 23; sleep 2; T | note; K 4; K 20 20 20 20 23; K 20 20 23; sleep 2; K 23 22 23 22 22 23; T | note; K 85; sleep 5; T | note; S 01-old-drawn
  A shell am force-stop $P; sleep 1; A shell "cat /data/data/$P/files/room/players.json" > $O/old-players.json; A shell "cat /data/data/$P/files/room/islands.json" > $O/old-islands.json; A shell ls -la /data/data/$P/files/room /data/data/$P/shared_prefs | note
fi
say "install"; W=200 A install -r apks/$i.apk | tail -1 | note; A shell dumpsys package $P | grep -m1 versionName | note; A logcat -c
say "1 Back while it opens"; go; for q in 1 2 3 4 5 6 7 8; do sleep 1; A shell input keyevent 4; done; sleep 2; echo "in front: $(top)" | note; S 10-back-in-opening
say "2 first start"; go; wait_home; T | note; S 20-home
if [ -n "$OVER" ]; then say "kept?"; A shell "cat /data/data/$P/files/room/players.json" > $O/new-players.json; A shell "cat /data/data/$P/files/room/islands.json" > $O/new-islands.json; cmp $O/old-islands.json $O/new-islands.json && echo "islands the same" | note; wc -c $O/*-players.json | note; K 20 20 20 23; sleep 2; T | note; S 21-players; K 4; sleep 1; K 19 19 19 23; sleep 2; K 19 19 19 19 19 19 23; sleep 3; K 22; sleep 3; T | note; S 22-islands; K 4 4 4; sleep 2; fi
say "3 a battle, then the TV's text size changes"; K 23; sleep 2; T | note; K 23; sleep 25; S 30-battle; A shell settings put system font_scale 1.3; sleep 25; T | note; S 31-text-size; K 23; sleep 5; T | note; S 32-carried-on
say "4 its language changes"; if [ "$API" -ge 33 ]; then A shell cmd locale set-app-locales $P --locales de-DE; sleep 25; T | note; S 40-german; K 23; sleep 5; S 41-german-carried-on; A shell cmd locale set-app-locales $P --locales ar; sleep 25; S 42-arabic; T | note; K 23; sleep 4; S 43-arabic-carried-on; A shell cmd locale set-app-locales $P --locales en-GB; sleep 15; fi
A shell settings put system font_scale 1.0; sleep 15; A shell am force-stop $P; say "5 no internet"; A shell svc wifi disable; A shell svc data disable; go; wait_home; K 20 20 20 22 22 22 23; sleep 2; K 20 23; sleep 0.3; S 50-no-internet; sleep 7; T | note; S 51-no-internet-answer; A shell svc wifi enable; A shell svc data enable
say "6 force closed half way"; A shell am force-stop $P; go; wait_home; K 23 23; sleep 22; A shell am force-stop $P; go; wait_home; T | note; S 60-after-force-close
say "7 Home and back in a battle"; K 23 23; sleep 22; K 3; sleep 6; go; sleep 5; T | note; S 70-back-again; K 23; sleep 4; S 71-carried-on
say "8 START AGAIN from the pause screen"; K 85; sleep 2; T | note; K 20 23; sleep 22; T | note; S 80-start-again
say "9 memory runs low"; for l in RUNNING_LOW RUNNING_CRITICAL; do A shell am send-trim-memory $P $l; sleep 2; done; S 90-low-memory
say "10 the disk is full"; A shell 'n=$(df /data | tail -1 | awk "{print \$4}"); dd if=/dev/zero of=/data/local/tmp/fill bs=1048576 count=$((n/1024-2)) 2>&1 | tail -1; df -h /data | tail -1' | note; K 4; K 85; sleep 2; K 20 22 23; sleep 5; K 23 23; sleep 20; S 91-full-disk; A shell am force-stop $P; go; wait_home; T | note; S 92-full-disk-restart; A shell rm /data/local/tmp/fill
say "11 random presses"; for s in 7 21 99; do W=400 A shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER -s $s --throttle 40 --pct-touch 0 --pct-motion 0 --pct-trackball 0 --pct-nav 55 --pct-majornav 43 --pct-syskeys 0 --pct-appswitch 2 --pct-anyevent 0 --pct-flip 0 --pct-pinchzoom 0 --pct-rotation 0 3500 2>&1 | grep -E "crash|CRASH|NOT RESPONDING|Events injected|aborted" | note; S 110-random-$s; done
A shell am force-stop $P; go; wait_home; T | note; S 120-end
A logcat -d -v threadtime > $O/log.txt; grep -E "FATAL EXCEPTION|ANR in $P|AndroidRuntime.*$P|Fatal signal" $O/log.txt | head -20 | note; grep -A12 "FATAL EXCEPTION" $O/log.txt | head -60 > $O/crash.txt; A shell dumpsys activity exit-info $P | grep -E "reason=|description" | sort | uniq -c | note; gzip -f $O/log.txt
