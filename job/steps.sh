export OUT; U="python3 ui.py"; D=/data/data/$PKG; adb root >/dev/null 2>&1; sleep 3
F="settings workouts sessions"
state() { for f in $F; do echo "== $f"; adb shell cat $D/files/data/$f.json; echo; done > $OUT/state-$1-$API.txt; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $OUT/state-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
size 1080x2340 420
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; go 14; adb shell am force-stop $PKG; sleep 1
mkdir -p d; adb shell ls -la $D/files $D/files/data > $OUT/files-$API.txt
for f in $F; do adb shell cat $D/files/data/$f.json > d/$f.json; done; [ -s d/workouts.json ] || { go 10; $U tap "I understand"; sleep 3; adb shell am force-stop $PKG; for f in $F; do adb shell cat $D/files/data/$f.json > d/$f.json; done; }
[ -s d/settings.json ] && head -c1 d/settings.json | grep -q '{' || echo '{}' > d/settings.json; python3 seed.py d
for f in $F; do adb push d/$f.json /data/local/tmp/$f.json; adb shell "cp /data/local/tmp/$f.json $D/files/data/$f.json; rm -f $D/files/data/$f.json.bak; chown \$(stat -c %u:%g $D) $D/files/data/$f.json; chmod 600 $D/files/data/$f.json; restorecon -R $D/files"; done
at() { sleep 1; $U shot $1-$API; $U text $1-$API; if grep -qE "^(Workout complete|Тренировка завершена)$" $OUT/text-$1-$API.txt; then echo "$1 SUMMARY"; elif grep -qE "^(Quick start|Быстрый старт)$" $OUT/text-$1-$API.txt && grep -qE "^(Home|Главная)$" $OUT/text-$1-$API.txt; then echo "$1 HOME"; else echo "$1 OTHER: $(head -5 $OUT/text-$1-$API.txt | tr '\n' ';')"; fi | tee -a $OUT/where-$API.txt; }
front() { adb shell dumpsys activity activities | grep -m1 -E 'topResumedActivity|mResumedActivity' | grep -q $PKG && echo "$1 app in front" || echo "$1 app closed"; }
short() { adb shell am start -a android.intent.action.VIEW -d "redline://last" $PKG >/dev/null 2>&1; sleep 3; $U tap "$1"; sleep ${2:-32}; }
# the live version, to see the fault
go 10; at old-start; short Start; at old-ended; $U tap Done; at old-done; $U tap Back; at old-arrow; adb shell am force-stop $PKG; go 9; state old
# the update keeps everything
adb install -r app.apk; sleep 3; go 10; at new-start; state new
# a workout that ends by itself, then Done
short Start; at new-ended; $U tap Done; at new-done; $U tap Workouts; at new-workouts; $U tap History; at new-history; $U tap Progress; at new-progress; $U tap Home; at new-hometab
adb shell input keyevent 3; sleep 2; go 4; at new-return; adb shell input keyevent 4; sleep 2; front new-back >> $OUT/where-$API.txt
# started from the Workouts tab, then Done
go 8; $U tap Workouts; short Start; at tab-ended; $U tap Done; at tab-done; $U tap Workouts; at tab-workouts; $U tap Home; at tab-home
# the arrow at the top
short Start; at arrow-ended; $U tap Back; at arrow-done
# Delete
short Start; at delete-ended; $U tap "Delete this session"; $U shot delete-ask-$API; $U tap Delete; at delete-done; state deleted
# stopped early, then Done
short Start 7; $U tap Finish; sleep 1; $U tap "Save and finish"; sleep 3; at early-ended; $U tap Done; at early-done
# in Russian
$U tap Settings; $U tap Language; $U tap "Русский" last; sleep 4; adb shell am force-stop $PKG; go 9; at ru-start; short "Начать"; at ru-ended; $U tap "Готово"; at ru-done; short "Начать"; $U tap "Назад"; at ru-arrow
state end; adb logcat -d -b crash | tail -60 > $OUT/crash-$API.txt
cat $OUT/where-$API.txt
