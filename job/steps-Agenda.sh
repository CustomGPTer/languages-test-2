ready new1; ready new2
U tap '^Browse$'; sleep 2; shot $N-a0-browse; U tap '^Today$'; sleep 1
top() { T shell input swipe 540 700 540 2000 150; T shell input swipe 540 700 540 2000 150; sleep 2; }
U tap '^Browse$'; sleep 3; full $N-a-browse; U list; crash updated
U tap '^All tasks$'; sleep 3; shot $N-b-all; U list; U tap '^Back$'; sleep 2
U seek '^Filters$'; sleep 2; U seek '^Labels$'; sleep 2; U seek '^money$'; sleep 2; shot $N-c-label; U tap '^Back$'; sleep 2; shot $N-c-folds; U list
for t in Focus Progress 'Tasks from text' 'Add a shared project' Completed Bin; do U seek "^$t"; sleep 3; shot "$N-d-${t// /}"; T shell input keyevent 4; sleep 2; done; crash tools
# a project gets an emoji, with the keyboard up and down
top; U seek '^Bank$'; sleep 3; U tap '^Options$'; sleep 2; U tap '^Edit project$'; sleep 3; full $N-e1-dialog; U tap 'Choose an emoji'; sleep 2; full $N-e2-choose; U list
T shell input tap 540 $(( $(python3 ui.py has '^Done$' | grep -oE '\[[0-9, ]+\]' | tr -d '[] ' | cut -d, -f4) + 110 )); sleep 3; full $N-e3-typing; U list; U tap '^Done$'; sleep 2; shot $N-e4-done; U tap '^Choose an emoji$|^Change$'; sleep 2; U tap '127974'; sleep 2; full $N-e5-chosen; U tap '^Save$'; sleep 2; full $N-e6-saved; U list; crash emoji
U tap '^Options$'; sleep 2; U tap 'Pin to bottom bar'; sleep 2; U tap '^Back$'; sleep 2; top; full $N-f1-browse-emoji; U list
U tap '^New project$'; sleep 3; T shell input text Insurance; sleep 1; U tap 'Choose an emoji'; sleep 2; U tap '☂'; sleep 1; full $N-f2-new; U tap '^Create$'; sleep 3; shot $N-f3-created; U tap '^Back$'; sleep 2; full $N-f4-browse2; U list; crash newproject
U seek '^Bank$'; sleep 2; U tap '^Options$'; sleep 2; U tap '^Edit project$'; sleep 3; U tap '^Remove$'; sleep 2; shot $N-f5-removed; U tap '^Cancel$'; sleep 2; U tap '^Back$'; sleep 2
T shell am force-stop $P; start; sleep 8; U tap '^Browse$'; sleep 3; full $N-g-reopened; U list; crash reopened
# a 360 dp phone like a Galaxy S, large text, dark, sideways, a small phone
T shell wm density 480; sleep 6; U tap '^Browse$'; sleep 3; top; full $N-h1-360; T shell input swipe 540 1900 540 300 300; sleep 2; full $N-h1-360b; top; U tap '^New project$'; sleep 3; shot $N-h1-360-new; U tap 'Choose an emoji'; sleep 2; full $N-h1-360-choose; U list; U tap '^Cancel$'; sleep 2; crash s360
T shell settings put system font_scale 1.3; T shell cmd uimode night yes; sleep 6; U tap '^Browse$'; sleep 3; top; full $N-h2-large-dark; U tap '^New project$'; sleep 3; U tap 'Choose an emoji'; sleep 2; full $N-h2-large-choose; U tap '^Cancel$'; sleep 2; crash large
T shell settings put system font_scale 1.0; T shell wm density 420; T shell settings put system user_rotation 1; sleep 6; full $N-h3-side; T shell settings put system user_rotation 0; sleep 4; crash side
T shell wm size 720x1280; T shell wm density 320; sleep 6; U tap '^Browse$'; sleep 3; T shell input swipe 360 400 360 1100 150; sleep 2; full $N-h4-small; U tap '^New project$'; sleep 3; shot $N-h4-small-new; U tap 'Choose an emoji'; sleep 2; full $N-h4-small-dialog; U list; U tap '^Cancel$'; sleep 2; crash small
T shell cmd uimode night no; T shell wm size 1080x2340; T shell wm density 420; sleep 5
T uninstall $P >/dev/null; timeout 300 adb install -r $N.apk >> $L 2>&1 </dev/null; start; sleep 9
U tap '^Get started$'; sleep 2; U tap 'Skip for now|^Continue$'; sleep 2; U tap 'Work|Home|Personal'; sleep 1; U tap '^Continue$'; sleep 2; U tap '^Continue$'; sleep 2; U tap '^Not now$'; sleep 3; U tap 'Start|Open|Done|Finish|Go|Add'; sleep 4; U tap '^Browse$'; sleep 3; full $N-i-new-browse; crash clean
