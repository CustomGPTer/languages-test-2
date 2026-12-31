import sys, time, os, subprocess, json, hashlib
sys.path.insert(0, '.')
import ui
from ui import adb, tap, shot, text, nodes
API, PKG, OUT = os.environ['API'], os.environ['PKG'], os.environ['OUT']
LW = json.load(open('words.json')); W = time.sleep
def s(n): shot(f'{n}-{API}'); text(f'{n}-{API}'); print('SHOT', n, flush=True)
def go(t=9): adb('shell', 'monkey', '-p', PKG, '-c', 'android.intent.category.LAUNCHER', '1'); W(t)
def back(): adb('shell', 'input', 'keyevent', '4'); W(1.5)
def typ(t): adb('shell', 'input', 'text', t); W(1.5)
def stop(): adb('shell', 'am', 'force-stop', PKG); W(1)
def up():
    for i in range(6): ui.scroll(True)
def md5(p): return (adb('shell', f'md5sum "{p}"').split() or ['none'])[0]
def note(t): print(t, flush=True); open(f'{OUT}/results-{API}.txt', 'a').write(t + '\n')
def prefs(n): open(f'{OUT}/prefs-{n}-{API}.txt', 'w').write(adb('shell', f'cat /data/data/{PKG}/shared_prefs/retag.xml; dumpsys package {PKG} | grep -E "versionName|versionCode" | head -2; cat /data/data/{PKG}/no_backup/retag-undo/journal.json'))
def access(): adb('shell', 'appops', 'set', '--uid', PKG, 'MANAGE_EXTERNAL_STORAGE', 'allow'); W(1)
adb('root'); W(3); T = '/sdcard/Pictures/Trip'; adb('shell', 'mkdir', '-p', T)
for f in ('Harbour.jpg', 'Bridge.jpg'): adb('push', f, f'{T}/{f}'); adb('shell', 'am', 'broadcast', '-a', 'android.intent.action.MEDIA_SCANNER_SCAN_FILE', '-d', f'file://{T}/{f}')
W(3); start = md5(f'{T}/Harbour.jpg'); en = LW['en']
print(adb('install', '-r', 'old.apk')); access(); go(10)
tap('Settings'); tap('Always dark'); tap('Overwrite originals by default'); s('01-old-settings'); tap('Start with: Location only'); s('02-old-settings-2'); back(); W(1)
tap('Photos'); W(2); tap('Trip'); W(3); tap('Harbour.jpg'); W(4); tap('Flash'); tap('Fired'); W(1); tap('More'); tap('Shift all dates…'); tap('Days'); typ('1'); tap('OK'); W(1)
tap('More'); tap('Save changes as a template…'); W(1); typ('Mine'); tap('OK'); W(1); s('03-old-editor'); tap('Save'); W(1); s('04-old-save'); tap('Save', True); W(5); s('05-old-saved'); tap('Done'); W(2)
changed = md5(f'{T}/Harbour.jpg'); note(f'old app saved over the photo: {"yes" if changed != start else "NO"}'); prefs('old'); stop()
print(adb('install', '-r', 'app.apk')); access(); go(10); s('10-new-home'); prefs('installed')
tap(en['settings_button']); W(1); s('11-new-settings'); tap(en['language']); W(1); s('12-language-list'); tap('Deutsch'); W(5); s('13-de-settings')
w = LW['de']; tap(w['start_with'].replace('%1$s', w['location_only'])); s('14-de-settings-2'); back(); W(2); s('15-de-home'); tap(w['tools']); W(1); s('16-de-tools'); tap(w['templates_presets_and_places']); W(1); s('17-de-templates'); back(); W(1)
ui.scroll(); s('18-de-undo-label'); back(); W(1); tap(w['undo_button']); W(1); s('19-de-undo-ask'); tap(w['undo']); W(5); s('20-de-undone'); tap(w['done']); W(1)
note(f'undo from the old app put the photo back in German: {"yes, same bytes" if md5(f"{T}/Harbour.jpg") == start else "NO"}')
def work(l):
    'the same template saved as a copy, and the same three exports, in one language: the files must be the same in all'
    w = LW[l]; adb('shell', f'rm -rf /sdcard/Pictures/Retag /data/data/{PKG}/cache/shared'); stop(); go(9)
    tap(w['photos']); W(2); tap('Trip'); W(3); tap('Bridge.jpg'); W(4); tap(w['see_everything']); W(2); s(f'30-{l}-everything')
    for k in ('export_as_plain_text', 'export_as_spreadsheet_csv', 'export_as_json'): tap(w['export']); W(1); tap(w[k]); W(4); back(); W(1)
    tap(w['back']); W(1); tap(w['more']); W(1); tap(w['use_a_template']); W(1); tap('Mine'); W(3); up(); s(f'31-{l}-changed'); tap(w['save']); W(1); tap(w['overwrite_the_original']); s(f'32-{l}-save'); tap(w['save'], True); W(5); s(f'33-{l}-saved'); tap(w['done']); W(2)
    o = {}
    for f in adb('shell', f'find /sdcard/Pictures/Retag /data/data/{PKG}/cache/shared -type f').split('\n'):
        if f.strip(): o[f.strip().split('/')[-1]] = md5(f.strip())
    note(f'{l}: ' + ' '.join(f'{a}={b}' for a, b in sorted(o.items()))); return o
def lang(l, name):
    stop(); go(9); cur = lang.now; tap(LW[cur]['settings_button']); W(1); tap(LW[cur]['language']); W(1); tap(name); W(5); lang.now = l; s(f'25-{l}-settings')
lang.now = 'de'; res = {'de': work('de')}
lang('hi', 'हिन्दी'); res['hi'] = work('hi'); lang('zh', '简体中文'); res['zh'] = work('zh')
lang('en', LW['zh']['language_automatic']); s('40-automatic'); res['en'] = work('en')
note('files the same in every language: ' + ('YES' if len(res['en']) >= 4 and all(v == res['en'] for v in res.values()) else 'NO')); prefs('end')
if int(API) >= 33:
    adb('shell', 'cmd', 'locale', 'set-app-locales', PKG, '--locales', 'ru-RU'); W(3); stop(); go(10); s('41-android-ru'); adb('shell', 'cmd', 'locale', 'set-app-locales', PKG, '--locales', ''); W(2); go(8); s('42-back-to-english')
