import sys,re,subprocess,time
# ui.py tap <regex> [n] | has <regex> | list | text <words>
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
if c=='list':
    for t,k,b,q in nodes():
        if t: print(b,k,q,t[:90])
elif c=='text': adb('input text '+sys.argv[2].replace(' ','%s'))
else:
    n=int(sys.argv[3]) if len(sys.argv)>3 else 0
    h=[(t,b) for t,k,b,q in nodes() if re.search(sys.argv[2],t,re.I)]
    print(c,sys.argv[2],len(h),h[n] if len(h)>n else 'NOT FOUND')
    if len(h)<=n: sys.exit(1)
    if c=='tap': t,b=h[n]; adb(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}')
