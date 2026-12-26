#!/bin/bash
# mk.sh <apk> : a lot of random presses, and whether anything went wrong
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; mkdir -p out; O=out; P=uk.jj.antwars
A() { timeout ${W:-60} adb "$@"; }
A shell settings put global hide_error_dialogs 1; A shell svc power stayon true; sleep 40; W=200 A install -r apks/$1.apk | tail -1; A logcat -G 16M; A logcat -c
A shell am start -n $P/.MainActivity >/dev/null 2>&1; sleep 45
for s in 7 21 99; do W=400 A shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER -s $s --throttle 40 --pct-touch 0 --pct-motion 0 --pct-trackball 0 --pct-nav 55 --pct-majornav 43 --pct-syskeys 0 --pct-appswitch 1 --pct-anyevent 1 --pct-flip 0 --pct-pinchzoom 0 3500 2>&1 | grep -E "Events injected|CRASH|ANR|aborted" | tee -a $O/notes.txt; A exec-out screencap -p > $O/random-$s.png; done
A logcat -d -v threadtime > $O/log.txt; grep -E "FATAL EXCEPTION|ANR in $P|Fatal signal|AntWars" $O/log.txt | head -20 | tee -a $O/notes.txt; grep -A12 "FATAL EXCEPTION" $O/log.txt | head -60 > $O/crash.txt; echo "crash lines $(wc -l < $O/crash.txt)" | tee -a $O/notes.txt; gzip -f $O/log.txt
