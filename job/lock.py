import kit; from kit import *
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
def typed(n): sh(f"am start -a android.intent.action.SEND -t image/png --grant-read-uri-permission --eu android.intent.extra.STREAM content://media/external/images/media/{IDS[n]} -n {P}/{P}.ui.MainActivity"); time.sleep(6)
def on(n): N=names(); return has(N,'Where to keep the files') and has(N,n)
def pin():
    for c in '739164'[:4 if P=='uk.jj.seeder' else 6]:
        T={t.strip():b for t,b in ui.nodes()}; b=T.get(c)
        if b: sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); time.sleep(.5)
    if 'Unlock' in names(): ui.tap('Unlock',True)
    time.sleep(9)
def locked(): return has(names(),'is locked')
def lockon():
    for i in range(4):
        if has(names(),'Torrents') and has(names(),'Publish'): break
        sh('input keyevent 4'); time.sleep(2)
    ui.tap('Settings',True); time.sleep(3)
    if P=='uk.jj.seeder': ui.tap('App lock'); time.sleep(2); ui.tap('New PIN'); typ('7391'); ui.tap('Type it again'); typ('7391'); sh('input keyevent 111'); time.sleep(1); ui.tap('Turn on app lock'); time.sleep(8); see('lock-on',200)
    else: ui.tap('Turn on the lock'); time.sleep(3); ui.tap('Turn on the lock',True); time.sleep(3); ui.tap('PIN',True); ui.tap('Choose a PIN'); typ('739164'); ui.tap('Type it again'); typ('739164'); sh('input keyevent 111'); time.sleep(1); ui.tap('Save',True); time.sleep(12); has(names(),'Not now') and ui.tap('Not now'); see('lock-on',200)
def rounds(v):
    typed('one.png'); log(v,'first file:',on('one.png')); typed('two.png'); log(v,'second file, page still open:',on('two.png'),names()[:5])
def lockround(v):
    sh('input keyevent 3'); time.sleep(45); typed('three.png'); a=locked(); s=has(names(),'three.png'); pin(); log(v,'shared after being away: lock shown',a,'| name visible while locked',s,'| file there after the PIN:',on('three.png'),names()[:5])
for app in ('seeder','seederpro'):
    kit.P=P='uk.jj.'+app; log('=====',app); log('install live',adb('install','-r','-g',app+'-old.apk')[-20:]); sh(f'dumpsys deviceidle whitelist +{P}; appops set --uid {P} MANAGE_EXTERNAL_STORAGE allow'); first(); IDS={}
    for n in ('one.png','two.png','three.png'): sh(f'mkdir -p /sdcard/Pictures; screencap -p /sdcard/Pictures/{n}; content call --uri content://media --method scan_file --arg /storage/emulated/0/Pictures/{n}'); time.sleep(3); IDS[n]=re.search(r'_id=(\d+)',sh(f"content query --uri content://media/external/images/media --projection _id --where \"_display_name='{n}'\""))[1]
    rounds('LIVE'); lockon(); lockround('LIVE')
    sh(f'am force-stop {P}'); time.sleep(2); log('update over it',adb('install','-r',app+'-new.apk')[-20:],sh(f'dumpsys package {P} | grep -m1 versionName')); go(12); log('locked after the update',locked()); pin()
    rounds('NEW'); lockround('NEW'); typed('one.png'); log('NEW another straight after:',on('one.png')); crash(app); sh(f'am force-stop {P}')
