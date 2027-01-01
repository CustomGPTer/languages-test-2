"""Pretend cameras for testing: ONVIF with both login kinds, moving, presets, discovery, and RTSP by path."""
import socket,threading,hashlib,base64,re,sys,struct,json,time
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
IP=sys.argv[1]; USER,PW="admin","secret1"
log=[]
CLOCK=-7200  # this camera's clock is two hours slow, as real ones often are
def soap(b): return ('<?xml version="1.0"?><s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope" xmlns:tds="http://www.onvif.org/ver10/device/wsdl" xmlns:trt="http://www.onvif.org/ver10/media/wsdl" xmlns:tt="http://www.onvif.org/ver10/schema" xmlns:tptz="http://www.onvif.org/ver20/ptz/wsdl" xmlns:tev="http://www.onvif.org/ver10/events/wsdl" xmlns:wsnt="http://docs.oasis-open.org/wsn/b-2" xmlns:wsa="http://www.w3.org/2005/08/addressing"><s:Body>'+b+'</s:Body></s:Envelope>').encode()
fault=lambda c:soap(f'<s:Fault><s:Code><s:Value>s:Sender</s:Value><s:Subcode><s:Value>{c}</s:Value></s:Subcode></s:Code><s:Reason><s:Text>Sender not Authorized</s:Text></s:Reason></s:Fault>')
presets={"1":"Gate"}
import queue
lines={}
def tell(topic,name,val):
    for q in list(lines.values()): q.put(f'<wsnt:NotificationMessage><wsnt:Topic>{topic}</wsnt:Topic><wsnt:Message><tt:Message PropertyOperation="Changed"><tt:Source><tt:SimpleItem Name="VideoSourceConfigurationToken" Value="V1"/></tt:Source><tt:Data><tt:SimpleItem Name="{name}" Value="{val}"/></tt:Data></tt:Message></wsnt:Message></wsnt:NotificationMessage>')
