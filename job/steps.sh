export OUT; U="python3 ui.py"; L=$OUT/log-$API.txt; say() { echo "$*" | tee -a $L; }
adb shell settings put secure immersive_mode_confirmations confirmed; adb shell settings put secure show_ime_with_hard_keyboard 1
adb install -r app.apk | tail -1; adb shell am start -n $PKG/.MainActivity >/dev/null; sleep 9; $U shot first; $U text first
N=$(adb shell dumpsys package $PKG | grep -m1 -oE 'versionName=[0-9.]+'); say "== $N android $API"
boxes() { adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; adb exec-out cat /sdcard/u.xml | python3 -c "
import sys,re
x=sys.stdin.read()
for m in re.finditer(r'<node [^>]*class=\"android.widget.EditText\"[^>]*>',x):
    a=dict(re.findall(r'([\w-]+)=\"([^\"]*)\"',m.group(0))); b=list(map(int,re.findall(r'\d+',a['bounds']))); print((b[0]+b[2])//2,(b[1]+b[3])//2,a.get('text',''))"; }
clear() { adb shell input keyevent 123; for i in 1 2 3 4 5 6 7 8; do adb shell input keyevent 67; done; }
try() { # box number (from 1), what is typed, name
  set -- "$1" "$2" "$3" $(boxes | sed -n "$1p"); adb shell input tap $4 $5; sleep 1; clear; for c in $(echo "$2" | grep -o .); do case $c in ,) adb shell input keyevent 55;; .) adb shell input keyevent 56;; *) adb shell input text $c;; esac; done; sleep 1; say "$3: typed $2 -> shows $(boxes | sed -n "$1p" | cut -d' ' -f3-)"; }
source more.sh
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt; cat $L
