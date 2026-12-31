D=/data/data/uk.jj.audiosplit
sed -i 's#</map>#<string name="project">p1</string></map>#' $D/shared_prefs/audio-split.xml
chown $(stat -c %u:%g $D) $D/shared_prefs/audio-split.xml; restorecon $D/shared_prefs/audio-split.xml
