T shell settings put global sysui_demo_allowed 1; D() { T shell am broadcast -a com.android.systemui.demo -e command "$@" >/dev/null; }
D enter; D clock -e hhmm 1000; D battery -e level 100 -e plugged false; D network -e wifi show -e level 4 -e mobile hide; D notifications -e visible false
U tap '^Skip$'; sleep 2; T shell input keyevent 111; sleep 4; full $N-a-home
U tap '^Choose a game$'; sleep 3; full $N-b-games; T shell input keyevent 4; sleep 2
U tap '^Start practice$'; sleep 32; full $N-c-practice; U list
U drag '^Power' .2 .97 700; sleep 2; full $N-d-rolling; sleep 16; full $N-d-spread
for p in "300 900" "500 1100" "420 1400"; do set -- $p; T shell input tap $1 $2; sleep 5; full $N-e-aim$1; T shell input tap 850 118; sleep 4; full $N-e-top$1; T shell input tap 850 118; sleep 2; done
U tap '^Spin'; sleep 3; full $N-f-spin; U list; T shell input keyevent 4; sleep 2
T shell settings put system user_rotation 1; sleep 12; full $N-g-wide; T shell input tap 1100 420; sleep 6; full $N-g-wide2; U list; T shell settings put system user_rotation 0; sleep 8; crash practice
U tap '^Home$|^Menu$'; sleep 3; U tap '^Home$'; sleep 5; T shell am force-stop $P; start; sleep 12; full $N-h-home; U list
for p in Career Tournaments Statistics 'Training and challenges' 'Play with friends'; do U tap "$p"; sleep 4; full "$N-k-$(echo $p | tr -dc A-Za-z | cut -c1-8)"; T shell input keyevent 4; sleep 2; done
U tap '^Table'; sleep 7; full $N-l-table; T shell input keyevent 4; sleep 4; U tap '^Cue'; sleep 7; full $N-l-cue; T shell input keyevent 4; sleep 3; crash pages
U tap '^Next$'; sleep 6; full $N-m-venue2; U tap '^Next$'; sleep 6; full $N-m-venue3; U tap '^Next$'; sleep 6; U tap '^Next$'; sleep 6; full $N-m-venue5
U tap 'Choose a game'; sleep 3; U tap 'English 8-Ball . World'; sleep 3; full $N-n-setup; U seek '^New game$'; sleep 30; full $N-n-break; U drag '^Power' .2 .97 700; for k in 1 2 3 4 5 6; do sleep 9; full $N-o-match$k; done; crash match
