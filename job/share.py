import kit; from kit import *
log('sender',adb('install','-r','sender.apk')[-20:])
def share(n,wait=7):
    adb('logcat','-c','-b','crash'); a=sh(f'pidof {kit.P}'); sh('input keyevent 3'); time.sleep(1); sh(f"am start -f 0x10008000 -n t.sender/.Main --es to {kit.P} --es n '{n}'"); time.sleep(wait); b=sh(f'pidof {kit.P}')
    x=adb('logcat','-d','-b','crash'); f=re.findall(r'(java\.lang\.\w+)',x)[:1]; top=sh("dumpsys activity activities | grep -m1 -E 'ResumedActivity'"); return ('CLOSED' if 'FATAL EXCEPTION' in x and kit.P in x else 'ok'),f,'still running' if a==b else 'restarted or gone','in front' if kit.P in top else 'NOT in front: '+top[-70:]
def first():
    go(12)
    for i in range(14):
        N=names()
        if has(N,'Skip tour'): ui.tap('Skip tour'); time.sleep(2); break
        if 'I understand' in N and i<6:
            b=[b for n,b in ui.nodes() if n=='I understand'][0]; sh(f'input tap {b[0]-50} {(b[1]+b[3])//2}'); time.sleep(1)
            ui.tap('Continue'); time.sleep(2)
            if 'I understand' in names(): ui.tap('I understand'); time.sleep(1); ui.tap('Continue'); time.sleep(2)
            continue
        if 'Continue' in N: ui.tap('Continue'); time.sleep(2.5); continue
        if 'Start' in N: ui.tap('Start'); time.sleep(4); continue
        time.sleep(2)
        if has(N,'Torrents') and has(N,'Publish'): break
    see('first-'+kit.P.split('.')[-1],260)
def stop(): sh(f'am force-stop {kit.P}'); time.sleep(2)
def make_(copy,n):
    ui.tap(copy); time.sleep(1.5); ui.tap('Continue'); time.sleep(4)
    for k in range(6):
        if 'Create torrent' in names(): break
        ui.scroll()
    ui.tap('Create torrent'); time.sleep(14); N=see(n,520); ui.shot(n); return N
for app in ('seeder','seederpro'):
    kit.P=P='uk.jj.'+app; copy='Copy into app' if app=='seeder' else 'Private copy'
    log('=====',app); log('install live',adb('install','-r','-g',app+'-old.apk')[-20:]); sh(f'dumpsys deviceidle whitelist +{P}'); first()
    sh(f'appops set --uid {P} MANAGE_EXTERNAL_STORAGE allow; mkdir -p /sdcard/Pictures; screencap -p /sdcard/Pictures/typed.png; content call --uri content://media --method scan_file --arg /storage/emulated/0/Pictures/typed.png'); time.sleep(4)
    mid=re.search(r'_id=(\d+)',sh("content query --uri content://media/external/images/media --projection _id --where \"_display_name='typed.png'\"")); log('typed picture id',mid and mid[1])
    def typed(): sh(f"am start -a android.intent.action.SEND -t image/png --grant-read-uri-permission --eu android.intent.extra.STREAM content://media/external/images/media/{mid[1]} -n {P}/{P}.ui.MainActivity"); time.sleep(6)
    # a second share while the first is still open: is that new, or was it there before?
    stop(); go(8); typed(); log('LIVE first typed share:',has(names(),'Where to keep the files')); typed(); log('LIVE second typed share, page still open:',has(names(),'Where to keep the files'),names()[:4])
    stop(); log('update over it',adb('install','-r',app+'-new.apk')[-20:]); go(10)
    log('NEW',sh(f'dumpsys package {P} | grep -m1 versionName'),'shared folder:',share('folder')); see(app+'-folder',200); make_(copy,app+'-folder-said')
    stop(); log('NEW several:',share('a.bin,b.flac,c',9)); see(app+'-several',200); make_(copy,app+'-several-made')
    stop(); go(8); typed(); log('NEW typed share:',has(names(),'Where to keep the files')); typed(); log('NEW second typed share, page still open:',has(names(),'Where to keep the files'),names()[:4]); crash(app)
