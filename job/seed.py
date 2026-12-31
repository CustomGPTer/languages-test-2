import kit; from kit import *
APP=os.environ['APP']; P=kit.P='uk.jj.'+APP; ABI=os.environ.get('ABI',''); KEY='SECRETKEY0123456789abcdef'; import ssl
# complete= tells the phone how many full copies the tracker counts, itself included
FULL={'private':5,'plain':1}
def tserver(port,kind,cert=None):
    class H(http.server.BaseHTTPRequestHandler):
        protocol_version='HTTP/1.1'
        def log_message(s,*a): pass
        def do_GET(s):
            p=s.path.split('?')[0]; HITS.append((round(time.time()),kind,p+(' seeding' if 'left=0' in s.path else ' other'))); full=FULL.get(p.split('/')[-1],3)
            b=b'd8:completei%de10:incompletei1e8:intervali1800e12:min intervali5e5:peers6:'%full+bytes(map(int,PUB.split('.')))+(6881).to_bytes(2,'big')+b'e'; s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
    class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True; allow_reuse_address=True
    v=S(('0.0.0.0',port),H)
    if cert: c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(cert+'.pem',cert+'.key'); v.socket=c.wrap_socket(v.socket,server_side=True,do_handshake_on_connect=False)
    threading.Thread(target=v.serve_forever,daemon=True).start()
def run(c): return subprocess.run(c,shell=True,capture_output=True,text=True).stdout.strip()
for ca in ('good','bad'):
    run(f"openssl req -x509 -newkey rsa:2048 -nodes -days 30 -keyout /tmp/{ca}ca.key -out /tmp/{ca}ca.pem -subj '/CN=Test {ca} root' -addext basicConstraints=critical,CA:TRUE; openssl req -newkey rsa:2048 -nodes -keyout /tmp/{ca}.key -out /tmp/{ca}.csr -subj /CN={PUB}; printf 'subjectAltName=IP:{PUB}' > /tmp/e; openssl x509 -req -in /tmp/{ca}.csr -CA /tmp/{ca}ca.pem -CAkey /tmp/{ca}ca.key -CAcreateserial -days 30 -extfile /tmp/e -out /tmp/{ca}.pem")
tserver(8199,'T1'); tserver(8198,'T2'); tserver(8443,'HTTPS-trusted','/tmp/good'); tserver(8444,'HTTPS-untrusted','/tmp/bad')
def mk(n,tr,private=False,web=()):
    make(n,2_000_000,tr,web=web,private=private,seed=False); os.rename('/tmp/web/'+n,'/tmp/web/src-'+n)
    adb('push','/tmp/web/src-'+n,'/sdcard/AASeeds/'+n); adb('push',f'/tmp/web/{n}.torrent',f'/sdcard/Documents/{n}.torrent')
    os.makedirs('/tmp/dl',exist_ok=True); 
    d=lt.bdecode(open(f'/tmp/web/{n}.torrent','rb').read()); q=lt.torrent_info({b'info':d[b'info']}); HS[n]=SES.add_torrent({'ti':q,'save_path':'/tmp/dl'})  # knows no tracker, so every request seen is the phone's
def got(): return {n:round(h.status().progress,2) for n,h in HS.items()}
B=f'http://{PUB}:'
sh('settings put global wifi_on 1; mkdir -p /sdcard/AASeeds /sdcard/Documents'); api=int(sh('getprop ro.build.version.sdk'))
for i in range(12):
    if sh('ip -4 addr show wlan0 | grep -c inet')=='1': break
    sh('svc wifi enable'); time.sleep(6)
# the phone trusts the "good" root as if it were one of Android's own
h=run('openssl x509 -subject_hash_old -noout -in /tmp/goodca.pem'); adb('push','/tmp/goodca.pem',f'/data/local/tmp/{h}.0'); C='/system/etc/security/cacerts'
sh(f'rm -rf /data/local/tmp/ca; mkdir /data/local/tmp/ca; cp $( [ -d /apex/com.android.conscrypt/cacerts ] && echo /apex/com.android.conscrypt/cacerts || echo {C} )/* /data/local/tmp/ca/; cp /data/local/tmp/{h}.0 /data/local/tmp/ca/; mount -t tmpfs tmpfs {C}; cp /data/local/tmp/ca/* {C}/; chmod 644 {C}/*; chcon u:object_r:system_file:s0 {C}/*')
if api>=34: sh(f'for z in $(pidof zygote64) $(pidof zygote); do nsenter --mount=/proc/$z/ns/mnt -- mount --bind {C} /apex/com.android.conscrypt/cacerts; done')
log('test root in place',sh(f'ls {C} | wc -l; ls {C}/{h}.0').replace('\n',' '),'api',api)
def press(t):
    for n,b in ui.nodes():
        if n.strip()==t: x,y=(b[0]+b[2])//2,(b[1]+b[3])//2; sh(f'input swipe {x} {y} {x} {y} 90'); time.sleep(2.5); return True
