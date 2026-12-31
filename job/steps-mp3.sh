T shell pm grant $P android.permission.POST_NOTIFICATIONS
U tap '^Search$'; sleep 3; shot $N-a-search; U tap 'Search videos|paste a link'; sleep 2; U text 'big buck bunny'; sleep 1; T shell input keyevent 66; sleep 22; shot $N-b-results; U list
U tap 'Buck Bunny'; sleep 25; shot $N-c-track; U list; crash search
U tap '^Download MP3|^Download now|^Download$'; sleep 6; shot $N-d-queue; sleep 60; shot $N-e-60s; U list; sleep 100; shot $N-f-160s; U list; crash download
U tap '^Library$'; sleep 3; shot $N-g-library; U list; U tap 'Buck Bunny'; sleep 5; shot $N-h-play; U list; crash play; T shell dumpsys media_session | grep -E "state=PlaybackState|package=" | head -6 >> $OUT/$N-steps.txt
T shell input keyevent 4; sleep 1; T shell input keyevent 4; U tap '^Home$'; sleep 1; U tap 'Private browser'; sleep 12; shot $N-i-browser; U list; crash browser; T shell input keyevent 4; sleep 2
U tap '^Settings$'; sleep 2; for p in 'Privacy' 'Download options' 'Sound' 'About'; do T shell input swipe 540 1500 540 1100 200; U tap "$p"; sleep 2; shot "$N-j-$(echo $p | cut -c1-5)"; T shell input keyevent 4; sleep 1; done; crash settings
