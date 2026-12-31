#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt; P=uk.jj.onepad; N=OnePad
T() { timeout 90 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API size $(T shell wm size | tr -d '\r')" >> $L
T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82
shot() { T exec-out screencap -p > $OUT/shots/$1.png; }
U() { python3 ui.py "$@" >> $OUT/steps.txt 2>&1; }
has() { if python3 ui.py has "$1" >> $OUT/steps.txt 2>&1; then echo "  PASS $2" >> $L; else echo "  FAIL $2" >> $L; python3 ui.py list >> $OUT/steps.txt; fi; }
hasnt() { if python3 ui.py has "$1" >> $OUT/steps.txt 2>&1; then echo "  FAIL $2" >> $L; else echo "  PASS $2" >> $L; fi; }
start() { T shell am start -W -n $P/.MainActivity 2>/dev/null | grep -E "TotalTime" | tr -d '\r' >> $L;  sleep 1; calm; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in $P|FATAL EXCEPTION" | tail -5 >> /tmp/c.txt; if grep -q "$P" /tmp/c.txt; then echo "  FAIL crash at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; T logcat -d | tail -300 >> $OUT/crash-$1.txt; else echo "  PASS no crash: $1 pid=$(T shell pidof $P | tr -d '\r')" >> $L; fi; T logcat -b crash -c; }
size() { read W H < <(python3 - <<'Q'
import subprocess,io
from PIL import Image
i=Image.open(io.BytesIO(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout)); print(i.width,i.height)
Q
); }
calm() { for i in $(seq 1 12); do python3 ui.py has "^Wait$" >> $OUT/steps.txt 2>&1 || break; echo "  (the machine itself froze for a moment)" >> $L; U tap "^Wait$"; sleep 5; done; }
sleep 25; calm; timeout 400 adb install -r OnePad.apk >> $L 2>&1; T logcat -b crash -c; [ $API -ge 31 ] && for q in BLUETOOTH_CONNECT BLUETOOTH_ADVERTISE; do T shell pm grant $P android.permission.$q; done
T shell am start -n $P/.MainActivity >/dev/null; for i in 1 2 3 4 5; do shot 01-open$i; done; sleep 4; calm; shot 02-welcome; has '^Next$' 'the welcome shows'
U tap '^Next$'; sleep 1.5; shot 03-welcome2; U tap '^Next$'; sleep 1.5; shot 04-welcome3; U tap "s play$"; sleep 2; shot 05-home; has '^Play$' 'home after the welcome'; crash welcome
U tap '^Play$'; sleep 3; size; echo "pad screen $W x $H" >> $L; shot 06-pad
D=$(T shell wm density | grep -oE "[0-9]+" | tail -1); X=$((W/2-82*D/160)); Y=$((20*D/160)); echo "house at $X,$Y density $D" >> $L; T shell input tap $X $Y; sleep 1; shot 07-pad-tap; T shell input swipe $X $Y $X $Y 2000; sleep 1; hasnt '^Play$' 'a tap or a short hold on the house does nothing'
T shell "input swipe $((W*85/100)) $((H*55/100)) $((W*80/100)) $((H*70/100)) 400; input swipe $((W*17/100)) $((H*50/100)) $((W*22/100)) $((H*50/100)) 500"
(T shell input swipe $X $Y $X $Y 5600 &) ; sleep 3; shot 08-pad-holding; sleep 5; has '^Play$' 'holding the house for 5 seconds goes home'
U tap '^Play$'; sleep 3; T shell input swipe $X $Y $X $((H*80/100)) 500; sleep 2; has '^Play$' 'sliding the house down goes home'
U tap '^Play$'; sleep 3; T shell input keyevent 4; sleep 1.5; hasnt '^Play$' 'the back gesture does not end a game'; shot 09-pad-back; T shell input swipe $X $Y $X $((H*80/100)) 500; sleep 2; crash pad
U tap 'See all pads'; sleep 2; shot 10-grid; U tap '^Game Boy$'; sleep 2; shot 11-gameboy; hasnt 'For modern games' 'picking Game Boy leaves the OnePad pad behind'; U tap '^Play$'; sleep 4; shot 12-gameboy-pad; size; if [ $H -gt $W ]; then echo "  PASS the Game Boy opens upright $W x $H" >> $L; else echo "  FAIL the Game Boy opens upright $W x $H" >> $L; fi
for y in 20 50 70; do T shell input swipe $((W/2-82*D/160)) $((y*D/160)) $((W/2-82*D/160)) $((H*60/100)) 500; sleep 1; done; sleep 1; has "^Play$" "leaves an upright pad too"; crash gameboy
U tap 'See all pads'; sleep 2; U tap '^Super NES$'; sleep 2; shot 12-snes; hasnt 'For modern games' 'picking Super NES works from another pad'; good=0; n=0
for ms in 120 250 500 900; do for k in 1 2 3; do U tap '^Play$'; for w in 1 2 3 4 5 6; do sleep 1.5; size; [ $W -gt $H ] && break; done; sleep 1; X=$((W/2-82*D/160)); T shell input swipe $X $((20*D/160)) $X $((H*80/100)) $ms; sleep 3; n=$((n+1)); if python3 ui.py has '^Play$' >> $OUT/steps.txt 2>&1; then good=$((good+1)); else echo "  slide $ms ms try $k stayed on the pad" >> $L; shot 12-slide-$ms-$k; T shell input swipe $X $((20*D/160)) $X $((H*80/100)) 900; sleep 3; fi; done; done
if [ $good = $n ]; then echo "  PASS slides that went home: $good of $n" >> $L; else echo "  FAIL slides that went home: $good of $n" >> $L; fi; crash slides
T shell am force-stop $P; (timeout 20 adb shell screenrecord --time-limit 9 --size 540x1200 /sdcard/o.mp4 </dev/null &); sleep 1.5; start; sleep 11; T pull /sdcard/o.mp4 $OUT/opening.mp4 >/dev/null; shot 13-reopen; has '^Play$' 'straight to home after the first time'
U tap '^Edit$'; sleep 3; shot 14-editor; size; T shell input tap $((W*88/100)) $((H*55/100)); sleep 1.5; shot 15-editor-pick; U list; U tap '^Style$'; sleep 1; shot 16-editor-style; U tap '^(Done|Close)$'; sleep 1; U tap '^Done$'; sleep 2; shot 17-after-edit; crash editor
T shell am force-stop $P; start; sleep 4; U tap 'TV remote'; sleep 3; shot 18-remote; U list; crash remote; T shell input keyevent 4; sleep 1; T shell input keyevent 4; sleep 1
T shell am force-stop $P; start; sleep 4; U tap 'Air mouse'; sleep 3; shot 19-mouse; crash mouse
T shell am force-stop $P; start; sleep 4; U tap 'Racing wheel'; sleep 3; shot 20-wheel; U tap '^Drive$'; sleep 3; shot 21-driving; size; T shell input swipe $((W*82/100)) $((H*30/100)) $((W*82/100)) $((H*50/100)) 900; crash wheel
T shell am force-stop $P; start; sleep 4; U tap '^(Connect|Not connected|Ready to connect).*'; sleep 3; shot 22-connect; U list; U tap '^PC app$'; sleep 1; shot 23-pc; U tap 'Find my PC'; sleep 1; shot 24-pc-looking; sleep 3; shot 25-pc-none; has 'No PC' 'says plainly when no PC is found'; crash connect
T shell am force-stop $P; start; sleep 4; U tap '^Settings$'; sleep 2; shot 26-settings; for i in 1 2 3; do T shell input swipe 540 1700 540 500 500; sleep 1; shot 27-settings$i; done; T shell input swipe 540 1700 540 200 200; sleep 1; shot 28-settings-end; crash settings
if [ $API -ge 33 ]; then for l in de es fr id it pt-BR tr ru hi zh-CN; do T shell cmd locale set-app-locales $P --user 0 --locales $l; T shell am force-stop $P; start; sleep 4; shot 30-$l-home; T shell input tap 1000 160; sleep 2; shot 31-$l-settings; crash lang-$l; done; T shell cmd locale set-app-locales $P --user 0 --locales en-GB
else T shell am force-stop $P; start; sleep 4; U tap '^Settings$'; sleep 2; U seek '^Language$'; sleep 2; shot 30-language; U tap 'Русский'; sleep 3; shot 31-ru; crash lang-ru; T shell am force-stop $P; start; sleep 4; shot 32-ru-home; has 'Играть' 'the chosen language stays'; T shell am force-stop $P; start; sleep 4; U tap '^Настройки$'; sleep 2; U seek '^Язык$'; sleep 2; U tap '^English$'; sleep 2; fi
T shell locksettings set-pin 1234 >> $L; T shell am force-stop $P; start; sleep 4; U tap '^Settings$'; sleep 2; U seek '^Lock OnePad$'; sleep 2; shot 33-lock-on; U list; T shell input text 1234; sleep 1; T shell input keyevent 66; sleep 2; shot 34-lock-on2; T shell am force-stop $P; start; sleep 4; shot 35-locked; U list; hasnt '^Play$' 'a locked OnePad shows nothing until unlocked'; T shell input text 1234; sleep 1; T shell input keyevent 66; sleep 3; shot 36-unlocked; has '^Play$' 'the phone PIN opens it'; crash lock; T shell locksettings clear --old 1234 >> $L
T shell pm clear $P >/dev/null; [ $API -ge 31 ] && for q in BLUETOOTH_CONNECT BLUETOOTH_ADVERTISE; do T shell pm grant $P android.permission.$q; done; start; sleep 4; U tap '^Next$'; sleep 1; U tap '^Next$'; sleep 1; U tap 's play$'; sleep 2; timeout 400 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 2 --throttle 40 -s 7 6000 </dev/null 2>&1 | tail -4 >> $L; crash monkey; shot 40-after-monkey
for seed in 21 22; do T shell am force-stop $P; start; sleep 3; timeout 400 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 5 --pct-rotation 6 --throttle 30 -s $seed 7000 </dev/null 2>&1 | tail -2 >> $L; crash monkey-$seed; done; T shell settings put system accelerometer_rotation 1; T shell settings put system user_rotation 0
T uninstall $P >> $L; timeout 200 adb install OnePadOld.apk >> $L 2>&1; [ $API -ge 31 ] && for q in BLUETOOTH_CONNECT BLUETOOTH_ADVERTISE; do T shell pm grant $P android.permission.$q; done; start; sleep 5; U tap '^Next$'; sleep 1; U tap '^Next$'; sleep 1; U tap 's play$'; sleep 2; U tap 'See all pads'; sleep 2; U tap '^Super NES$'; sleep 2; T shell am force-stop $P; timeout 200 adb install -r OnePad.apk >> $L 2>&1; start; sleep 5; shot 41-updated; has '^Play$' 'updating from 1.0.0 goes straight to home'; has 'Super NES' 'and remembers the pad'; crash update
T shell dumpsys package $P | grep -E "versionName|versionCode" | head -2 >> $L; T shell am force-stop $P; for i in 1 2 3; do start; sleep 3; T shell am force-stop $P; done
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1100,1100)); i.save(f[:-4]+'.jpg',quality=82); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
