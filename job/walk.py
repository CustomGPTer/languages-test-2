import subprocess, time, re, os, xml.etree.ElementTree as E
APP = open('job/app.txt').read().strip(); PKG = 'uk.jj.' + APP; FILE = {'calmer': 'Calmer', 'minddiary': 'Mind', 'diabeteslog': 'Diabetes', 'steady': 'Steady'}[APP]; HOME = {'calmer': 'Home', 'minddiary': 'Today', 'diabeteslog': 'Today', 'steady': 'Home'}[APP]; OLD, NEW = open('job/versions.txt').read().split(); n = [0]; bad = []; good = [0]; crashed = []
def sh(c, t=90):
    try: return subprocess.run(['adb', 'shell', c], capture_output=True, timeout=t).stdout.decode('utf8', 'replace')
    except subprocess.TimeoutExpired: return ''
def adb(*a, t=180): r = subprocess.run(['adb', *a], capture_output=True, timeout=t); return (r.stdout + r.stderr).decode('utf8', 'replace')
API = int(sh('getprop ro.build.version.sdk').strip())
W, H = map(int, re.findall(r'(\d+)x(\d+)', sh('wm size'))[-1])
def box(e): return list(map(int, re.findall(r'-?\d+', e.get('bounds'))))
def at(x, y): sh(f'input tap {x} {y}'); time.sleep(1.3)
def mid(e): b = box(e); at((b[0] + b[2]) // 2, (b[1] + b[3]) // 2)
def dump():
    for _ in range(5):
        sh('rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml'); x = sh('cat /sdcard/u.xml')
        if '<hierarchy' in x:
            try: q = list(E.fromstring(x[x.index('<?xml'):x.rindex('>') + 1]).iter('node'))
            except Exception: q = []
            if any("isn't responding" in (e.get('text') or '') and PKG not in (e.get('text') or '') and FILE not in (e.get('text') or '') for e in q):
                w = next((e for e in q if e.get('text') == 'Wait'), None)
                if w is not None: print('(another app on the test phone froze, waiting)', flush=True); mid(w); time.sleep(3); continue
            if q: return q
        time.sleep(1.5)
    return []
def words(q=None): return sorted({(e.get('text') or e.get('content-desc')) for e in (q if q is not None else dump()) if (e.get('text') or e.get('content-desc'))})
def find(w, q=None, exact=True):
    w = [w] if isinstance(w, str) else w; q = q if q is not None else dump()
    for i in w:
        for e in q:
            for k in ('text', 'content-desc'):
                v = e.get(k) or ''
                if (v == i) if exact else (i.lower() in v.lower()):
                    b = box(e)
                    if b[2] > b[0] and b[3] > b[1] and b[1] < H - 40: return e
    return None
def swipe(): sh(f'input swipe {W//2} {int(H*.70)} {W//2} {int(H*.36)} 350'); time.sleep(.8)
def tap(w, scroll=0, exact=True, wait=2, must=True):
    for i in range(max(scroll, wait) + 1):
        e = find(w, exact=exact)
        if e is not None: mid(e); return True
        if i < scroll: swipe()
        else: time.sleep(1.2)
    if must: note('MISSING', f'{w} not found. On screen: ' + ' | '.join(words())[:500])
    return False
def note(k, s):
    print(k, '|', s, flush=True)
    if k in ('MISSING', 'FAIL'): bad.append(s)
    if k == 'PASS': good[0] += 1
def check(name, ok, more=''): note('PASS' if ok else 'FAIL', name + (' ' + str(more).strip() if more and not ok else ''))
def on(*w): q = dump(); return all(find(i, q, exact=False) is not None for i in w)
def grab():
    return subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True, timeout=60).stdout
def shot(name):
    n[0] += 1; os.makedirs('out/shots', exist_ok=True); p = f'out/shots/{API}_{n[0]:02d}_{name}.png'
    with open(p, 'wb') as f: f.write(grab())
def dark():
    """True when the phone refuses the picture, or gives a black one."""
    r = subprocess.run(['adb', 'exec-out', 'screencap'], capture_output=True, timeout=60).stdout
    if len(r) < 1000: return True
    m = r[16 + W * 4 * 200: 16 + W * 4 * (H - 300)]; s = [m[i:i + 3] for i in range(0, len(m) - 4, 4 * 997)]; return sum(x == b'\0\0\0' for x in s) > .97 * len(s)
