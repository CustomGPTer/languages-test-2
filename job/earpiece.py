# The virtual phone has no earpiece, so calls always use the speaker. Give it one in the audio settings, so a call starts at the ear as on a real phone.
import subprocess,re
def sh(c): return subprocess.run(['adb','shell',c],capture_output=True,text=True,timeout=120).stdout
sh('setenforce 0')
files=sh('grep -lE "devicePort" -r /vendor/etc /odm/etc /apex/*/etc 2>/dev/null').split(); print('policy files',files)
for i,f in enumerate(files):
    x=sh('cat '+f)
    if 'AUDIO_DEVICE_OUT_SPEAKER' not in x or 'EARPIECE' in x: print('skip',f,'EARPIECE' in x); continue
    sp=re.search(r'<devicePort[^>]*type="AUDIO_DEVICE_OUT_SPEAKER"[^>]*?(/>|>.*?</devicePort>)',x,re.S); name=re.search(r'tagName="([^"]+)"',sp.group(0)).group(1)
    y=x.replace(sp.group(0),sp.group(0)+'\n'+sp.group(0).replace(f'tagName="{name}"','tagName="Earpiece"').replace('AUDIO_DEVICE_OUT_SPEAKER','AUDIO_DEVICE_OUT_EARPIECE'),1)
    y=y.replace(f'<item>{name}</item>',f'<item>Earpiece</item>\n<item>{name}</item>',1)
    r=re.search(r'<route[^>]*sink="%s"[^>]*?(/>|>.*?</route>)'%re.escape(name),y,re.S)
    if r: y=y.replace(r.group(0),r.group(0)+'\n'+r.group(0).replace(f'sink="{name}"','sink="Earpiece"'),1)
    open('p.xml','w').write(y); subprocess.run(['adb','push','p.xml',f'/data/local/tmp/p{i}.xml'],capture_output=True)
    print('edited',f,sh(f'chmod 644 /data/local/tmp/p{i}.xml; chcon u:object_r:vendor_configs_file:s0 /data/local/tmp/p{i}.xml; mount --bind /data/local/tmp/p{i}.xml {f} 2>&1; grep -c EARPIECE {f}').strip())