def picker():
    for i in range(12):
        N=[x.strip() for x in names()]; go_=[x for x in N if x.upper() in ('USE THIS FOLDER','ALLOW ACCESS TO "AASEEDS"')]; root='Documents' in N
        if go_ and 'AASeeds' in ' '.join(N) and not root:
            press(go_[0]); time.sleep(2); M=[x.strip() for x in names()]; k=[x for x in M if x.upper()=='ALLOW']
            if k: press(k[-1]); time.sleep(3)
            return True
        if 'AASeeds' in N:
            press('AASeeds')
            if 'Documents' in [x.strip() for x in names()] and i%2: # some versions want the keyboard
                b=[b for n,b in ui.nodes() if n.strip()=='AASeeds'][0]; x,y=(b[0]+b[2])//2,(b[1]+b[3])//2; sh(f'input tap {x} {y}; input keyevent 66'); time.sleep(3)
                if 'Documents' in [x.strip() for x in names()]: sh(f'input mouse tap {x} {y}; input mouse tap {x} {y}'); time.sleep(3)
            continue
        if 'Show roots' in N:
            press('Show roots'); R=[x.strip() for x in names()]; d=[x for x in R if re.search(r'(?i)sdk|android sdk|pixel|gphone|built for',x)]
            if d: press(d[-1]); continue
            sh('input keyevent 4'); time.sleep(1); press('More options'); press('Show internal storage') or sh('input keyevent 4'); continue
        time.sleep(2)
    ui.shot(f'stuck-{int(time.time())}'); see('picker-stuck',400); return False
def reseed(n):
    sh(f"am start -a android.intent.action.VIEW -t application/x-bittorrent -d file:///sdcard/Documents/{n}.torrent -n {P}/{P}.ui.MainActivity"); time.sleep(6); r=picker(); time.sleep(5); log('re-seed',n,r,' | '.join(names())[:160]); return r
def home():
    for i in range(4):
        if has(names(),'Torrents') and has(names(),'Publish'): return
        sh('input keyevent 4'); time.sleep(2)
