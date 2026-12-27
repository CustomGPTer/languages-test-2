#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; P=uk.jj.swarmpro; L=$OUT/log.txt; U="python3 ui.py"
T() { timeout 90 adb "$@"; }
T root >/dev/null 2>&1; sleep 3; adb wait-for-device; T shell getprop ro.product.cpu.abilist >> $L
T shell settings put global window_animation_scale 0; T shell settings put global transition_animation_scale 0; T shell settings put secure immersive_mode_confirmations confirmed; T shell svc power stayon true; T shell input keyevent 82; T shell settings put system accelerometer_rotation 0; T shell wm size 1080x2340; T shell wm density 420
curl -sL -o old.apk https://github.com/CustomGPTer/swarm-pro/releases/download/v1.9.2/SwarmPro.apk; cat new.apk.part* > new.apk; sha256sum old.apk new.apk >> $L
pip install -q uv >> $OUT/up.out 2>&1; timeout 1560 uv run --no-project --python 3.13 --with libtorrent python up.py > $OUT/up2.out 2>&1; tail -5 $OUT/up2.out
python3 - <<'Q'
import glob,os
from PIL import Image
for f in glob.glob('../out/shots/*.png'):
    try: i=Image.open(f).convert('RGB'); i.thumbnail((640,900)); i.save(f[:-4]+'.jpg',quality=80); os.remove(f)
    except Exception as e: print(f,e)
Q
cat $L
