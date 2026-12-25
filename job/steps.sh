export OUT; U="python3 ui.py"; D=/data/data/$PKG
prefs() { { adb shell "cd $D; ls -la files/room shared_prefs; cat files/room/players.json; echo; md5sum files/room/*; for f in shared_prefs/*.xml; do echo \"== \$f\"; cat \$f; done"; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; } > $OUT/prefs-$1.txt 2>&1; }
go() { adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-20}; }
k() { for x in "$@"; do adb shell input keyevent $x; sleep 0.7; done; sleep 1; }
stop() { adb shell input keyevent HOME; sleep 2; adb shell am force-stop $PKG; sleep 1; }
page() { adb forward tcp:18652 tcp:8652 >/dev/null; curl -s --max-time 10 http://127.0.0.1:18652/ > $OUT/page-$1.html; }
UP=19 DOWN=20 LEFT=21 RIGHT=22 OK=23 BACK=4
ENDS="$RIGHT $RIGHT $RIGHT $RIGHT $RIGHT"; FIRST="$LEFT $LEFT $LEFT $LEFT $LEFT"
sets() { k $DOWN $ENDS $LEFT $OK; k $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $DOWN $UP; }   # Settings, then its last row before Done: Language
who() { k $DOWN $ENDS $LEFT $LEFT $OK; k $DOWN $OK; $U shot $1-player; k $OK; $U shot $1-stats; k $RIGHT $RIGHT $RIGHT; $U shot $1-games; }
adb shell settings put secure immersive_mode_confirmations confirmed
size 1920x1080 320
adb install -r old.apk; go 26; $U shot old-first; stop
OWN=$(adb shell stat -c %U $D | tr -d '\r'); adb push room.json /data/local/tmp/room.json; adb shell "rm -rf $D/files/room; mkdir -p $D/files/room"
python3 - <<'P'
import json,subprocess
d=json.load(open('room.json'))
for n,t in d.items():
    open('/tmp/one','w').write(t); subprocess.run(['adb','push','/tmp/one','/data/local/tmp/one'],capture_output=True); subprocess.run(['adb','shell',f'cp /data/local/tmp/one /data/data/uk.jj.minefieldtv/files/room/{n}'])
P
adb shell "chown -R $OWN:$OWN $D/files; restorecon -R $D"
go; $U shot old-home; k $OK; $U shot old-play; k $OK; sleep 3; k $OK; sleep 3; $U shot old-game; k $BACK; $U shot old-pause; stop
go; $U shot old-home2; page old; who old; stop; prefs old
adb install -r app.apk; prefs updated; go; $U shot new-home; k $DOWN; $U shot new-home-down; k $OK; $U shot new-continue; k $OK; sleep 3; $U shot new-game; stop
go; who new; stop
go; sets; $U shot new-language; page new; k $RIGHT $RIGHT $RIGHT; $U shot de-settings; page de; k $BACK; $U shot de-home; k $FIRST $OK; $U shot de-continue; k $OK; sleep 3; $U shot de-game; k $BACK; $U shot de-pause; stop
go; $U shot de-restart; sets; k $RIGHT $RIGHT $RIGHT $RIGHT; $U shot ru-settings; page ru; k $BACK; $U shot ru-home; stop
go; who ru; stop
go; sets; k $RIGHT; $U shot hi-settings; page hi; k $BACK; $U shot hi-home; stop
go; $U shot hi-restart; sets; k $LEFT $LEFT $LEFT $LEFT $LEFT $LEFT; $U shot zh-settings; page zh; k $BACK; $U shot zh-home; stop
go; $U shot zh-restart; sets; k $RIGHT $RIGHT; $U shot es-settings; page es; k $RIGHT; $U shot fr-settings; page fr; k $RIGHT; $U shot pt-settings; page pt; k $BACK; $U shot pt-home; stop
go; sets; k $LEFT $LEFT $LEFT $LEFT $LEFT $LEFT; $U shot auto-settings; page auto; k $BACK; $U shot auto-home; prefs after; stop
adb logcat -d -b crash | tail -60 > $OUT/crash.txt
