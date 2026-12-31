U tap '^SKIP$'; sleep 3; U tap '^Settings$'; sleep 3; for k in 1 2 3 4 5; do T shell input swipe 540 1700 540 600 200; done; sleep 2; shot $N-b-settings; U list; crash settings
