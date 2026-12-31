# phone.py <what> : a phone on the game's own line. Everything it learns is printed.
import sys,json,time,urllib.request,re,websocket,subprocess
def get(p): return urllib.request.urlopen('http://127.0.0.1:8693'+p,timeout=6).read().decode()
what=sys.argv[1]
if what=='up':
    try: get('/manifest.json'); print('phone page answers: yes')
    except Exception as e: print('phone page answers: NO',type(e).__name__)
    sys.exit()
code=re.search(r'r=([A-Z]{4})',get('/manifest.json')).group(1); ws=websocket.create_connection(f'ws://127.0.0.1:8693/ws?r={code}',timeout=5); S={}; W={}
def pump(secs,till=lambda:False):
    global S,W; end=time.time()+secs; last=0
    while time.time()<end:
        if time.time()-last>2: last=time.time(); ws.send('{"t":"ping"}')
        ws.settimeout(.25)
        try: m=json.loads(ws.recv())
        except websocket.WebSocketTimeoutException: 
            if till(): return True
            continue
        if m['t']=='state': S=m
        elif m['t']=='g': W=m
        if till(): return True
    return False
def say(**o): ws.send(json.dumps(o))
def pad(d): say(t='m',d=d); pump(.15); say(t='m',d=-1); pump(.5)
def join(n,tok): say(t='hello',token=tok); pump(1); say(t='join',token=tok,name=n,crest=0,colour=0); pump(8,lambda:bool(S.get('you')))
if what=='rename':
    join('Player 1','q'*20); say(t='profile',name='Player 2',crest=0,colour=0); pump(2); print('asked for Player 2, called',S['you']['name']); say(t='profile',name='Player',crest=0,colour=0); pump(1); say(t='leave'); pump(1)
if what=='win':
    # Home is on screen and the saved game has one breath left in it: carry on, and pause the moment it's won
    join('Jon','w'*20); subprocess.run(['adb','shell','input','keyevent','85']); print('on screen:',pump(60,lambda:S.get('screen')=='PLAYING')); pump(8,lambda:W.get('st')=='WON'); print('stage',W.get('st')); say(t='pause',on='true'); pump(3,lambda:S.get('paused')); print('paused',S.get('paused'),'screen',S.get('screen')); time.sleep(.5)
    subprocess.run('adb exec-out screencap -p > '+sys.argv[2],shell=True); pad(1); pad(3); say(t='b'); pump(4); print('after SAVE AND LEAVE',S.get('screen')); say(t='leave'); pump(1)
if what=='state': pump(2); print({k:S.get(k) for k in('screen','paused')},'players',[s and s.get('name') for s in S.get('seats',[])])
if what=='lesson':
    # joins on the home screen, waits for the level the remote starts, then does what it's told, a step at a time
    join('Jon','L'*20); print('joined',bool(S.get('you')),'on',S.get('screen')); d=sys.argv[2]
    for k in ('23','23','23'): subprocess.run(['adb','shell','input','keyevent',k]); pump(5)
    print('playing',pump(60,lambda:S.get('screen')=='PLAYING' and 'ls' in W)); seen=[]; t0=time.time(); gone=0
    while time.time()-t0<420:
        ls=W.get('ls')
        if not ls:
            gone+=1; pump(1)
            if W.get('st') in('WON','LOST') or (seen and seen[-1]>=5 and gone>14): break
            continue
        gone=0; st,sp,x,y=ls; x/=20; y/=20
        if st not in seen:
            seen.append(st); print('step',st,'spot',sp,'at',round(x,1),round(y,1),'coins',[p[0] for p in W.get('p',[])][:1] if isinstance(W.get('p'),list) else ''); pump(2.2); subprocess.Popen(f'adb exec-out screencap -p > {d}-{st}.png',shell=True); pump(3)
            if st==0: say(t='do',c='build',s=sp,k=0)
            if st==1: say(t='do',c='build',s=sp,k=1)
            if st==2: say(t='do',c='call')
            if st==3: say(t='do',c='up',s=sp,k=2)
            if st==4: say(t='do',c='flare',x=x,y=y)
            if st==5: say(t='do',c='wall',x=x,y=y)
        pump(1)
    print('steps seen',seen,'towers',W.get('tw'),'stage',W.get('st')); say(t='leave'); pump(1)
