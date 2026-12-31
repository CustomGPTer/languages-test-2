#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt; P=uk.jj.tvlink
T() { timeout 90 adb "$@" </dev/null; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device
API=$(T shell getprop ro.build.version.sdk | tr -d '\r'); echo "api $API" >> $L
T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82
{ T shell id; T shell ip addr; T shell ip netns list; T shell 'ls /system/bin/execns /vendor/bin/execns /vendor/bin/*netns* /data/vendor/var/run/netns /var/run/netns'; T shell 'ps -A | grep -iE "hostapd|dhcp|router|netsim|mdns"'; T shell ip rule; T shell 'cat /proc/net/udp'; T shell dumpsys wifi | grep -m3 -i "mWifiInfo"; } > $OUT/net.txt 2>&1
shot() { T exec-out screencap -p > $OUT/shots/$1.png; }
U() { python3 ui.py "$@" >> $OUT/steps.txt 2>&1; }
calm() { for i in $(seq 1 12); do python3 ui.py has "^Wait$" >> $OUT/steps.txt 2>&1 || break; U tap "^Wait$"; sleep 5; done; }
T push lan /data/local/tmp/lan >/dev/null; T shell chmod 755 /data/local/tmp/lan
NS=""; I=wlan0; N=10.0.2; E="/vendor/bin/execns router"
if T shell "$E ip addr" 2>/dev/null | grep -q br0; then NS="$E"; I=br0; for x in 51 52 53 54 55 56 61 62 63 64; do T shell "$NS ip addr add $N.$x/24 dev br0"; done; T shell "$NS ip addr" >> $OUT/net.txt; fi
echo "room: '$NS' $I $N" >> $L
A=_androidtvremote2._tcp; F=_adb._tcp
TV1="$N.51=Lounge TV=$A=6466"; REST="$N.52=Kitchen TV=$A=6466;$N.53=Bedroom TV=$A=6466;$N.54=Office TV=$A=6466;$N.55=Garage Stick=$F=5555;$N.56=Attic Stick=$F=5555"; WANT="Lounge TV|Kitchen TV|Bedroom TV|Office TV|Garage Stick|Attic Stick|Den Samsung|Hall LG|Study Sony|Old Speaker"
lan() { K=$1; shift; (timeout 900 adb shell "$NS /data/local/tmp/lan -if $I $*" </dev/null > $OUT/lan-$K.txt 2>&1 &); sleep 2; }
nolan() { T shell "pkill -9 -f local/tmp/lan"; sleep 1; }
fresh() { T uninstall $P >/dev/null 2>&1; timeout 200 adb install $1.apk >> $OUT/steps.txt 2>&1; T shell am start -W -n $P/.MainActivity >/dev/null; sleep 7; calm; }
scan() { U tap "^Scan home network$" || true; }
result() { sleep $3; R=$(python3 ui.py names "$WANT"); echo "  $1 $2: found $R" >> $L; shot $1-$2; }
sleep 20; calm
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in (uk.jj.tvlink|uk.jj.onepad)|FATAL EXCEPTION" | tail -5 >> /tmp/c.txt; if grep -qE "uk.jj.(tvlink|onepad)" /tmp/c.txt; then echo "  FAIL crash at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; else echo "  PASS no crash: $1" >> $L; fi; T logcat -b crash -c; }
op() { T uninstall uk.jj.onepad >/dev/null 2>&1; timeout 200 adb install O.apk >> $OUT/steps.txt 2>&1; [ $API -ge 31 ] && for q in BLUETOOTH_CONNECT BLUETOOTH_ADVERTISE; do T shell pm grant uk.jj.onepad android.permission.$q; done; T shell am start -W -n uk.jj.onepad/.MainActivity >/dev/null; sleep 9; calm; U tap '^Next$'; sleep 1.5; U tap '^Next$'; sleep 1.5; U tap "s play$"; sleep 2; U tap '^TV remote$'; sleep 3; U tap 'Choose a TV'; sleep 2; U list; }
opscan() { for i in 1 2 3; do python3 ui.py has "^(Find TVs|Look again)$" >> $OUT/steps.txt 2>&1 && break; T shell input swipe 540 1500 540 900 300; sleep 1; done; U tap "^(Find TVs|Look again)$" -1; }
T logcat -G 8M; T shell settings put secure show_ime_with_hard_keyboard 1
form() { # version keyboard-or-not
U seek "^Set up this TV$"; sleep 2; shot $1-form; for i in 1 2 3 4 5; do python3 ui.py has "^MAC address" >> $OUT/steps.txt 2>&1 && break; T shell input swipe 540 1500 540 900 300; sleep 1; done; U tap "^MAC address"; sleep 2; shot $1-kb; U list; T shell input text AA:BB:CC:DD:EE:52; sleep 1; shot $1-typed; U list; T shell input keyevent 4; sleep 2; shot $1-kbgone; U list; if python3 ui.py has "^Save .*connect$" >> $OUT/steps.txt 2>&1; then echo "  $1 Save is there after typing" >> $L; else echo "  $1 Save is MISSING after typing" >> $L; fi; }
lan one "-wol -tv '$N.52=Kitchen TV=$A=6466'"
if [ $API -ge 31 ]; then fresh A; U tap "^Find my TV"; result A one 14; T shell settings put secure show_ime_with_hard_keyboard 0; form A; T shell settings put secure show_ime_with_hard_keyboard 1; fi
fresh A; U tap "^Find my TV"; result A one 14; form A2; U tap "^Save .*connect$"; sleep 8; shot A-saved; U list; nolan
[ -n "$NS" ] && T shell "$NS ip addr del $N.52/24 dev br0"
wake() { lan wol-$1 -wol; T shell ip neigh flush dev wlan0; T shell am force-stop $P; T shell am start -W -n $P/.MainActivity >/dev/null; sleep 9; calm; U tap "^(OK|Close|Cancel)$"; sleep 1; shot $1-start; U list; U tap "^Remote$"; sleep 1; U tap "^More$"; sleep 1.5; shot $1-menu; U tap "^Wake TV"; sleep 1.5; shot $1-wake; sleep 5; W=$(grep -c "WAKE packet.*aabbccddee52" $OUT/lan-wol-$1.txt); echo "  $1 wake packets seen by the home network: $W $(grep WAKE $OUT/lan-wol-$1.txt | head -3 | cut -c14- | tr '\n' ',')" >> $L; nolan; }
wake A; timeout 200 adb install -r C.apk >> $L 2>&1; wake C; U tap "^Devices$"; sleep 1.5; shot C-kept; U list; if python3 ui.py has "Kitchen TV" >> $OUT/steps.txt; then echo "  PASS the TV is still there after updating" >> $L; else echo "  FAIL the TV is still there after updating" >> $L; fi; T shell dumpsys package $P | grep -E "versionName|versionCode" | head -2 >> $L; crash update
sys() { T logcat -d > /tmp/all.txt; grep -E "FATAL EXCEPTION IN SYSTEM|WATCHDOG|Watchdog: \*\*\*|system_server.*signal|pid: .*system_server" /tmp/all.txt | head -5 >> $L; if grep -q "FATAL EXCEPTION IN SYSTEM\|WATCHDOG" /tmp/all.txt; then cp /tmp/all.txt $OUT/system-$1.txt; fi; T logcat -c; }
T logcat -c; [ $API -ge 31 ] && LIST="C-6 A-6 C-6 A-6 C-8" || LIST="C-6 C-8 C-9"
for x in $LIST; do v=${x%-*}; seed=${x#*-}; T uninstall $P >/dev/null; timeout 200 adb install $v.apk >/dev/null 2>&1; T shell am start -W -n $P/.MainActivity >/dev/null; sleep 6; U tap "^Find my TV"; sleep 14; echo "random taps, $x" >> $L; timeout 400 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 3 --throttle 35 -s $seed 6000 </dev/null 2>&1 | tail -2 >> $L; adb wait-for-device; sleep 3; crash monkey-$x; sys $x; done
T logcat -d | grep -iE "nsd|mdns" | tail -300 > $OUT/nsd.txt; T logcat -d -b crash > $OUT/crash.txt
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1000,1000)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
