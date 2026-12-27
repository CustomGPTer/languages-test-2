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
for k in patx arms armc; do for o in "novalidate false" "novalidate true" "ca false"; do adb install -r -g app-$k-debug.apk 2>&1 | tail -1 >> $L; adb logcat -c; adb shell am start -n t.mini.$k/t.mini.M --ez $o >/dev/null; sleep 26; echo "== $k $o" >> $L; adb logcat -d | grep -E "MINI|FATAL|libc  *:|dlopen" | sed 's/.*MINI *: //' | grep -v "^certificates\|AT_SEC" | head -30 >> $L; adb shell am force-stop t.mini.$k; done; done
echo hits; cat $OUT/hits.txt >> $L; cat $L
