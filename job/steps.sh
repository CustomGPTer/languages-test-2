export OUT; U="python3 ui.py"; D=/data/data/$PKG; S=$PKG/.rec.RecorderService
go() { adb shell am start -n $PKG/.MainActivity </dev/null >/dev/null 2>&1; sleep ${1:-6}; }
fix() { adb emu geo fix $1 $2 60 </dev/null >/dev/null; }
drive() { for i in 1 2 3 4 5 6 7 8; do fix -1.523$i 53.81$i; sleep 1.5; done; }
lib() { adb shell am start -n $PKG/.MainActivity -a $PKG.LIBRARY </dev/null >/dev/null; sleep 6; }
pack() { adb shell am force-stop $PKG </dev/null; adb shell rm -rf $D/cache/share </dev/null; lib; $U shot "lib-$1" </dev/null; $U text "lib-$1" </dev/null
 for t in 1 2 3; do adb shell input tap 240 ${Y:-1165} </dev/null; sleep 5; $U text "play-$1" </dev/null; grep -qxF "$2" "$OUT/text-play-$1.txt" && break; done
 $U shot "play-$1" </dev/null; $U tap "$2" </dev/null; sleep 1; $U shot "making-$1" </dev/null; $U text "making-$1" </dev/null
 for t in $(seq 1 30); do F=$(adb shell find $D/cache/share -name '*.pdf' </dev/null 2>/dev/null | head -1 | tr -d '\r'); [ -n "$F" ] && break; sleep 3; done; sleep 6; $U shot "ev-$1" </dev/null; [ -n "$F" ] && adb pull "$F" "$OUT/evidence-$1.pdf" </dev/null >/dev/null; adb shell input keyevent 4 </dev/null; sleep 1; }
size 1080x2340 420
adb install -r old.apk; for q in CAMERA RECORD_AUDIO ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION POST_NOTIFICATIONS; do adb shell pm grant $PKG android.permission.$q; done
adb shell cmd deviceidle whitelist +$PKG >/dev/null
fix -1.5230 53.8100; go 8; adb shell am force-stop $PKG; O=$(adb shell stat -c %U $D | tr -d '\r'); adb push dashwise.xml /data/local/tmp/ >/dev/null
adb shell "mkdir -p $D/shared_prefs; cp /data/local/tmp/dashwise.xml $D/shared_prefs/; chown -R $O:$O $D/shared_prefs; restorecon -R $D/shared_prefs"
go 9; adb shell am start-foreground-service -n $S -a $PKG.START >/dev/null; drive; drive; adb shell am startservice -n $S -a $PKG.SAVE >/dev/null; sleep 4; adb shell am startservice -n $S -a $PKG.STOP >/dev/null; sleep 6
pack old-en "Evidence pack"
adb install -r app.apk; go 6
API=$(adb shell getprop ro.build.version.sdk | tr -d '\r'); P=Language
while IFS='|' read -r c e d v n b T l s <&3; do
 if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales $c </dev/null; sleep 1; pack $c "$e"
 else adb shell am force-stop $PKG </dev/null; go 8; $U tap "${NS:-Settings}" </dev/null; $U tap "$P" </dev/null; $U tap "$T" last </dev/null; sleep 4; $U shot "lang-$c" </dev/null; $U text "lang-$c" </dev/null; P="$l"; NS="$s"; pack $c "$e"; fi
done 3< langs.txt
if [ $API -ge 33 ]; then adb shell am force-stop $PKG; go 8; $U tap Settings; $U tap Language; $U tap Français last; sleep 4; $U shot chosen-fr; $U text chosen-fr; adb shell cmd locale get-app-locales $PKG > $OUT/chosen.txt
 while IFS='|' read -r c e d v n b T l s <&3; do case $c in ru|de) adb shell cmd locale set-app-locales $PKG --locales $c </dev/null; adb shell am force-stop $PKG </dev/null; lib; adb shell input tap 240 1165 </dev/null; sleep 6; $U tap "$d" </dev/null; sleep 5; $U shot edit-$c </dev/null; $U text edit-$c </dev/null; $U tap "$v" </dev/null; sleep 2; $U shot saving-$c </dev/null; $U text saving-$c </dev/null; sleep 45; $U shot edited-$c </dev/null; $U text edited-$c </dev/null;; esac; done 3< langs.txt; fi
adb shell am force-stop $PKG; adb shell ls -laR /sdcard/Movies/Dashwise > $OUT/movies.txt; for f in $(adb shell ls -t /sdcard/Movies/Dashwise | tr -d '\r' | head -2); do adb pull /sdcard/Movies/Dashwise/$f $OUT/ >/dev/null; done
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt; adb logcat -d | grep -iE 'dashwise' | grep -E ' [EW] ' | tail -60 > $OUT/log.txt
