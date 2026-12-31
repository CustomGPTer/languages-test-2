U list; U tap '^Campaign$'; sleep 2; shot $N-a-worlds; U list; U tap 'Lantern Vale'; sleep 2; shot $N-b-levels; U list
U tap '^1  '; sleep 2; shot $N-c-preview; U list; U tap '^START$'; sleep 9; shot $N-d-battle; U list
U tap 'Skip|Continue|Got it' ; sleep 2; U list
U tap 'Build|spot|Spot'; sleep 2; shot $N-e-spot; U list; U tap 'Spark|Ember|Bolt|Arrow'; sleep 2; shot $N-f-build; U list; U tap 'Build|Confirm'; sleep 3; shot $N-g-built; U list
U tap 'Start wave|Next wave|Call|Wave'; sleep 14; shot $N-h-wave; U list; sleep 25; shot $N-i-wave2; crash battle
T shell input keyevent 3; sleep 3; start; sleep 3; shot $N-j-back; U list; crash resume; T shell input keyevent 4; sleep 2; U list; shot $N-k-pause; U tap 'Save and leave|Save|Leave'; sleep 4; shot $N-l-home; U list
U tap '^SETTINGS$|^Settings$'; sleep 2; shot $N-m-settings; U list; T shell input keyevent 4; sleep 1; U tap '^ABOUT$|^About$'; sleep 2; shot $N-n-about; U list; crash pages
U tap 'Home'; sleep 1; U tap '^Daily$'; sleep 2; shot $N-o-daily; U list; T shell input keyevent 4; sleep 1; U tap '^Endless$'; sleep 2; shot $N-p-endless; crash modes
