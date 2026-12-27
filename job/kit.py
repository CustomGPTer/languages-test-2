"""Shared parts: a torrent seeder, a tracker, web servers and the phone driver."""
import subprocess,sys,re,time,os,hashlib,threading,http.server,socketserver,json,urllib.request
sys.path.insert(0,'.'); import ui
import libtorrent as lt
OUT=os.environ['OUT']; P='uk.jj.swarmpro'; PIN='739164'; L=open(OUT+'/log.txt','a',buffering=1); PUB='203.0.113.5'
def log(*a): print(*a); print(*a,file=L)
def sh(c,t=90):
    try: return subprocess.run(['adb','shell',c],capture_output=True,text=True,timeout=t).stdout.strip()
    except subprocess.TimeoutExpired: return 'TIMEOUT'
def adb(*a,t=400): return subprocess.run(['adb',*a],capture_output=True,text=True,timeout=t).stdout.strip()
os.makedirs('/tmp/web',exist_ok=True); D={}; HS={}; IH={}; HITS=[]
def benc(x):
    if isinstance(x,int): return b'i%de'%x
    if isinstance(x,str): x=x.encode()
    if isinstance(x,bytes): return b'%d:%s'%(len(x),x)
    if isinstance(x,list): return b'l'+b''.join(map(benc,x))+b'e'
    return b'd'+b''.join(benc(k)+benc(x[k]) for k in sorted(x))+b'e'
SES=lt.session({'listen_interfaces':'0.0.0.0:6881','enable_dht':False,'enable_lsd':False,'enable_upnp':False,'enable_natpmp':False,'allow_multiple_connections_per_ip':True,'alert_mask':0})
def make(n,size,trackers=(),web=(),private=False,seed=True,limit=0):
    d=os.urandom(size); D[n]=d; pl=65536; open('/tmp/web/'+n,'wb').write(d)
    info={'name':n,'length':size,'piece length':pl,'pieces':b''.join(hashlib.sha1(d[i:i+pl]).digest() for i in range(0,size,pl))}
    if private: info['private']=1
    t={'info':info}; IH[n]=hashlib.sha1(benc(info)).hexdigest()
    if trackers: t['announce']=trackers[0]; t['announce-list']=[[x] for x in trackers]
    if web: t['url-list']=list(web)
    open(f'/tmp/web/{n}.torrent','wb').write(benc(t))
    if seed:
        h=SES.add_torrent({'ti':lt.torrent_info(f'/tmp/web/{n}.torrent'),'save_path':'/tmp/web'}); HS[n]=h
        if limit: h.set_upload_limit(limit)
def serve(port,kind):
    class H(http.server.BaseHTTPRequestHandler):
        protocol_version='HTTP/1.1'
        def log_message(s,*a): pass
        def do_GET(s):
            path=s.path.split('?')[0]; HITS.append((round(time.time()),kind,path))
            if kind=='tracker':
                b=b'd8:intervali1800e12:min intervali5e5:peers6:'+bytes(map(int,PUB.split('.')))+(6881).to_bytes(2,'big')+b'e'; s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b); return
            if path.startswith('/go/'): s.send_response(302); s.send_header('Location','http://10.0.2.2:8098/redirected'); s.send_header('Content-Length','0'); s.end_headers(); return
            d=D.get(path.split('/')[-1])
            if d is None: s.send_response(404); s.send_header('Content-Length','0'); s.end_headers(); return
            a,b=0,len(d)-1; r=re.match(r'bytes=(\d+)-(\d*)',s.headers.get('Range') or '')
            if r: a=int(r[1]); b=min(int(r[2]) if r[2] else b,len(d)-1)
            s.send_response(206 if r else 200); s.send_header('Content-Length',str(b-a+1))
            if r: s.send_header('Content-Range',f'bytes {a}-{b}/{len(d)}')
            s.end_headers()
            try: s.wfile.write(d[a:b+1])
            except Exception: pass
    class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True; allow_reuse_address=True
    threading.Thread(target=S(('0.0.0.0',port),H).serve_forever,daemon=True).start()
serve(8099,'tracker'); serve(8097,'web'); serve(8098,'HOME')
TR=f'http://{PUB}:8099/announce'; WEB=f'http://{PUB}:8097/'
def hits(kind=None,since=0,clean=True):
    out={}
    for t,k,p in HITS:
        if t>=since and (kind is None or k==kind): out[k+p]=out.get(k+p,0)+1
    return out
