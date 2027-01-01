#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt; P=uk.jj.onepad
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
result() { sleep $3; R=$(python3 ui.py names "$WANT"); echo "  $1 $2: found $R" >> $L; shot $1-$2; }
crash() { T logcat -d -b crash > /tmp/c.txt; T logcat -d | grep -E "ANR in uk.jj.onepad|FATAL EXCEPTION" | tail -5 >> /tmp/c.txt; if grep -q "uk.jj.onepad" /tmp/c.txt; then echo "  FAIL crash at $1" >> $L; cat /tmp/c.txt >> $OUT/crash-$1.txt; else echo "  PASS no crash: $1" >> $L; fi; T logcat -b crash -c; }
has() { if python3 ui.py has "$1" >> $OUT/steps.txt 2>&1; then echo "  PASS $2" >> $L; else echo "  FAIL $2" >> $L; fi; }
inst() { timeout 200 adb install -r $1.apk 2>&1 | tail -1 >> $L; [ $API -ge 31 ] && for q in BLUETOOTH_CONNECT BLUETOOTH_ADVERTISE; do T shell pm grant $P android.permission.$q; done; }
start() { T shell am start -W -n $P/.MainActivity >/dev/null; sleep ${1:-7}; calm; }
tvs() { U tap '^TV remote$'; sleep 3; U tap 'Choose a TV'; sleep 2; }
opscan() { for i in 1 2 3; do python3 ui.py has "^(Find TVs|Look again)$" >> $OUT/steps.txt 2>&1 && break; T shell input swipe 540 1500 540 900 300; sleep 1; done; U tap "^(Find TVs|Look again)$" -1; }
sleep 20; calm; T logcat -G 8M
inst O; start 9; U tap '^Next$'; sleep 1.5; U tap '^Next$'; sleep 1.5; U tap "s play$"; sleep 2; U tap 'See all pads'; sleep 2; U tap '^Super NES$'; sleep 2; T shell am force-stop $P; inst N
T shell dumpsys package $P | grep -E "versionName|versionCode" | head -2 >> $L
T shell input keyevent 3; sleep 2; shot home; T shell input swipe 540 1900 540 500 250; sleep 3; shot drawer; T shell input keyevent 3; sleep 1; U list
T shell am start -n $P/.MainActivity >/dev/null; for i in 1 2 3 4 5 6; do shot open$i; done; sleep 5; calm; shot after; has '^Play$' 'updating from 1.0.1 goes straight to home'; has 'Super NES' 'and remembers the pad'
lan all "-tv '$TV1;$REST'"; tvs; opscan; result New first 14; opscan; result New again 14; nolan
echo "one TV switched off without saying goodbye, 130 s later" >> $L; lan off "-tv '$REST'"; sleep 130; opscan; result New after1 18; opscan; result New after2 18; nolan; crash scans
if [ -n "$NS" ]; then echo "four that answer the other way, the first one hanging" >> $L; T shell am force-stop $P; lan ssdp "-ssdp '$N.61=Old Speaker=Acme=hang;$N.62=Den Samsung=Samsung Electronics;$N.63=Hall LG=LG Electronics;$N.64=Study Sony=Sony Corporation'"; start; tvs; opscan; result New other 20; opscan; result New other2 20; nolan; crash other; fi
echo "starting a scan and leaving at once, ten times" >> $L; lan quick "-tv '$TV1;$REST'"; T shell am force-stop $P; start; tvs; for i in 1 2 3 4 5 6 7 8 9 10; do opscan; sleep .5; T shell input keyevent 4; sleep 1; U tap 'Choose a TV'; sleep 1; done; opscan; result New quick 14; nolan; crash quick
for seed in 31 32 33; do T shell am force-stop $P; start 5; timeout 330 adb shell monkey -p $P --pct-syskeys 0 --pct-appswitch 3 --throttle 30 -s $seed 6000 </dev/null > $OUT/monkey-$seed.txt 2>&1; echo "  taps $seed: $(grep -E 'Events injected|crashed|CRASH' $OUT/monkey-$seed.txt | head -2 | tr '\n' ' ') failed to land $(grep -c 'Injection Failed' $OUT/monkey-$seed.txt)" >> $L; crash monkey-$seed; done
T logcat -d | grep -iE "nsd|mdns" | tail -300 > $OUT/nsd.txt; T logcat -d -b crash > $OUT/crash.txt
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1000,1000)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
