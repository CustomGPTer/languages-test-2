#!/usr/bin/env python3
"""ui.py tap <text> | shot <name> | text <name> | scroll | wait <s> : drives any screen by its visible text (works with Compose)"""
import subprocess,sys,re,time,html,os
OUT=os.environ.get('OUT','../out')
def adb(*a,**k): return subprocess.run(['adb']+list(a),capture_output=True,text=True,**k).stdout
def nodes():
    for i in range(4):
        adb('shell','uiautomator','dump','/sdcard/u.xml'); x=adb('exec-out','cat','/sdcard/u.xml')
        if '<node' in x: break
        time.sleep(1.5)
    R=[]
    for m in re.finditer(r'<node ([^>]*)>',x):
        a=dict(re.findall(r'([\w-]+)="([^"]*)"',m.group(1))); b=list(map(int,re.findall(r'\d+',a.get('bounds','0 0 0 0'))))[:4]
        t=html.unescape(a.get('text') or a.get('content-desc') or '')
        if t: R.append((t,b))
    return R
def tap(t,last=False):
    for i in range(7):
        N=nodes(); c=[n for n in N if n[0]==t] or [n for n in N if n[0].startswith(t)] or [n for n in N if t in n[0]]
        if c:
            b=c[-1 if last else 0][1]; adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(1.5); return True
        scroll()
    print('NOT FOUND',t); open(OUT+'/ui-missing.txt','a').write(t+' | '+' ; '.join(n[0] for n in nodes())[:600]+'\n'); return False
def scroll(up=False):
    w,h=map(int,re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1]); a,b=(int(h*.35),int(h*.75)) if up else (int(h*.72),int(h*.32)); adb('shell','input','swipe',str(w//2),str(a),str(w//2),str(b),'350'); time.sleep(1.2)
def shot(n):
    p=f'{OUT}/shots/{n}.png'; open(p,'wb').write(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout)
def until(t,s):
    e=time.time()+float(s)
    while time.time()<e:
        if any(n[0]==t for n in nodes()): time.sleep(1); return True
        time.sleep(3)
    print('NOT SEEN',t); open(OUT+'/ui-missing.txt','a').write('never came: '+t+'\n'); return False
def press(k,t,m):
    for i in range(int(m)):
        if any(n[0]==t for n in nodes()): return True
        adb('shell','input','keyevent',k); time.sleep(2.5)
    if any(n[0]==t for n in nodes()): return True
    open(OUT+'/ui-missing.txt','a').write('pressed '+k+' without '+t+'\n')
def text(n): open(f'{OUT}/text-{n}.txt','w').write('\n'.join(t for t,_ in nodes()))
if __name__=='__main__':
    a=sys.argv[1:]
    {'tap':lambda:tap(a[1],len(a)>2),'shot':lambda:shot(a[1]),'text':lambda:text(a[1]),'until':lambda:until(a[1],a[2]),'press':lambda:press(a[1],a[2],a[3]),'scroll':lambda:scroll(len(a)>1),'wait':lambda:time.sleep(float(a[1]))}[a[0]]()
