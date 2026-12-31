T shell pm grant $P android.permission.POST_NOTIFICATIONS
U list
for t in 'Skip|Get started|Start|Continue|Next' 'Skip|Get started|Start|Continue|Next' 'Skip|Get started|Start|Continue|Next' 'Skip|Get started|Done|Start|Continue'; do U tap "^($t)" || break; sleep 2; done
shot $N-a; U list; U tap 'Quick add|Add task|New task|^Add'; sleep 2; U text 'Call Sam tomorrow 3pm remind me a week before'; sleep 2; shot $N-b-add; U list; U tap '^(Save|Add|Add task|Send)$'; sleep 2; T shell input keyevent 4; sleep 1; shot $N-c; U list