def back(): sh('input keyevent 4'); time.sleep(1.2)
def hide():
    if 'mInputShown=true' in sh('dumpsys input_method | grep mInputShown'): back()
def type_(s): sh("input text '" + s.replace(' ', '%s') + "'"); time.sleep(1.5)
def front(): return PKG in sh('dumpsys activity activities | grep -iE "resumedactivity"')
def start():
    for _ in range(3):
        sh(f'monkey -p {PKG} -c android.intent.category.LAUNCHER 1'); time.sleep(5)
        if front(): return
def fatal(where):
    c = sh('logcat -d -b crash')
    if PKG in c:
        i = c.find('FATAL EXCEPTION', max(0, c.find(PKG) - 400)); note('FAIL', f'the app crashed during {where}'); print(c[max(0, i - 60):i + 7000], flush=True); crashed.append(where); sh('logcat -b crash -c'); start(); return True
    return False
def low(name):
    """The bar at the bottom, not a heading with the same word."""
    m = [e for e in dump() if name in (e.get('text'), e.get('content-desc')) and box(e)[1] > H * .86 and box(e)[3] > box(e)[1]]; return max(m, key=lambda e: box(e)[1]) if m else None
def tab(name):
    if not front(): start()
    for _ in range(5):
        e = low(name)
        if e is not None: mid(e); return
        back()
        if not front(): start()
    note('MISSING', f'tab {name}. On screen: ' + ' | '.join(words())[:400])
def step(f):
    print('--', f.__name__, flush=True)
    try: f()
    except Exception as e: note('FAIL', f'{f.__name__}: {e!r}')
    fatal(f.__name__)
sh('settings put system accelerometer_rotation 0; svc power stayon true; input keyevent 82; settings put secure show_ime_with_hard_keyboard 0; settings put global hide_error_dialogs 1; settings put system screen_off_timeout 1800000')
adb('root'); time.sleep(3); adb('wait-for-device'); time.sleep(45); sh('input keyevent 3'); time.sleep(5); sh('logcat -b all -c')
if int(API) < 29: sh('settings put global animator_duration_scale 0; settings put global transition_animation_scale 0; settings put global window_animation_scale 0')
print('Android API', API, W, H)


PW = 'long safe words 7'
def setup():
    if APP == 'calmer':
        tap('Begin'); tap('Skip for now', scroll=3); tap('Continue', scroll=3); tap('I understand', scroll=4); time.sleep(1); tap('Worried', scroll=4); tap('Save check-in', scroll=3); time.sleep(3); shot('first_checkin'); tap('Done', scroll=3, must=False); time.sleep(1)
        if not front(): start()
    elif APP == 'steady':
        tap('Begin'); tap('Cannabis', scroll=5); shot('choose'); tap('Continue'); tap('Continue'); tap('Continue'); tap('I understand, and', scroll=2, exact=False, must=False, wait=0) if find('Continue') is None else None; tap('Continue'); time.sleep(1); tap(['Skip for now', 'Continue']); tap('Continue'); tap('Continue'); tap('I understand', scroll=3); time.sleep(1); tap('Skip for now', scroll=3); time.sleep(1); tap('Hopeful', scroll=5); tap('Save check-in', scroll=2); time.sleep(3); shot('first_checkin'); tap('Done', scroll=3, must=False); time.sleep(1)
        if not front(): start()
    elif APP == 'minddiary':
        tap('Begin')
        for _ in range(3): tap('Continue', scroll=3)
        tap('I understand', scroll=4); tap('Continue', must=False, wait=0); tap('Open my diary', scroll=2); time.sleep(2)
    else:
        tap('Begin'); tap('Type 2', scroll=2); tap('No', scroll=3); tap('Next'); tap('Next'); tap('I understand', scroll=3); tap('Next'); tap('Open my log'); time.sleep(2)
def write_one():
    if APP == 'minddiary':
        tap('Quick thought', scroll=4); time.sleep(1); f = [e for e in dump() if 'EditText' in (e.get('class') or '')]; mid(f[0]); type_('late for the bus'); hide(); tap('Save', scroll=2); time.sleep(3); shot('saved'); tap('Done', must=False); time.sleep(1)
    elif APP == 'diabeteslog':
        tap('Log'); time.sleep(1)
        for k in '104': tap(k)
        tap('Save'); time.sleep(3)
