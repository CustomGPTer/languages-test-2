# the updated app keeps what was there
U tap '^Browse$'; sleep 3; full $N-a-browse; U list; crash updated
U tap '^All tasks$'; sleep 3; full $N-b-all; U list; U tap '^Date$'; sleep 2; shot $N-b-all-date; U tap '^Priority$'; sleep 2; shot $N-b-all-prio; U list; crash all; U tap '^Back$'; sleep 2
U seek '^Filters$'; sleep 2; full $N-c-filters; U list; U seek 'Suggested filters|All filters'; sleep 2; shot $N-c-filters-page; U tap 'Urgent this week'; sleep 2; U tap '^Back$'; sleep 2
U seek '^Labels$'; sleep 2; T shell input swipe 540 1700 540 700 300; sleep 2; full $N-c-labels; U list; U tap '^money$'; sleep 2; shot $N-c-label; U tap '^Back$'; sleep 2; crash folds
# tools
for t in Focus Progress 'Tasks from text' 'Add a shared project' Completed Bin; do U seek "^$t"; sleep 3; shot "$N-d-${t// /}"; T shell input keyevent 4; sleep 2; done; U list; crash tools
# a project gets an emoji
T shell input swipe 540 700 540 2000 200; T shell input swipe 540 700 540 2000 200; sleep 2; U seek '^Bank$'; sleep 3; shot $N-e-bank; U tap '^Options$'; sleep 2; shot $N-e-options; U tap '^Edit project$'; sleep 3; full $N-e-dialog; U tap 'Choose an emoji'; sleep 2; full $N-e-choose; U list; U tap '🏦'; sleep 1; full $N-e-chosen; U tap '^Done$'; sleep 1; shot $N-e-done; U tap '^Save$'; sleep 2; full $N-e-saved; U list; crash emoji
U tap '^Options$'; sleep 2; U tap 'Pin to bottom bar'; sleep 2; U tap '^Back$'; sleep 2; full $N-f-browse-emoji; U list
# add one with the + on Browse
U tap '^New project$'; sleep 3; T shell input text Insurance; sleep 1; U tap 'Choose an emoji'; sleep 2; U tap '☂'; sleep 1; shot $N-f-new; U tap '^Create$'; sleep 3; shot $N-f-created; U tap '^Back$'; sleep 2; full $N-f-browse2; U list; crash newproject
# it all stays after closing the app
T shell am force-stop $P; start; sleep 8; U tap '^Browse$'; sleep 3; full $N-g-reopened; T shell input swipe 540 1900 540 500 300; sleep 2; full $N-g-reopened2; U list; crash reopened
# large text, dark, sideways and a small screen
T shell settings put system font_scale 1.3; T shell cmd uimode night yes; sleep 5; U tap '^Browse$'; sleep 3; full $N-h-large-dark; T shell input swipe 540 1900 540 500 300; sleep 2; shot $N-h-large-dark2; crash large
T shell settings put system font_scale 1.0; T shell wm size 720x1280; T shell wm density 320; sleep 6; U tap '^Browse$'; sleep 3; full $N-h-small; U tap '^New project$'; sleep 3; U tap 'Choose an emoji'; sleep 2; full $N-h-small-dialog; T shell input keyevent 4; sleep 1; T shell input keyevent 4; sleep 1; crash small
T shell cmd uimode night no; T shell wm size 1080x2340; T shell wm density 420; sleep 5; T shell settings put system user_rotation 1; sleep 5; full $N-h-side; T shell settings put system user_rotation 0; sleep 4; crash side
# a clean install
T uninstall $P >/dev/null; timeout 300 adb install -r $N.apk >> $L 2>&1 </dev/null; start; sleep 9
U tap '^Get started$'; sleep 2; U tap 'Skip for now|^Continue$'; sleep 2; U tap 'Work|Home|Personal'; sleep 1; U tap '^Continue$'; sleep 2; U tap '^Continue$'; sleep 2; U tap '^Not now$'; sleep 3; U tap 'Start|Open|Done|Finish|Go|Add'; sleep 4; U tap '^Browse$'; sleep 3; full $N-i-new-browse; U list; crash clean
