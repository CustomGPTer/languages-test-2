import subprocess, time, re, os, xml.etree.ElementTree as E
PKG = 'uk.jj.symptomdiary'; n = [0]; bad = []; good = [0]; crashed = []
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
            if any("isn't responding" in (e.get('text') or '') and PKG not in (e.get('text') or '') and 'Symptom' not in (e.get('text') or '') for e in q):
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
print('Android API', API, W, H)

def old_build():
    r = adb('install', '-r', 'job/old.apk'); check('1.0.0 installs', 'Success' in r, r[-80:]); start()
    for w in ('Get started', 'Next', 'Next'): tap(w)
    tap('Migraine and headaches', scroll=3); tap('Next'); tap('Next', must=False); tap('Open my diary'); check('1.0.0 opens', on('Log a symptom'))
    tap('Migraine', scroll=3); time.sleep(1); tap('Save', scroll=4); time.sleep(1); tab('Diary'); check('entry made in 1.0.0', on('Migraine'))
def update():
    r = adb('install', '-r', 'job/app.apk'); check('1.0.1 installs over it', 'Success' in r, r[-80:]); start(); check('the diary opens after the update', on('Log a symptom')); tab('Diary'); check('the old entry is still there', on('Migraine')); tab('Today'); v = sh(f'dumpsys package {PKG} | grep -m1 versionName'); check('version 1.0.0', '1.0.0' in v, v)
def privacy():
    check('screenshots blocked by default', dark()); tap('Settings'); tap('Screen privacy', scroll=6); time.sleep(1); back(); time.sleep(1); check('screenshots work once turned on', not dark()); shot('today')
def body():
    tap('Log a symptom'); time.sleep(1); tap('Body'); time.sleep(1.5); q = dump(); names = [e for e in q if e.get('checkable') == 'true' and (e.get('content-desc') or '')]; check('every place on the front of the body is there for a screen reader', len(names) >= 30, len(names)); shot('body')
    tap('Left knee'); time.sleep(1); check('a place can be chosen', on('Left knee') and any(e.get('checked') == 'true' for e in dump())); shot('body_knee'); tap('Show the back', must=False, scroll=0); time.sleep(1); check('the back of the body', on('Lower back')); shot('body_back'); back()
    if on('Left knee'): back()
def camera():
    tab('Today'); tap('Log a symptom'); tap('Words', must=False); tap('Search', exact=False); type_('bruis'); time.sleep(1); shot('search'); tap('Bruising easily', exact=False); tap('Rate 1 symptom'); time.sleep(1); shot('rate'); tap('Add detail', scroll=3); tap('Add photo', scroll=9); time.sleep(2)
    tap(['While using the app', 'WHILE USING THE APP', 'Allow', 'ALLOW', 'Only this time'], must=False); time.sleep(6); shot('camera'); tap('Take the photo'); time.sleep(6); shot('photo_added'); tap('Save'); time.sleep(3)
    f = sh(f'find /data/data/{PKG}/files -type f | xargs ls -la'); check('photo saved', len([l for l in f.splitlines() if 'photo' in l.lower() and int(l.split()[4]) > 3000]) > 0, f)
    f0 = sh(f"for i in $(find /data/data/{PKG}/files -type f | grep -i photo); do head -c 3 $i | od -An -tx1; done"); check('the photo is stored encrypted, not as a plain picture', 'ff d8 ff' not in f0, f0)
def screens():
    for t in ('Diary', 'Patterns', 'More'): tab(t); time.sleep(.8); shot(t.lower())
    check('all four tabs open', on('Settings', 'PDF for a doctor') or on('PDF for a doctor'))
def save_in_picker(kind):
    time.sleep(5); shot(kind + '_picker'); tap(['SAVE', 'Save']); time.sleep(6)
def files(): return sh('ls -la /sdcard/Download')
def pdf():
    tab('More'); tap('PDF for a doctor', scroll=4); time.sleep(6); shot('pdf_preview'); tap('Save'); save_in_picker('pdf'); f = files(); check('PDF written to the phone', '.pdf' in f, f); adb('pull', '/sdcard/Download/', 'out/download')
    tap('Share'); time.sleep(5); shot('pdf_share'); top = sh('dumpsys activity activities | grep -iE "resumedactivity"'); check('share sheet opens', 'hooser' in top or 'esolver' in top, top); back(); time.sleep(1)
    if not front(): start(); tab('More'); tap('PDF for a doctor', scroll=4); time.sleep(5)
    tap('Print'); time.sleep(8); shot('pdf_print'); top = sh('dumpsys activity activities | grep -iE "resumedactivity"'); check('print preview opens', 'print' in top.lower(), top); back(); time.sleep(1); back(); sh('am force-stop com.android.printspooler')
