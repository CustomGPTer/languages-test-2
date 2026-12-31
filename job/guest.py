#!/usr/bin/env python3
"""guest.py <tag> [play seconds] : a phone at the TV's table (Jon), through adb. Joins, plays, and writes down what the page and the table say."""
import socket,base64,os,json,sys,time,subprocess,urllib.request,re
OUT=os.environ.get('OUT','../out'); tag=sys.argv[1]; secs=int(sys.argv[2]) if len(sys.argv)>2 else 6
subprocess.run(['adb','forward','tcp:18642','tcp:8642'],capture_output=True)
try: page=urllib.request.urlopen('http://127.0.0.1:18642/?r='+(open('code.txt').read() if os.path.exists('code.txt') else ''),timeout=15).read().decode()
except Exception as e: page='NO PAGE '+str(e)
m=re.search(r'let W=(?:/\*words\*/)?(\{.*?\})(?:/\*words\*/)?;\n',page,re.S); w=''
if m:
    try: j=json.loads(m[1]); w=f"page language {j['lang']}, {len(j['t'])} words: "+' | '.join(j['t'][k] for k in ('joinTable','yourName','takeSeat','chooseGame','options','leave'))
    except Exception as e: w='words not read '+str(e)
open(f'{OUT}/page-{tag}.txt','w').write((w or 'a page of '+str(len(page))+' characters, no words in it: '+' | '.join(x for x in ('Join the table','Take a seat') if x in page))+'\n')
CODE=os.environ.get('CODE') or (open('code.txt').read().strip() if os.path.exists('code.txt') else '')
s=socket.create_connection(('127.0.0.1',18642),timeout=10); key=base64.b64encode(os.urandom(16)).decode()
s.sendall(f'GET /ws?r={CODE} HTTP/1.1\r\nHost: 127.0.0.1:18642\r\nOrigin: http://127.0.0.1:18642\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n'.encode())
buf=b''
while b'\r\n\r\n' not in buf:
    d=s.recv(4096)
    if not d: break
    buf+=d
head,buf=buf.split(b'\r\n\r\n',1) if b'\r\n\r\n' in buf else (buf,b''); log=open(f'{OUT}/guest-{tag}.txt','w'); log.write(head.decode(errors='replace').split('\r\n')[0]+'\n')
def send(o):
    b=json.dumps(o).encode(); k=os.urandom(4); h=bytes([0x81])+(bytes([0x80|len(b)]) if len(b)<126 else bytes([0x80|126])+len(b).to_bytes(2,'big')); s.sendall(h+k+bytes(x^k[i%4] for i,x in enumerate(b)))
def read(t):
    global buf; s.settimeout(t)
    def need(n):
        global buf
        while len(buf)<n:
            d=s.recv(65536)
            if not d: raise EOFError
            buf+=d
    try:
        need(2); n=buf[1]&127; o=2
        if n==126: need(4); n=int.from_bytes(buf[2:4],'big'); o=4
        elif n==127: need(10); n=int.from_bytes(buf[2:10],'big'); o=10
        need(o+n)
    except (socket.timeout,TimeoutError): return None
    x=buf[o:o+n]; op=buf[0]&15; buf=buf[o+n:]; return x.decode(errors='replace') if op==1 else ''
T='tok-jon-0123456789abcdef'; send({'t':'hello','token':T,'back':'0'}); joined=False; last=None; end=time.time()+secs; seen=[]
while time.time()<end:
    try: x=read(2)
    except EOFError: log.write('closed\n'); break
    send({'t':'ping'})
    if not x: continue
    m=json.loads(x)
    if m.get('t')!='state': log.write(json.dumps(m,ensure_ascii=False)[:300]+'\n'); continue
    last=m
    if not m.get('you') and not joined: joined=True; send({'t':'join','token':T,'name':'Jon','face':3}); continue
    g=m.get('game') or {}; me=g.get('me') or {}
    if g.get('line') and g['line'] not in seen: seen.append(g['line'])
    if me.get('legal') and g.get('kind')=='holdem': send({'t':'act','m':'c'})
if last:
    y=last.get('you') or {}; log.write(f"lang {last.get('lang','(none)')} screen {last['screen']}\nyou {y.get('name')} stats {json.dumps(y.get('stats'),ensure_ascii=False)}\nsaves {json.dumps(last.get('saves'),ensure_ascii=False)}\nsetup {json.dumps((last.get('setup') or {}).get('rows'),ensure_ascii=False)}\nlines {json.dumps(seen[-12:],ensure_ascii=False)}\n")
