export OUT; U="python3 ui.py"; D=/data/data/$PKG
prefs() { adb shell "for f in \$(ls $D/shared_prefs/*.xml | sort); do echo == \$f; cat \$f; done; find $D/files -type f | sort" > $OUT/prefs-$1.txt; adb shell find /sdcard/Pictures -type f | sort >> $OUT/prefs-$1.txt; }
go() { adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-8}; }
back() { adb shell input keyevent 4; sleep 3; }
vid() { nav 135; adb shell input swipe 540 700 540 1500 200; sleep 1; $U tap "$1"; sleep 5; $U shot pick-$2; $U tap walk.mp4; sleep 9; }
nav() { adb shell input tap $1 2130; sleep 3; }
note() { adb shell dumpsys notification --noredact > /tmp/n.txt; grep -A60 "pkg=$PKG" /tmp/n.txt | grep -E 'android.title=|android.text=|channel=' | head -6 > $OUT/note-$1.txt; grep "mId='extraction'" /tmp/n.txt | cut -c1-260 | head -1 >> $OUT/note-$1.txt; }
pin() { for k in 2 5 8 0; do $U tap "=$k"; done; $U tap "=OK"; sleep 4; }
size 1080x2340 420
adb shell mkdir -p /sdcard/Movies; adb shell cp /sdcard/Download/walk.mp4 /sdcard/Movies/walk.mp4; adb shell content call --method scan_volume --uri content://media --arg external_primary >/dev/null; sleep 3
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 14; $U shot old-home; vid "Browse files" old; $U shot old-tips; $U tap "Got it"; sleep 3; $U shot old-editor; $U tap "Extract "; sleep 14; $U shot old-review; $U tap "Save all"; sleep 6; $U text old-review; back; back; $U shot old-back
nav 945; $U tap "=JPEG"; $U tap "± 1 s"; $U tap "=Light"; sleep 3; $U shot old-set; $U tap "Lock Frame Extract"; sleep 4; pin; $U shot old-pin; pin; sleep 2; $U text old-set; adb shell input keyevent 3; sleep 3; prefs old
adb install -r app.apk; sleep 5; go 14; $U shot new-lock; $U text new-lock; prefs new; pin; $U shot new-home; $U text new-home
pick() { nav 135; nav 945; $U tap "=$2"; sleep 3; $U shot p2-$4; $U tap "=$3"; sleep 5; $U shot p3-$4; $U text p3-$4; }
pick Settings Language Deutsch de; nav 405; $U shot de-proj; $U text de-proj; pick Einstellungen Sprache "Русский" ru; note ru; pick "Настройки" "Язык" "हिन्दी" hi; pick "सेटिंग्स" "भाषा" "简体中文" zh; prefs zh
nav 405; $U shot zh-proj; vid "浏览文件" zh; $U shot zh-editor; $U text zh-editor; $U tap "提取 "; sleep 1; adb shell input keyevent 3; sleep 2; note zhrun; sleep 40; note zhdone; adb shell cmd statusbar expand-notifications; sleep 3; $U shot zh-notes; adb shell cmd statusbar collapse; go 6; $U shot zh-back; pin; $U shot zh-review; $U text zh-review; $U tap "保存全部"; sleep 1; $U shot zh-saved; sleep 6
adb shell am force-stop $PKG; go 14; $U shot zh-restart; $U text zh-restart; pin; pick "设置" "语言" "自动" auto
adb shell "cmd locale set-app-locales $PKG --user 0 --locales hi"; sleep 6; go 6; $U text hi-live; $U shot hi-live; adb shell "cmd locale set-app-locales $PKG --user 0 --locales ''"; sleep 5; go 6; $U text en-back; prefs after; adb logcat -d -b crash | tail -60 > $OUT/crash.txt
