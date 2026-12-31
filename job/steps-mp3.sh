T shell pm grant $P android.permission.POST_NOTIFICATIONS
U list; U tap '^Search$'; sleep 3; shot $N-a-search; U list; U tap 'Search|Paste|link' ; T shell input tap 540 420; sleep 1; U text 'big buck bunny'; sleep 1; T shell input keyevent 66; sleep 20; shot $N-b-results; U list
U tap 'Bunny'; sleep 25; shot $N-c-track; U list; crash search
U tap '^Download'; sleep 6; shot $N-d-queue; sleep 60; shot $N-e-60s; U list; sleep 90; shot $N-f-150s; U list; crash download
U tap '^Library$'; sleep 3; shot $N-g-library; U list; U tap 'Bunny'; sleep 5; shot $N-h-play; U list; crash play
T shell input keyevent 4; sleep 1; U tap '^Settings$'; sleep 2; shot $N-i-settings; U list
