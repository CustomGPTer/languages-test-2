export OUT; U="python3 ui.py"; D=/data/data/$PKG; LIMIT=900
q() { adb shell "sqlite3 $D/databases/noise.db \"$1\""; }
state() { { adb shell dumpsys package $PKG | grep -E 'versionName|versionCode'; adb shell cat $D/shared_prefs/settings.xml; for t in sessions samples events reports report_links revisions exposure coverage assessments calibration; do echo "$t $(q "SELECT COUNT(*) FROM $t")"; done; q "SELECT id,title,area,status,reason FROM sessions"; q "SELECT id,title,purpose,substr(recs,1,60) FROM reports"; q "SELECT revision,file,hash,summary FROM revisions"; adb shell "cd $D/files/issued && sha256sum *"; adb shell dumpsys notification | grep -o "NotificationChannel{mId='\(monitor\|alerts\)', mName=[^,]*" | sort -u; } > $OUT/state-$1.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-7}; }
nav() { adb shell input tap $((108+216*$1)) 2130; sleep 2; }
bottom() { for i in 1 2 3 4 5 6 7; do $U scroll; done; }
save() { sleep 2; $U shot picker-$1; $U tap SAVE last; sleep ${2:-6}; $U shot saved-$1; }
size 1080x2340 420
adb install -r old.apk; for p in RECORD_AUDIO POST_NOTIFICATIONS; do adb shell pm grant $PKG android.permission.$p; done
go 6; adb shell am force-stop $PKG; O=$(adb shell stat -c %u:%g $D | tr -d '\r')
adb shell "cp /sdcard/Download/seed.db $D/databases/noise.db; rm -f $D/databases/noise.db-*; chown $O $D/databases/noise.db; chmod 660 $D/databases/noise.db; restorecon -R $D/databases"
go 6; nav 4; bottom; $U tap "Encrypted backup"; $U tap "Backup password" last; adb shell input text 22222222; sleep 1; $U shot old-password; $U tap CONTINUE; save old-backup 9
adb shell am force-stop $PKG; state old
adb install -r app.apk; state updated
adb install -r walk.apk; walk new plan-new.txt 1; state new
adb shell am force-stop $PKG; go 6; $U shot ru-restart
nav 4; bottom; $U tap "Восстановить зашифрованную копию"; $U tap "Пароль копии" last; adb shell input text 22222222; sleep 1; $U shot ru-password; $U tap "ВЫБРАТЬ КОПИЮ"; sleep 1; $U shot ru-replace; $U tap "ПОДТВЕРДИТЬ"; sleep 4; $U shot ru-pick; F=$(adb shell ls -t /sdcard/Download | tr -d '\r' | grep nmb | head -1); $U tap "$F"; sleep 9; $U shot ru-restored; $U text ru-restored; state restored
nav 3; $U tap "Открыть отчёт"; $U tap "Скачать выпущенный PDF"; save ru-issued 9
nav 4; bottom; $U tap "Зашифрованная копия"; $U tap "Пароль копии" last; adb shell input text 22222222; sleep 1; $U tap "ПРОДОЛЖИТЬ"; save ru-backup 12; state ru-backup
adb shell ls -l /sdcard/Download > $OUT/downloads.txt; rm -f push/seed.db; adb shell rm /sdcard/Download/seed.db; adb pull /sdcard/Download/. $OUT/files >/dev/null; (cd $OUT/files; sha256sum *.pdf issued/* > ../sums.txt)
adb logcat -d -b crash | tail -40 > $OUT/crash-new.txt