class H(BaseHTTPRequestHandler):
    protocol_version="HTTP/1.1"; mode="ws"
    def log_message(self,*a): pass
    def out(self,code,b,ct="application/soap+xml",extra=()):
        self.send_response(code); self.send_header("Content-Type",ct); self.send_header("Content-Length",str(len(b)))
        for k,v in extra: self.send_header(k,v)
        self.end_headers(); self.wfile.write(b)
    def do_GET(self): self.out(200,b"<html><title>Network Camera</title></html>","text/html")
    def ws_ok(self,t):
        m=lambda k:(re.search(rf'<(?:\w+:)?{k}(?:\s[^>]*)?>([^<]*)<',t) or [0,""])[1]
        if not m("Username"): return False
        created=m("Created"); c=time.mktime(time.strptime(created,"%Y-%m-%dT%H:%M:%SZ"))-time.timezone
        if abs(c-(time.time()+CLOCK))>10: log.append("clock refused"); return False
        d=base64.b64encode(hashlib.sha1(base64.b64decode(m("Nonce"))+created.encode()+PW.encode()).digest()).decode()
        return m("Username")==USER and d==m("Password")
    def do_POST(self):
        t=self.rfile.read(int(self.headers.get("Content-Length",0))).decode()
        op=re.search(r'<s:Body[^>]*><(\w+)',t)[1]; P=self.server.server_port; yard=self.mode=="digest"
        if op=="GetSystemDateAndTime":
            g=time.gmtime(time.time()+CLOCK)
            return self.out(200,soap(f'<tds:GetSystemDateAndTimeResponse><tds:SystemDateAndTime><tt:UTCDateTime><tt:Time><tt:Hour>{g.tm_hour}</tt:Hour><tt:Minute>{g.tm_min}</tt:Minute><tt:Second>{g.tm_sec}</tt:Second></tt:Time><tt:Date><tt:Year>{g.tm_year}</tt:Year><tt:Month>{g.tm_mon}</tt:Month><tt:Day>{g.tm_mday}</tt:Day></tt:Date></tt:UTCDateTime></tds:SystemDateAndTime></tds:GetSystemDateAndTimeResponse>'))
        if self.mode=="ws" and not self.ws_ok(t): return self.out(400,fault("ter:NotAuthorized"))
        if self.mode=="digest":
            a=self.headers.get("Authorization","")
            p=dict(re.findall(r'(\w+)="?([^",]+)"?',a)); h=lambda s:hashlib.md5(s.encode()).hexdigest()
            ok=p and p.get("response")==h(h(f'{USER}:cam:{PW}')+f':{p["nonce"]}:{p["nc"]}:{p["cnonce"]}:auth:'+h(f'POST:{self.path}'))
            if not ok: return self.out(401,b"",extra=[("WWW-Authenticate",'Digest realm="cam", nonce="abc123", qop="auth"')])
        r={"GetDeviceInformation":'<tds:GetDeviceInformationResponse><tds:Manufacturer>HIKVISION</tds:Manufacturer><tds:Model>DS-2DE3404W</tds:Model><tds:FirmwareVersion>V5</tds:FirmwareVersion><tds:SerialNumber>SN1</tds:SerialNumber></tds:GetDeviceInformationResponse>',
         "GetServices":''.join(f'<tds:Service><tds:Namespace>{n}</tds:Namespace><tds:XAddr>http://10.9.9.9/onvif/{x}</tds:XAddr></tds:Service>' for n,x in(("http://www.onvif.org/ver10/media/wsdl","Media"),("http://www.onvif.org/ver20/ptz/wsdl","PTZ"))+((("http://www.onvif.org/ver10/events/wsdl","Events"),("http://www.onvif.org/ver10/search/wsdl","Search"),("http://www.onvif.org/ver10/replay/wsdl","Replay")) if yard else ())),
         "GetProfiles":'<trt:GetProfilesResponse>'+''.join(f'<trt:Profiles token="{k}"><tt:Name>{k}</tt:Name><tt:VideoSourceConfiguration><tt:SourceToken>V1</tt:SourceToken></tt:VideoSourceConfiguration><tt:VideoEncoderConfiguration><tt:Encoding>H264</tt:Encoding><tt:Resolution><tt:Width>{w}</tt:Width><tt:Height>{h}</tt:Height></tt:Resolution></tt:VideoEncoderConfiguration><tt:PTZConfiguration token="z"/></trt:Profiles>' for k,w,h in(("P2",640,360),("P1",1280,720)))+'</trt:GetProfilesResponse>',
         "GetStreamUri":f'<trt:MediaUri><tt:Uri>rtsp://10.9.9.9:8554/{("yard" if yard else "front")+("" if ">P1<" in t else "_sub")}</tt:Uri></trt:MediaUri>',
         "GetPresets":''.join(f'<tptz:Preset token="{k}"><tt:Name>{v}</tt:Name></tptz:Preset>' for k,v in presets.items())}.get(op,f'<{op}Response/>')
        # what it has on its card: the last three hours, but for a gap of ten minutes an hour ago
        zt=lambda ago:time.strftime("%Y-%m-%dT%H:%M:%SZ",time.gmtime(time.time()+CLOCK-ago)); here=lambda ago,on:f'<tt:Result><tt:RecordingToken>R1</tt:RecordingToken><tt:TrackToken>VIDEO001</tt:TrackToken><tt:Time>{zt(ago)}</tt:Time><tt:Event><tt:Message><tt:Data><tt:SimpleItem Name="IsDataPresent" Value="{on}"/></tt:Data></tt:Message></tt:Event></tt:Result>'
        if op=="FindRecordings": r='<tse:SearchToken xmlns:tse="x">s1</tse:SearchToken>'
        if op=="GetRecordingSearchResults": r=f'<tt:ResultList><tt:SearchState>Completed</tt:SearchState><tt:RecordingInformation><tt:RecordingToken>R1</tt:RecordingToken><tt:Source><tt:SourceId>V1</tt:SourceId></tt:Source><tt:EarliestRecording>{zt(10800)}</tt:EarliestRecording><tt:LatestRecording>{zt(0)}</tt:LatestRecording></tt:RecordingInformation></tt:ResultList>'
        if op=="FindEvents": r='<tse:SearchToken xmlns:tse="x">s2</tse:SearchToken>'; log.append("looked through the card"); time.sleep(3)
        if op=="GetEventSearchResults": r='<tt:ResultList><tt:SearchState>Completed</tt:SearchState>'+here(10800,"true")+here(4200,"false")+here(3600,"true")+'</tt:ResultList>'
        if op=="GetReplayUri": r='<tt:Uri>rtsp://10.9.9.9:8554/yard</tt:Uri>'
        if op=="CreatePullPointSubscription": k=str(time.time()); lines[k]=queue.Queue(); log.append("subscribed"); r=f'<tev:CreatePullPointSubscriptionResponse><tev:SubscriptionReference><wsa:Address>http://10.9.9.9/onvif/sub/{k}</wsa:Address></tev:SubscriptionReference></tev:CreatePullPointSubscriptionResponse>'
        if op=="PullMessages":
            m=[]; q=lines.get(self.path.split("/")[-1])
            if q is None: return self.out(400,fault("ter:ResourceUnknown"))
            try: m=[q.get(timeout=18)]
            except queue.Empty: pass
            r='<tev:PullMessagesResponse>'+"".join(m)+'</tev:PullMessagesResponse>'
        if op=="Unsubscribe": lines.pop(self.path.split("/")[-1],None); log.append("unsubscribed")
        if op in("ContinuousMove","Stop","GotoPreset"): log.append(op+" "+" ".join(re.findall(r'(?:x|y)="([^"]+)"',t)))
        if op=="SetPreset": k=str(len(presets)+1); presets[k]=re.search(r'<PresetName>([^<]*)',t)[1]; r=f'<PresetToken>{k}</PresetToken>'
        if op=="RemovePreset": presets.pop(re.search(r'<PresetToken>([^<]*)',t)[1],None)
        self.out(200,soap(r))
