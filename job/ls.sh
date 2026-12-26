content query --uri content://media/external_primary/video/media --projection _display_name:is_pending --where "is_pending=0" 2>/dev/null | sed -n "s/.*_display_name=\(QVR_[^,]*\.mp4\).*/\1/p"
