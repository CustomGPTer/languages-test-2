import sys,re,subprocess,time
# ui.py tap <regex> [n] | seek <regex> | drag <regex> from% to% [ms] | gold x0 y0 x1 y1 | has <regex> | list | text <words>
def adb(*a,t=60):
    return subprocess.run(['adb','shell',*a],capture_output=True,text=True,timeout=t,stdin=subprocess.DEVNULL).stdout
def nodes():
    for _ in range(4):
        adb('uiautomator dump /sdcard/u.xml'); x=adb('cat /sdcard/u.xml')
        if '<node' in x: break
        time.sleep(1.5)
    out=[]
    for m in re.finditer(r'<node [^>]*>',x):
        s=m.group(0); g=lambda k:(re.search(k+r'="([^"]*)"',s) or [0,''])[1]
        b=list(map(int,re.findall(r'\d+',g('bounds')))) or [0]*4
        out.append((g('text') or g('content-desc'),g('class').split('.')[-1],b,g('clickable')))
    return out
c=sys.argv[1]
if c=='names':
    seen=[]
    for i in range(4):
        for t,k,b,q in nodes():
            for m in re.findall(sys.argv[2],t):
                if m not in seen: seen.append(m)
        adb('input swipe 540 1600 540 900 300'); time.sleep(.5)
    for i in range(5): adb('input swipe 540 700 540 1900 150')
    print(len(seen),', '.join(sorted(seen)))
    sys.exit(0)
if c=='list':
    for t,k,b,q in nodes():
        if t: print(b,k,q,t[:90])
elif c=='multi':
    h=[(t,b) for t,k,b,q in nodes() if re.search(sys.argv[2],t,re.I)]; print('multi',sys.argv[2],h[:1])
    if not h: sys.exit(1)
    b=h[0][1]; x=(b[0]+b[2])//2; y=(b[1]+b[3])//2; adb('; '.join([f'input tap {x} {y}']*int(sys.argv[3])))
elif c=='gold':
    import io
    from PIL import Image
    r=list(map(int,sys.argv[2:6])); im=Image.open(io.BytesIO(subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True,stdin=subprocess.DEVNULL).stdout)).convert('RGB')
    rows={}
    for y in range(r[1],min(r[3],im.height),6):
        xs=[x for x in range(r[0],min(r[2],im.width),6) if (lambda q:q[0]>235 and 195<q[1]<235 and 95<q[2]<175)(im.getpixel((x,y)))]
        if len(xs)*6>150: rows[y]=(min(xs)+max(xs))//2
    print('gold',len(rows),list(rows.items())[:2],list(rows.items())[-1:])
    if rows:
        k=sorted(rows); y=k[len(k)//2]; adb(f'input tap {rows[y]} {y}')
elif c=='seek':
    for i in range(12):
        h=[(t,b) for t,k,b,q in nodes() if re.search(sys.argv[2],t,re.I) and b[3]-b[1]>20]
        if h: t,b=h[0]; print('seek',i,t,b); adb(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); break
        adb('input swipe 540 1500 540 900 300'); time.sleep(.7)
    else: print('seek',sys.argv[2],'NOT FOUND'); sys.exit(1)
elif c=='drag':
    h=[(t,b) for t,k,b,q in nodes() if re.search(sys.argv[2],t,re.I)]; print('drag',sys.argv[2],h[:2])
    if not h: sys.exit(1)
    b=h[0][1]; x=(b[0]+b[2])//2; H=b[3]-b[1]; adb(f'input swipe {x} {b[1]+int(H*float(sys.argv[3]))} {x} {b[1]+int(H*float(sys.argv[4]))} {sys.argv[5] if len(sys.argv)>5 else 900}')
elif c=='text': adb('input text '+sys.argv[2].replace(' ','%s'))
else:
    n=int(sys.argv[3]) if len(sys.argv)>3 else 0
    h=[(t,b) for t,k,b,q in nodes() if re.search(sys.argv[2],t,re.I)]
    print(c,sys.argv[2],len(h),h[n] if len(h)>n else 'NOT FOUND')
    if len(h)<=n: sys.exit(1)
    if c=='tap': t,b=h[n]; adb(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}')
