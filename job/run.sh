#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
cd job; export OUT=../out; mkdir -p $OUT/shots; L=$OUT/log.txt
python3 - <<'P' &
import http.server,ssl,sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        b=b'd8:intervali1800e5:peers0:e'; s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b); open('../out/hits.txt','a').write(s.path[:60]+'\n')
    def log_message(s,*a): pass
srv=http.server.ThreadingHTTPServer(('0.0.0.0',8443),H); c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain('ca.pem','tls.key'); srv.socket=c.wrap_socket(srv.socket,server_side=True); srv.serve_forever()
P
adb wait-for-device; adb shell getenforce >> $L
for k in envv patx; do adb install -r -g app-$k-debug.apk | tail -1 >> $L; adb logcat -c; adb shell am start -n t.mini.$k/t.mini.M >/dev/null; sleep 24; echo "== $k" >> $L; adb logcat -d -s MINI | grep MINI | sed 's/.*MINI *: //' >> $L; echo "== $k without the test certificate" >> $L; adb shell am force-stop t.mini.$k; adb logcat -c; adb shell am start -n t.mini.$k/t.mini.M --ez ca false >/dev/null; sleep 24; adb logcat -d -s MINI | grep MINI | sed 's/.*MINI *: //' >> $L; adb shell am force-stop t.mini.$k; done
adb shell appops set t.mini.envv ACTIVATE_VPN allow; adb logcat -c; adb shell am start -n t.mini.envv/t.mini.M --es vpn start; sleep 5; adb logcat -d -s MINI | grep MINI >> $L; adb shell ip addr | grep -A2 tun >> $L; adb shell "curl -s -m 5 -k https://10.0.2.2:8443/vpn-on; echo exit \$?" >> $L 2>&1
adb shell am start -n t.mini.envv/t.mini.M --es vpn stop; sleep 3; adb shell ip addr | grep -c tun >> $L; cat $OUT/hits.txt >> $L; cat $L
