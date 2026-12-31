# the updated app keeps what was there; then a clean install for the first-time setup
shot $N-a-updated; U list; crash updated
T uninstall $P >/dev/null; timeout 300 adb install -r $N.apk >> $L 2>&1 </dev/null; start; sleep 9; shot $N-b-welcome; U list
for r in 1 2 3; do U tap '^Get started$'; sleep 2; [ $r = 2 ] && { U tap 'Skip for now|^Continue$'; sleep 2; }; shot $N-c-step$r; U multi '^Back$' $((r+2)); sleep 3; shot $N-d-back$r; U list; done; crash back
U tap '^Get started$'; sleep 2; T shell 'input keyevent 4; input keyevent 4'; sleep 3; shot $N-d-key; U list; start; sleep 3
U tap '^Get started$'; sleep 2; U tap 'Skip for now|^Continue$'; sleep 2; shot $N-e-use; U list; U tap 'Work|Home|Personal'; sleep 1; U tap '^Continue$'; sleep 2; U tap '^Continue$'; sleep 2; shot $N-e-notif; U tap '^Not now$'; sleep 3; shot $N-e-last; U list; U tap 'Start|Open|Done|Finish|Go|Add'; sleep 4; shot $N-f-home; U list; crash setup