def page(n):
    home(); ui.tap('Torrents',True); time.sleep(3); ui.tap(n); time.sleep(4)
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
adb('logcat','-c','-b','crash'); a=['install','-r','-g']+(['--abi',ABI] if ABI else [])
log('install',adb(*a,APP+'-old.apk')[-20:]); sh(f'appops set --uid {P} MANAGE_EXTERNAL_STORAGE allow; appops set {P} MANAGE_EXTERNAL_STORAGE allow; dumpsys deviceidle whitelist +{P}'); first()
see('first-run',300)
mk('private.bin',[f'{B}8199/announce/{KEY}/private'],True); mk('plain.bin',[f'{B}8199/announce/plain',f'{B}8198/announce/plain'],web=[WEB+'plain.bin'])
mk('secure.bin',[f'https://{PUB}:8443/announce']); mk('wrong.bin',[f'https://{PUB}:8444/announce'])
log('######## on the live version'); [(home(),reseed(n)) for n in ('private.bin','plain.bin','secure.bin','wrong.bin')]; time.sleep(60); home(); see('old-home',500); log('servers reached:',hits()); log('other people got:',got()); crash('old')
HITS.clear(); log('######## after updating'); sh('input keyevent 3'); time.sleep(3); log('update',adb(*a,APP+'-new.apk')[-20:],sh(f'dumpsys package {P} | grep -m1 versionName'),sh(f'dumpsys package {P} | grep -m1 primaryCpuAbi')); go(16); has(names(),'Start') and log('pressed Start',ui.tap('Start',True)); time.sleep(75); home(); see('new-home',500)
log('servers reached:',hits()); log('other people got:',got()); crash('update')
ui.tap('Torrents',True); time.sleep(3); see('list',700)
page('private.bin'); time.sleep(20); N=see('private-page',900); 
for i in range(4): ui.scroll(); N+=names()
log('full copies line:',[x for x in N if 'full cop' in x.lower()][:4]); log('link shown:',[x for x in N if x.startswith('magnet:')][:1]); log('KEY ON THE PAGE (should be False):',has(N,KEY),'| note shown:',has(N,'private tracker key is left out'),'| file warning:',has(N,'Holds your private tracker key'))
page('private.bin'); ui.tap('QR'); time.sleep(3); log('QR note shown:',has(see('qr',300),'private tracker key is left out')); sh('input keyevent 4'); time.sleep(2)
page('private.bin'); ui.tap('QR',True) and sh('input keyevent 4'); time.sleep(2); ui.tap('Share',True); time.sleep(4); N=see('share-sheet',500); log('KEY IN SHARE SHEET (should be False):',has(N,KEY),'link seen',has(N,'magnet:')); sh('input keyevent 4'); time.sleep(2)
page('plain.bin'); time.sleep(3); N=see('plain-page',600); log('plain full copies:',[x for x in N if 'full cop' in x.lower()][:4])
mk('damaged.bin',[f'{B}8199/announce/{KEY}/damaged'],True); open('/tmp/bad','wb').write(os.urandom(2_000_000)); adb('push','/tmp/bad','/sdcard/AASeeds/damaged.bin'); t=time.time(); reseed('damaged.bin'); time.sleep(20); page('damaged.bin'); N=see('damaged',500); log('SAYS IT DOES NOT MATCH:',has(N,'files match this torrent'),'| tracker told (should be none):',{k:v for k,v in hits(since=t).items() if 'damaged' in k})
t=time.time(); log('check again',ui.tap('Check again')); time.sleep(15); log('STILL SAYS SO:',has(names(),'files match this torrent'),'| tracker told (should be none):',{k:v for k,v in hits(since=t).items() if 'damaged' in k})
adb('push','/tmp/web/src-damaged.bin','/sdcard/AASeeds/damaged.bin'); time.sleep(2); t=time.time(); log('right file back, check again',ui.tap('Check again')); time.sleep(20); log('told now:',{k:v for k,v in hits(since=t).items() if 'damaged' in k},'problem gone:',not has(names(),'files match this torrent'),got().get('damaged.bin'))
home(); t=time.time(); [mk(n,[f'{B}8199/announce/{n}']) for n in ('open1.bin','open2.bin')]; reseed('open1.bin'); reseed('open2.bin'); time.sleep(25); log('second .torrent opened with the first page still up:',got().get('open1.bin'),got().get('open2.bin'),{k:v for k,v in hits(since=t).items() if 'open' in k})
log('######## VPN'); adb('install','-r','-g','hole.apk'); sh('appops set t.mini.envv ACTIVATE_VPN allow'); home(); ui.tap('Settings',True); time.sleep(3); ui.tap('Seed only when a VPN is on'); time.sleep(12); t=time.time(); mk('later.bin',[f'{B}8199/announce/{KEY}/later',f'https://{PUB}:8443/announce'],True); reseed('later.bin'); time.sleep(40); home(); see('no-vpn',400); log('REACHED WITH NO VPN (should be none):',hits(since=t))
sh('am start -n t.mini.envv/t.mini.M --es vpn start'); time.sleep(8); log('vpn on',sh('ip addr show tun0 | grep inet | head -1')); t=time.time(); sh(f'am start -n {P}/{P}.ui.MainActivity'); time.sleep(60); home(); see('vpn-on',400); log('REACHED OUTSIDE THE VPN (should be none):',hits(since=t),got(),'tunnel packets',sh('cat /sys/class/net/tun0/statistics/tx_packets'))
sh('am force-stop t.mini.envv'); time.sleep(3); t=time.time(); sh(f'am start -n {P}/{P}.ui.MainActivity'); time.sleep(40); log('REACHED AFTER THE VPN DROPPED (should be none):',hits(since=t)); home(); ui.tap('Settings',True); time.sleep(3); ui.tap('Seed only when a VPN is on'); time.sleep(3); t=time.time(); time.sleep(45); log('with the rule off again:',hits(since=t),got())
crash('vpn'); log('web links used (should be none):',hits('web')); sh(f'am force-stop {P}'); t=time.time(); go(14); has(names(),'Start') and log('pressed Start',ui.tap('Start',True)); time.sleep(40); see('restart',300); log('after a restart:',hits(since=t)); crash('restart')