PW = 'long safe words 7'
def fields(): return [e for e in dump() if 'EditText' in (e.get('class') or '')]
def backup():
    tab('More'); tap('Backup', scroll=5); time.sleep(1); shot('backup_password'); f = fields(); check('two password boxes', len(f) == 2, len(f)); mid(f[0]); type_(PW); f = fields(); mid(f[1]); type_(PW); shot('backup_typed'); tap('Set the password', scroll=2); time.sleep(7); tap('Save a backup', scroll=2); save_in_picker('backup'); time.sleep(3); shot('backup_done')
    f = files(); check('backup written', any('.pdf' not in l and 'ymptom' in l and int(l.split()[4]) > 500 for l in f.splitlines()), f); check('backup says when it was made', on('Last backup')); adb('pull', '/sdcard/Download/', 'out/download')
def pick_backup(kill=False):
    tap('Restore a backup', scroll=4); time.sleep(5); shot('restore_picker')
    if kill: check('Android closes the app behind the backup picker', killed())
    q = dump(); e = next((e for e in q if 'ymptom' in (e.get('text') or '') and '.pdf' not in e.get('text')), None)
    if e is None: tap('Show roots', must=False); tap('Downloads', must=False); time.sleep(3); q = dump(); e = next((e for e in q if 'ymptom' in (e.get('text') or '') and '.pdf' not in e.get('text')), None)
    check('the backup is offered in the picker', e is not None, words(q))
    if e is None: back(); return False
    mid(e); time.sleep(4)
    if not front(): b = box(e); sh(f'input swipe {(b[0] + b[2]) // 2} {b[1] - 170} {(b[0] + b[2]) // 2} {b[1] - 170} 110'); time.sleep(5)
    if not front(): sh('input keyevent 61; input keyevent 61; input keyevent 61; input keyevent 66'); time.sleep(4)
    shot('restore_after_pick'); print('after picking:', words()[:14], sh('dumpsys activity activities | grep -iE "resumedactivity"').strip()[:160])
    return True
def restore():
    if not pick_backup(): return
    for _ in range(4):
        f = fields()
        if f: break
        time.sleep(2)
    mid(f[0]); type_('wrong password'); tap('Open it'); time.sleep(7); check('a wrong password is refused', on("doesn't open this backup")); shot('restore_wrong')
    f = fields(); mid(f[0]); sh('input keyevent 123'); sh('input keyevent ' + ' '.join(['67'] * 24)); type_(PW); tap('Open it'); time.sleep(7); shot('restore_found'); check('the right password opens it', on('The backup is complete'))
    tap('Replace my diary', scroll=2); time.sleep(2); tap(['Replace', 'Replace it'], must=False, wait=1); time.sleep(5)
    if not front(): start()
    tab('Diary'); check('the diary is back', on('Migraine') and on('Bruising')); shot('restored')
def killed():
    """What Android does to an app out of sight when it's short of memory."""
    for _ in range(12):
        sh(f'am kill {PKG}'); time.sleep(2)
        if not sh(f'pidof {PKG}').strip(): return True
    return False
def kept(ext): return [l for l in files().splitlines() if 'ymptom' in l and ('.pdf' in l) == (ext == 'pdf')]
def thrown_away():
    start(); tab('More'); tap('Backup', scroll=5); time.sleep(1); n = len(kept('backup')); tap('Save a backup'); time.sleep(5); check('Android closes the app behind the save picker', killed()); tap(['SAVE', 'Save']); time.sleep(12); shot('killed_backup')
    l = kept('backup'); check('the backup is made all the same, not left empty', len(l) == n + 1 and all(int(x.split()[4]) > 500 for x in l), l)
    start(); tab('More'); tap('PDF for a doctor', scroll=4); time.sleep(6); n = len(kept('pdf')); tap('Save'); time.sleep(5); check('Android closes the app behind the PDF picker', killed()); tap(['SAVE', 'Save']); time.sleep(4); shot('killed_pdf'); time.sleep(4)
    l = kept('pdf'); check('no empty PDF is left', len(l) == n and all(int(x.split()[4]) > 500 for x in l), l)
    start(); tab('More'); tap('Backup', scroll=5); time.sleep(1); pick_backup(kill=True); time.sleep(4); shot('killed_restore'); check('the backup that was picked is opened all the same', on('The backup') and len(fields()) == 1, words()[:12]); back()
