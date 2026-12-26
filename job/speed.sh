#!/bin/bash
# speed.sh <apk>... : how many pictures a second each build of a game shows in a battle, on the same TV, one after the other and then again
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; mkdir -p out; O=out; P=uk.jj.antwars
A() { timeout ${W:-60} adb "$@"; }
S() { A exec-out screencap -p > $O/$1.png; }
K() { for k in "$@"; do A shell input keyevent $k; sleep 0.6; done; }
T() { A shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; A shell cat /sdcard/u.xml 2>/dev/null | grep -o 'text="[^"]*"' | tr '\n' ' ' | cut -c1-300; echo; }
wait_home() { for q in $(seq 1 30); do sleep 2; T > /tmp/t.txt; grep -q "BATTLE" /tmp/t.txt && return; done; echo "never got to Home: $(cat /tmp/t.txt)"; }
A shell settings put global hide_error_dialogs 1; A shell svc power stayon true; sleep 40
stats() { # <name> <seconds>
  A shell dumpsys SurfaceFlinger --timestats -clear -enable >/dev/null; sleep $2; A shell dumpsys SurfaceFlinger --timestats -dump > $O/$1.txt; A shell dumpsys SurfaceFlinger --timestats -disable >/dev/null
  python3 - $O/$1.txt "$1" <<'P' | tee -a $O/notes.txt
import re,sys
t=open(sys.argv[1]).read()
for b in re.split(r'(?=layerName = )',t)[1:]:
    n=b.split('\n')[0]
    if 'antwars' in n and ('SurfaceView' in n or 'BLAST' in n): print(sys.argv[2],n[12:80],*re.findall(r'(totalFrames = \d+|averageFPS = [\d.]+)',b)[:2])
P
}
for r in 1 2; do for i in "$@"; do
  A uninstall $P >/dev/null 2>&1; W=200 A install -r apks/$i.apk | tail -1; A shell am start -n $P/.MainActivity >/dev/null 2>&1; wait_home; sleep 8; stats $i-$r-menu 20; K 23 23; sleep 30; S $i-$r-battle; stats $i-$r-battle 45; S $i-$r-battle-end
  A shell dumpsys SurfaceFlinger | grep -A3 "antwars" | grep -oE "activeBuffer=\[ *[0-9]+x *[0-9]+" | sort | uniq -c >> $O/notes.txt; A shell am force-stop $P
done; done
cat $O/notes.txt