def serve(port,mode):
    K=type("K",(H,),{"mode":mode}); s=ThreadingHTTPServer((IP,port),K); threading.Thread(target=s.serve_forever,daemon=True).start()
serve(8899,"ws"); serve(8000,"digest")
def disco():
    s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(("",3702))
    s.setsockopt(socket.IPPROTO_IP,socket.IP_ADD_MEMBERSHIP,socket.inet_aton("239.255.255.250")+socket.inet_aton(IP))
    o=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); o.bind((IP,0)) # answers from its own address, even when everything is on one computer
    while True:
        d,a=s.recvfrom(65535)
        if b"Probe" in d and b"ProbeMatch" not in d:
            o.sendto(f'''<?xml version="1.0"?><e:Envelope xmlns:e="http://www.w3.org/2003/05/soap-envelope" xmlns:d="http://schemas.xmlsoap.org/ws/2005/04/discovery" xmlns:a="http://schemas.xmlsoap.org/ws/2004/08/addressing"><e:Body><d:ProbeMatches><d:ProbeMatch><a:EndpointReference><a:Address>urn:uuid:1234-AB</a:Address></a:EndpointReference><d:Types>dn:NetworkVideoTransmitter</d:Types><d:Scopes>onvif://www.onvif.org/name/Front%20Door onvif://www.onvif.org/hardware/DS-2DE3404W</d:Scopes><d:XAddrs>http://{IP}:8899/onvif/device_service</d:XAddrs></d:ProbeMatch></d:ProbeMatches></e:Body></e:Envelope>'''.encode(),a)
threading.Thread(target=disco,daemon=True).start()
# RTSP by path. Port 554: a Hikvision-style camera that only has its own addresses and counts wrong logins.
fails=[0]; rp=[PW]
def rtsp(c):
    f=c.makefile("rwb"); h=lambda s:hashlib.md5(s.encode()).hexdigest()
    try:
        while True:
            l=f.readline().decode().strip()
            if not l: return
            hd={}
            while True:
                x=f.readline().decode().strip()
                if not x: break
                k,_,v=x.partition(":"); hd[k.lower()]=v.strip()
            m,u,_=l.split(" "); path=re.sub(r'^rtsp://[^/]+','',u); cs=f'CSeq: {hd.get("cseq")}\r\n'
            if m=="OPTIONS": f.write(f'RTSP/1.0 200 OK\r\n{cs}Public: DESCRIBE\r\n\r\n'.encode()); f.flush(); continue
            a=hd.get("authorization","")
            p=dict(re.findall(r'(\w+)="?([^",]+)"?',a))
            good=p.get("response")==h(h(f'{USER}:IP Camera(23456):{rp[0]}')+':n0nce:'+h(f'{m}:{u}')) if p else False
            if not good:
                if p: fails[0]+=1
                f.write(f'RTSP/1.0 401 Unauthorized\r\n{cs}WWW-Authenticate: Digest realm="IP Camera(23456)", nonce="n0nce"\r\n\r\n'.encode()); f.flush(); continue
            if path in("/Streaming/Channels/101","/Streaming/Channels/102"):
                b=b"v=0\r\nm=video 0 RTP/AVP 96\r\na=rtpmap:96 H265/90000\r\nm=audio 0 RTP/AVP 8\r\na=sendonly\r\n"
                f.write(f'RTSP/1.0 200 OK\r\n{cs}Content-Type: application/sdp\r\nContent-Length: {len(b)}\r\n\r\n'.encode()+b); f.flush()
            else: f.write(f'RTSP/1.0 404 Not Found\r\n{cs}\r\n'.encode()); f.flush()
    except Exception: pass
    finally: c.close()
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind((IP,554)); s.listen(50)
def acc():
    while True: threading.Thread(target=rtsp,args=(s.accept()[0],),daemon=True).start()
threading.Thread(target=acc,daemon=True).start()
# a page to read back what happened
class L(BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_GET(self):
        if self.path=="/do/newpass": rp[0]="different9"; fails[0]=0
        if self.path=="/do/ring": tell("tns1:RuleEngine/MyRuleDetector/Visitor","State","true")
        if self.path=="/do/move": tell("tns1:RuleEngine/CellMotionDetector/Motion","IsMotion","true")
        if self.path=="/do/still": tell("tns1:RuleEngine/CellMotionDetector/Motion","IsMotion","false")
        b=json.dumps({"log":log,"fails":fails[0],"presets":presets}).encode(); self.send_response(200); self.send_header("Content-Length",str(len(b))); self.end_headers(); self.wfile.write(b)
ThreadingHTTPServer(("127.0.0.1",19841),L).serve_forever()