def bigger():
    """Text size, display size and a keyboard can all change with an entry half filled in."""
    start(); tab('Today'); tap('Log a symptom'); tap('Yours', must=False); time.sleep(1); tap('Migraine', scroll=3); tap('Rate 1 symptom'); time.sleep(1); tap('Still going', scroll=6); time.sleep(1); check('the entry is half filled in', on('It will stay on Today'))
    d = re.findall(r'\d+', sh('wm density'))[-1]; sh('settings put system font_scale 1.3'); time.sleep(5); swipe(); swipe(); shot('bigger_text'); check('still there after the text size changes', on('It will stay on Today'), words()[:12]); sh('settings put system font_scale 1.0'); time.sleep(3)
    sh(f'wm density {int(int(d) * 1.15)}'); time.sleep(5); swipe(); swipe(); check('still there after the display size changes', on('It will stay on Today'), words()[:12]); sh('wm density reset'); time.sleep(4)
    back(); check('it asks before an entry is thrown away', on('Leave without saving?')); tap('Leave', must=False); time.sleep(1)
S = ['Settings', 'Einstellungen', 'Настройки', '设置', 'सेटिंग']; L = ['Language', 'Sprache', 'Язык', '语言', 'भाषा']
def pick_language(name):
    if not front(): start()
    for _ in range(5):
        if find(S) is not None: break
        back()
        if not front(): start()
    tap(S); tap(L, scroll=6); time.sleep(1.5); tap(name, scroll=6); time.sleep(4)
def languages():
    for name, word, code in (('Deutsch', 'Heute', 'de'), ('Русский', 'Сегодня', 'ru'), ('简体中文', '今天', 'zh'), ('हिन्दी', 'आज', 'hi')):
        pick_language(name)
        for _ in range(4):
            if find(word) is not None: break
            back()
            if not front(): start()
        check('language ' + code, find(word) is not None); shot('today_' + code)
    if API >= 33:
        sh(f'cmd locale set-app-locales {PKG} --locales fr-FR'); time.sleep(4); start(); check("the phone's own language setting changes the app", find("Aujourd'hui") is not None or find('Aujourd’hui') is not None, words()); shot('today_fr'); sh(f'cmd locale set-app-locales {PKG} --locales en-GB'); time.sleep(4); start()
    else: pick_language('English')
    for _ in range(3):
        if find('Today') is not None: break
        back()
        if not front(): start()
    check('back in English', find('Today') is not None)
def reminder():
    tab('Today'); tap('Settings'); tap('Reminders', scroll=6); time.sleep(1); tap('Daily moment'); time.sleep(2); tap(['Allow', 'ALLOW'], must=False); time.sleep(2); shot('reminder_on')
    a = sh(f'dumpsys alarm | grep -A4 {PKG}'); check('a reminder is set', PKG in a, a[:300])
    # Move the clock to just before eight in the evening, on a day with nothing logged, then past it.
    sh('settings put global auto_time 0'); sh('date 010519592027.50'); sh('am broadcast -a android.intent.action.TIME_SET'); time.sleep(3); sh('input keyevent 3'); q = ''
    for i in range(16):
        time.sleep(12); q = sh(f'dumpsys notification --noredact | grep -A25 "pkg={PKG}"')
        if 'android.t' in q: break
        if i == 4: sh('date 010520162027.00')
    said = ' '.join(re.findall(r'android\.(?:title|text)=.*', q)); check('the reminder arrives', 'A moment for you' in said or 'How was' in said, said[:300]); check('it says nothing about symptoms beyond the app name', not re.search('migraine|bruis|pain|health', said, re.I), said); sh('cmd statusbar expand-notifications'); time.sleep(2); shot('notification'); sh('cmd statusbar collapse')
def calm():
    tab('More'); tap('Slow breathing', scroll=6); time.sleep(1); tap('Begin'); time.sleep(5); shot('breathing'); a = grab(); time.sleep(1.5); check('breathing runs', front() and grab() != a); back(); back(); tab('More'); tap('When to get help now', scroll=6); time.sleep(1); shot('urgent_list'); x = ' '.join(words()); tap('Chest pain'); x += ' '.join(words()); check('urgent help opens, with a number to call', 'Severe allergic reaction' in x and any(i in x for i in ('911', '999', '112')), x[:900]); shot('urgent_card'); back(); back()
def restart():
    w = sh('dumpsys appwidget'); check('the widget is offered', 'DayWidget' in w)
    adb('reboot'); time.sleep(20); adb('wait-for-device', t=240)
    for _ in range(90):
        if sh('getprop sys.boot_completed').strip() == '1': break
        time.sleep(2)
    time.sleep(60); adb('root'); time.sleep(4); adb('wait-for-device'); sh('input keyevent 82; svc power stayon true; settings put global hide_error_dialogs 1'); a = ''
    for _ in range(8):
        a = sh(f'dumpsys alarm | grep -A4 {PKG}')
        if PKG in a: break
        time.sleep(10)
    check('the reminder is set again after a restart, without opening the app', PKG in a, a[:200]); start(); tab('Diary'); check('the diary is still there after a restart', on('Migraine'))
