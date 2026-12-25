#!/usr/bin/env python3
"""ui.py tap <text> | shot <name> | text <name> | scroll | wait <s> : drives any screen by its visible text (works with Compose)"""
import subprocess,sys,re,time,html,os
OUT=os.environ.get('OUT','../out')
def adb(*a,**k): return subprocess.run(['adb']+list(a),capture_output=True,text=True,**k).stdout
def nodes():
    for i in range(4):
        x=adb('shell','am','instrument','-r','-w','uk.jj.dump/.Dump')
        if 'Unable to find' in x or 'does not have' in x: adb('install','-r',os.path.join(os.path.dirname(os.path.abspath(__file__)),'dump.apk')); continue
        if '<node' in x: break
        time.sleep(1.5)
    R=[]
    for m in re.finditer(r'<node ([^>]*)>',x):
        a=dict(re.findall(r'([\w-]+)="([^"]*)"',m.group(1))); b=list(map(int,re.findall(r'\d+',a.get('bounds','0 0 0 0'))))[:4]
        t=html.unescape(a.get('text') or a.get('content-desc') or '')
        if t: R.append((t,b))
    return R
def tap(t,last=False):
    for i in range(int(os.environ.get("TRIES","7"))):
        N=nodes(); c=[n for n in N if n[0]==t] or [n for n in N if n[0].startswith(t)] or [n for n in N if t in n[0]]
        if c:
            b=c[-1 if last else 0][1]; adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(1.5); return True
        scroll()
    print('NOT FOUND',t); open(OUT+'/ui-missing.txt','a').write(t+' | '+' ; '.join(n[0] for n in nodes())[:600]+'\n'); return False
def scroll(up=False):
    w,h=map(int,re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1]); a,b=(int(h*.35),int(h*.75)) if up else (int(h*.72),int(h*.32)); x=str(int(w*float(os.environ.get('SX','0.5')))); adb('shell','input','swipe',x,str(a),x,str(b),'350'); time.sleep(1.2)
def shot(n):
    p=f'{OUT}/shots/{n}.png'; open(p,'wb').write(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout)
def text(n): open(f'{OUT}/text-{n}.txt','w').write('\n'.join(t for t,_ in nodes()))
if __name__=='__main__':
    a=sys.argv[1:]
    {'tap':lambda:tap(a[1],len(a)>2),'shot':lambda:shot(a[1]),'text':lambda:text(a[1]),'scroll':lambda:scroll(len(a)>1),'wait':lambda:time.sleep(float(a[1]))}[a[0]]()
