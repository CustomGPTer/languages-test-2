U tap '^Skip$'; sleep 2; U tap '^CLOSE$'; sleep 3; full $N-a-home
U tap '^Choose a game$'; sleep 3; full $N-b-games; U tap 'English 8-Ball . World'; sleep 3; shot $N-c-setup; U list; U seek '^New game$'; sleep 14; full $N-d-table; U list; crash match
for k in 1 2 3; do U drag '^Power' .2 .85 900; sleep 3; full $N-e-shot$k; sleep 14; full $N-e-after$k; U list; crash shot$k; done
T shell input tap 400 900; sleep 3; full $N-f-aim; U drag '^Power' .2 .6 900; sleep 12; full $N-f-after; crash aim
T shell settings put system user_rotation 1; sleep 7; full $N-g-wide; U list; T shell settings put system user_rotation 0; sleep 6; crash rotate
T shell input keyevent 3; sleep 3; start; sleep 7; full $N-h-resumed; crash resume
T shell input keyevent 4; sleep 3; shot $N-i-back; U list; U tap '^(Leave|Home|Yes|OK|Finish)'; sleep 5; full $N-j-home2; U list
for p in Career Tournaments Statistics 'Training and challenges' 'Play with friends' 'My profile' '^Table' '^Cue'; do U tap "$p"; sleep 4; full "$N-k-$(echo $p | tr -dc A-Za-z | cut -c1-8)"; U list; crash "$(echo $p | tr -dc A-Za-z)"; T shell input keyevent 4; sleep 2; done
U tap '^About$'; sleep 3; shot $N-l-about; U list; T shell input keyevent 4; sleep 2
