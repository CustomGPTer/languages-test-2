U tap '^Skip$'; sleep 3; full $N-a-home
U tap '^Choose a game$'; sleep 3; U tap 'English 8-Ball . World'; sleep 3; shot $N-c-setup; U seek '^New game$'; sleep 25; full $N-d-table; U list; crash match
for k in 1 2 3; do U drag '^Power' .2 .9 700; sleep 4; full $N-e-shot$k; sleep 14; full $N-e-after$k; crash shot$k; done
T shell input keyevent 3; sleep 3; start; sleep 14; full $N-h-resumed; crash resume
T shell input keyevent 4; sleep 3; U tap '^Home'; sleep 5; full $N-j-home2; U list
for p in Career Tournaments 'Training and challenges' 'Play with friends' '^Table' '^Cue'; do U tap "$p"; sleep 4; shot "$N-k-$(echo $p | tr -dc A-Za-z | cut -c1-8)"; crash "$(echo $p | tr -dc A-Za-z)"; T shell input keyevent 4; sleep 2; done
