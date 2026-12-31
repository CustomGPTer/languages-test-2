T shell settings put global sysui_demo_allowed 1; D() { T shell am broadcast -a com.android.systemui.demo -e command "$@" >/dev/null; }
D enter; D clock -e hhmm 1000; D battery -e level 100 -e plugged false; D network -e wifi show -e level 4 -e mobile hide; D notifications -e visible false
U tap '^Skip$'; sleep 3; U tap '^Choose a game$'; sleep 3; U tap 'American pool'; sleep 2; full $N-a-american; U tap 'American 8-Ball|9-Ball'; sleep 3; U tap '^Pass and play$'; sleep 1; U seek '^New game$'; sleep 40; full $N-b-rack; U list
U drag '^Power' .2 .75 700; sleep 75; full $N-c-open; U list
# find a coloured ball and tap it: the view drops behind the white
cat > /tmp/ball.py <<'Q'
import subprocess,io,sys
from PIL import Image
im=Image.open(io.BytesIO(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True,stdin=subprocess.DEVNULL).stdout)).convert('RGB'); w,h=im.size
best=None
for y in range(int(h*.3),int(h*.62),6):
    for x in range(int(w*.12),int(w*.72),6):
        r,g,b=im.getpixel((x,y))
        if (r>190 and g>140 and b<80) or (r>190 and g<70 and b<70) or (r>200 and 90<g<140 and b<60): best=(x,y); break
    if best: break
print('ball',best)
if best: subprocess.run(['adb','shell',f'input tap {best[0]} {best[1]}'],stdin=subprocess.DEVNULL)
Q
python3 /tmp/ball.py >> $OUT/$N-steps.txt; sleep 9; full $N-d-aim; U list; crash aim
U tap '^3D$'; sleep 9; full $N-d-aim3d; U tap '^Spin'; sleep 4; T shell input tap 540 1150; sleep 1; full $N-e-spin; U tap '^APPLY$'; sleep 4; full $N-e-aimspin
T shell settings put system accelerometer_rotation 0; T shell settings put system user_rotation 1; sleep 20; full $N-f-wide; T shell wm user-rotation lock 1; sleep 12; full $N-f-wide2; U list; crash wide
