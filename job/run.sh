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
T logcat -G 8M
lan all "-tv '$TV1;$REST'"
for x in C-6 A-6; do v=${x%-*}; seed=${x#*-}; T shell input keyevent 3; sleep 1; T uninstall $P >/dev/null; timeout 200 adb install $v.apk >/dev/null 2>&1; T shell am start -W -n $P/.MainActivity >/dev/null; sleep 8; calm; shot $x-start; U tap "^Find my TV"; sleep 14; echo "random taps, $x" >> $L; date +%T >> $L; timeout 330 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 3 --throttle 35 -v -v -s $seed 2500 </dev/null > $OUT/monkey-$x.txt 2>&1; date +%T >> $L; echo "  sent: $(grep -cE '^:Sending (Touch|Trackball|Key|Flip)' $OUT/monkey-$x.txt) failed to land: $(grep -c 'Injection Failed' $OUT/monkey-$x.txt)  $(grep -E 'Events injected|aborted|CRASH|ANR|NOT RESPONDING' $OUT/monkey-$x.txt | head -3 | tr '\n' ' ')" >> $L; shot $x-end; crash monkey-$x; done; nolan
T logcat -d | grep -iE "nsd|mdns" | tail -300 > $OUT/nsd.txt; T logcat -d -b crash > $OUT/crash.txt
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1000,1000)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