WHAT = {'steady': 'Hopeful', 'calmer': 'Worried', 'minddiary': 'late for the bus', 'diabeteslog': '104'}[APP]
def there():
    if APP == 'steady': tab('Insights'); time.sleep(1); tap('Check-ins', must=False); time.sleep(1); r = on(WHAT); shot('history'); return r
    if APP == 'calmer': tab('Insights'); time.sleep(1); tap(['See all', 'All check-ins', 'History'], scroll=6, must=False, exact=False); time.sleep(1); r = on(WHAT); shot('history'); return r
    tab('Diary'); time.sleep(1); return on(WHAT)
def old_build():
    r = adb('install', '-r', 'job/old.apk'); check(OLD + ' installs', 'Success' in r, r[-80:]); start(); setup(); write_one(); check(OLD + ' keeps an entry', there(), words()[:14])
def uid(): return (re.findall(r'(?:userId|appId)=(\d+)', sh(f'dumpsys package {PKG}')) or ['?'])[0]
def playing():
    a = sh('dumpsys audio'); i = a.find('players:'); u = uid(); return [l.strip()[:150] for l in a.splitlines() if f'u/pid:{u}' in l and 'state:started' in l]
def sound():
    """Rain behind the breathing: heard, stopped when the app is left, and back with it."""
    tab('Tools'); tap('Coherent', scroll=4, exact=False, must=False, wait=1)
    if find('Begin') is None: tap(['Settle', 'Box breathing', '4-7-8', 'Long out-breath'], scroll=3, exact=False)
    time.sleep(1); tap('Begin', scroll=3); time.sleep(3)
    if find(['Not now', 'Skip'], exact=False) is not None: tap(['Not now', 'Skip'], exact=False, must=False)
    shot('breath_start'); print(words()[:20]); tap(['Skip rating', 'Start', 'Start breathing', 'Continue'], must=False, wait=0); time.sleep(2); tap('No sound', must=False, wait=1); time.sleep(3); shot('breath_rain'); w = playing(); print('players:', w); return w
def sound_old(): w = sound(); print(OLD, 'plays the rain:', bool(w)); back(); back(); start()
def sound_new():
    w = sound(); check('the rain is playing', bool(w)); sh('input keyevent 3'); time.sleep(6); check('it stops when the app is left', not playing(), playing()); sh(f'am start -n $(cmd package resolve-activity --brief {PKG} | tail -1)'); time.sleep(6); check("and it's back with the app", bool(playing())); shot('breath_back'); back(); back()
    if not front(): start()
def pause():
    """Pausing the breathing and carrying on quickly: the sound must still be there, with the real buttons."""
    w = sound(); check('the rain is playing', bool(w)); e = find('Pause'); b = box(e); x, y = (b[0] + b[2]) // 2, (b[1] + b[3]) // 2
    for gap in (100, 300, 600, 900, 1000, 1100, 1300, 2000):
        sh(f'printf "type= raw events\\ncount= 1\\nspeed= 1.0\\nstart data >>\\nTap({x},{y},40)\\nUserWait({gap})\\nTap({x},{y},40)\\n" > /sdcard/tp.txt; monkey -f /sdcard/tp.txt 1'); time.sleep(4)
        w = playing(); k = find(['Pause', 'Resume', 'Carry on', 'Continue']); k = k.get('text') if k is not None else None; print('paused for', gap, 'ms: button now', k, 'players', len(w)); check(f'the rain is back after a {gap} ms pause', k != 'Pause' or len(w) == 1, (k, w))
        if k is not None and k != 'Pause': mid(find(k)); time.sleep(3); check('and after carrying on', bool(playing()))
    shot('after_pauses'); back(); back()
    if not front(): start()
def picked(w):
    q = dump(); t = find(w, q); return t is not None and any(e.get('checkable') == 'true' and e.get('checked') == 'true' and box(e)[1] <= box(t)[1] and box(e)[3] >= box(t)[3] for e in q)
