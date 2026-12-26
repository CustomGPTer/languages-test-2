#!/bin/bash
# holes.sh <apk> [language] : fires a few shots and keeps a picture of the holes, at whatever size this TV ends up drawing at
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; mkdir -p out; O=out; P=uk.jj.antwars
A() { timeout ${W:-60} adb "$@"; }
S() { A exec-out screencap -p > $O/$1.png; }
K() { for k in "$@"; do A shell input keyevent $k; sleep 0.6; done; }
T() { A shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; A shell cat /sdcard/u.xml 2>/dev/null | grep -o 'text="[^"]*"' | tr '\n' ' ' | cut -c1-300; echo; }
wait_home() { for q in $(seq 1 30); do sleep 2; T > /tmp/t.txt; grep -q "BATTLE" /tmp/t.txt && return; done; echo "never got to Home: $(cat /tmp/t.txt)"; }
A shell settings put global hide_error_dialogs 1; A shell svc power stayon true; sleep 40
W=200 A install -r apks/$1.apk | tail -1; A logcat -c; [ -n "$2" ] && A shell cmd locale set-app-locales $P --locales $2; A shell am start -n $P/.MainActivity >/dev/null 2>&1; if [ -n "$2" ]; then sleep 60; else wait_home; fi; sleep 4; K 23 23; sleep 22; S 0-start
for r in 1 2 3 4 5 6 7 8 9; do A shell input keyevent --longpress 23; sleep 6; S $r-a; sleep 8; S $r-b; sleep 8; S $r-c; sleep 8; done
A logcat -d -v threadtime > $O/log.txt; grep -E "AntWars|FATAL|emuglGLESv2_enc|GL error|GL2Encoder" $O/log.txt | cut -c1-200 | sort | uniq -c | sort -rn | head -40 | tee $O/notes.txt; A shell dumpsys SurfaceFlinger | grep -A3 antwars | grep -oE "activeBuffer=\[ *[0-9]+x *[0-9]+" | sort | uniq -c | tee -a $O/notes.txt; gzip -f $O/log.txt
