#!/bin/bash
# rev.sh <app>... : the live version of each game. Does it survive the TV's text size and language changing in the middle of a game, how does it look on a right-to-left TV, and can you leave while it opens?
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; mkdir -p out; O=out
A() { timeout ${W:-40} adb "$@"; }
S() { A exec-out screencap -p > $O/$1.png; }
top() { A shell dumpsys activity activities | grep -m1 -E "topResumedActivity|mResumedActivity" | grep -o "u0 [^ ]*"; }
note() { tee -a $O/notes.txt; }
again() { A logcat -b events -d | grep -E "wm_relaunch|wm_destroy_activity|am_relaunch|am_destroy_activity|wm_on_destroy" | grep -c "$P"; }
go() { A shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; }
A logcat -G 8M; A shell settings put global package_verifier_enable 0; A shell settings put global verifier_verify_adb_installs 0; A shell settings put global hide_error_dialogs 1; A shell svc power stayon true; sleep 50
for i in "$@"; do P=$(awk -v a=$i '$1==a{print $2}' job/apps.txt); echo "######## $i" | note
  A shell settings put system font_scale 1.0; W=150 A install -r apks/$i.apk | tail -1 | note; A shell dumpsys package $P | grep -m1 versionName | note
  go; for q in 1 2 3 4; do sleep 1; A shell input keyevent 4; done; sleep 2; echo "Back while it opens, in front: $(top)" | note; S $i-0-back; A shell am force-stop $P
  go; sleep 32; S $i-1; for k in 1 2 3 4 5 6; do A shell input keyevent 23; sleep 4; S $i-2-ok$k; done; sleep 10; S $i-3-game; A shell input keyevent 23; sleep 2
  A logcat -b events -c; A shell settings put system font_scale 1.15; sleep 9; echo "text size: made afresh $(again) time(s), in front: $(top)" | note; S $i-4-text-size
  A shell input keyevent 23; sleep 4; S $i-5-text-size-ok
  A logcat -b events -c; A shell cmd locale set-app-locales $P --locales fr-FR; sleep 9; echo "language: made afresh $(again) time(s), in front: $(top)" | note; S $i-6-language
  A shell am force-stop $P; A shell settings put system font_scale 1.0; A shell cmd locale set-app-locales $P --locales ar-EG; sleep 1; go; sleep 34; S $i-7-arabic; for k in 1 2 3 4 5; do A shell input keyevent 23; sleep 3; done; sleep 8; S $i-8-arabic-game
  A shell cmd locale set-app-locales $P --locales en-GB; A shell am force-stop $P; A uninstall $P >/dev/null 2>&1; sleep 3
done
A logcat -d -v threadtime | grep -E "FATAL EXCEPTION|ANR in uk.jj" | head | note