def first_time(label, keeps):
    """Setting the app up: what's picked outlasts the phone closing it, and the first words outlast going back a page."""
    tap('Begin'); tap(FOCUS[0]); tap(FOCUS[1]); check(label + ': two are picked', picked(FOCUS[0]) and picked(FOCUS[1])); sh('input keyevent 3'); time.sleep(4); check('Android closes the app', killed()); sh(f'am start -n $(cmd package resolve-activity --brief {PKG} | tail -1)'); time.sleep(7); shot('setup_back'); k = on('What would you like help with') and picked(FOCUS[0]) and picked(FOCUS[1]); print(label, 'choices kept:', k)
    if keeps: check('what was picked is still picked', k, words()[:12])
    if not k: tap('Begin', must=False, wait=0); tap(FOCUS[0], must=False, wait=0)
    tap('Continue', scroll=3); tap('Continue', scroll=3); tap('I understand', scroll=4); time.sleep(1); tap('More detail', scroll=8); time.sleep(1)
    for _ in range(8):
        swipe(); f = [x for x in fields() if box(x)[3] < H * .85]
        if f: break
    mid(f[-1]); type_('A long day')
    time.sleep(1); check('the words are on the page', on('A long day'))
    for _ in range(3):
        back(); time.sleep(1)
        if find('More detail') is None and not on('A long day') and not on('Save check-in'): break
    check('Back goes back a page', on('I understand') or on('danger') or on('diagnos'), words()[:10]); tap('I understand', scroll=4); time.sleep(1)
    for _ in range(6):
        if on('A long day'): break
        swipe()
    k = on('A long day')
    if not k and find('More detail') is not None: tap('More detail'); swipe(); swipe(); k = on('A long day')
    shot('setup_words'); print(label, 'words kept:', k)
    if keeps: check('the first words are still there', k, words()[:12]); tap('Save check-in', scroll=3); time.sleep(3); tap('Done', scroll=3, must=False); time.sleep(1); check('setup finishes', low(HOME) is not None, words()[:10])
FOCUS = ['Panic', 'Night-time anxiety']
def first_old():
    adb('install', '-r', 'job/old.apk'); start()
    try: first_time(OLD, False)
    finally: adb('uninstall', PKG)
def first_new():
    r = adb('install', '-r', 'job/app.apk'); check(NEW + ' installs', 'Success' in r, r[-80:]); start()
    try: first_time(NEW, True)
    finally: adb('uninstall', PKG)
def update():
    d = sh(f'dumpsys package {PKG} | grep -m1 firstInstallTime'); r = adb('install', '-r', 'job/app.apk'); check(NEW + ' installs over it', 'Success' in r, r[-80:]); start(); check('the old entry is still there', there(), words()[:14]); tab(HOME); v = sh(f'dumpsys package {PKG} | grep -m1 versionName'); check('version ' + NEW, NEW in v, v); check('same install', d == sh(f'dumpsys package {PKG} | grep -m1 firstInstallTime'))
def settings():
    tab('Settings') if APP in ('calmer', 'steady') else (tab(HOME), tap('Settings')); time.sleep(1)
def privacy():
    if APP in ('calmer', 'steady'): shot('home'); return
    check('screenshots blocked by default', dark()); settings()
    if APP == 'diabeteslog':
        for _ in range(9):
            e = next((e for e in dump() if e.get('content-desc') == 'Screen privacy' and box(e)[3] < H * .88), None)
            if e is not None: break
            swipe(); time.sleep(1)
        print([dict(x.attrib) for x in dump() if x.get('checkable') == 'true' or x.get('content-desc') == 'Screen privacy'][:8]); check('the switch says what it is for', e is not None and e.get('checkable') == 'true'); mid(e)
    else: tap('Screen privacy', scroll=7)
    time.sleep(1); back(); time.sleep(1); check('screenshots work once turned on', not dark()); shot('today')