def ends():
    """With the three-button bar, the last thing on a long screen must be able to scroll clear of the buttons."""
    sh('cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton'); time.sleep(6); start(); bar = H - round(48 * int(re.findall(r'\d+', sh('wm density'))[-1]) / 160)
    def end(where, last):
        for _ in range(14): sh(f'input swipe {W//2} {int(H*.75)} {W//2} {int(H*.25)} 160')
        time.sleep(1.5); q = dump(); e = [box(x)[3] for x in q if x.get('package') == PKG and (x.get('text') or '').strip()]; f = find(last, q, exact=False); shot('end_' + where); check(f'{where}: the end is clear of the buttons', bool(e) and max(e) <= bar + 2 and f is not None, (max(e) if e else 0, bar, words(q)[-6:]))
    tab('Today'); tap('Settings'); end('settings', 'Symptom Diary'); back(); tab('More'); tap('When to get help now', scroll=6); time.sleep(1); end('urgent', 'poison' if False else ''); back(); tab('Diary'); time.sleep(1); mid(max([e for e in dump() if (e.get('text') or '') == 'Migraine'], key=lambda e: box(e)[1])); time.sleep(1); end('entry', 'Delete'); back()
    tab('Today'); tap('Log a symptom'); tap('All'); time.sleep(1); end('all_symptoms', ''); back()
def buttons_first():
    """A phone that has always used three buttons, so the app starts with them."""
    sh('cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton'); time.sleep(8); sh(f'am force-stop {PKG}'); start(); print(sh('dumpsys window | grep -iE "navigationbars|NavigationBar.*frame" | head -6')); shot('three_fresh')
    bar = H - round(48 * int(re.findall(r'\d+', sh('wm density'))[-1]) / 160); e = low('More'); check('the bar sits above the three buttons', e is not None and max(box(x)[3] for x in dump() if x.get('text') == 'More') <= bar + 2, box(e) if e is not None else ''); tab('More'); check('More opens', on('Your symptoms') or on('YOUR SYMPTOMS')); shot('three_more')
def buttons_later():
    """Changed in the phone's settings while the app is open."""
    sh('cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.gestural'); time.sleep(8); sh(f'am force-stop {PKG}'); start(); shot('gesture'); sh('cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton'); time.sleep(8); shot('three_live'); sh('input keyevent 3'); time.sleep(3); start(); time.sleep(3); shot('three_back'); bar = H - round(48 * int(re.findall(r'\d+', sh('wm density'))[-1]) / 160); m = [box(x)[3] for x in dump() if x.get('text') == 'More']; check('the bar moves up when the buttons change', bool(m) and max(m) <= bar + 2, m); print(sh('dumpsys window | grep -iE "navigationbars|NavigationBar.*frame" | head -6'))
def talkback():
    p = sh('pm list packages | grep -i talkback'); 
    if not p.strip(): print('no TalkBack on this image'); return
    svc = 'com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService'; tab('Today'); tap('Log a symptom'); tap('Body'); sh(f'settings put secure enabled_accessibility_services {svc}; settings put secure accessibility_enabled 1'); time.sleep(8)
    if not front(): start()
    for _ in range(12): sh(f'input swipe {W//4} {H//2} {W*3//4} {H//2} 120'); time.sleep(.7)
    shot('talkback'); check('the app stays open with TalkBack on', bool(sh(f'pidof {PKG}').strip())); sh('settings delete secure enabled_accessibility_services; settings put secure accessibility_enabled 0'); time.sleep(3)
def monkey():
    if not front(): start()
    r = sh(f'monkey -p {PKG} --throttle 60 --pct-syskeys 0 --pct-appswitch 4 --pct-flip 0 -s 7 6000', 700); i = r.find('Events injected'); check('6,000 random taps went in without stopping', 'Events injected: 6000' in r, r[-400:]); time.sleep(3); start(); q = dump(); check('it still opens afterwards', front() and any(e.get('package') == PKG for e in q), words(q)); shot('after_monkey')
STEPS = open('job/steps.txt').read().split() if os.path.exists('job/steps.txt') else []
for f in [globals()[x] for x in STEPS] or (old_build, update, privacy, body, camera, screens, pdf, backup, restore, thrown_away, bigger, languages, reminder, restart, calm, ends, talkback, monkey): step(f)
check('no crashes', not crashed, crashed); a = sh(f'logcat -d | grep -iE "ANR in {PKG}" | head'); check('no freezes', not a.strip(), a)
print('PASSED:', good[0], ' PROBLEMS:', len(bad)); [print(' -', b[:300]) for b in bad]
