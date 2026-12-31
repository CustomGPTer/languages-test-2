export OUT; U="python3 ui.py"; S=/storage/emulated/0/Pictures
list() { { echo "== $2 $1"; adb shell "cd $S/$2 && ls -l && md5sum *"; } >> $OUT/files.txt; }
go() { adb shell am force-stop $PKG; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-10}; }
ren() { # tag album albums-tab more set-item rename-button
 list before $2; $U tap "$3" last; $U tap "$2"; sleep 2; $U shot $1-1-album; python3 hold.py IMG_2040.jpg; $U tap IMG_2041.jpg; $U tap IMG_2042.jpg; $U shot $1-2-chosen; $U text $1-chosen
 $U tap "$4"; $U tap "$5"; sleep 1; $U shot $1-3-box; adb shell input text Trip; sleep 2; $U shot $1-4-typed; $U text $1-typed; $U tap "$6"; sleep 1; $U shot $1-5-after; sleep 5; $U shot $1-6-later; $U text $1-later
 list after $2; adb shell content query --uri content://media/external/images/media --projection _data | grep "$2" > $OUT/index-$1.txt; }
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device; size 1080x2340 420
adb shell mkdir -p $S/Setone $S/Settwo
i=0; for a in Setone Settwo; do for n in 0 1 2; do adb push pic$((n+i)).jpg $S/$a/IMG_204$n.jpg >/dev/null; adb shell touch -d "2026-12-2$((8-n))T10:00:00" $S/$a/IMG_204$n.jpg; done; i=2; done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
adb install -r app.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; adb shell appops set --uid $PKG MANAGE_EXTERNAL_STORAGE allow
adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 > $OUT/files.txt
go 14; $U tap "Open my photos"; sleep 5
ren en Setone Albums More "Rename as a set" Rename
if [ "$GERMAN" = 1 ]; then adb shell cmd locale set-app-locales $PKG --user 0 --locales de; sleep 3; go 10; ren de Settwo Alben Mehr "Als Serie umbenennen" Umbenennen; fi
adb shell "find $S -type f" > $OUT/all.txt; adb logcat -d -b crash | grep -A25 "$PKG" | head -60 > $OUT/crash.txt; cat $OUT/files.txt
