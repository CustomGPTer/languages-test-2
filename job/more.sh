$U tap Settings; sleep 1; $U text settings
$U tap "Bulk bag weight"; sleep 1; try 1 0,85 "Bulk bag weight"; $U shot bag; $U tap Cancel
$U tap "Default layer depth"; sleep 1; try 1 1,200 "Layer depth (mm)"; $U tap Cancel
$U tap "Wagon payloads"; sleep 1; $U tap "counted"; $U tap "Counted by weight"; sleep 1; try 1 17,5 "Wagon payload"; $U shot wagon; $U tap Save; sleep 1; $U text wagons; say "   wagons now: $(tr '\n' '|' < $OUT/text-wagons.txt | cut -c1-300)"
adb shell input keyevent 4; sleep 1; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell am start -n $PKG/.MainActivity >/dev/null; sleep 6
B=$(python3 - <<'P'
import sys; sys.argv=['ui']; exec(open('ui.py').read().split("if __name__")[0])
for t,b in nodes(): print(t,b)
P
); echo "$B" | head -30 > $OUT/home.txt
$U tap "Loose"; $U text picker-maybe
$U tap "Type 1"; sleep 1; $U text picker; $U tap "Add your own material"; sleep 2; $U text own; boxes > $OUT/boxes.txt
adb shell input tap $(boxes | sed -n 1p | cut -d' ' -f1,2); adb shell input text Trial; adb shell input keyevent 111
try 2 0,9 "Loose density"; try 3 2,1 "Compacted density"; try 4 5,2 "Carbon factor"; adb shell input keyevent 111; sleep 1; $U shot own; $U text own2; say "   own material page: $(tr '\n' '|' < $OUT/text-own2.txt | cut -c1-400)"
try 2 0.9 "Loose density, point"; try 3 2.1 "Compacted density, point"
