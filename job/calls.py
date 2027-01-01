import subprocess,time,re,sys,os,xml.etree.ElementTree as ET
BAD=0; OUT='../out/'; PKG='uk.jj.callguard'; SVC=PKG+'/'+PKG+'.capture.GuardService'
def sh(*a,t=60):
    try: return subprocess.run(['adb','shell',*a],capture_output=True,text=True,errors='replace',timeout=t).stdout
    except subprocess.TimeoutExpired: return ''
def adb(*a,t=300): return subprocess.run(['adb',*a],capture_output=True,text=True,errors='replace',timeout=t)
def emu(*a): r=adb('emu',*a); return (r.stdout+r.stderr).strip()
def log(*a): print(time.strftime('%H:%M:%S'),*a,flush=True)
def dump():
    sh('rm','-f','/sdcard/u.xml'); e=sh('uiautomator dump /sdcard/u.xml 2>&1'); x=sh('cat','/sdcard/u.xml'); out=[]
    if '<' not in x:
        global BAD; BAD+=1
        if BAD<4: log('dump:',e.strip()[:160])
        return out
    try:
        for n in ET.fromstring(x[x.index('<'):]).iter('node'):
            b=list(map(int,re.findall(r'\d+',n.get('bounds')))); out.append((n.get('text') or '',n.get('content-desc') or '',((b[0]+b[2])//2,(b[1]+b[3])//2),n.get('package'),n.get('resource-id')))
    except Exception as e: log('dump failed',e,x[:80])
    return out
def unstick(d):
    w=[x for x in d if x[0]=='Wait']
    if w: log('   (system dialog closed)'); sh('input','tap',*map(str,w[0][2])); time.sleep(4); return dump()
    return d
def tap(text,tries=10):
    for _ in range(tries):
        for t,d,c,p,i in unstick(dump()):
            if t==text or d==text: sh('input','tap',str(c[0]),str(c[1])); time.sleep(1); return True
        time.sleep(1)
    log('NOT FOUND',text,[x[0] for x in dump()][:12]); return False
def shot(n): subprocess.run(f'adb exec-out screencap -p > {OUT}{n}.png',shell=True,timeout=60)
SDK=int(sh('getprop','ro.build.version.sdk') or 0)
def route():
    a=sh('dumpsys','audio'); t=sh('dumpsys','telecom')
    m=re.search(r'mActiveCommunicationDevice:?\s*(.*)',a) or re.search(r'Active communication device:?\s*(.*)',a,re.I)
    dev=(m.group(1) if m else '')
    ty=re.search(r'type:(\w+)',dev); ty=ty.group(1) if ty else dev[:60]
    sp=re.search(r'mForcedUseForComm\w*:?\s*(\S+)',a)
    tr=re.search(r'(?:CallAudioState|audioState|AudioState)[^\n]*?route:? ?(\w+)',t)
    global LAST; LAST='\n'.join(l.strip() for l in a.splitlines() if re.search('ommunication|speakerphone',l,re.I))[:900]
    return f'{ty or "-"} | forced={sp.group(1) if sp else "-"} | telecom={tr.group(1) if tr else "-"}'
def service(on=True):
    sh('settings','put','secure','enabled_accessibility_services',SVC if on else '""'); sh('settings','put','secure','accessibility_enabled','1' if on else '0'); time.sleep(3)
def setup(apk,new):
    service(False)
    adb('uninstall',PKG); r=adb('install','-r',apk); log('install',apk,r.stdout.strip()[-60:],r.stderr.strip()[-200:])
    for g in ('RECORD_AUDIO','READ_PHONE_STATE','READ_CALL_LOG','READ_CONTACTS','POST_NOTIFICATIONS','READ_MEDIA_AUDIO','READ_EXTERNAL_STORAGE'): sh('pm','grant',PKG,'android.permission.'+g)
    sh('cmd','locale','set-app-locales',PKG,'--user','0','--locales','en-GB')
    sh('monkey','-p',PKG,'-c','android.intent.category.LAUNCHER','1'); time.sleep(6)
    tap('Get started'); tap('Next')
    for _ in range(2):
        keys={t:c for t,d,c,p,i in dump()}
        for k in '1234':
            if k in keys: sh('input','tap',*map(str,keys[k])); time.sleep(.3)
        time.sleep(1.5)
    for _ in range(5 if new else 4): tap('Next')
    tap('Open CallGuard'); time.sleep(2)
    if new: tap('Not now')
    time.sleep(1); log('home:',[x[0] for x in dump() if x[0]][:9]); service()
def watch(sec,name,every=1.5):
    seen=[]; t0=time.time()
    while time.time()-t0<sec:
        r=route(); seen.append(r.split(' |')[0])
        if len(seen)==1 or seen[-1]!=seen[-2]: log('   %4.1fs %s'%(time.time()-t0,r))
        time.sleep(every)
    shot(name); return seen
def wake(): sh('input','keyevent','224'); sh('wm','dismiss-keyguard'); time.sleep(1)
def oncall(): return bool(re.search(r'mCallState=[12]',sh('dumpsys','telephony.registry')))
def hang(num):
    emu('gsm','cancel',num); time.sleep(2)
    if oncall(): sh('input','keyevent','6'); time.sleep(2)
    if oncall(): log('   STILL ON A CALL')
    time.sleep(8); wake()
def kept(name):
    """What CallGuard says about the newest call."""
    sh('am','force-stop','com.google.android.dialer'); sh('monkey','-p',PKG,'-c','android.intent.category.LAUNCHER','1'); time.sleep(5)
    d=unstick(dump()); texts=[x[0] for x in d if x[0]]
    if any('PIN' in t for t in texts) or any(t=='1' for t in texts):
        keys={t:c for t,dd,c,p,i in d}
        for k in '1234':
            if k in keys: sh('input','tap',*map(str,keys[k])); time.sleep(.3)
        time.sleep(3); d=dump(); texts=[x[0] for x in d if x[0]]
    log('   home says:',texts[:7]); n=[t for t in texts if t.lower().startswith('kept calls')]; log('   ',n)
    for t,dd,c,p,i in d:
        if re.search(r'\d{3,}',t) and '159' not in t and ('·' not in t):
            sh('input','tap',*map(str,c)); time.sleep(3)
            a=[x[0] for x in dump() if x[0]]; log('   call page:',a[:6],'| one-side card:',any('Only your side' in x for x in a))
            for _ in range(7): sh('input','swipe','500','1900','500','500','200')
            time.sleep(1); b=[x[0] for x in dump() if x[0]]
            for k,x in enumerate(b):
                if x.upper()=='RECORDED BY': log('   RECORDED BY:',b[k+1])
            break
    else: log('   no kept call on screen')
    sh('am','force-stop','x'); sh('input','keyevent','4'); sh('input','keyevent','3'); service(); time.sleep(2)
def incoming(num,name,home=False,sec=14,asleep=False):
    if asleep: sh('input','keyevent','223'); time.sleep(3)
    log(f'-- {name}: {num} rings'); log('  ',emu('gsm','call',num)); time.sleep(4); sh('input','keyevent','5')
    if home: time.sleep(.5); sh('input','keyevent','3')
    s=watch(sec,name); hang(num); kept(name); return s
def outgoing(num,name,sec=14,between=None):
    log(f'-- {name}: ringing {num}'); log('  ',sh('am','start','-a','android.intent.action.CALL','-d','tel:'+num).strip()[:120]); time.sleep(2); log('  ',emu('gsm','list')[:100]); emu('gsm','accept',num)
    s=watch(sec,name)
    if between: between(name); s+=watch(8,name+'_after')
    hang(num); kept(name); return s
def contact(name,num):
    sh('content','insert','--uri','content://com.android.contacts/raw_contacts','--bind','account_type:n:','--bind','account_name:n:')
    r=sh('content','query','--uri','content://com.android.contacts/raw_contacts','--projection','_id'); i=re.findall(r'_id=(\d+)',r)[-1]
    D='content://com.android.contacts/data'
    sh('content','insert','--uri',D,'--bind',f'raw_contact_id:i:{i}','--bind','mimetype:s:vnd.android.cursor.item/name','--bind',f'data1:s:{name}')
    sh('content','insert','--uri',D,'--bind',f'raw_contact_id:i:{i}','--bind','mimetype:s:vnd.android.cursor.item/phone_v2','--bind',f'data1:s:{num}','--bind','data2:i:2')
    log('contact',sh('content','query','--uri','content://com.android.contacts/data/phones','--projection','display_name:data1').strip()[:200])
def restart(loc=None):
    if loc: sh('setprop','persist.sys.locale',loc)
    sh('stop'); sh('killall audioserver'); time.sleep(4); sh('start'); time.sleep(8)
    for _ in range(60):
        if sh('getprop','sys.boot_completed').strip()=='1' and 'package:' in sh('pm','path','com.android.phone'): break
        time.sleep(2)
    time.sleep(18); sh('input','keyevent','82'); sh('svc','power','stayon','true'); log('locale',sh('getprop','persist.sys.locale').strip())
def verdict(n,s): log('   ==>',n,'SPEAKER CAME ON' if 'speaker' in s[-4:] and s[-1]=='speaker' else 'speaker stayed off: '+s[-1]); R.append((n,s[0],s[-1]))
R=[]
log('Android',SDK,sh('getprop','ro.product.cpu.abilist').strip(),sh('cmd','role','get-role-holders','android.app.role.DIALER').strip())
import runpy; runpy.run_path('earpiece.py'); restart()
log('earpiece known to the phone:',len(re.findall('EARPIECE',sh('dumpsys','media.audio_policy'))),'telecom:',re.findall(r'[^\n]*EARPIECE[^\n]*',sh('dumpsys','telecom'))[:2])
try: contact('Mum','07700900111')
except Exception as e: log('contact not added',e)
for x in ('window_animation_scale','transition_animation_scale','animator_duration_scale'): sh('settings','put','global',x,'0')
sh('settings','put','global','hide_error_dialogs','1')
# No CallGuard: where does a call go by itself?
log('-- no CallGuard'); emu('gsm','call','02079460001'); time.sleep(4); sh('input','keyevent','5'); verdict('no CallGuard, incoming',watch(6,'none')); log(LAST); emu('gsm','cancel','02079460001'); time.sleep(4)
def mic(): return [l.strip()[:200] for l in sh('dumpsys','audio').splitlines() if 'silenced' in l.lower() and ('callguard' in l or 'active' in l.lower() or 'session' in l)][-4:]
_w=watch
def watch(sec,name,every=1.5):
    x=_w(sec*.6,name,every); log('   mic:',mic()); return x+_w(sec*.4,name,every)
sh('settings','put','global','hide_error_dialogs','1'); time.sleep(40); log('##### many calls, phone app starting cold'); wake(); unstick(dump()); setup('new.apk',True)
sh('logcat','-G','16M'); sh('setprop','log.tag.Telecom','VERBOSE')
KEEP=r'Telecom|CallAudio|AudioRoute|InCall|Dialer|dialer|ommunicationDevice|AudioDeviceBroker|callguard|Accessib'
CORES=int(sh('nproc').strip() or 4)
def many(n,kind,tag,load=True):
    ok=0
    for k in range(n):
        num='0207946%04d'%(2000+k+(500 if kind=='in' else 0)); name=f'{tag}_{kind}{k}'
        sh('am','force-stop','com.google.android.dialer'); sh('logcat','-c'); nice=(0,-8,-15)[k%3]
        if load: sh(f'for i in $(seq {CORES*2}); do (nohup timeout 26 nice -n {nice} dd if=/dev/zero of=/dev/null bs=64k >/dev/null 2>&1 &) ; done')
        if kind=='out': sh('am','start','-a','android.intent.action.CALL','-d','tel:'+num); time.sleep(2); emu('gsm','accept',num)
        else: emu('gsm','call',num); time.sleep(4); sh('input','keyevent','5')
        t0=time.time(); seen=[]
        while time.time()-t0<32: seen.append((round(time.time()-t0,1),route().split(' |')[0])); time.sleep(.6)
        good=seen[-1][1]=='speaker'; ok+=good; ch=[x for j,x in enumerate(seen) if j==0 or x[1]!=seen[j-1][1]]
        l=sh('logcat','-d','-v','time',t=90); clicks=len(re.findall(r'onButtonClicked|IN_CALL_SCREEN_TURN_O',l))
        log(f'   {name}: {"ON " if good else "OFF"} load {nice} presses {clicks}',ch)
        if not good or clicks>1: open(OUT+name+'.logcat','w').write('\n'.join(x for x in l.splitlines() if re.search(KEEP,x))[:3_000_000]); shot(name)
        emu('gsm','cancel',num); time.sleep(1.5)
        if oncall(): sh('input','keyevent','6'); time.sleep(1)
        time.sleep(5); wake(); sh('input','keyevent','3'); time.sleep(1)
    log('   ==>',tag,kind,ok,'of',n)
many(9,'out','new'); many(3,'in','new')
log('##### normal checks on the new build')
verdict('incoming stranger, banner',incoming('02079460000','f_incoming')); verdict('outgoing stranger',outgoing('02079461234','f_outgoing'))
sh('am','start','-a','android.intent.action.CALL','-d','tel:02079460777'); time.sleep(2); emu('gsm','accept','02079460777'); time.sleep(6)
d=dump(); b=[x for x in d if (x[0]+x[1]).lower().startswith('speaker')]; hang('02079460777'); service(False); service()
if b:
    def off(n): log('   person taps Speaker'); sh('input','tap',*map(str,b[0][2]))
    verdict('person turns it off (should stay off)',outgoing('02079461888','f_off',sec=12,between=off))
verdict('contact rings (should stay off)',incoming('07700900111','f_contact')); verdict('ringing a contact (should stay off)',outgoing('07700900111','f_contact2'))
log('##### the build before'); setup('before.apk',True); many(9,'out','before'); many(3,'in','before')
log('crashes:',sh('logcat','-d','-b','crash')[-1500:])
