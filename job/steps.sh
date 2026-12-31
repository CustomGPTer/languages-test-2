export OUT; U="python3 ui.py"; DE=/data/user_de/0/$PKG
L=$OUT/log-$API.txt; say() { echo "[$(adb shell date '+%a %T' | tr -d '\r')] $*" | tee -a $L; }
go() { adb shell am start -n $PKG/.ui.MainActivity >/dev/null 2>&1; sleep ${1:-6}; }
keep() { adb shell cat $DE/files/alarms.json > $OUT/alarms-$1.json; adb shell cat $DE/files/settings.json > $OUT/settings-$1.json; adb shell cat /data/data/$PKG/files/library.json > $OUT/library-$1.json; adb shell cat $DE/shared_prefs/language.xml > $OUT/language-$1.xml 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 >> $L; }
top() { for i in 1 2 3 4 5 6; do adb shell input swipe 540 700 540 2000 120; done; sleep 2; }
held() { say "$1: alarms Android holds"; adb shell dumpsys alarm | grep -A3 "$PKG" | grep -E 'Alarm\{|tag=|origWhen|type=' | grep -v "tag=.walarm.*BEDTIME *$" | head -12 >> $L; echo "    next alarm the phone shows: $(adb shell settings get system next_alarm_formatted | tr -d '\r')" >> $L; }
ringing() { # name, seconds to wait at most
  for i in $(seq 1 $(( $2 / 2 ))); do adb shell dumpsys activity activities | grep -E 'topResumedActivity|ResumedActivity' | grep -q RingActivity && break; sleep 2; done
  say "$1: $(adb shell dumpsys activity activities | grep -E 'topResumedActivity' | head -1)"; sleep 3; $U shot $1; $U text $1
  adb shell dumpsys audio | grep -E "u/pid:.*state:started|usage=USAGE_ALARM.*started|state:started" | grep -i alarm | head -4 >> $L; adb shell dumpsys activity services $PKG | grep -E 'ServiceRecord|isForeground' | head -4 >> $L
  adb shell dumpsys notification --noredact | grep -A60 "pkg=$PKG" | grep -E 'android.title=|android.text=|"[^"]*" ->|actions=' | sort -u | head -12 >> $L; }
onring() { adb shell dumpsys activity activities | grep -E "topResumedActivity" | grep -q RingActivity; }
chans() { say "$1: channel names"; adb shell dumpsys notification --noredact | grep -oE "NotificationChannel\{mId='(alarm|playing|quiet|info)', mName=[^,]*" | sort -u >> $L; }
size 1080x2340 480; adb shell settings put system time_12_24 24; adb shell settings put global auto_time 0; adb shell settings put global auto_time_zone 0; adb shell setprop persist.sys.timezone Europe/London
adb install -r old.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS; adb shell date 010406452027.00; sleep 2; say start
go 9; $U tap "Add your first alarm"; sleep 1; $U tap "Choose a station"; sleep 6; $U tap "Search by name, town or genre"; adb shell input text "Classic%sFM"; sleep 3; adb shell input keyevent 111; sleep 1; $U shot old-search; $U tap "Classic FM" last; sleep 2
$U tap "Save"; sleep 3; adb shell cat $DE/files/alarms.json | grep -q "Classic FM" || { say "first save missed, trying again"; $U tap "Save"; sleep 3; }
adb shell cat $DE/files/alarms.json | grep -q "Classic FM" && say "alarm saved in the old version" || { say "ALARM NOT SAVED, check stopped"; $U shot notsaved; exit 0; }
$U shot old-alarms; $U text old-alarms
$U tap More; $U tap Duplicate; sleep 1
$U tap Settings; $U tap Light; $U tap "Wake-up puzzles"; $U tap "UK bank holidays"; sleep 1; $U shot old-settings; keep old
adb shell date 010406572027.45; sleep 3; say "old version, alarm at 07:00 is two minutes ahead"; held old
adb install -r app.apk; say "updated"; sleep 3; held updated; keep updated; go 7; $U shot new-first; $U tap Settings last; $U tap Language; $U shot new-languages; $U tap Deutsch; sleep 3; $U shot de-settings; say "German chosen"; adb shell input keyevent 3; held german; chans german
ringing ring-de 150
go 4; $U shot ring-de-screen; $U text ring-de-screen; $U tap "Stoppen"; sleep 3; onring && { say "still ringing after Stop"; $U tap "Stoppen"; sleep 2; }; say "stopped"; adb shell dumpsys audio | grep -c "USAGE_ALARM.*state:started\|state:started.*USAGE_ALARM" >> $L
go 4; $U shot de-alarms; $U text de-alarms; $U tap Statistik; $U shot de-stats; $U text de-stats; keep de
$U tap Einstellungen last; top; $U tap Sprache; $U tap Русский; sleep 3; $U shot ru-settings; $U text ru-settings; chans russian; held russian
top; $U tap Язык; $U tap Автоматически; sleep 3; $U shot auto-settings; $U text auto-settings; chans automatic; keep auto; held automatic
# the phone locked with a PIN and restarted: the alarm has to ring before the first unlock, in the chosen language
top; $U tap Language; $U tap Deutsch; sleep 2; adb shell locksettings set-pin 1234; keep beforereboot; sleep 2; adb reboot; sleep 20; adb wait-for-device; for i in $(seq 1 90); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 2; done; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
say "restarted: $(adb shell dumpsys user | grep -m1 -oE 'State: [A-Z_]+')"; adb shell settings put global auto_time 0; adb shell date 010506582027.50; sleep 4; held restarted
adb shell svc power stayon false; adb shell input keyevent 223; adb logcat -c
ringing ring-locked 110; adb logcat -d | grep -iE "RingActivity|FullScreen|FSI" | cut -c1-220 | head -12 >> $L; $U tap "Stoppen"; sleep 2; $U shot locked-stopped; say "still locked: $(adb shell dumpsys user | grep -m1 -oE 'State: [A-Z_]+')"; sleep 2; held after; keep after
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt; cat $L | head -150
