#!/usr/bin/env python3
"""Update test: made-up files served from this machine, saved by 1.9.2, then carried on by 1.9.3."""
import subprocess,sys,re,time,os,hashlib,threading,http.server,socketserver
sys.path.insert(0,'.'); import ui
OUT=os.environ['OUT']; P='uk.jj.swarmpro'; PIN='739164'; L=open(OUT+'/log.txt','a',buffering=1)
def log(*a): print(*a); print(*a,file=L)
def sh(c,t=90):
    try: return subprocess.run(['adb','shell',c],capture_output=True,text=True,timeout=t).stdout.strip()
    except subprocess.TimeoutExpired: return 'TIMEOUT'
def adb(*a,t=400): return subprocess.run(['adb',*a],capture_output=True,text=True,timeout=t).stdout.strip()
# ---- files and torrents
os.makedirs('/tmp/web',exist_ok=True); D={}
def benc(x):
    if isinstance(x,int): return b'i%de'%x
    if isinstance(x,str): x=x.encode()
    if isinstance(x,bytes): return b'%d:%s'%(len(x),x)
    if isinstance(x,list): return b'l'+b''.join(map(benc,x))+b'e'
    return b'd'+b''.join(benc(k)+benc(x[k]) for k in sorted(x))+b'e'
import libtorrent as lt
from urllib.parse import urlparse,parse_qs,unquote_to_bytes
SES=lt.session({'listen_interfaces':'0.0.0.0:6881','enable_dht':False,'enable_lsd':False,'enable_upnp':False,'enable_natpmp':False,'allow_multiple_connections_per_ip':True,'alert_mask':0}); HS={}
HIT={'web':0,'tracker':0}
def make(n,size,slow=False):
    d=os.urandom(size); D[n]=d; pl=65536; open('/tmp/web/'+n,'wb').write(d)
    pcs=b''.join(hashlib.sha1(d[i:i+pl]).digest() for i in range(0,size,pl))
    t=f'/tmp/web/{n}.torrent'; open(t,'wb').write(benc({'announce':'http://10.0.2.2:8099/announce','info':{'name':n,'length':size,'piece length':pl,'pieces':pcs}}))
    h=SES.add_torrent({'ti':lt.torrent_info(t),'save_path':'/tmp/web'}); HS[n]=h
    if slow: h.set_upload_limit(250_000)
make('private-notes.pdf',2_000_000); make('private-slow.zip',60_000_000,True); make('public-film.mp4',3_000_000); make('public-slow.zip',60_000_000,True); make('after-update.pdf',2_000_000)
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s):
        b=b'd8:intervali30e12:min intervali10e5:peers6:'+bytes([10,0,2,2])+(6881).to_bytes(2,'big')+b'e' if s.path.startswith('/announce') else b''
        HIT['tracker']+=1; s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True
threading.Thread(target=S(('0.0.0.0',8099),H).serve_forever,daemon=True).start()
def seed(n): log('seeder',n,HIT,{k:(str(h.status().state),h.status().num_peers,h.status().all_time_upload) for k,h in HS.items()})
# ---- driving
def names(): return [t for t,_ in ui.nodes()]
def see(n): N=names(); open(f'{OUT}/text-{n}.txt','w').write('\n'.join(N)); log(f'[{n}]',' | '.join(N)[:900]); return N
def has(N,s): return any(s in x for x in N)
def typ(s): sh(f'input text {s}'); time.sleep(1.5)
def crash(n): x=adb('logcat','-d','-b','crash'); open(f'{OUT}/crash-{n}.txt','w').write(x); log(f'crashes after {n}:',len(re.findall('FATAL EXCEPTION|Fatal signal',x)),'pid',sh(f'pidof {P}'))
def go(t=14): sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(t)
def unlock():
    for k in range(4):
        N=ui.nodes(); T={t:b for t,b in N}
        if not has(list(T),'Swarm Pro is locked'): return
        for c in PIN:
            b=T.get(c)
            if b: sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); time.sleep(.4)
        time.sleep(12)
def confirm():
    N=names()
    if has(N,"Confirm it's you"): ui.tap('PIN',True); typ(PIN); ui.tap('Confirm',True); time.sleep(8)
