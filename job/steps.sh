export OUT; U="python3 ui.py"
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
look() { $U shot $1-$API; $U text $1-$API; }
typ() { adb shell input text "$1"; sleep 1; adb shell input keyevent 111; sleep 1; }
nav() { adb shell input tap $((72+144*$1)) 1260; sleep 2; }
size 720x1440 360
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global auto_time 0; adb shell date 123110002026.00
adb install -r app.apk; adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
go 12; look x-start; $U tap "Set up my diary"; $U tap "Your name"; typ Jade; $U tap "Business name"; typ "Hair%sby%sJade"; $U tap "Home address"; typ "12%sElm%sGrove"; look x-salon
for i in 1 2 3 4; do $U tap Continue; done; $U tap "Open my diary"; sleep 3
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales de; sleep 1; go 6; look de-diary; nav 2; $U tap 'Nächster Monat'; $U tap 15; sleep 1; look de-block; adb shell input keyevent 4; sleep 1; nav 3; look de-takings
nav 4; $U tap 'Arbeitszeiten'; sleep 1; look de-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales es; sleep 1; go 6; look es-diary; nav 2; $U tap 'Mes siguiente'; $U tap 15; sleep 1; look es-block; adb shell input keyevent 4; sleep 1; nav 3; look es-takings
nav 4; $U tap 'Horario de trabajo'; sleep 1; look es-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales fr; sleep 1; go 6; look fr-diary; nav 2; $U tap 'Mois suivant'; $U tap 15; sleep 1; look fr-block; adb shell input keyevent 4; sleep 1; nav 3; look fr-takings
nav 4; $U tap 'Horaires de travail'; sleep 1; look fr-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales it; sleep 1; go 6; look it-diary; nav 2; $U tap 'Mese successivo'; $U tap 15; sleep 1; look it-block; adb shell input keyevent 4; sleep 1; nav 3; look it-takings
nav 4; $U tap 'Orari di lavoro'; sleep 1; look it-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales pt-BR; sleep 1; go 6; look pt-diary; nav 2; $U tap 'Próximo mês'; $U tap 15; sleep 1; look pt-block; adb shell input keyevent 4; sleep 1; nav 3; look pt-takings
nav 4; $U tap 'Horário de trabalho'; sleep 1; look pt-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales ru; sleep 1; go 6; look ru-diary; nav 2; $U tap 'Следующий месяц'; $U tap 15; sleep 1; look ru-block; adb shell input keyevent 4; sleep 1; nav 3; look ru-takings
nav 4; $U tap 'Рабочие часы'; sleep 1; look ru-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales tr; sleep 1; go 6; look tr-diary; nav 2; $U tap 'Sonraki ay'; $U tap 15; sleep 1; look tr-block; adb shell input keyevent 4; sleep 1; nav 3; look tr-takings
nav 4; $U tap 'Çalışma saatleri'; sleep 1; look tr-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales hi; sleep 1; go 6; look hi-diary; nav 2; $U tap 'अगला महीना'; $U tap 15; sleep 1; look hi-block; adb shell input keyevent 4; sleep 1; nav 3; look hi-takings
nav 4; $U tap 'काम का समय'; sleep 1; look hi-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales id; sleep 1; go 6; look id-diary; nav 2; $U tap 'Bulan berikutnya'; $U tap 15; sleep 1; look id-block; adb shell input keyevent 4; sleep 1; nav 3; look id-takings
nav 4; $U tap 'Jam kerja'; sleep 1; look id-hours; adb shell input keyevent 4; sleep 1
adb shell am force-stop $PKG; adb shell cmd locale set-app-locales $PKG --locales zh-CN; sleep 1; go 6; look zh-diary; nav 2; $U tap '下个月'; $U tap 15; sleep 1; look zh-block; adb shell input keyevent 4; sleep 1; nav 3; look zh-takings
nav 4; $U tap '工作时间'; sleep 1; look zh-hours; adb shell input keyevent 4; sleep 1
adb logcat -d -b crash | tail -40 > $OUT/crash-$API.txt
