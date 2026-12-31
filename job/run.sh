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
NS=""; for e in "ip netns exec router" "/vendor/bin/execns router" "/system/bin/execns router"; do if T shell "$e ip addr" 2>/dev/null | grep -q wlan1; then NS="$e"; break; fi; done
if [ -n "$NS" ]; then T shell "$NS ip addr" >> $OUT/net.txt; I=wlan1; N=$(T shell "$NS ip -4 addr show wlan1" | grep -oE "inet [0-9]+\.[0-9]+\.[0-9]+" | head -1 | cut -c6-); for x in 51 52 53 54 55 56 61 62 63 64; do T shell "$NS ip addr add $N.$x/24 dev wlan1"; done
else I=$(T shell "ip -4 -o addr" | grep -oE "wlan0|eth0" | head -1); N=$(T shell "ip -4 addr show $I" | grep -oE "inet [0-9]+\.[0-9]+\.[0-9]+" | head -1 | cut -c6-); fi
echo "room: '$NS' $I $N" >> $L
A=_androidtvremote2._tcp; F=_adb._tcp
TV1="$N.51=Lounge TV=$A=6466"; REST="$N.52=Kitchen TV=$A=6466;$N.53=Bedroom TV=$A=6466;$N.54=Office TV=$A=6466;$N.55=Garage Stick=$F=5555;$N.56=Attic Stick=$F=5555"; WANT="Lounge TV|Kitchen TV|Bedroom TV|Office TV|Garage Stick|Attic Stick|Den Samsung|Hall LG|Study Sony|Old Speaker"
lan() { K=$1; shift; (timeout 900 adb shell "$NS /data/local/tmp/lan -if $I $*" </dev/null > $OUT/lan-$K.txt 2>&1 &); sleep 2; }
nolan() { T shell "pkill -9 -f local/tmp/lan"; sleep 1; }
fresh() { T uninstall $P >/dev/null 2>&1; timeout 200 adb install $1.apk >> $OUT/steps.txt 2>&1; T shell am start -W -n $P/.MainActivity >/dev/null; sleep 7; calm; }
scan() { U tap "^Scan home network$" || true; }
result() { sleep $3; R=$(python3 ui.py names "$WANT"); echo "  $1 $2: found $R" >> $L; shot $1-$2; }
sleep 20; calm
lan all "-tv '$TV1;$REST'"
for v in A B C; do fresh $v; U tap "^Find my TV"; result $v first 13; for k in 2 3; do scan; result $v again$k 13; done; done
nolan
echo "one TV switched off without saying goodbye, 130 s later" >> $L
for v in A B C; do lan on-$v "-tv '$TV1;$REST'"; fresh $v; U tap "^Find my TV"; result $v before 13; nolan; lan off-$v "-tv '$REST'"; sleep 130; for k in 1 2; do scan; result $v after$k 16; done; nolan; done
if [ -n "$NS" ]; then echo "four that answer the other way, the first one hanging" >> $L; lan ssdp "-ssdp '$N.61=Old Speaker=Acme=hang;$N.62=Den Samsung=Samsung Electronics;$N.63=Hall LG=LG Electronics;$N.64=Study Sony=Sony Corporation'"
for v in A C; do fresh $v; U tap "^Find my TV"; result $v other 25; scan; result $v other2 25; done; nolan; fi
T logcat -d | grep -iE "nsd|mdns" | tail -300 > $OUT/nsd.txt; T logcat -d -b crash > $OUT/crash.txt
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((1000,1000)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
