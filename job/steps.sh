export OUT; U="python3 ui.py"; P=07700900123
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
see() { $U text $1; $U shot $1; }
pin() { for d in 1 2 3 4; do $U tap $d; done; sleep 3; }
side() { python3 - "$1" <<'Y'
import ui,sys,time
for i in range(7):
    c=[b for t,b in ui.nodes() if t==sys.argv[1]]
    if c: ui.adb('shell','input','tap','960',str((c[0][1]+c[0][3])//2+20)); time.sleep(1.5); break
    ui.scroll()
else: print('NOT FOUND',sys.argv[1])
Y
}
packs() { adb shell "cd /data/data/$PKG/cache/shared && for f in *.zip; do unzip -l \"\$f\"; unzip -p \"\$f\" \"Read me.txt\" Fingerprints.txt; done" > $OUT/pack-$1.txt 2>&1; }
files() { (adb shell ls -lR /data/data/$PKG/files; adb shell cat /data/data/$PKG/shared_prefs/language.xml; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode|primaryCpuAbi') > $OUT/files-$1.txt 2>&1; }
size 1080x2340 420
adb install -r old.apk > $OUT/install-old.txt 2>&1; for p in RECORD_AUDIO READ_PHONE_STATE READ_CALL_LOG READ_CONTACTS POST_NOTIFICATIONS READ_MEDIA_AUDIO; do adb shell pm grant $PKG android.permission.$p; done
adb shell settings put secure enabled_accessibility_services $PKG/$PKG.capture.GuardService; adb shell settings put secure accessibility_enabled 1
go 16; $U tap "Get started"; $U tap Next last; pin; pin; $U tap Next last; $U tap Next last; $U tap Next last; $U tap Next last; $U tap "Open CallGuard"; sleep 3
$U tap Settings; sleep 2; side "Write down what was said"; $U tap "People I trust"; sleep 2; $U tap "Add someone"; sleep 1; $U tap Name; adb shell input text Sarah; sleep 1; $U tap Save last; sleep 1; see old-trusted; $U tap Back; sleep 2; $U tap Dark; sleep 1; see old-settings; $U tap Back; sleep 2
adb emu gsm call $P; sleep 7; adb shell input keyevent 5; sleep 1; adb emu gsm accept $P; sleep 14; adb emu gsm cancel $P; sleep 14
go 6; $U tap "07700 900123"; sleep 2; $U tap "This was a scam"; sleep 1; $U tap "What did they say"; adb shell input text "Said_he_was_the_bank"; sleep 1; see old-call; files old
adb shell am force-stop $PKG; adb install -r app.apk > $OUT/install-new.txt 2>&1; go 14; pin; see new-home; $U tap "07700 900123"; sleep 2; $U tap "Said_he"; see new-note; $U tap "Make evidence pack"; sleep 4; see new-pack; packs en; $U tap Close; sleep 1; $U tap "Check it now"; sleep 3; see new-checked; $U tap Back; sleep 2
$U tap Settings; sleep 2; see new-settings; $U tap "People I trust"; sleep 2; see new-trusted; $U tap Back; sleep 2; $U tap Language; sleep 2; see langlist
$U tap Deutsch; sleep 6; see de-lang; files de; $U tap "Zurück"; sleep 2; see de-settings; $U tap "Zurück"; sleep 2; see de-home; $U tap "07700 900123"; sleep 2; $U tap "Paket erstellen"; sleep 4; see de-pack; packs de; $U tap "Schließen"; sleep 1; $U tap "Zurück"; sleep 2
$U tap Einstellungen; sleep 2; $U tap Sprache; sleep 2; $U tap "हिन्दी"; sleep 6; see hi-lang
adb shell am force-stop $PKG; go 12; see hi-lock; pin; see hi-home; $U tap "सेटिंग"; sleep 2; $U tap "भाषा"; sleep 2; $U tap "अपने-आप"; sleep 6; see auto-lang; $U tap Back; sleep 2; see auto-settings; files after
adb logcat -d -b crash | tail -60 > $OUT/crash.txt
