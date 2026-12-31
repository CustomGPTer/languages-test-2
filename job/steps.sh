export OUT; U="python3 ui.py"; D=/data/data/$PKG/files
size 1080x2340 420
saved() { sleep 3; for f in settings library podcasts; do adb shell cat $D/$f.json > $OUT/$f-$1.json; done; adb shell cat /data/data/$PKG/shared_prefs/language.xml > $OUT/language-$1.txt 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 > $OUT/version-$1.txt; adb shell dumpsys notification --noredact | grep -oE "NotificationChannel\{mId='[a-z_]*', mName=[^,]*" | grep -E "episodes|default_channel" | sort -u > $OUT/channels-$1.txt; }
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
shade() { adb shell cmd statusbar expand-notifications; sleep 3; $U shot $1; adb shell cmd statusbar collapse; sleep 1; }
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 14; $U tap Discover; sleep 3; $U shot old-discover; $U tap Sports; sleep 2; $U tap "All Sports"; sleep 2
adb shell input tap 200 1100; sleep 9; $U shot old-podcast; $U tap "Add to My podcasts"; sleep 2; adb shell input tap 400 1500; sleep 7; $U shot old-playing
$U tap "Home"; sleep 2; $U tap Settings; $U tap "1.5×"; $U tap "Dark"; $U tap "Large"; $U shot old-settings; saved old; adb shell am force-stop $PKG
adb install -r app.apk; go 12; $U shot new-home; $U tap Settings; $U shot new-settings; $U text new-settings; saved new; python3 - <<'P'
import json,os
o=os.environ['OUT']; r=[]
for f in ('settings','library','podcasts'):
    a,b=(json.load(open(f'{o}/{f}-{x}.json')) for x in ('old','new')); r.append(f'{f}: '+('SAME' if a==b else 'DIFFERENT '+str([k for k in a if a[k]!=b.get(k)] if isinstance(a,dict) else [len(a),len(b)])))
open(o+'/kept.txt','w').write('\n'.join(r)+'\n'); print('\n'.join(r))
P
lang() { $U tap "$1"; sleep 1; $U tap "$2" last; sleep 5; $U shot "lang-$3-settings"; $U text "lang-$3"; }
lang Language Deutsch de; saved de; $U tap Start; sleep 2; $U shot lang-de-home; adb shell input tap 400 510; sleep 8; $U shot lang-de-playing; adb shell cmd statusbar expand-notifications; sleep 3; $U shot lang-de-shade; $U text shade-de; adb shell cmd statusbar collapse; sleep 1; saved de2
$U tap Einstellungen; lang Sprache "Русский" ru; $U tap "Библиотека"; sleep 2; $U shot lang-ru-library; adb shell am force-stop $PKG; go 10; $U shot lang-ru-restart; saved ru
$U tap "Настройки"; lang "Язык" "Автоматически" auto; $U text auto; adb shell cmd locale set-app-locales $PKG --user 0 --locales fr; sleep 5; $U shot auto-fr; $U text auto-fr; adb shell cmd locale set-app-locales $PKG --user 0 --locales ''; sleep 5; $U shot auto-en; saved end
adb logcat -d -b crash | tail -60 > $OUT/crash.txt
