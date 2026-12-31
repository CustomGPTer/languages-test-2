#!/usr/bin/env python3
"""web.py <name> <file...> : a phone on the home network. Opens the page the TV serves, tries a wrong PIN, pairs and sends pictures. Runs inside the test device with nc."""
import subprocess,sys,re,json,os
OUT=os.environ.get('OUT','../out'); n=sys.argv[1]; T=open(f'{OUT}/text-recv-{n}.txt').read()
ip,port,path=re.search(r'http://([0-9.]+):(\d+)(/\w+)',T).groups(); pin=re.search(r'(?m)^(\d{3}) +(\d{3})$',T); pin=pin[1]+pin[2]
def ask(method,target,body=b'',head={}):
    h=f'{method} {target} HTTP/1.1\r\nHost: {ip}:{port}\r\n'+''.join(f'{k}: {v}\r\n' for k,v in head.items())
    if method=='POST': h+=f'X-Frame-Request: 1\r\nContent-Length: {len(body)}\r\n'
    open('/tmp/req','wb').write(h.encode()+b'\r\n'+body); subprocess.run(['adb','push','/tmp/req','/data/local/tmp/req'],capture_output=True)
    r=subprocess.run(['adb','exec-out',f'(cat /data/local/tmp/req; sleep 4) | nc -w 12 {ip} {port}'],capture_output=True).stdout
    a,_,b=r.partition(b'\r\n\r\n'); return a.decode('utf-8','replace').split('\r\n')[0],b.decode('utf-8','replace')
L=[]
def say(t,r): L.append(f'== {t}\n{r[0]}\n{r[1]}')
r=ask('GET',path); open(f'{OUT}/page-{n}.html','w').write(r[1]); r=ask('GET',path+'/app.js'); open(f'{OUT}/page-{n}.js','w').write(r[1])
say('wrong PIN',ask('POST',path+'/pair',b'000000')); s,b=ask('POST',path+'/pair',pin.encode()); k=''
try: d=json.loads(b); k=d.pop('token',''); b=json.dumps(d,ensure_ascii=False)
except Exception as e: b+=str(e)
say('PIN',(s,b))
for f in sys.argv[2:]: say(f,ask('POST',path+'/upload',open(f,'rb').read(),{'X-Frame-Token':k,'X-Frame-Album':'1','X-Frame-Name':f}))
say('wrong address',ask('GET',path+'/nothing')); open(f'{OUT}/phone-{n}.txt','w').write('\n'.join(L))
