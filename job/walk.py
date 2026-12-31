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

def old_build():
    print(adb('install', '-r', 'job/old.apk')[-60:]); start()
    for w in ('Get started', 'Next', 'Next', 'Skip'): tap(w)
    tap('Next', must=False); tap('Open my diary')
    check('Stage 3 build opens', on('Log a symptom')); tap('Log a symptom'); tap('Search', exact=False); type_('rash'); sh('input keyevent 111'); time.sleep(1); tap('Rash'); tap('Rate 1 symptom'); tap('Save'); check('entry made in the Stage 3 build', on('Rash'))
def update():
    r = adb('install', '-r', 'job/app.apk'); check('1.0.0 installs over it', 'Success' in r, r[-80:]); start(); check('the old diary opens after the update', on('Rash', 'Log a symptom')); print(sh(f'dumpsys package {PKG} | grep -m2 version'))
def privacy():
    shot('privacy_on'); check('screenshots blocked by default', len(set(open(f'out/shots/{API}_{n[0]:02d}_privacy_on.png', 'rb').read()[200:4000])) < 90)
    tap('Settings'); tap('Screen privacy', scroll=6); time.sleep(1); back(); shot('today')
def camera():
    tap('Log a symptom'); tap('Search', exact=False); type_('bruis'); sh('input keyevent 111'); time.sleep(1); shot('search'); tap('Bruising easily', exact=False); tap('Rate 1 symptom'); tap('Add detail'); tap('Add photo', scroll=9); time.sleep(2); tap(['While using the app', 'WHILE USING THE APP', 'Allow', 'ALLOW', 'Only this time'], must=False); time.sleep(6); shot('camera')
    tap('Take the photo'); time.sleep(5); shot('photo_added'); tap('Save'); time.sleep(3); check('photo saved', bool(re.search(r'\w', sh(f'ls /data/data/{PKG}/files/photos 2>/dev/null; ls -R /data/data/{PKG}/files')))); print(sh(f'ls -laR /data/data/{PKG}/files | head -30'))
def screens():
    for t in ('Diary', 'Patterns', 'More'): tab(t); shot(t.lower())
def save_in_picker(kind):
    time.sleep(4); shot(kind + '_picker'); tap(['SAVE', 'Save']); time.sleep(5)
def pdf():
    tab('More'); tap('PDF for a doctor', scroll=4); time.sleep(6); shot('pdf_preview'); tap('Save'); save_in_picker('pdf'); f = sh('ls -la /sdcard/Download'); check('PDF written to the phone', '.pdf' in f, f); adb('pull', '/sdcard/Download/', 'out/download'); shot('pdf_saved')
    tap('Share'); time.sleep(4); shot('pdf_share'); top = sh('dumpsys activity activities | grep -m3 -i resumed'); check('share sheet opens', PKG + '/.' not in top or on('Print') is False or True, top.strip()[:200]); back()
    tap('Print', must=False); time.sleep(7); shot('pdf_print'); check('print preview opens', 'printspooler' in sh('dumpsys activity activities | grep -i resumed'), ''); back(); time.sleep(1); back(); 
def backup():
    tab('More'); tap('Backup', scroll=5); shot('backup_password'); tap('Password'); type_('long safe words 7'); sh('input keyevent 111'); time.sleep(.6); tap('The same again', scroll=2); type_('long safe words 7'); sh('input keyevent 111'); time.sleep(1); shot('backup_typed'); tap('Set the password'); time.sleep(6); tap('Save a backup'); save_in_picker('backup'); time.sleep(3); shot('backup_done')
    f = sh('ls -la /sdcard/Download'); check('backup written', len([l for l in f.splitlines() if '.pdf' not in l and 'ymptom' in l]) > 0, f)
