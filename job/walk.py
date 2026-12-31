import subprocess, time, re, os, xml.etree.ElementTree as E
PKG = 'uk.jj.symptomdiary'; n = [0]; bad = []
def sh(c, t=90):
    try: return subprocess.run(['adb', 'shell', c], capture_output=True, timeout=t).stdout.decode('utf8', 'replace')
    except subprocess.TimeoutExpired: return ''
API = sh('getprop ro.build.version.sdk').strip()
def adb(*a, t=180): r = subprocess.run(['adb', *a], capture_output=True, timeout=t); return (r.stdout + r.stderr).decode('utf8', 'replace')
def dump():
    for _ in range(5):
        sh('rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml'); x = sh('cat /sdcard/u.xml')
        if '<hierarchy' in x:
            try: return [e for e in E.fromstring(x[x.index('<?xml'):x.rindex('>') + 1]).iter('node')]
            except Exception: pass
        time.sleep(1.5)
    return []
def box(e): a = list(map(int, re.findall(r'-?\d+', e.get('bounds')))); return a
def find(words, nodes=None, exact=True):
    words = [words] if isinstance(words, str) else words; nodes = nodes if nodes is not None else dump()
    for w in words:
        for e in nodes:
            for k in ('text', 'content-desc'):
                v = e.get(k) or ''
                if (v == w) if exact else (w.lower() in v.lower()):
                    b = box(e)
                    if b[2] > b[0] and b[3] > b[1]: return e
    return None
def at(x, y): sh(f'input tap {x} {y}'); time.sleep(1.3)
def tap(words, scroll=0, exact=True, wait=2, must=True):
    for i in range(max(scroll, wait) + 1):
        e = find(words, exact=exact)
        if e is not None:
            b = box(e); at((b[0] + b[2]) // 2, (b[1] + b[3]) // 2); return True
        if i < scroll: sh(f'input swipe {W//2} {int(H*.72)} {W//2} {int(H*.36)} 350'); time.sleep(.8)
        else: time.sleep(1.2)
    if must: note('MISSING', f'{words} not found. On screen: ' + ' | '.join(sorted({(e.get("text") or e.get("content-desc")) for e in dump() if (e.get("text") or e.get("content-desc"))}))[:500])
    return False
def note(k, s):
    print(k, '|', s, flush=True)
    if k in ('MISSING', 'FAIL'): bad.append(s)
def check(name, ok, more=''): note('PASS' if ok else 'FAIL', name + (' ' + str(more) if more else ''))
def shot(name):
    n[0] += 1; os.makedirs('out/shots', exist_ok=True); p = f'out/shots/{API}_{n[0]:02d}_{name}.png'
    with open(p, 'wb') as f: f.write(subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True, timeout=60).stdout)
def back(): sh('input keyevent 4'); time.sleep(1.2)
def type_(s): sh("input text '" + s.replace(' ', '%s') + "'"); time.sleep(1.2)
def start(): sh(f'monkey -p {PKG} -c android.intent.category.LAUNCHER 1'); time.sleep(5)
def crashes(): return sh('logcat -d -b crash')
def on(*w): x = dump(); return all(find(i, x, exact=False) is not None for i in w)
W, H = map(int, re.findall(r'(\d+)x(\d+)', sh('wm size'))[-1])
def tab(name): 
    for _ in range(4):
        if find(name) is not None: break
        back()
    tap(name)
def step(f):
    try: f()
    except Exception as e: note('FAIL', f'{f.__name__}: {e!r}')
sh('settings put system accelerometer_rotation 0; svc power stayon true; input keyevent 82; settings put secure show_ime_with_hard_keyboard 0'); adb('root'); time.sleep(3); adb('wait-for-device'); sh('logcat -b all -c')
print('Android API', API, W, H)


def crash_note(where):
    c = crashes()
    if 'FATAL' in c or PKG in c:
        i = c.find('FATAL EXCEPTION'); print('CRASH at', where); print(c[max(0, i - 80):i + 9000]); sh('logcat -b crash -c'); start(); return True
    return False
def fresh():
    print(adb('install', '-r', 'job/app.apk')[-60:]); start()
    for w in ('Get started', 'Next', 'Next', 'Skip'): tap(w)
    tap('Next', must=False); tap('Open my diary'); crash_note('set up')
def look():
    for t in ('Settings',):
        tap(t); time.sleep(1); dump(); crash_note(t); back()
    tap('Log a symptom'); time.sleep(2)
    for i in range(6): dump(); print('dump', i, len(dump())); 
    crash_note('pick')
    tap('Log a symptom', must=False); tap('Search', exact=False); print('search tapped'); dump(); crash_note('search tapped')
    type_('rash'); print('typed'); dump(); crash_note('typed'); print(sorted({(e.get('text') or e.get('content-desc')) for e in dump()}))
    tap('Rash', must=False); dump(); crash_note('rash chosen'); tap('Rate 1 symptom', must=False); time.sleep(1); dump(); crash_note('rate'); tap('Save', must=False); time.sleep(1); dump(); crash_note('saved')
for f in (fresh, look): print('--', f.__name__, flush=True); step(f)
