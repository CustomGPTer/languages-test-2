"""The real thing: a hub on one computer and a phone on another, finding each other through the real public meeting points."""
import subprocess,json,sys,time,threading,secrets,urllib.request,base64,http.server,os
who=sys.argv[1]; K=json.load(open('job/far.json')); log=open('out/log.txt','a')
def say(*a): s=time.strftime('%T ')+' '.join(map(str,a)); print(s,flush=True); log.write(s+'\n'); log.flush()
class D(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s): b=os.urandom(5_000_000) if s.path=='/app/big' else b'hello from the hub'; s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
d=http.server.ThreadingHTTPServer(('127.0.0.1',0),D); threading.Thread(target=d.serve_forever,daemon=True).start()
me,other=(K['hub'],K['phone']) if who=='hub' else (K['phone'],K['hub'])
link=dict(key=me['key'],name=who,hub=who=='hub',away=True,reach=who!='hub',peers=[dict(key=other['pub'],name='x')],desk=f'127.0.0.1:{d.server_port}',**{'pass':'p'})
os.chmod('job/engine-linux',0o755); pw=secrets.token_hex(16); p=subprocess.Popen(['job/engine-linux'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True); p.stdin.write(json.dumps(dict(user='nc',**{'pass':pw},dns=[],log='error',link=link))+'\n'); p.stdin.flush()
state=['']; port=[0]
def read():
    for l in p.stdout:
        if l.startswith('NC '):
            e=json.loads(l[3:]); 
            if e['event']=='ready': port[0]=e['port']
            if e['event']=='hub': state[0]=e['state']; say('state',e['state'])
        else: say('   ',l.strip()[:200])
threading.Thread(target=read,daemon=True).start()
def get(path,t=40):
    r=urllib.request.Request(f'http://127.0.0.1:{port[0]}{path}',headers={'Authorization':'Basic '+base64.b64encode(f'nc:{pw}'.encode()).decode()}); return urllib.request.urlopen(r,timeout=t).read()
ip=urllib.request.urlopen('https://api.ipify.org',timeout=20).read().decode(); say(who,'on',ip.rsplit('.',2)[0]+'.x.x')
if who=='hub': time.sleep(420); sys.exit()
t=time.time()
while time.time()-t<330 and state[0]!='far': time.sleep(.2)
if state[0]!='far': say('FAIL no way through between these two computers'); sys.exit()
say(f'PASS in touch through the real internet after {time.time()-t:.1f} s'); say('PASS' if get('/api/nc/hub/x/app/hello')==b'hello from the hub' else 'FAIL','the hub answers'); t=time.time(); n=len(get('/api/nc/hub/x/app/big',90)); say(f'5 MB in {time.time()-t:.1f} s' if n==5_000_000 else f'FAIL {n} bytes')
