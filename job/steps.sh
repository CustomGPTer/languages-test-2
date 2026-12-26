export OUT; U="python3 ui.py"
prefs() { adb shell cat /data/data/$PKG/shared_prefs/torus.xml > $OUT/prefs-$1-$API.txt; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $OUT/prefs-$1-$API.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
TV=$(adb shell pm list features | grep -c "software.leanback$" | sed "s/[2-9]/1/")
[ "$TV" = 1 ] || size 1080x2340 420; echo "tv=$TV" > $OUT/tv.txt
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 20; $U shot old-$API-home; $U tap Settings; $U tap Dark; $U tap Language; $U shot old-$API-list; $U tap Deutsch last; sleep 3; $U shot old-$API-german; $U text old-$API; prefs old; adb shell am force-stop $PKG
adb install -r app.apk; go 14; $U shot new-$API-home; $U text new-home-$API; $U tap Einstellungen; $U shot new-$API-settings; $U text new-$API; prefs new
P=Sprache
if [ "$TV" = 1 ]; then
 $U tap Sprache; $U shot tv-$API-list; for i in $(seq 1 14); do adb shell input keyevent 20; sleep 0.4; done; sleep 1; $U shot tv-$API-list-end; adb shell input keyevent 23; sleep 5; $U shot tv-$API-picked; $U text tv-picked-$API; prefs tvpicked
else
for N in "Italiano|Lingua|Home|Impostazioni" "Türkçe|Dil|Ana sayfa|Ayarlar" "Bahasa Indonesia|Bahasa|Beranda|Setelan" "Polski|Język|Start|Ustawienia"; do
 IFS='|' read T NP H S <<< "$N"; $U tap "$P"; $U shot list-$API-before-$NP; $U tap "$T" last; sleep 3; $U shot lang-$API-$S; $U text lang-$API-$S; $U tap "$H"; sleep 2; $U shot lang-$API-$S-home; $U text home-$API-$S; $U tap "$S"; P=$NP
done
prefs after
$U tap Język; for i in 1 2 3; do $U scroll up; done; $U tap "Automatycznie" ; sleep 3; $U text auto-$API
if [ "$API" -ge 33 ]; then for L in id it tr-TR pl-PL id-ID; do adb shell cmd locale set-app-locales $PKG --locales $L; adb shell am force-stop $PKG; go 9; $U shot sys-$API-$L; $U text sys-$API-$L; done; adb shell cmd locale get-app-locales $PKG > $OUT/syslocale-$API.txt; fi
fi
prefs final; adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
