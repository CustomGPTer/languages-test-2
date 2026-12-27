import kit; from kit import *
P=kit.P='uk.jj.seederpro'; ABI=os.environ.get('ABI',''); KEY='SECRETKEY0123456789abcdef'; import ssl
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
def picker():
    for i in range(9):
        N=names()
        if has(N,'USE THIS FOLDER') or has(N,'Use this folder'):
            if any(x.strip()=='AASeeds' for x in N) and not any(x.strip()=='Documents' for x in N): ui.tap('USE THIS FOLDER' if has(N,'USE THIS') else 'Use this folder'); time.sleep(3); ui.tap('ALLOW' if has(names(),'ALLOW') else 'Allow',True); time.sleep(3); return True
        if any(x.strip()=='AASeeds' for x in N): ui.tap('AASeeds'); time.sleep(3); continue
        if has(N,'Show roots'):
            ui.tap('Show roots'); time.sleep(2); R=names(); d=[x for x in R if re.search(r'(?i)sdk|android|pixel|gphone',x)]
            if d: ui.tap(d[0]); time.sleep(3); continue
            sh('input keyevent 4'); time.sleep(1)
        time.sleep(2)
    see('picker-stuck'); return False
def reseed(n):
    sh(f"am start -a android.intent.action.VIEW -t application/x-bittorrent -d file:///sdcard/Documents/{n}.torrent -n {P}/{P}.ui.MainActivity"); time.sleep(6); r=picker(); time.sleep(5); log('re-seed',n,r,' | '.join(names())[:160]); return r
def home():
    for i in range(4):
        if has(names(),'Torrents') and has(names(),'Publish'): return
        sh('input keyevent 4'); time.sleep(2)
def page(n):
    home(); ui.tap('Torrents',True); time.sleep(3); ui.tap(n); time.sleep(4)
adb('logcat','-c','-b','crash'); a=['install','-r','-g']+(['--abi',ABI] if ABI else [])
log('install',adb(*a,'old.apk')[-20:]); sh(f'appops set {P} MANAGE_EXTERNAL_STORAGE allow; dumpsys deviceidle whitelist +{P}'); go(12)
for t in ('Continue','I understand','Continue','Continue','Start'): ui.tap(t); time.sleep(2.5)
time.sleep(4); 
if has(names(),'Skip tour'): ui.tap('Skip tour'); time.sleep(2)
see('first-run',300)
mk('private.bin',[f'{B}8199/announce/{KEY}/private'],True)
def snap(n): N=names(); ui.shot(n); log('['+n+']',' | '.join(N)[:420]); return N
def mid(f): return sh(f"content query --uri content://media/external/file --projection _id --where \"_data='{f}'\"")
sh('am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Documents/private.bin.torrent'); time.sleep(4); log('media id',mid('/storage/emulated/0/Documents/private.bin.torrent'))
adb('logcat','-c'); sh(f"am start -a android.intent.action.VIEW -t application/x-bittorrent -d file:///sdcard/Documents/private.bin.torrent -n {P}/{P}.ui.MainActivity"); time.sleep(3); snap('a-view'); time.sleep(5); N=snap('b-view')
log(adb('logcat','-d')[-60000:].count('Exception'),[l[:200] for l in adb('logcat','-d').splitlines() if 'seederpro' in l.lower() and ('denied' in l.lower() or 'xception' in l)][:6])
if has(N,'Show roots'):
    ui.tap('Show roots'); time.sleep(3); snap('c-roots'); sh('input keyevent 4'); time.sleep(2); ui.tap('More options'); time.sleep(2); snap('d-more'); sh('input keyevent 4'); time.sleep(1)
    ui.tap('Show roots'); time.sleep(2); R=names(); d=[x for x in R if re.search(r'(?i)sdk|android|pixel|gphone',x)]; log(d); d and ui.tap(d[0]); time.sleep(3); snap('e-root')
if has(names(),'AASeeds'):
    print([n for n in ui.nodes() if 'AASeeds' in n[0]]); log('node',[n for n in ui.nodes() if 'AASeeds' in n[0]]); ui.tap('AASeeds'); time.sleep(4); snap('f-tapped')
    ui.tap('AASeeds'); ui.tap('AASeeds'); time.sleep(3); snap('g-twice')
