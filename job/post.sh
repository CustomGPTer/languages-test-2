pin() { for d in 2 7 4 9 1 6; do U tap "^$d\$"; done; U tap '^OK$'; }
echo "### after update" >> $OUT/steps.txt; U list; pin; sleep 10; U list; U tap '^Notes$'; sleep 2; U list; U tap 'Test note one'; sleep 2; U list; T shell input keyevent 4; sleep 1; T shell input keyevent 4; sleep 1; crash vault
U tap '^Settings$'; sleep 2; U list; U seek '^Language$'; sleep 2; U list; U tap '^Deutsch$'; sleep 3; U list; for i in 1 2 3 4; do T shell input swipe 540 1700 540 700 300; sleep 1; U list; done; crash german
T shell input keyevent 4; sleep 2; U list; T shell am force-stop $P; start; sleep 9; echo "### locked, German" >> $OUT/steps.txt; U list; for d in 1 1 2 2 3 3; do U tap "^$d\$"; done; U tap '^OK$'; sleep 8; U list; pin; sleep 10; U list; crash german-unlock
U tap '^Einstellungen$'; sleep 2; U seek '^Sprache$'; sleep 2; U tap '^English$'; sleep 2; U list; T shell input keyevent 4; sleep 1
T shell settings put system user_rotation 1; sleep 4; U list; crash rotate; T shell settings put system user_rotation 0; sleep 3
