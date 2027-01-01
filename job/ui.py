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
def tap(t,last=False,slow=False):
    for i in range(9):
        N=nodes()
        if any("isn't responding" in n[0] for n in N): # the test computer is short of breath
            w=[n for n in N if n[0]=="Wait"]
            if w: b=w[0][1]; adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(6); N=nodes()
        c=[n for n in N if n[0]==t] or [n for n in N if n[0].startswith(t)] or [n for n in N if t in n[0]]
        if c:
            b=c[-1 if last else 0][1]; x,y=str((b[0]+b[2])//2),str((b[1]+b[3])//2); adb('shell','input',*(['swipe',x,y,x,y,'90'] if slow else ['tap',x,y])); time.sleep(1.5); return True
        scroll(i>3)
    print('NOT FOUND',t); open(OUT+'/ui-missing.txt','a').write(t+' | '+' ; '.join(n[0] for n in nodes())[:600]+'\n'); return False
def scroll(up=False):
    w,h=map(int,re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1]); a,b=(int(h*.35),int(h*.75)) if up else (int(h*.72),int(h*.32)); adb('shell','input','swipe',str(w//2),str(a),str(w//2),str(b),'350'); time.sleep(1.2)
def at(t):
    c=[n for n in nodes() if n[0]==t]
    if c: print((c[0][1][1]+c[0][1][3])//2)
def nth(t,k):
    # the k-th of several that say the same, scrolling down a long page to get to it
    seen=0
    for i in range(8):
        c=sorted([n for n in nodes() if n[0]==t],key=lambda n:n[1][1]); h=int(re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1][1])
        if len(c)>=k or i>=3 and c:
            b=(c[k-1] if len(c)>=k else c[-1])[1]
            if b[3]<h*.94: adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); return
        scroll()
    open(OUT+'/ui-missing.txt','a').write('nth '+t+'\n')
def hunt(ts):
    # looks for a widget on each page of the Home Screen
    ts=[t.replace('~',' ') for t in ts]; w,h=map(int,re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1])
    for i in range(8):
        for t,b in [n for n in nodes() if n[0] in ts]:
            adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); return
        x,y=(w*.9,w*.1) if i<3 else (w*.1,w*.9); adb('shell','input','swipe',str(int(x)),str(int(h*.62)),str(int(y)),str(int(h*.62)),'220'); time.sleep(1.5)
    open(OUT+'/ui-missing.txt','a').write('hunt '+' '.join(ts)+'\n')
def either(ts):
    ts=[t.replace('~',' ') for t in ts]
    for i in range(3):
        N=nodes()
        for t,b in [n for n in N if n[0] in ts] or [n for n in N if any(w in n[0] for w in ts) and len(n[0])<20]:
            adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); return
        time.sleep(1)
    open(OUT+'/ui-missing.txt','a').write('either '+' '.join(ts)+' | '+' ; '.join(n[0] for n in nodes())[:600]+'\n')
def twice(t):
    c=[n for n in nodes() if n[0]==t]
    if c: b=c[0][1]; x,y=(b[0]+b[2])//2,(b[1]+b[3])//2; adb('shell',f'input tap {x} {y}; sleep 0.3; input tap {x} {y}'); return
    open(OUT+'/ui-missing.txt','a').write('twice '+t+'\n')
def shot(n):
    p=f'{OUT}/shots/{n}.png'; open(p,'wb').write(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout)
def text(n): open(f'{OUT}/text-{n}.txt','w').write('\n'.join(t for t,_ in nodes()))
if __name__=='__main__':
    a=sys.argv[1:]
    {'tap':lambda:tap(a[1],len(a)>2),'either':lambda:either(a[1:]),'twice':lambda:twice(a[1]),'press':lambda:tap(a[1],False,True),'shot':lambda:shot(a[1]),'text':lambda:text(a[1]),'at':lambda:at(a[1]),'hunt':lambda:hunt(a[1:]),'nth':lambda:nth(a[1],int(a[2])),'scroll':lambda:scroll(len(a)>1),'wait':lambda:time.sleep(float(a[1]))}[a[0]]()
