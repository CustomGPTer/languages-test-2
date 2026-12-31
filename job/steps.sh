export OUT; T="python3 tvui.py"; U="python3 ui.py"; tap() { python3 pf.py "$@"; }; see() { $U shot $1; $U text $1; }
D=/data/data/$PKG; adb root >/dev/null 2>&1; sleep 3; adb wait-for-device; ROOT=$(adb shell id -u | tr -d '\r')
for k in "global device_provisioned" "secure user_setup_complete" "secure tv_user_setup_complete"; do adb shell settings put $k 1; done; adb shell settings put secure immersive_mode_confirmations confirmed
if adb shell getprop ro.build.characteristics | grep -q tv; then size 1920x1080 320 0; else size 1080x1920 320 1; fi
{ adb shell getprop ro.build.characteristics; adb shell getprop ro.product.model; adb shell wm size; echo "root $ROOT"; adb shell which curl sqlite3; adb shell ip -4 addr; } > $OUT/device.txt 2>&1
state() { { adb shell cat $D/shared_prefs/frame.xml; echo "== albums"; adb shell "sqlite3 $D/databases/frame.db 'select * from album'"; echo "== photos"; adb shell "sqlite3 $D/databases/frame.db 'select id,album,title,path,width,height,taken,place,video,hidden,pending,favorite,date_source,deleted,hash from photo'"; echo "== files"; adb shell "md5sum $D/no_backup/media/*"; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2; } > $OUT/state-$1.txt 2>&1; }
go() { adb shell am force-stop $PKG; sleep 1; adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1; sleep ${1:-9}; }
phone() { n=$1; shift; see recv-$n; python3 web.py $n "$@" 2>> $OUT/log-web.txt; sleep 1; see recvafter-$n; }
adb install -r old.apk; go 14; see old-first
tap "Send photos"; tap "Start receiving"; sleep 4; phone old walk.jpg harbour.jpg; tap "Stop receiving"
tap "Settings"; tap "Slideshow and appearance"; tap "Photo order"; tap "Oldest first"; tap "Captions"; tap "Date and place"; tap "Clock"; tap "Fixed"; see old-slideshow
tap "Settings"; tap "Storage and import"; tap "Muted clips"; see old-storage; tap "Settings"; tap "Night schedule"; tap "Choose days"; tap "Sunday"; tap "Save"
tap "Albums"; tap "New album"; adb shell input text Holiday; sleep 1; tap "Save"; tap "Family"; tap "walk"; tap "Add to favourites"; sleep 1; see old-album; tap "Home"; sleep 1; see old-home; tap "Play slideshow"; sleep 5; see old-frame
adb shell input keyevent 3; sleep 2; state old; adb shell am force-stop $PKG
adb install -r app.apk; sleep 3; state updated; go; see new-home; tap "Play slideshow"; sleep 5; see new-frame; go
tap "Albums"; tap "Family"; sleep 1; see new-album; tap "Settings"; tap "Slideshow and appearance"; see new-slideshow; go
# Settings > Language with the remote only
lang() { $T keys up up; $T to "$1" right 5; $T ok; sleep 1; $T to "$2" down 8; $T ok; sleep 1; $U text list-$5; $U shot listtop-$5; for i in 1 2 3 4 5 6 7 8 9 10 11 12; do adb shell input keyevent 19; done; for i in $(seq 1 $4); do $T keys $3; done; $U shot list-$5; $T ok; sleep 4; see $5-settings; { echo; echo -n "focus: "; $T focus; } >> $OUT/text-$5-settings.txt; }
lang "Settings" "Language" down 8 ru
dream() { adb shell settings put secure screensaver_components $PKG/uk.jj.photoframetv.FrameDream; adb shell settings put secure screensaver_enabled 1; adb shell cmd dreams start-dreaming > $OUT/dream-$1.txt 2>&1 || adb shell am start -n com.android.systemui/.Somnambulator >> $OUT/dream-$1.txt 2>&1; sleep 6; see dream-$1; adb shell cmd dreams stop-dreaming >/dev/null 2>&1; adb shell input keyevent 3; sleep 2; }
go; see ru-home; tap "Альбомы"; see ru-albums; tap "Семья"; sleep 1; see ru-album; tap "Настройки"; tap "Слайд-шоу и вид"; see ru-slideshow; tap "Настройки"; tap "Ночное расписание"; tap "Выбрать дни"; see ru-days; tap "Отмена"
tap "Отправить фото"; tap "Начать приём"; sleep 4; phone ru winter.jpg walk.jpg; tap "Остановить приём"; tap "Главная"; sleep 1; see ru-home2; tap "Начать слайд-шоу"; sleep 5; see ru-frame; adb shell input keyevent 23; sleep 1; see ru-controls; adb shell input keyevent 3; sleep 1; dream ru; state ru
go; lang "Настройки" "Язык" down 10 hi; go; see hi-home; tap "स्लाइड शो चलाएँ"; sleep 5; see hi-frame
go; lang "सेटिंग्स" "भाषा" down 0 auto; go; see auto-home; state auto
adb shell cmd locale set-app-locales $PKG --locales tr-TR; sleep 2; go; see tr-home; dream tr; adb shell cmd locale set-app-locales $PKG --locales ""; sleep 1
adb logcat -d -b crash | tail -60 > $OUT/crash.txt; adb logcat -d | grep -iE "photoframetv.*(exception|error)|FATAL" | tail -20 > $OUT/log.txt
