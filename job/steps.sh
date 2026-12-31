export OUT; U="python3 ui.py"; D=/data/data/$PKG
prefs() { { adb shell cat $D/shared_prefs/adzero.xml; adb shell ls -l $D/files $D/files/custom_lists $D/databases; adb shell "sqlite3 $D/databases/activity.db 'select * from daily; select category,blocked from category_daily; select domain,outcome,reason,category from history order by id desc limit 12'"; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode'; } > $OUT/prefs-$1-$API.txt 2>&1; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1-$API; $U text $1-$API; }
dns() { { echo "== $1"; for h in doubleclick.net googlesyndication.com example.com; do adb shell ping -c1 -W3 $h 2>&1 | head -2; done; adb shell dumpsys connectivity | grep -iE 'VPN.*(uk.jj|CONNECTED)' | head -3; } >> $OUT/dns-$API.txt; }
shade() { adb shell cmd statusbar expand-notifications; sleep 3; see $1; adb shell cmd statusbar collapse; sleep 1; }
size 1080x2340 420
adb root; sleep 3; adb install -r old.apk > $OUT/install-old-$API.txt 2>&1; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; adb shell appops set $PKG ACTIVATE_VPN allow
go 10; see old-setup; for i in 1 2 3; do $U tap "Continue →"; sleep 1; done; $U tap "Continue →"; $U tap "Approve Quad9"; sleep 2; $U tap "Continue →"; sleep 1; $U tap "Finish setup"; sleep 25; see old-home; dns old; sleep 4; shade old-shade
$U tap Settings last; sleep 2; $U tap "Theme ·"; sleep 2; $U tap Light; sleep 3; $U tap "History retention"; sleep 2; $U tap "30 days"; sleep 2; see old-settings
$U tap Filters last; sleep 2; $U scroll; $U scroll; $U scroll; $U tap Allowlist; sleep 2; $U tap "Add domain"; sleep 2; adb shell input text shop.example.org; sleep 1; $U tap Save; sleep 3; see old-allow; $U tap Done; sleep 1; $U tap Activity last; sleep 3; see old-activity; prefs old
adb install -r app.apk > $OUT/install-new-$API.txt 2>&1; go 12; see new-home; $U tap "Enable protection"; sleep 12; see new-on; dns new; sleep 4; $U tap Activity last; sleep 3; see new-activity; $U tap Filters last; sleep 2; $U scroll; $U scroll; $U scroll; $U tap Allowlist; sleep 2; see new-allow; $U tap Done; $U tap Settings last; sleep 2; see new-settings; prefs new
$U tap "Language ·"; sleep 2; see langlist; $U tap Deutsch; sleep 5; see de-settings; dns german; sleep 3; shade de-shade; $U tap Start last; sleep 3; see de-home; $U tap "Aktivität" last; sleep 3; see de-activity; $U scroll; $U scroll; $U scroll; see de-history
adb shell cmd statusbar add-tile $PKG/.ProtectionTile; sleep 1; adb shell cmd statusbar expand-settings; sleep 3; see de-tile; adb shell cmd statusbar collapse; sleep 2
$U tap Optionen last; sleep 2; $U tap "Sprache ·"; sleep 2; $U tap "हिन्दी"; sleep 5; see hi-settings; shade hi-shade; $U tap "होम" last; sleep 3; $U tap "सुरक्षा बंद करें"; sleep 4; see hi-off
adb shell am force-stop $PKG; go 10; see hi-restart; $U tap "सेटिंग्स" last; sleep 2; $U tap "भाषा ·"; sleep 2; $U tap "अपने-आप"; sleep 5; see auto; prefs after
if [ $API -ge 33 ]; then adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; adb shell am force-stop $PKG; go 10; see sys-ru; adb shell cmd locale set-app-locales $PKG --locales ""; sleep 2; fi
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
