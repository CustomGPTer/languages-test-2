T shell settings put global sysui_demo_allowed 1; T shell am force-stop $P; start; sleep 5; full $N-a-op5; sleep 2; full $N-a-op7; sleep 9; full $N-a-home
X=0; [ "$API" -ge 34 ] && X=125
U tap 'Campaign'; sleep 3; full $N-b-worlds; U tap 'Lantern Vale'; sleep 3; full $N-b-levels; U tap 'First Light'; sleep 3; full $N-b-mission; U tap '^START$'; sleep 12; full $N-c-battle; T shell input tap 2010 174; sleep 2; crash battle
I() { T shell input tap $1 $2; sleep 2; }
# spot at (x,y) for a screen with the hole on the left; the top tower of the ring is 231 above its middle
B() { x=$1; y=$2; I $x $y; m=$y; [ $m -lt 323 ] && m=323; [ $m -gt 626 ] && m=626; [ -n "$4" ] && full $N-$4-ring; case $3 in 0) I $x $((m-231));; 1) I $((x+200)) $((m-115));; 2) I $((x+200)) $((m+115));; 3) I $x $((m+231));; 4) I $((x-200)) $((m+115));; 5) I $((x-200)) $((m-115));; esac; [ -n "$4" ] && full $N-$4-tower; U gold 0 150 2340 940; sleep 1; }
S=0; [ "$X" = 0 ] && S=-62
B $((1130+S)) 422 0 d; full $N-d-built; crash build; B $((1232+S)) 562 1 e; full $N-e-built
I 2107 1015; sleep 9; full $N-f-wave1; sleep 8; full $N-f-wave1b; crash wave1
for w in 2 3 4 5 6 7; do case $w in 2) B $((1418+S)) 392 0;; 3) B $((1468+S)) 544 2;; 4) B $((886+S)) 556 1;; 5) B $((1222+S)) 248 3;; 6) B $((1620+S)) 658 0;; esac; sleep 2; I 2107 1015; sleep 7; full $N-g-wave$w; sleep 9; full $N-g-wave${w}b; crash wave$w; done
sleep 40; full $N-h-end; U list; crash end
T shell am force-stop $P; start; sleep 14; full $N-j-home
for p in 'HOW TO PLAY' AWARDS SETTINGS ABOUT Daily Endless; do U tap "^$p$"; sleep 3; full "$N-k-$(echo $p | tr -dc A-Za-z)"; U list; T shell input keyevent 4; sleep 2; done; crash pages
