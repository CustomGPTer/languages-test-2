import sys, time, os, subprocess
sys.path.insert(0, '.')
import ui
from ui import adb, tap, shot, text, nodes
API, PKG, OUT = os.environ['API'], os.environ['PKG'], os.environ['OUT']
W = time.sleep
def s(n): shot(f'{n}-{API}'); text(f'{n}-{API}'); print('SHOT', n, flush=True)
def go(t=9): adb('shell', 'monkey', '-p', PKG, '-c', 'android.intent.category.LAUNCHER', '1'); W(t)
def back(): adb('shell', 'input', 'keyevent', '4'); W(2)
def typ(t): adb('shell', 'input', 'text', t); W(1.5)
def stop(): adb('shell', 'am', 'force-stop', PKG); W(1)
def up():
    for i in range(6): ui.scroll(True)
def switch(row):
    'taps the switch on the right of a settings row'
    for i in range(8):
        n = [b for t, b in nodes() if t == row]
        if n and n[0][3] < 2000: b = n[0]; adb('shell', 'input', 'tap', '930', str((b[1] + b[3]) // 2)); W(2); return
        ui.scroll()
    print('NO ROW', row)
def files(n):
    o = adb('shell', f'cat /data/data/{PKG}/shared_prefs/garble_settings.xml; dumpsys package {PKG} | grep -E "versionName|versionCode" | head -2; cd /data/data/{PKG}/no_backup && for f in $(find . -type f | sort); do md5sum $f; done')
    open(f'{OUT}/files-{n}-{API}.txt', 'w').write(o)
def unlock(label, button): tap(label); typ('correcthorsebattery'); tap(button); W(14)
print(adb('install', '-r', 'old.apk')); go(12)
tap('Get started'); W(2); tap('Master password'); typ('correcthorsebattery'); tap('Type it again'); typ('correcthorsebattery'); tap('Create vault'); W(16)
tap('Settings'); switch('Block screenshots'); s('01-old-settings')
tap('Auto-lock'); tap('After 5 minutes'); W(1)
tap('Decoy PIN'); tap('PIN or password'); typ('1234'); tap('Type it again'); typ('1234'); tap('Save'); W(8)
tap('Light'); tap('Words', True); W(1); up(); s('02-old-settings-light')
tap('Contacts'); tap('Try a practice chat'); W(3); tap('Message'); typ('Hello'); tap('Encrypt'); W(3); s('03-old-practice')
tap('Copy their reply'); tap('Paste their reply'); W(3); s('04-old-reply')
tap('Message'); typ('Second'); tap('Encrypt'); W(3); tap('Copy their reply'); W(1); s('05-old-second'); back(); back()
tap('New group'); W(2); tap('Name'); typ('Weekend'); tap('Create group'); W(3); back(); W(1)
tap('Chats'); W(2); s('06-old-chats'); files('old'); stop()
print(adb('install', '-r', 'app.apk')); files('installed'); go(12); s('10-new-lock')
unlock('Master password', 'Unlock'); s('11-new-chats'); tap('Settings'); W(2); s('12-new-settings')
tap('Language'); W(2); s('13-language-list'); tap('Deutsch'); W(5); s('14-de-settings')
tap('Chats'); W(2); s('15-de-chats'); tap('Partner zum'); W(3); tap('Antwort einfügen'); W(4); s('16-de-old-garble-opened'); back(); W(1)
tap('Kontakte'); W(2); s('17-de-contacts')
tap('Optionen'); W(2); tap('Jetzt sperren'); W(3); s('18-de-lock')
tap('Master-Passwort'); typ('1234'); tap('Entsperren'); W(14); s('19-de-decoy')
tap('Optionen'); W(2); tap('Jetzt sperren'); W(3); unlock('Master-Passwort', 'Entsperren'); s('20-de-back')
tap('Optionen'); W(2); tap('Sprache'); W(2); tap('हिन्दी'); W(5); s('21-hi-settings'); files('hi'); stop(); go(12); s('22-hi-restart-lock')
unlock('मास्टर पासवर्ड', 'अनलॉक करें'); s('23-hi-chats'); tap('सेटिंग्स'); W(2); tap('भाषा'); W(2); tap('अपने-आप'); W(5); s('24-automatic'); tap('Chats'); W(2); s('25-automatic-chats'); files('after')
if int(API) >= 33:
    adb('shell', 'cmd', 'locale', 'set-app-locales', PKG, '--locales', 'ru-RU'); W(4); stop(); go(12); s('26-android-ru'); adb('shell', 'cmd', 'locale', 'set-app-locales', PKG, '--locales', ''); W(2)

def flow(p, apk):
    'the same English walk on a fresh copy of the old and the new app, for comparing the pictures'
    adb('uninstall', PKG); print(adb('install', apk))
    adb('shell', f"""d=/data/data/{PKG}; mkdir -p $d/shared_prefs; printf '%s' '<?xml version="1.0" encoding="utf-8" standalone="yes" ?><map><boolean name="screenshots" value="true" /><boolean name="opening" value="false" /></map>' > $d/shared_prefs/garble_settings.xml; u=$(stat -c %u $d); chown -R $u:$u $d/shared_prefs; chmod 771 $d/shared_prefs; chmod 660 $d/shared_prefs/garble_settings.xml; restorecon -R $d""")
    n = [0]
    def c(name): n[0] += 1; W(1); shot(f'{p}-{n[0]:02d}-{name}'); print('SHOT', p, name, flush=True)
    def ends():
        for i in range(9): adb('shell', 'input', 'swipe', '540', '1700', '540', '500', '120')
        W(2)
    go(10); c('welcome'); ends(); c('welcome-end'); tap('Get started'); W(2); c('password'); tap('Master password'); typ('correcthorsebattery'); tap('Type it again'); typ('correct'); c('mismatch'); typ('horsebattery'); W(1); c('strong')
    tap('Create vault'); W(16); c('chats'); tap('Encrypt'); W(2); c('encrypt'); ends(); c('encrypt-end'); tap('Decrypt'); W(2); c('decrypt'); ends(); c('decrypt-end'); tap('Contacts'); W(2); c('contacts'); ends(); c('contacts-end')
    tap('Settings'); W(2); c('settings'); adb('shell', 'input', 'swipe', '540', '1700', '540', '900', '1500'); W(2); c('settings-2'); ends(); c('settings-end'); up()
    tap('Change master password'); c('dialog-password'); tap('Cancel'); tap('Auto-lock'); c('dialog-autolock'); tap('Close'); tap('Decoy PIN'); c('dialog-decoy'); tap('PIN or password'); typ('1234'); tap('Type it again'); typ('1234'); tap('Save'); W(8)
    tap('Wipe PIN'); c('dialog-wipe'); tap('PIN or password'); typ('1234'); tap('Type it again'); typ('1234'); tap('Save'); W(8); c('dialog-taken'); tap('Cancel'); tap('Decoy PIN'); c('dialog-decoyoff'); tap('Cancel')
    tap('Create encrypted backup'); c('dialog-backup'); tap('Cancel'); ends(); tap('Erase everything'); c('dialog-erase'); tap('Cancel'); up()
    tap('Contacts'); W(2); ends(); tap('Try a practice chat'); W(3); c('practice'); tap('Options, photos'); W(2); c('options'); tap('Close options'); tap('Message'); typ('Hello'); tap('Encrypt'); W(8); c('replied'); tap('Copy their reply'); tap('Paste their reply'); W(8); c('reply')
    tap('More'); W(1); c('menu'); tap('Contact info'); W(2); c('person'); ends(); c('person-end'); tap('Delete contact'); c('dialog-delete'); tap('Cancel'); back(); W(1); tap('Settings'); W(1); tap('Lock now'); W(3); c('lock')
    tap('Master password'); typ('wrongpass'); tap('Unlock'); W(14); c('lock-wrong')
if int(API) >= 34: flow('old', 'old.apk'); flow('new', 'app.apk')
