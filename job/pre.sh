pin() { for d in 2 7 4 9 1 6; do U tap "^$d\$"; done; U tap '^OK$'; }
U tap 'Create my LockBox'; sleep 2; U list; U seek '^PIN only'; sleep 1; U tap '^Continue'; sleep 2; pin; sleep 2; pin; sleep 14; U list; U seek 'I have written the code down'; sleep 1; U seek '^Continue|^Done|^Next'; sleep 3; U list
for i in 1 2 3; do U seek 'I have read and understood' && break; done; sleep 1; U seek 'Open my LockBox'; sleep 3; U list
U tap '^Notes$'; sleep 2; U list; U tap 'New note|^Add$|^\+$'; sleep 2; U list; U tap '^Title$'; sleep 1; U text 'Test note one'; sleep 1; U tap 'Write here'; sleep 1; U text 'kept after the update'; sleep 1; U tap '^Save$|^Done$'; sleep 2; T shell input keyevent 4; sleep 1; U list
