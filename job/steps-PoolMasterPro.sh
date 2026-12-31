U list; U tap 'Start practice|^Practice'; sleep 7; shot $N-a-table; U list; T shell input swipe 540 900 640 1000 500; sleep 1; shot $N-b-aim; U tap '^Shoot'; sleep 9; shot $N-c-shot; U list; crash shot
T shell settings put system accelerometer_rotation 0; T shell settings put system user_rotation 1; sleep 5; shot $N-d-land; U list; crash rotate; T shell settings put system user_rotation 0; sleep 3
T shell input keyevent 3; sleep 3; start; sleep 4; shot $N-e-back; crash resume; T shell input keyevent 4; sleep 2; U list; shot $N-f-pause; U tap 'Home|Leave|Menu'; sleep 3; shot $N-g-home; U list
U tap 'Choose a game|Play'; sleep 3; shot $N-h-choose; U list; U tap 'Start|Play'; sleep 12; shot $N-i-match; U list; sleep 20; shot $N-j-match2; crash match
T shell input keyevent 4; sleep 2; U tap 'Home|Leave|Menu'; sleep 2; U tap 'Settings'; sleep 2; shot $N-k-settings; U list; crash settings
