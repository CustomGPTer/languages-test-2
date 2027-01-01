echo "### after update" >> $OUT/steps.txt; U list; U tap 'Website address'; sleep 1; U text 'bbc.co.uk'; sleep 1; T shell input keyevent 66; sleep 2; U tap '^Find captures$'; sleep 25; shot 12-find; U list; for i in 1 2; do T shell input swipe 540 1700 540 700 300; sleep 1; done; shot 13-find2; U list; crash find
U tap '^Latest capture$|^First capture$|^Open historical page$'; sleep 25; shot 14-page; U list; crash page; T shell input keyevent 4; sleep 2; T shell input keyevent 4; sleep 2; start; sleep 3
for t in Discover Library Settings; do U tap "^$t\$"; sleep 3; shot 15-$t; U list; done; U seek '^Language$'; sleep 2; shot 16-languages; U list; U tap '^Deutsch$'; sleep 3; shot 17-settings-de; U list; crash german
for i in 1 2; do T shell input swipe 540 1700 540 700 300; sleep 1; done; shot 18-settings2-de; U list
for t in 'Entdecken' 'Bibliothek' 'Erkunden|Start|Suche'; do U tap "^($t)"; sleep 3; shot "19-$(echo $t | cut -c1-4)-de"; U list; done; crash tabs-de
U tap '^Einstellungen$'; sleep 2; U seek '^Sprache$'; sleep 2; U tap '^English$'; sleep 2; shot 20-back-en; U list
T shell settings put system user_rotation 1; sleep 4; shot 21-landscape; crash rotate; T shell settings put system user_rotation 0; sleep 3
