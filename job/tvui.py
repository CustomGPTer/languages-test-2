#!/usr/bin/env python3
"""tvui.py keys <code...> | to <text> <key> [max] | ok | shot <name> | text <name> | focus : drives a TV app with the remote only and reads what has the focus"""
import subprocess,sys,re,time,html,os
OUT=os.environ.get('OUT','../out')
def adb(*a): return subprocess.run(['adb']+list(a),capture_output=True,text=True).stdout
K=dict(up=19,down=20,left=21,right=22,ok=23,back=4,home=3)
def key(*k):
    for x in k: adb('shell','input','keyevent',str(K.get(x,x))); time.sleep(.45)
def nodes():
    for i in range(5):
        adb('shell','uiautomator','dump','/sdcard/u.xml'); x=adb('exec-out','cat','/sdcard/u.xml')
        if '<node' in x: break
        time.sleep(1)
    R=[]
    for m in re.finditer(r'<node ([^>]*)>',x):
        a=dict(re.findall(r'([\w-]+)="([^"]*)"',m.group(1))); b=list(map(int,re.findall(r'-?\d+',a.get('bounds','0 0 0 0'))))[:4]
        R.append((html.unescape(a.get('text') or a.get('content-desc') or ''),b,a.get('focused')=='true'))
    return R
def focus():
    N=nodes(); F=[b for t,b,f in N if f]
    if not F: return ''
    b=min(F,key=lambda b:(b[2]-b[0])*(b[3]-b[1])); return ' | '.join(t for t,c,f in N if t and c[0]>=b[0]-2 and c[1]>=b[1]-2 and c[2]<=b[2]+2 and c[3]<=b[3]+2)
OPP=dict(up='down',down='up',left='right',right='left')
def to(t,k,n=14):
    """moves with one key until this has the focus; at the end of the list it turns round once"""
    seen=[]; turned=False
    for i in range(2*n+1):
        f=focus(); seen.append(f)
        if t in f.split(' | ') or f.startswith(t): return True
        if len(seen)>1 and seen[-1]==seen[-2]:
            if turned: break
            turned=True; k=OPP[k]
        key(k)
    print('NOT FOUND',t,seen); open(OUT+'/ui-missing.txt','a').write(t+' | saw '+' ; '.join(seen)[:900]+'\n'); return False
def shot(n): open(f'{OUT}/shots/{n}.png','wb').write(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout)
def text(n): open(f'{OUT}/text-{n}.txt','w').write('\n'.join(t for t,_,_ in nodes() if t))
a=sys.argv[1:]
{'keys':lambda:key(*a[1:]),'to':lambda:to(a[1],a[2],int(a[3]) if len(a)>3 else 14),'ok':lambda:(key('ok'),time.sleep(1.2)),'shot':lambda:shot(a[1]),'text':lambda:text(a[1]),'focus':lambda:print(focus())}[a[0]]()
