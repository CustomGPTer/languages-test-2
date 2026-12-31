row() { tr '\n' '|' < $OUT/text-$1.txt | grep -oE "$2" | head -1; }
own() { $U tap "Type 1"; sleep 1; $U tap "Add your own material"; sleep 2; adb shell input tap $(boxes | sed -n 1p | cut -d' ' -f1,2); adb shell input text "$1"; }
save() { adb shell input keyevent 111; sleep 1; $U tap "$1"; sleep 2; }
# the live version, with a material and a setting saved
own Oldmix; try 2 1.5 "live, loose"; try 3 2.05 "live, compacted"; save Save; $U shot old-home; $U text old-home
$U tap Settings; $U tap "Bulk bag"; sleep 1; try 1 0.9 "live, bulk bag"; $U tap Save; sleep 1
adb install -r app.apk | tail -1; adb shell am start -n $PKG/.MainActivity >/dev/null; sleep 8; say "== updated to $(adb shell dumpsys package $PKG | grep -m1 -oE 'versionName=[0-9.]+')"
$U shot new-home; $U text new-home; say "home after the update: $(tr '\n' '|' < $OUT/text-new-home.txt | cut -c1-160)"
$U tap Settings; $U text s1; say "bulk bag kept: $(row s1 'Weight of one bulk bag\|[^|]*')"
$U tap "Bulk bag"; sleep 1; try 1 0,85 "bulk bag"; $U shot bag; $U tap Save; sleep 1; $U text s2; say "   saved: $(row s2 'Weight of one bulk bag\|[^|]*')"
$U tap "Default layer depth"; sleep 1; try 1 1,200 "layer depth, mm"; $U tap Save; sleep 1; $U text s3; say "   saved: $(row s3 'until you type a depth\|[^|]*')"
$U tap "Wagon payloads"; sleep 1; $U text w1; $U tap "Counted by weight"; sleep 1; try 1 17,5 "wagon payload"; $U tap Save; sleep 1; $U text w2; say "   first wagon was: $(row w1 'Counted by weight\|[^|]*') now: $(row w2 'Counted by weight\|[^|]*')"
adb shell input keyevent 4; sleep 1; adb shell input keyevent 4; sleep 1; adb shell am force-stop $PKG; adb shell am start -n $PKG/.MainActivity >/dev/null; sleep 6
$U tap Oldmix; sleep 1; $U tap "Add your own material"; sleep 2; adb shell input tap $(boxes | sed -n 1p | cut -d' ' -f1,2); adb shell input text Trial
try 2 0,9 "loose"; try 3 2,1 "compacted"; try 4 5,2 "carbon"; adb shell input keyevent 111; sleep 1; $U shot own; try 4 5.25 "carbon, point"; save Save; $U text saved; $U shot saved; say "saved material: $(tr '\n' '|' < $OUT/text-saved.txt | cut -c1-260)"
$U tap Trial; sleep 1; $U text list; say "in the list: $(row list 'Trial\|[^|]*') / $(row list 'Oldmix\|[^|]*')"; adb shell input keyevent 4; sleep 1
$U tap Settings; $U tap Language; $U tap Deutsch; sleep 3; $U tap "Big Bag"; sleep 1; try 1 0,75 "German, bulk bag, comma"; try 1 0.65 "German, bulk bag, point"; $U shot de-bag