def add(n):
    ih=str(HS[n].info_hash()); sh(f"am start -a android.intent.action.VIEW -d 'magnet:?xt=urn:btih:{ih}&dn={n}&x.pe=10.0.2.2:6881' -n {P}/uk.jj.swarm.MainActivity"); time.sleep(6)
    N=names(); log('add dialog',n,has(N,'Add this torrent?')); ui.tap('Add',True) if 'Add' in N else log('   no Add button',N[:12]); time.sleep(5)
def ok():
    N=names()
    if 'Open the vault' in N: ui.tap('OK'); time.sleep(3)
    if 'Keep downloading' in N: ui.tap('Cancel'); time.sleep(3)
def files(n):
    log(f'-- files {n}\n'+sh("find /sdcard/Download /sdcard/Movies /sdcard/Music /sdcard/Pictures /sdcard/Documents -type f 2>/dev/null | while read f; do echo \"$(stat -c %s \"$f\") $(sha1sum \"$f\" | cut -c1-12) $f\"; done; ls -d /sdcard/*/Swarm* 2>/dev/null"))
    log(f'-- inside {n}\n'+sh(f"cd /data/data/{P}/files && ls | tr '\\n' ' '; echo; find Downloads vault* secure -type f 2>/dev/null | grep -v nomedia | head -40 | while read f; do echo \"$(stat -c '%s %b' \"$f\") $f\"; done"))
def menu(item):
    N=names()
    for t in ('Menu','Open menu','Main menu'):
        if t in N: ui.tap(t); break
    else: sh('input tap 70 190'); time.sleep(1)
    time.sleep(1.5); ok=ui.tap(item); time.sleep(3); return ok
log('real sums',{n:hashlib.sha1(d).hexdigest()[:12] for n,d in D.items()})
adb('logcat','-c','-b','crash')
log('old',adb('install','-r','-g','old.apk')[-40:]); sh(f'appops set {P} MANAGE_EXTERNAL_STORAGE allow; dumpsys deviceidle whitelist +{P}; mkdir -p /sdcard/Documents')
go(18); ui.tap('Set a PIN or password'); time.sleep(2); ui.tap('PIN',True); typ(PIN); ui.tap('Same PIN again'); typ(PIN); see('01-pin'); ui.tap('Save',True); time.sleep(20)
see('02-after-pin'); ui.tap('Done',True); time.sleep(5); see('03-home'); unlock()
add('private-notes.pdf'); time.sleep(20); see('04-private'); ok()
menu('Settings'); see('05-settings'); ui.tap('Keep downloads private'); time.sleep(3); confirm(); see('06-public-on'); sh('input keyevent 4'); time.sleep(2)
add('public-film.mp4'); add('public-slow.zip'); time.sleep(40); see('07-public'); ok(); files('before update'); seed('before update'); crash('old version')
sh('input keyevent 3'); time.sleep(4); sh(f'am force-stop {P}'); time.sleep(2)
log('update',adb('install','-r','new.apk')[-40:],sh(f'dumpsys package {P} | grep -m1 versionName')); go(18); see('10-new-open'); unlock(); time.sleep(12); see('11-new-home'); crash('update'); files('after update')
add('after-update.pdf'); time.sleep(20); see('12-new-download'); files('new download')
ok(); menu('Settings'); ui.tap('Review older downloads'); time.sleep(3); see('13-review'); ui.tap('COPY INSIDE',True); time.sleep(25); see('14-copied'); files('copied inside'); crash('copy inside')
[h.set_upload_limit(0) for h in HS.values()]; sh('input keyevent 4'); time.sleep(3); see('15-home')
for n in ('public-slow.zip','public-film.mp4'):
    ui.tap(n); time.sleep(3); N=see('16-'+n[:11]); 
    ui.tap('Pause or resume'); time.sleep(6); see('16b-'+n[:11])
    sh('input keyevent 4'); time.sleep(2)
time.sleep(90); see('17-finished'); ok(); files('finished'); seed('finished'); crash('resume')
menu('Vault'); time.sleep(3); see('18-vault'); sh('input keyevent 4')
sh(f'am force-stop {P}'); go(16); unlock(); time.sleep(8); see('19-restart'); files('restart'); crash('restart')
