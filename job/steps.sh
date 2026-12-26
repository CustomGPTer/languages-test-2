export OUT; U="python3 ui.py"
go() { adb shell am start -n $PKG/.ui.MainActivity >/dev/null 2>&1; sleep ${1:-9}; }
back() { adb shell input keyevent 4; sleep 2; }
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null; sleep 4
size 1080x2340 420
adb install -r old.apk 2>&1 | tail -1 | tee $OUT/install-old.txt; adb shell dumpsys deviceidle whitelist +$PKG >/dev/null
has() { rm -f $OUT/text-has.txt; $U text has; grep -q "$1" $OUT/text-has.txt; }
tp() { adb shell input tap $1 $2; sleep ${3:-2}; }
go 14; $U tap "Get started"; sleep 3
for i in 1 2 3 4; do $U tap "Choose photos" last; sleep 10; $U tap "Photo taken"; $U tap "Photo taken" last; sleep 2; $U shot o3; if has "Add ("; then $U tap "Add ("; else $U tap Done; fi; sleep 10; has "Keep smart frames\|Step 3 of 4\|Frame your photo" && break; has "Choose your photos" || { back; sleep 3; }; done
if has "Keep smart frames"; then $U tap "Keep smart frames"; sleep 6; elif has "Frame your photo"; then $U tap "Use this"; sleep 6; fi; $U tap Continue last; sleep 3; $U tap "Use Classic mode"; sleep 8
$U tap Settings; sleep 3; $U tap "Block screenshots"; sleep 3; $U shot o6; back; sleep 2; $U shot o7; $U tap "Photo sets"; sleep 3; $U shot o8; $U tap "New set" last; sleep 2; $U tap Name; adb shell input text Holidays; sleep 1; $U tap Save; sleep 3; $U shot o9; $U text o9; $U tap "My photos"; sleep 3; back; sleep 2; $U shot o10; $U text o10
adb shell logcat -G 16M; adb logcat -c -b crash; adb logcat -c
tp() { adb shell input tap $1 $2; sleep ${3:-2}; }
sz() { adb shell wm size $1; adb shell wm density $2; adb shell settings put system user_rotation 0; adb shell settings put system font_scale 1.0; }
adb install -r app.apk 2>&1 | tail -1 | tee $OUT/install-new.txt
D=(0 0.2 0.5 0.8 1.2 1.6 2 2.5 3); T0=$(date +%s); n=0
adb shell am force-stop $PKG; go 9; tp 976 208 4; tp 942 1843 3
while [ $(( $(date +%s) - T0 )) -lt 1200 ]; do n=$((n+1)); d=${D[$((RANDOM%9))]}; e=${D[$((RANDOM%9))]}
adb shell am start -n $PKG/.ui.MainActivity >/dev/null 2>&1; sleep 2; tp 976 208 2; tp 540 900 1; tp 540 900 $d; sz 720x1280 360; sleep $e; adb shell am start -n $PKG/.ui.MainActivity >/dev/null 2>&1; sleep 2; tp 360 500 0.5; sz 1080x2340 420; sleep $e; tp 942 1843 $d; sz 1600x2560 320; sleep 2; sz 1080x2340 420; sleep 2
if adb logcat -d -b crash | grep -q "FATAL EXCEPTION"; then echo "crash at loop $n, waits $d $e" >> $OUT/resize.txt; adb logcat -d -b crash >> $OUT/crash-full.txt; adb logcat -d -t 400 >> $OUT/around.txt; adb logcat -c -b crash; fi; [ $n = 3 ] && $U shot loop3; done
echo "$n loops, crashes $(grep -c 'FATAL EXCEPTION' $OUT/crash-full.txt 2>/dev/null)" >> $OUT/resize.txt; $U shot end; cat $OUT/resize.txt
