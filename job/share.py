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
for app in ('seeder','seederpro'):
    kit.P=P='uk.jj.'+app; copy='Copy into app' if app=='seeder' else 'Private copy'
    log('=====',app); log('install live',adb('install','-r','-g',app+'-old.apk')[-20:]); sh(f'dumpsys deviceidle whitelist +{P}'); first()
    log('LIVE',sh(f'dumpsys package {P} | grep -m1 versionName'),'no type:',share('holiday.mp4')); go(8)
    log('LIVE shared folder:',share('folder')); go(8)
    sh(f'am force-stop {P}'); log('update over it',adb('install','-r',app+'-new.apk')[-20:]); go(10)
    log('NEW',sh(f'dumpsys package {P} | grep -m1 versionName'),'no type:',share('holiday.mp4')); N=see(app+'-where',420); ui.shot(app+'-where')
    ui.tap(copy); time.sleep(1.5); ui.tap('Continue'); time.sleep(4); see(app+'-details',200)
    for k in range(6):
        if 'Create torrent' in names(): break
        ui.scroll()
    ui.tap('Create torrent'); time.sleep(20); N=see(app+'-made',420); ui.shot(app+'-made'); log('MADE',app,has(N,'magnet:') or has(N,'holiday.mp4'))
    log('copy matches:',sh(f"find /data/data/{P}/files/copies -type f | while read f; do sha1sum \"$f\" | cut -c1-40; done").split(),'original',sh('sha1sum /data/data/t.sender/cache/holiday.mp4')[:40])
    log('NEW several:',share('a.bin,b.flac,c')); see(app+'-several',260)
    log('NEW shared folder:',share('folder')); see(app+'-folder',260)
    ui.tap(copy); time.sleep(1.5); ui.tap('Continue'); time.sleep(4)
    for k in range(6):
        if 'Create torrent' in names(): break
        ui.scroll()
    ui.tap('Create torrent'); time.sleep(10); see(app+'-folder-said',420); ui.shot(app+'-folder-said'); crash(app)
