echo "### after update" >> $OUT/steps.txt; U tap '^Library$'; sleep 2; U tap '^History$'; sleep 2; shot 12-library-history; U list; U tap '^Search$'; sleep 2; U tap 'Website address'; sleep 1; U text 'bbc.co.uk'; sleep 1; T shell input keyevent 4; sleep 2; U tap '^Latest capture$'; sleep 35; shot 13-latest; U list; crash latest; T shell am force-stop $P
if [ "$API" -ge 33 ]; then T shell cmd locale set-app-locales $P --user 0 --locales tr; fi; start; sleep 8
if [ "$API" -lt 33 ]; then U tap '^Settings$'; sleep 2; U seek '^Language$'; sleep 2; U tap '^T.rk.e$'; sleep 2; U tap '^Ara$'; sleep 2; fi
U tap 'Site adresi'; sleep 1; U text 'bbc.co.uk'; sleep 1; T shell input keyevent 4; sleep 2; U tap '^.lk kay.t$'; sleep 35; shot 14-first-tr; U list; crash turkish
