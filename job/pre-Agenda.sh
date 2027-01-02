# on the live version: finish the first-time setup, then add lists and tasks the way a person would
add() { U tap '^Add task$'; sleep 3; T shell input text "$(echo "$1" | sed 's/ /%s/g')"; sleep 2; T shell input keyevent 66; sleep 4; }
U tap '^Get started$'; sleep 2; U tap 'Skip for now|^Continue$'; sleep 2; U tap 'Work|Home|Personal'; sleep 1; U tap '^Continue$'; sleep 2; U tap '^Continue$'; sleep 2; U tap '^Not now$'; sleep 3; U tap 'Start|Open|Done|Finish|Go|Add'; sleep 5
add "Pay card tomorrow p1 #Bank @money"
add "Call the bank today #Bank"
add "Buy paint #Shop"
sleep 2; U tap '^Browse$'; sleep 3; shot $N-0a-live-browse; U list
T shell input swipe 540 1700 540 500 300; sleep 2; shot $N-0b-live-browse2; U list
ready() { T shell am force-stop $P; start; t0=$(date +%s); for k in $(seq 1 25); do U has 'Tap the circle' && break; done; echo "  $1: tasks on screen after about $(( $(date +%s)-t0 ))s" >> $L; }
ready live1; ready live2