def names(): return [t for t,_ in ui.nodes()]
def see(n,m=1100): N=names(); open(f'{OUT}/text-{n}.txt','w').write('\n'.join(N)); log(f'[{n}]',re.sub(r' \| (No VPN detected|Without a VPN)[^|]*','',' | '.join(N))[:m]); return N
def has(N,s): return any(s in x for x in N)
def typ(s): sh(f'input text {s}'); time.sleep(1.5)
def crash(n): x=adb('logcat','-d','-b','crash'); open(f'{OUT}/crash-{n}.txt','w').write(x); log(f'crashes after {n}:',len(re.findall('FATAL EXCEPTION|Fatal signal',x)),'pid',sh(f'pidof {P}'))
def go(t=14): sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(t)
def ok():
    N=names()
    if 'Open the vault' in N: ui.tap('OK'); time.sleep(3)
    if 'Keep downloading' in N: ui.tap('Cancel'); time.sleep(3)
def unlock():
    for k in range(4):
        T={t:b for t,b in ui.nodes()}
        if not has(list(T),'Swarm Pro is locked'): break
        for c in PIN:
            b=T.get(c)
            if b: sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); time.sleep(.4)
        time.sleep(12)
    ok()
def confirm():
    if has(names(),"Confirm it's you"): ui.tap('PIN',True); typ(PIN); ui.tap('Confirm',True); time.sleep(8)
def view(data):
    ok(); sh(f"am start -a android.intent.action.VIEW {data} -n {P}/uk.jj.swarm.MainActivity"); time.sleep(5); N=names(); done='Add' in N
    if done: ui.tap('Add',True)
    time.sleep(3); return done
def addfile(n,src=None):
    adb('push',src or f'/tmp/web/{n}.torrent',f'/sdcard/Documents/{n}.torrent'); log('add file',n,view(f'-t application/x-bittorrent -d file:///sdcard/Documents/{n}.torrent'))
def addmagnet(n,extra=''): log('add magnet',n,view(f"-d 'magnet:?xt=urn:btih:{IH[n]}&dn={n}&x.pe={PUB}:6881{extra}'"))
def menu(item):
    ok(); N=names()
    if 'Menu' in N: ui.tap('Menu')
    else: sh('input tap 70 190')
    time.sleep(2); r=ui.tap(item); time.sleep(3); return r
def vault(n): menu('Vault'); N=see(n); sh('input keyevent 4'); time.sleep(2); return N
def public(n): log(f'-- public files {n}\n'+sh("find /sdcard/Download /sdcard/Movies /sdcard/Music /sdcard/Pictures -type f 2>/dev/null | grep -v thumbnails | while read f; do echo \"$(stat -c %s \"$f\") $(sha1sum \"$f\" | cut -c1-12) $f\"; done"))
def fresh():
    for i in range(12):
        w=sh("dumpsys connectivity | grep -c -E 'NetworkAgentInfo.*WIFI.*VALIDATED|WIFI CONNECTED'"); s=sh('ip -4 addr show wlan0 | grep -c inet')
        if s.strip()=='1': break
        sh('svc wifi enable'); time.sleep(6)
    log('wifi',w,s)
    adb('logcat','-c','-b','crash'); log('install',adb('install','-r','-g','old.apk')[-20:]); sh(f'appops set {P} MANAGE_EXTERNAL_STORAGE allow; dumpsys deviceidle whitelist +{P}; mkdir -p /sdcard/Documents')
    go(18); ui.tap('Set a PIN or password'); time.sleep(2); ui.tap('PIN',True); typ(PIN); ui.tap('Same PIN again'); typ(PIN); ui.tap('Save',True); time.sleep(20); ui.tap('Done',True); time.sleep(5); unlock()
def update():
    sh('input keyevent 3'); time.sleep(4); sh(f'am force-stop {P}'); time.sleep(2); log('update',adb('install','-r','new.apk')[-20:],sh(f'dumpsys package {P} | grep -m1 versionName')); go(18); unlock(); time.sleep(6)

MENU=("Settings","Pictures","Vault","Search sources","RSS feeds","Watchlist","Create a torrent","Stats","Browser","About and backup","Help")
def tour(n):
    """Open every tab and every menu page and note any that closes the app."""
    bad=[]
    for t in ('Search','DHT','Video','Music','Torrents'):
        ok(); ui.tap(t,True); time.sleep(3)
        if not sh(f'pidof {P}'): bad.append(t); go(16); unlock()
    for t in MENU:
        if not menu(t): log('no menu item',t); continue
        time.sleep(2); N=names(); a=sh(f'pidof {P}'); x=sh("dumpsys activity activities | grep -m1 -E 'ResumedActivity'")
        if not a or P not in x: bad.append(t+' '+x[-60:])
        log('page',t,'|',' | '.join(N)[:90]); sh('input keyevent 4'); time.sleep(2)
        if P not in sh("dumpsys activity activities | grep -m1 -E 'ResumedActivity'"): go(12); unlock()
    log('PAGES THAT CLOSED THE APP',n,bad); crash('tour '+n)
