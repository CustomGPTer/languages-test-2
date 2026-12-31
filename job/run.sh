#!/bin/bash
# Runs on the test phone's machine: takes this run's share of the jobs and walks them one by one.
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; cd job; source config.env; OUT=$PWD/../out; mkdir -p $OUT/shots
N=$(jq -r .inputs.name $GITHUB_EVENT_PATH); K=${N##*-w}; echo "share $K of $SHARES"
adb root >/dev/null 2>&1; sleep 2; adb wait-for-device
for s in window_animation_scale transition_animation_scale animator_duration_scale; do adb shell settings put global $s 0; done
adb shell settings put secure show_ime_with_hard_keyboard 0; adb shell settings put system accelerometer_rotation 0; adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1; adb shell settings put global hidden_api_policy 1; adb shell svc power stayon true; adb shell input keyevent 82
ls app.apk.part-* >/dev/null 2>&1 && cat app.apk.part-* > app.apk
adb install -r app.apk; adb install -r walk.apk; for f in p*.txt; do adb push $f /data/local/tmp/$f >/dev/null; done
i=0; while read -r tag lang q plan opts <&3; do i=$((i+1)); [ $(( (i-1) % SHARES + 1 )) = $K ] || continue
 w=$(grep -o 'w[0-9]*dp' <<< "$q" | head -1 | tr -dc 0-9); h=$(grep -o -- '-h[0-9]*dp' <<< "$q" | tr -dc 0-9); d=320; case $q in *xxhdpi*) d=480;; *xhdpi*) d=320;; *hdpi*) d=240;; *mdpi*) d=160;; esac
 font=1; X=""; G=""; for o in $opts; do case $o in font=*) font=${o#*=};; grant=*) G=$(tr , ' ' <<< "${o#*=}");; *=*) X="$X -e ${o%%=*} ${o#*=}";; esac; done
 adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null; adb shell wm size $((w*d/160))x$((h*d/160)); adb shell wm density $d; adb shell settings put system font_scale $font; adb shell settings put system user_rotation 0; sleep 2
 for g in $G; do case $g in *.*) ;; *) g=android.permission.$g;; esac; adb shell pm grant $PKG $g 2>/dev/null; done
 L=$lang; [ $lang = zh-CN ] && L=zh-Hans-CN; adb shell cmd locale set-app-locales $PKG --user 0 --locales $L >/dev/null 2>&1; echo "$(date +%T) $tag $lang $q"
 timeout ${LIMIT:-420} adb shell am instrument -r -w -e tag $tag -e lang $lang -e plan /data/local/tmp/$plan -e scale ${SCALE:-0.5} $X uk.jj.walk/uk.jj.walk.Walker > run.txt 2>&1 </dev/null
 tr -d '\r' < run.txt | grep -a 'INSTRUMENTATION_STATUS: w=' | sed 's/^INSTRUMENTATION_STATUS: w=//' >> $OUT/walk.txt
 grep -aq 'INSTRUMENTATION_CODE: -1' run.txt || { echo "ERROR|$tag did not finish" >> $OUT/walk.txt; { echo "== $tag"; tail -20 run.txt; adb logcat -d -b crash | tail -40; } >> $OUT/fail.txt; adb logcat -c; }
 adb pull /sdcard/Android/data/$PKG/files/walk/. $OUT/shots/ >/dev/null 2>&1 </dev/null
done 3< jobs.txt; ls $OUT/shots | wc -l; head -c 3000 $OUT/fail.txt 2>/dev/null; true
