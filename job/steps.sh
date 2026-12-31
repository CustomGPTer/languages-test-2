export OUT; U="python3 ui.py"
save() { adb shell cat /data/data/$PKG/shared_prefs/lightbox.xml > $OUT/prefs-$1.txt; for f in lightbox.db lightbox; do adb exec-out cat /data/data/$PKG/databases/$f > $OUT/db-$1 2>/dev/null && [ $(stat -c %s $OUT/db-$1) -gt 500 ] && break; done; adb shell ls /data/data/$PKG/databases /data/data/$PKG/shared_prefs > $OUT/files-$1.txt; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $OUT/files-$1.txt
 adb exec-out cat /data/data/$PKG/databases/$(adb shell ls /data/data/$PKG/databases | tr -d '\r' | grep wal | head -1) > $OUT/db-$1-wal 2>/dev/null; }
go() { adb shell am force-stop $PKG; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
size 1080x2340 420
adb shell mkdir -p /sdcard/DCIM/Camera /sdcard/Pictures/Holiday
for i in 0 1 2; do adb push pic$i.jpg /sdcard/DCIM/Camera/IMG_204$i.jpg >/dev/null; done; for i in 3 4; do adb push pic$i.jpg /sdcard/Pictures/Holiday/HOL_$i.jpg >/dev/null; done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; adb shell appops set --uid $PKG MANAGE_EXTERNAL_STORAGE allow
go 14; $U shot old-1; $U tap "Open my photos"; sleep 4; $U shot old-2-photos; $U text old-photos
$U tap "IMG_2041.jpg"; sleep 3; $U tap Favourite; sleep 1; $U shot old-3-viewer; adb shell input keyevent 4; sleep 2
$U tap More; $U tap Settings; $U tap "Look and viewing"; $U tap Theme; $U tap Light; sleep 1; $U tap "Opening screen"; $U tap Albums last; sleep 1; $U shot old-4-look; adb shell input keyevent 4; sleep 1
$U tap Privacy; $U tap "Date and time"; $U shot old-5-privacy; adb shell input keyevent 4; sleep 1; $U shot old-6-settings; $U text old-settings; adb shell input keyevent 4; sleep 2
$U tap Albums last; $U shot old-7-albums; $U text old-albums; $U tap Holiday; sleep 2; $U tap More; $U tap "Sort by"; $U tap "Oldest first"; $U tap More; $U tap "Pin to the top"; sleep 2; save old; adb shell am force-stop $PKG
adb install -r app.apk; go 12; $U shot new-1; $U text new-1; $U tap Photos last; sleep 2; $U shot new-2-photos; $U text new-photos; $U tap More; $U tap Settings; sleep 1; $U shot new-3-settings; $U text new-settings; $U tap "Look and viewing"; $U shot new-4-look; $U text new-look; adb shell input keyevent 4; sleep 1; save new
P=Language
for N in "Deutsch|Sprache" "Русский|Язык" "हिन्दी|भाषा"; do IFS='|' read T NP <<< "$N"
 $U tap "$P"; sleep 1; $U tap "$T" last; sleep 4; $U shot lang-$NP; $U text lang-$NP; adb shell input keyevent 4; sleep 3; $U shot lang-$NP-home; $U text lang-$NP-home
 go 10; $U shot lang-$NP-restart; $U tap "$(case $NP in Sprache) echo Mehr;; Язык) echo Ещё;; *) echo और;; esac)"; $U tap "$(case $NP in Sprache) echo Einstellungen;; Язык) echo Настройки;; *) echo सेटिंग्स;; esac)"; sleep 1; P=$NP; done
$U tap "$P"; sleep 1; $U shot langdialog; $U tap "अपने-आप"; sleep 4; $U shot lang-automatic; $U text lang-automatic
adb shell cmd locale set-app-locales $PKG --user 0 --locales tr; sleep 4; $U shot system-tr; $U text system-tr; adb shell cmd locale set-app-locales $PKG --user 0 --locales "''"; sleep 3; $U shot system-back; $U text system-back
adb shell input keyevent 3; sleep 1; adb shell cmd statusbar expand-settings; sleep 2; $U shot tiles; adb shell cmd statusbar collapse
adb shell dumpsys notification | grep -A3 "pkg=$PKG\|AppSettings: $PKG" | head -20 > $OUT/channels.txt; adb shell dumpsys shortcut | grep -A25 "Package: $PKG" | head -40 > $OUT/shortcut.txt
save after; adb logcat -d -b crash | tail -60 > $OUT/crash.txt