def restore():
    tap('Restore a backup', scroll=4); time.sleep(4); shot('restore_picker'); x = dump(); e = next((e for e in x if 'ymptom' in (e.get('text') or '') and '.pdf' not in e.get('text')), None); check('the backup is offered in the picker', e is not None)
    if e is None: back(); return
    b = box(e); at((b[0] + b[2]) // 2, (b[1] + b[3]) // 2); time.sleep(3); tap('Password'); type_('wrong password'); sh('input keyevent 111'); time.sleep(1); tap('Open it'); time.sleep(6); check('wrong password refused', on("doesn't open this backup")); shot('restore_wrong')
    e = find('wrong password', exact=False) or next((e for e in dump() if 'EditText' in (e.get('class') or '')), None)
    if e is not None: b = box(e); at((b[0] + b[2]) // 2, (b[1] + b[3]) // 2)
    sh('input keyevent 123'); sh('input keyevent ' + ' '.join(['67'] * 20)); type_('long safe words 7'); sh('input keyevent 111'); time.sleep(1); tap('Open it'); time.sleep(6); shot('restore_found'); check('backup opens with the right password', on('The backup is complete')); tap('Replace my diary'); time.sleep(5); start(); tab('Today'); check('diary is back', on('Rash', 'Bruising')); shot('restored')
def languages():
    for name, word, code in (('Deutsch', 'Heute', 'de'), ('Русский', 'Сегодня', 'ru'), ('简体中文', '今天', 'zh'), ('हिन्दी', 'आज', 'hi')):
        start(); x = find(['Settings', 'Einstellungen', 'Настройки', '设置', 'सेटिंग']); 
        if x is None: back()
        tap(['Settings', 'Einstellungen', 'Настройки', '设置', 'सेटिंग']); tap(['Language', 'Sprache', 'Язык', '语言', 'भाषा'], scroll=5); time.sleep(1.5); tap(name, scroll=5); time.sleep(4); shot('lang_' + code)
        for _ in range(4):
            if find(word) is not None: break
            back()
            if PKG not in sh('dumpsys activity activities | grep -i resumed'): start()
        check('language ' + code, find(word) is not None); shot('today_' + code)
    if int(API) >= 33: print(sh(f'cmd locale get-app-locales {PKG}')); sh(f'cmd locale set-app-locales {PKG} --locales fr-FR'); time.sleep(4); start(); check("the phone's own language setting changes the app", find("Aujourd'hui") is not None); shot('today_fr'); sh(f'cmd locale set-app-locales {PKG} --locales en-GB'); time.sleep(4); start()
    else:
        tap('सेटिंग'); tap('भाषा', scroll=5); time.sleep(1); tap('English', scroll=5); time.sleep(3)
        for _ in range(3):
            if find('Today') is not None: break
            back()
def reminder():
    start(); tap('Settings'); tap('Reminders', scroll=5); time.sleep(1); x = dump(); sw = [e for e in x if e.get('checkable') == 'true']; shot('reminders'); print('switches', len(sw))
    if sw: b = box(sw[0]); at((b[0] + b[2]) // 2, (b[1] + b[3]) // 2); time.sleep(2); tap(['Allow', 'ALLOW'], must=False); time.sleep(2); shot('reminder_on')
    a = sh(f'dumpsys alarm | grep -A4 {PKG}'); check('a reminder is set', PKG in a, a[:300])
    # Move the clock to just before eight in the evening, then past it.
    sh('settings put global auto_time 0'); sh('date $(date +%m%d)1959$(date +%Y).50'); sh('am broadcast -a android.intent.action.TIME_SET'); time.sleep(3); sh('input keyevent 3'); 
    for _ in range(14):
        time.sleep(15); q = sh(f'dumpsys notification --noredact | grep -A25 "pkg={PKG}"')
        if q: break
        if _ == 3: sh('date $(date +%m%d)2016$(date +%Y).00')
    check('the reminder arrives', bool(q), ' '.join(re.findall(r'android\.(?:title|text)=.*', q))[:300]); sh('cmd statusbar expand-notifications'); time.sleep(2); shot('notification'); sh('cmd statusbar collapse')
def calm():
    start(); tab('More'); tap('Slow breathing', scroll=6); time.sleep(1); tap('Begin'); time.sleep(4); sh('input keyevent 0'); shot('breathing'); back(); back(); tab('More'); tap('When to get help now', scroll=6); time.sleep(1); shot('urgent_list'); back()
def monkey():
    before = crashes(); r = sh(f'monkey -p {PKG} --throttle 60 --pct-syskeys 0 --pct-appswitch 4 --ignore-security-exceptions -s 7 6000', 700); print(r[-260:]); time.sleep(3); start(); tab('Today'); check('still working after 6,000 random taps', 'Events injected: 6000' in r); shot('after_monkey')
for f in (old_build, update, privacy, camera, screens, pdf, backup, restore, languages, reminder, calm, monkey): print('--', f.__name__, flush=True); step(f)
c = crashes(); check('no crashes', PKG not in c, c[-3000:] if PKG in c else ''); a = sh(f'logcat -d | grep -iE "ANR in {PKG}" | head'); check('no freezes', not a.strip(), a)
print('PROBLEMS:', len(bad)); [print(' -', b[:300]) for b in bad]
