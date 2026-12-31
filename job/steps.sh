export OUT; U="python3 ui.py"
prefs() { (adb shell cat /data/data/$PKG/shared_prefs/dominoes.xml | cut -c1-6000; adb shell ls -lR /data/data/$PKG/files | head -60) > $OUT/prefs-$1.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' >> $OUT/prefs-$1.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U shot $1; $U text $1; }
size 1080x2340 420
adb root; sleep 3; adb install -r old.apk; go 12; see old-1-home
$U tap "Daily puzzle"; sleep 2; python3 play.py; see old-2-puzzle; $U tap Menu; sleep 1
$U tap "Quick match"; sleep 2; $U tap "legal tile"; $U tap "Open with"; sleep 4; see old-3-game; $U tap Menu; sleep 1
$U tap "Play & pass"; sleep 1; $U tap "Mexican Train"; sleep 1; $U tap PLAY; sleep 1; $U tap START; sleep 3; see old-4-train; $U tap Menu; sleep 1
$U tap "Saved tables"; sleep 1; see old-5-tables; $U tap "Mexican Train" last; sleep 1; $U tap "Rename table"; sleep 1; adb shell input keyevent 123; for i in $(seq 1 16); do adb shell input keyevent 67; done; adb shell input text Friday; sleep 1; $U tap SAVE; sleep 3
$U tap Settings last; sleep 2; $U tap Walnut; sleep 1; $U tap Slate; sleep 1; $U tap Ivory; sleep 1; $U tap Glass; sleep 1; $U tap "Sort hand by pip count"; $U tap "Perspective tabletop"; see old-6-settings; $U tap Statistics last; sleep 2; see old-7-stats; prefs old
adb shell input keyevent 3; sleep 2; adb shell am force-stop $PKG; adb install -r app.apk; go 12; see new-1-home; $U tap "Resume match"; sleep 3; see new-2-train; $U tap Menu; sleep 1; $U tap "Saved tables"; sleep 1; see new-3-tables; $U tap CLOSE; sleep 1
$U tap Statistics last; sleep 2; see new-4-stats; $U tap Settings last; sleep 2; see new-5-settings; prefs new
$U tap Automatic; sleep 1; see list; $U tap Deutsch; sleep 3; see de-1-settings; $U tap Spielen last; sleep 2; see de-2-home; $U tap "Gespeicherte Tische"; sleep 1; see de-3-tables; $U tap "Klassisch mit Ziehen" last; sleep 1; $U tap "Tisch fortsetzen"; sleep 3; see de-4-game
adb shell settings put system user_rotation 1; sleep 4; see de-5-side; adb shell settings put system user_rotation 0; sleep 4; see de-6-back; $U tap Menü; sleep 1
$U tap Einstellungen last; sleep 2; $U tap Deutsch; sleep 1; $U tap Türkçe; sleep 3; see tr-1-settings; $U tap İstatistik last; sleep 2; see tr-2-stats; $U tap "Maç geçmişini temizle"; sleep 1; see tr-3-ask; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; go 12; see tr-4-restart; $U tap Ayarlar last; sleep 2; $U tap Türkçe; sleep 1; $U tap Otomatik; sleep 3; see auto; prefs after
$U tap Play last; sleep 1; $U tap "Resume match"; sleep 3; see auto-2-game
adb shell cmd locale set-app-locales $PKG --locales ru-RU; sleep 2; adb shell am force-stop $PKG; go 12; see sys-ru
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
