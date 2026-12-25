export OUT; U="python3 ui.py"
go() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep ${1:-9}; }
P=/data/data/$PKG/shared_prefs
keep() { rm -rf $OUT/data-$1; mkdir -p $OUT/data-$1; adb pull $P $OUT/data-$1/ >/dev/null 2>&1; adb shell dumpsys package $PKG | grep -E 'versionName|versionCode' | head -2 > $OUT/data-$1/version.txt; ls -R $OUT/data-$1 | head -30; }
alive() { adb get-state >/dev/null 2>&1 || { echo "PHONE LOST at $1"; exit 1; }; }
fire() { $U tap "$1"; adb shell input text "$2"; sleep 1; $U tap "$3" last; $U tap "$4" last; sleep 3; }
adb shell settings put secure immersive_mode_confirmations confirmed; adb shell settings put secure show_ime_with_hard_keyboard 0; adb shell wm size 720x1600; adb shell wm density 280; sleep 4; adb install -r old.apk
go 12; $U shot old-welcome; $U tap Ready; $U shot old-home; $U tap Settings; $U tap "Detailed animated effects"; $U tap "Reduce motion"; $U tap "Explosion and splash sounds"; $U tap "Haptic feedback"; $U shot old-settings; $U tap Fleet; $U shot old-fleet; $U tap Home
$U tap "Single player"; $U tap "Deploy fleet" last; $U tap Random; sleep 1; $U shot old-place; $U tap "Ready for battle"; sleep 3; $U shot old-battle; fire "Fire by coordinate" C3 Continue Fire; fire "Fire by coordinate" E5 Continue Fire; $U shot old-fired; $U text old-fired; $U tap Leave; $U tap Leave last; sleep 2; $U shot old-home2; adb shell am force-stop $PKG; sleep 2
alive old
# earlier battles, written the way the live version writes them
rm -rf hist; mkdir hist; adb pull $P/captain.xml hist/captain.xml; python3 - <<'X'
p='hist/captain.xml'; t=open(p,encoding='utf-8').read(); H=['25 Dec 2026 20:15 • Player 2 won • Shared • Quick battle • 6×6 • P1 7/20 • P2 8/19','24 Dec 2026 09:05 • Victory • Solo • Campaign sector 3 • 10×10 • 17/44 hits','23 Sept 2026 23:59 • Defeat • Nearby • Custom battle • 12×12 • 9/61 hits']
t=t.replace('</map>','    <string name="history">%s</string>\n    <string name="lastCompleted">%s</string>\n    <int name="games" value="41" />\n    <int name="wins" value="6" />\n    <int name="campaign" value="2" />\n</map>'%('\n'.join(H),H[0])); open(p,'w',encoding='utf-8').write(t)
X
adb shell "cat > $P/captain.xml" < hist/captain.xml; go; $U shot old-home3; $U tap Career; $U shot old-career; $U tap Fleet; $U tap "Deepwater blue"; $U shot old-fleet2; adb shell am force-stop $PKG; sleep 2; keep old
adb install -r app.apk; keep new0; go; $U shot new-home; $U text new-home; $U tap Career; $U shot new-career; $U tap Fleet; $U shot new-fleet; $U tap Settings; $U shot new-settings; $U text new-settings; $U tap Home; $U tap "Resume battle"; sleep 2; $U shot new-battle; $U text new-battle; $U tap Leave; $U tap Leave last; sleep 1; adb shell am force-stop $PKG; sleep 1; keep new1; go
alive new; $U tap Settings; $U tap Automatic; $U shot new-picker; $U tap Русский; sleep 2; $U shot ru-settings; $U tap Карьера; $U shot ru-career; $U tap Главная; $U shot ru-home; $U tap "Продолжить бой"; sleep 2; $U shot ru-battle; fire "Огонь по координате" G7 Продолжить Огонь; $U shot ru-fired; $U tap Уйти; $U shot ru-leave; $U tap УЙТИ last; $U tap Уйти last; sleep 1
$U tap Настройки; $U tap Русский; $U tap हिन्दी; sleep 2; $U shot hi-settings; $U tap करियर; $U shot hi-career; $U tap होम; $U shot hi-home; $U tap "लड़ाई जारी रखें"; sleep 2; $U shot hi-battle; $U tap छोड़ें; $U tap छोड़ें last; sleep 1
$U tap सेटिंग्स; $U tap हिन्दी; $U tap 简体中文; sleep 2; $U shot zh-settings; $U tap 生涯; $U shot zh-career; $U tap 首页; $U shot zh-home; $U tap 单人游戏; $U shot zh-setup; $U tap 部署舰队 last; $U shot zh-another; $U tap 继续 last; sleep 1; $U tap 随机; sleep 1; $U shot zh-place; $U tap 取消 last; sleep 1; keep zh
adb shell am force-stop $PKG; go; $U shot zh-home2; $U tap 设置; $U tap 简体中文; $U tap 自动; sleep 2; $U shot auto-settings; adb shell cmd locale set-app-locales $PKG --user 0 --locales de; sleep 6; $U shot auto-de; adb shell cmd locale set-app-locales $PKG --user 0 --locales it; sleep 6; $U shot auto-it; adb shell cmd locale set-app-locales $PKG --user 0 --locales fr; sleep 2; adb shell am force-stop $PKG; go; $U shot auto-fr
adb shell cmd locale set-app-locales $PKG --user 0 --locales ""; sleep 4; adb shell am force-stop $PKG; go; $U shot end-home; $U tap Career; $U shot end-career; keep end
adb logcat -d -b crash | tail -60 > $OUT/crash.txt; head -30 $OUT/crash.txt; cat $OUT/ui-missing.txt