def strip():
    """How bright the writing in the clock's strip is: the brightest and darkest of it."""
    r = subprocess.run(['adb', 'exec-out', 'screencap'], capture_output=True, timeout=60).stdout; m = r[16 + W * 4 * 30: 16 + W * 4 * 90]; s = sorted(m[i] for i in range(0, len(m) - 4, 4)); return s[len(s) // 2], s[3], s[-3]
def clock():
    settings(); tap('Dark', scroll=3); time.sleep(3); mid_, lo, hi = strip(); shot('dark_theme'); check('the clock shows on the dark theme', hi - mid_ > 90, (mid_, lo, hi)); tap('Light', scroll=0, must=False) or tap('Light', scroll=3); time.sleep(3); mid_, lo, hi = strip(); shot('light_theme'); check('and on the light one', mid_ - lo > 90, (mid_, lo, hi)); tap('System', must=False); back()
def tabs():
    for t in {'steady': ['Tools', 'Learn', 'Insights', 'Settings'], 'calmer': ['Tools', 'Learn', 'Insights', 'Settings'], 'minddiary': ['Diary', 'Insights', 'Tools'], 'diabeteslog': ['Diary', 'Insights', 'Care']}[APP]: tab(t); time.sleep(.8); shot(t.lower())
    check('every tab opens', front()); tab(HOME)
def twice(e):
    b = box(e); x, y = (b[0] + b[2]) // 2, (b[1] + b[3]) // 2; sh(f'printf "type= raw events\\ncount= 1\\nspeed= 1.0\\nstart data >>\\nTap({x},{y},40)\\nUserWait(160)\\nTap({x},{y},40)\\n" > /sdcard/tw.txt; monkey -f /sdcard/tw.txt 1'); time.sleep(3)
def double():
    if APP == 'steady':
        tab('Insights'); tap('Patterns', must=False); time.sleep(1); tap('Monthly questionnaires', scroll=9); time.sleep(1); tap(['Take it now', 'Take it again'], scroll=4); time.sleep(1); tap('Start'); time.sleep(1); print(words()[:16]); e = find(['Never or almost never', 'Never / almost never', 'Never'], exact=False)
        if e is None: note('MISSING', 'the first question: ' + ' | '.join(words())[:300]); return
        twice(e); shot('double_tap'); print(words()[:16]); check('a double tap answers one question', on('QUESTION 2 OF 5'), words()[:12]); back(); back(); tap('Leave', must=False); back(); return
    if APP == 'minddiary':
        tab('Tools'); tap('Weekly questions', scroll=5); time.sleep(1); 
        for w in ("Answer this week's questions", 'Turn on'): tap(w, must=False, wait=1, scroll=1)
        time.sleep(1); e = find('Several days')
        if e is None: note('MISSING', 'the first question: ' + ' | '.join(words())[:300]); return
        twice(e); shot('double_tap'); check('a double tap answers one question', on('Mood · 2 of 10'), words()[:12]); back(); back(); tap('Leave', must=False); back()
    elif APP == 'diabeteslog':
        tab('Today'); tap('Log'); time.sleep(1)
        for k in '126': tap(k)
        twice(find('Save')); shot('double_tap'); e = low('Today'); check('a double tap on Save saves once and stays on Today', on("I'm low") and sh('true') == '', words()[:12]); tab('Diary'); q = dump(); check('one reading', sum('126' in (e.get('text') or '') for e in q) == 1, words(q)[:20])
    else:
        tab('Tools'); tap('Worry Lab', scroll=5); time.sleep(1); e = find(['New prediction', 'Write a prediction', 'Add a worry'], exact=False); print(words()[:14])
        if e is not None: twice(e); shot('double_tap'); back(); time.sleep(1); check('a double tap opens one page', on('Worry Lab'), words()[:12])
        back()
def fields(): return [e for e in dump() if 'EditText' in (e.get('class') or '')]
def files(): return sh('ls -la /sdcard/Download')
def kept(): return [l for l in files().splitlines() if FILE in l and '.dat' in l]
def killed():
    for _ in range(12):
        sh(f'am kill {PKG}'); time.sleep(2)
        if not sh(f'pidof {PKG}').strip(): return True
    return False
def page():
    if not front(): start()
    settings(); tap({'calmer': 'Backup and export', 'steady': 'Backup and export'}.get(APP, 'Backup and restore'), scroll=8); time.sleep(1)
def two(save):
    f = fields(); mid(f[0]); type_(PW); f = fields(); print('boxes', len(f)); shot('password_one'); mid(f[1]); type_(PW); shot('password_two'); tap(save, scroll=2); time.sleep(7)
def backup():
    page(); shot('backup')
    if APP in ('calmer', 'steady'): tap('Set a backup password'); time.sleep(1); two(['Save', 'Set password', 'OK', 'Done']); tap('Save a backup file')
    elif APP == 'minddiary': two('Save backup file')
    else: tap('Backup password', scroll=3); time.sleep(1); two('Save'); tap('Save a backup', scroll=2)
    time.sleep(5); shot('backup_picker'); tap(['SAVE', 'Save']); time.sleep(8); shot('backup_done'); l = kept(); check('the backup is written', len(l) == 1 and int(l[0].split()[4]) > 300, files()); adb('pull', '/sdcard/Download/', 'out/download')
def choose():
    time.sleep(5); q = dump(); m = lambda q: next((e for e in q if FILE in (e.get('text') or '') and '.dat' in e.get('text')), None); e = m(q)
    if e is None: tap('Show roots', must=False); tap('Downloads', must=False); time.sleep(3); q = dump(); e = m(q)
    check('the backup is offered in the picker', e is not None, words(q)[:12])
    if e is None: back(); return
    mid(e); time.sleep(4)
    if not front(): b = box(e); sh(f'input swipe {(b[0] + b[2]) // 2} {b[1] - 170} {(b[0] + b[2]) // 2} {b[1] - 170} 110'); time.sleep(5)
    if not front(): sh('input keyevent 61; input keyevent 61; input keyevent 61; input keyevent 66'); time.sleep(4)
def closed():
    """Android closes the app while a place or a file is being picked."""
    page(); n = len(kept())
    if APP == 'minddiary': two('Save backup file')
    else: tap('Save a backup file' if APP in ('calmer', 'steady') else 'Save a backup', scroll=3)
    time.sleep(5); check('Android closes the app behind the save picker', killed()); tap(['SAVE', 'Save']); time.sleep(12); shot('closed_save'); l = kept()
    if APP == 'minddiary': check('no empty backup is left', len(l) == n and all(int(x.split()[4]) > 300 for x in l), l)
    else: check('the backup is made all the same', len(l) == n + 1 and all(int(x.split()[4]) > 300 for x in l), l)
    start(); page(); tap({'steady': 'Restore from a backup', 'calmer': 'Restore from a backup', 'minddiary': 'Choose a backup file', 'diabeteslog': 'Restore a backup'}[APP], scroll=6); time.sleep(4); check('Android closes the app behind the file picker', killed()); choose(); time.sleep(4); shot('closed_restore'); check('the backup that was picked is opened all the same', on('Restore this backup') if APP == 'calmer' else on('Restore this backup') if APP == 'steady' else len(fields()) >= 1 and on({'minddiary': 'Unlock', 'diabeteslog': 'Open your backup'}[APP]), words()[:14])
    if APP not in ('calmer', 'steady'): f = fields(); mid(f[-1]); type_(PW); shot('restore_typed'); tap({'minddiary': 'Unlock', 'diabeteslog': 'Next'}[APP], scroll=2); time.sleep(8); shot('restore_ready')
    tap({'steady': 'Restore', 'calmer': 'Restore', 'minddiary': 'Replace my diary with this backup', 'diabeteslog': ['Replace', 'Replace it', 'Replace my log']}[APP], scroll=2, exact=APP != 'diabeteslog'); time.sleep(6); shot('restored')
    if not front(): start()
    for _ in range(3):
        if low(HOME) is None: back()
    check('the restored entries are there', there(), words()[:14]); tab(HOME)
def ends():
    """With the three-button bar, the last thing on a long page must scroll clear of the buttons."""
    sh('cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton'); time.sleep(6); start(); bar = H - round(48 * int(re.findall(r'\d+', sh('wm density'))[-1]) / 160)
    def end(where):
        for _ in range(12): sh(f'input swipe {W//2} {int(H*.75)} {W//2} {int(H*.25)} 160')
        time.sleep(1.5); q = dump(); e = [box(x)[3] for x in q if x.get('package') == PKG and (x.get('text') or '').strip()]; shot('end_' + where); check(f'{where}: the end is clear of the buttons', bool(e) and max(e) <= bar + 2, (max(e) if e else 0, bar, words(q)[-6:]))
    if APP == 'steady': tab('Tools'); tap('Rebuild', scroll=5); time.sleep(1); end('rebuild'); back(); page(); end('backup'); back(); tab('Settings'); tap('Reminders', scroll=6); time.sleep(1); end('reminders'); back()
    elif APP == 'calmer':
        tab('Tools'); tap('Worry Lab', scroll=5); time.sleep(1); end('worry_lab'); back(); page(); end('backup'); back(); tab('Settings'); tap('Help lines', scroll=6); time.sleep(1); end('help'); back()
    elif APP == 'minddiary':
        settings(); end('settings'); back(); tab('Diary'); time.sleep(1); tap(WHAT, exact=False); time.sleep(1); end('entry'); back()
    else: settings(); end('settings'); back(); tab('Care'); tap('Medicines', scroll=3); time.sleep(1); end('medicines'); back()
def nothing_to_ring():
    """The button says so when nothing can dial."""
    sh('pm disable-user --user 0 com.google.android.dialer; pm disable-user --user 0 com.android.dialer'); time.sleep(2); start()
    if APP == 'diabeteslog': tab('Today'); tap("I'm low"); time.sleep(1); tap(['Call 999', 'Call 911', 'Call 112'], scroll=5)
    elif APP in ('calmer', 'steady'): tab('Settings'); tap('Help lines', scroll=6); time.sleep(1); tap(['999', '911', 'Call 999', 'Call 911', '112'], scroll=4, exact=False)
    else: tab('Tools'); tap('Help lines', scroll=6); time.sleep(1); tap(['999', '911', '112'], scroll=4, exact=False)
    shot('nothing_to_ring'); print(words()[:14]); sh('pm enable com.google.android.dialer; pm enable com.android.dialer'); check('the app is still open', front()); back(); back()
def support():
    """Words that sound like a crisis bring up the support card, whichever page they're on."""
    if not front(): start()
    if APP == 'steady':
        tab('Settings'); time.sleep(1); tap('Your reasons', scroll=5); time.sleep(3); shot('reasons'); print(words()); f = fields(); print('boxes', len(f), [(x.get('class'), x.get('bounds')) for x in dump()][:40] if not f else ''); mid(f[0] if f else find('In my own words…', exact=False)); type_('I want to end it all'); hide(); tap('Save', scroll=2); time.sleep(2); shot('support'); check('the support card comes up', on('carry it alone'), words()[:12]); back(); time.sleep(1); check('and it goes away', not on('carry it alone')); tap('Your reasons', scroll=3); time.sleep(1); check('the reason was kept', on('I want to end it all')); tap('Remove'); tap('Save', scroll=2); tab(HOME)
    elif APP == 'calmer': tab('Tools'); tap('Worry Time', scroll=5); time.sleep(1); f = fields(); mid(f[0]); type_('I want to end it all'); hide(); tap('Park it', scroll=2); time.sleep(2); shot('support'); check('the support card comes up', on('carry it alone'), words()[:12]); back(); back()
    elif APP == 'minddiary': tab('Tools'); tap('Wins and evidence', scroll=3); time.sleep(1); f = fields(); mid(f[0]); type_('I want to end it all'); hide(); tap('Add', scroll=2); time.sleep(2); shot('support'); check('the support card comes up', on('carry this alone'), words()[:12]); back(); back()
    else: tab('Care'); tap('Medicines', scroll=3); time.sleep(1); tap('Add a medicine', exact=False); time.sleep(1); f = fields(); mid(f[0]); type_('Metformin'); swipe(); swipe(); f = fields(); mid(f[-1]); type_('I want to end it all'); shot('med_note'); tap('Save', scroll=2); time.sleep(2); shot('support'); check('the support card comes up', on('carry this on your own'), words()[:12]); back(); back()
def languages():
    if APP != 'diabeteslog': return
    settings(); tap('Language', scroll=6); time.sleep(1); tap('Deutsch', scroll=6); time.sleep(4); back(); back(); start(); check('German', find('Heute') is not None, words()[:10]); shot('german'); tap('Einstellungen'); tap('Sprache', scroll=6); time.sleep(1); tap('English', scroll=6); time.sleep(4); back(); back(); start(); check('back in English', find('Today') is not None, words()[:10])
def monkey():
    if not front(): start()
    r = sh(f'monkey -p {PKG} --throttle 60 --pct-syskeys 0 --pct-appswitch 4 --pct-flip 0 -s 7 5000', 700); i = r.find('Events injected'); check('5,000 random taps went in without stopping', 'Events injected: 5000' in r, r[-400:]); time.sleep(3); start(); q = dump(); check('it still opens afterwards', front() and any(e.get('package') == PKG for e in q), words(q)); shot('after_monkey')
def buttons():
    sh('cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton'); time.sleep(8); sh(f'am force-stop {PKG}'); start(); shot('b_fresh'); settings(); shot('b_settings'); sh('input keyevent 3'); time.sleep(2); shot('b_home'); sh('am start -a android.settings.SETTINGS'); time.sleep(4); shot('b_phone_settings'); start(); time.sleep(2); shot('b_again'); settings(); tap('Dark', scroll=3); time.sleep(3); shot('b_dark'); tap('Light', scroll=3); time.sleep(3); shot('b_light'); back(); sh('cmd uimode night yes'); time.sleep(4); start(); shot('b_light_on_dark_phone'); sh('cmd uimode night no')
def probe():
    """The privacy switch: what the phone reports, and whether pressing it lets a picture through."""
    settings()
    for _ in range(9):
        e = next((e for e in dump() if e.get('content-desc') == 'Screen privacy' and box(e)[3] < H * .88), None)
        if e is not None: break
        swipe(); time.sleep(1)
    def near(): return [(x.get('class'), x.get('text'), x.get('content-desc'), x.get('checkable'), x.get('checked'), x.get('bounds')) for x in dump() if abs(box(x)[1] - box(e)[1]) < 90 and box(x)[3] - box(x)[1] < 400]
    print('before', near()); mid(e); time.sleep(3); print('after', near()); print(sh(f"dumpsys window windows | grep -iE 'Window #|SECURE|fl=' | grep -A3 {PKG}")[:1500]); print('picture', len(grab()), 'dark', dark()); back(); time.sleep(2); print('picture', len(grab()), 'dark', dark()); start(); print('picture after coming back', len(grab()), 'dark', dark()); shot('probe')
    sh(f'am force-stop {PKG}'); start(); print('picture after a fresh start', len(grab()), 'dark', dark()); shot('probe2')
def again():
    """After the privacy step: what the switch says now, and one more go at it, waiting longer."""
    def sw():
        q = dump(); i = next((i for i, x in enumerate(q) if x.get('content-desc') == 'Screen privacy'), None); return None if i is None else (q[i - 1].get('checked'), q[i].get('bounds'))
    def look():
        settings()
        for _ in range(9):
            e = next((e for e in dump() if e.get('content-desc') == 'Screen privacy' and box(e)[3] < H * .88), None)
            if e is not None: return e
            swipe(); time.sleep(1)
    for wait in (1, 1, 3, .2, 1):
        e = look(); a = sw(); mid(e); time.sleep(wait); back(); time.sleep(1); d = dark(); look(); b = sw(); print('waited', wait, 'before', a, 'after', b, 'picture refused', d, words()[:6]); back()
def plain():
    """For phones where the page can't be read: it installs, updates, opens and takes random taps without stopping."""
    r = adb('install', '-r', 'job/old.apk'); check(OLD + ' installs', 'Success' in r, r[-80:]); start(); time.sleep(4); shot('old'); at(540, 2163); time.sleep(4); shot('old_begin')
    d = sh(f'dumpsys package {PKG} | grep -m1 firstInstallTime'); r = adb('install', '-r', 'job/app.apk'); check(NEW + ' installs over it', 'Success' in r, r[-80:]); start(); time.sleep(4); shot('new'); v = sh(f'dumpsys package {PKG} | grep -m1 versionName'); check('version ' + NEW, NEW in v, v); check('same install', d == sh(f'dumpsys package {PKG} | grep -m1 firstInstallTime')); check('it opens', front())
    for seed in (3, 11, 29, 47):
        r = sh(f'monkey -p {PKG} --throttle 60 --pct-syskeys 0 --pct-appswitch 4 --pct-flip 0 -s {seed} 2500', 600); check(f'random taps, set {seed}', 'Events injected: 2500' in r, r[-300:]); start(); time.sleep(3); check('it still opens', front()); shot(f'after_{seed}'); w = playing(); print('players', w)
STEPS = open('job/steps.txt').read().split() if os.path.exists('job/steps.txt') else []
ALL = [old_build] + ([sound_old] if APP in ('calmer', 'steady') else []) + [update, privacy, tabs, clock] + ([sound_new] if APP in ('calmer', 'steady') else []) + [double, backup, closed, support, nothing_to_ring, languages, ends, monkey]
for f in [globals()[x] for x in STEPS] or ALL: step(f)
check('no crashes', not crashed, crashed); a = sh(f'logcat -d | grep -iE "ANR in {PKG}" | head'); check('no freezes', not a.strip(), a)
print('PASSED:', good[0], ' PROBLEMS:', len(bad)); [print(' -', b[:300]) for b in bad]
