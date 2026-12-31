for r in 1 2; do T shell am force-stop $P; sleep 1; start; for k in $(seq 10 34); do full $N-op$r-$k; done; done; T shell am force-stop $P; start; sleep 14; full $N-home
