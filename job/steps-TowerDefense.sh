full $N-a-home; U tap 'Campaign'; sleep 3; U tap '^1 .*Lantern Vale|Lantern Vale'; sleep 3; U tap '1 .*First Light|First Light'; sleep 3; U tap '^START$'; sleep 12
T shell input tap 2010 174; sleep 2; full $N-b-battle; crash battle
I() { T shell input tap $1 $2; sleep 2; }
# spot, then the first tower in the ring, then the gold Build button
I 1069 421; full $N-c-ring; I 1069 190; shot $N-d-tower; U gold 0 150 2340 940; sleep 2; full $N-e-built1; crash build
I 1167 559; I 1167 328; shot $N-d-tower2; U gold 0 150 2340 940; sleep 2; full $N-e-built2
I 2107 1015; sleep 9; full $N-f-wave1; I 772 1015; sleep 12; full $N-f-wave1b; crash wave1
for w in 2 3 4 5 6 7; do I 2107 1015; sleep 3; for s in "627 450" "824 556" "1355 393" "1404 546" "1560 658"; do set -- $s; I $1 $2; y=$(( $2<323?323:$2 )); I $1 $((y-231)); U gold 0 150 2340 940; T shell input tap 100 700; sleep 1; [ "$w" -gt 3 ] && break; done; shot $N-g-wave$w-a; sleep 9; full $N-g-wave$w; crash wave$w; done
sleep 25; full $N-h-end; U list; crash end
T shell input keyevent 4; sleep 3; shot $N-i-back; U list
T shell am force-stop $P; start; sleep 14; shot $N-j-home
for p in 'HOW TO PLAY' AWARDS STATS SETTINGS ABOUT; do U tap "^$p$"; sleep 3; shot "$N-k-$(echo $p | tr -dc A-Z)"; U list; crash "$(echo $p | tr -dc A-Z)"; T shell input keyevent 4; sleep 2; done
