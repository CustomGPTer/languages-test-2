#!/usr/bin/env python3
"""guest.py <tag> [seconds] : a phone in the TV's room (Jon), through adb. Joins, plays its shots, and writes down what the page and the table say."""
import socket,base64,os,json,sys,time,subprocess,urllib.request,re
OUT=os.environ.get('OUT','../out'); tag=sys.argv[1]; secs=int(sys.argv[2]) if len(sys.argv)>2 else 6
subprocess.run(['adb','forward','tcp:18690','tcp:8690'],capture_output=True)
try: page=urllib.request.urlopen('http://127.0.0.1:18690/?r='+(open('code.txt').read() if os.path.exists('code.txt') else ''),timeout=15).read().decode()
except Exception as e: page='NO PAGE '+str(e)
m=re.search(r'let WORDS=(?:/\*words\*/)?(\{.*?\})(?:/\*words\*/)?;\n',page,re.S); w=''
if m:
    try: j=json.loads(m[1]); w=f"page language {j['lang']}, {len(j['t'])} words: "+' | '.join(j['t'][k] for k in ('join_room','your_name','carry_on','options','foul','white_in_hand'))
    except Exception as e: w='words not read '+str(e)
open(f'{OUT}/page-{tag}.txt','w').write((w or 'a page of '+str(len(page))+' characters, no words in it: '+' | '.join(x for x in ('Join the room','Carry on') if x in page))+'\n')
CODE=os.environ.get('CODE') or (open('code.txt').read().strip() if os.path.exists('code.txt') else '')
s=socket.create_connection(('127.0.0.1',18690),timeout=10); key=base64.b64encode(os.urandom(16)).decode()
s.sendall(f'GET /ws?r={CODE} HTTP/1.1\r\nHost: 127.0.0.1:18690\r\nOrigin: http://127.0.0.1:18690\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n'.encode())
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
T='key-jon-0123456789abcdef'; send({'t':'hello','token':T,'back':'0'}); joined=False; last=None; end=time.time()+secs; seen=[]; shot=set(); n=0; since=0
while time.time()<end:
    try: x=read(2)
    except EOFError: log.write('closed\n'); break
    if time.time()-since>2: send({'t':'ping'}); since=time.time()
    if not x: continue
    m=json.loads(x)
    if m.get('t') not in('state','aim'): log.write(json.dumps(m,ensure_ascii=False)[:300]+'\n')
    if m.get('t')!='state': continue
    last=m; t=m.get('table') or {}
    if not m.get('you'):
        if not joined: joined=True; send({'t':'join','token':T,'name':'Jon','face':3,'colour':2})
        continue
    f=(t.get('match') or {}).get('foul') or {}
    for z in (t.get('status'),f.get('why'),f.get('price'),m.get('toast')):
        if z and z not in seen: seen.append(z)
    k=(t.get('key'),t.get('phase'))
    if t.get('mine') and not t.get('paused') and k not in shot:
        if t['phase']=='CHOICE': shot.add(k); send({'t':'choose','k':t['key'],'c':(f.get('options') or t['match'].get('choices') or ['ON'])[0]})
        elif t['phase']=='PLACE': shot.add(k); time.sleep(1); send({'t':'placed','k':t['key']})
        elif t['phase']=='AIM':
            b=[b for b in t['balls'] if b[0]==0]; r=[b for b in t['balls'] if 0<b[0]<16] or [b for b in t['balls'] if b[0]]; shot.add(k); n+=1
            if b and r: import math; time.sleep(1.5); send({'t':'shoot','k':t['key'],'a':math.atan2(r[0][2]-b[0][2],r[0][1]-b[0][1]),'p':.45,'s':0,'o':0,'r':0})
if last:
    y=last.get('you') or {}; t=last.get('table') or {}; c=last.get('cup') or {}; log.write(f"lang {last.get('lang','(none)')} screen {last['screen']} paused {t.get('paused')} shots sent {n}\nyou {y.get('name')} stats {json.dumps(y.get('stats'),ensure_ascii=False)}\nseats {json.dumps([(s['name'],s['points']) for s in t.get('seats') or []],ensure_ascii=False)}\nmatch {json.dumps([(s['points'],s['frames']) for s in (t.get('match') or {}).get('sides') or []])} {(t.get('match') or {}).get('format')}\ncup {c.get('title')} | {c.get('place')} | {c.get('round')}\nlines {json.dumps(seen[-16:],ensure_ascii=False)}\n")
