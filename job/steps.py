import sys, time, os, re
sys.path.insert(0, '.')
import ui
from ui import adb, tap, shot, nodes
PKG, OUT = os.environ['PKG'], os.environ['OUT']
W = time.sleep
def typ(t): adb('shell', 'input', 'text', t); W(1.5)
def back(): adb('shell', 'input', 'keyevent', '4'); W(2)
def switch(n):
    adb('shell', 'uiautomator', 'dump', '/sdcard/u.xml'); x = adb('exec-out', 'cat', '/sdcard/u.xml')
    b = [list(map(int, re.findall(r'\d+', re.search(r'bounds="([^"]*)"', m).group(1)))) for m in re.findall(r'<node [^>]*checkable="true"[^>]*>', x)]
    print('switches', b)
    if len(b) > n: adb('shell', 'input', 'tap', str((b[n][0] + b[n][2]) // 2), str((b[n][1] + b[n][3]) // 2)); W(2)
def size(w, h, rot=0): adb('shell', 'wm', 'size', f'{w*2}x{h*2}'); adb('shell', 'wm', 'density', '320'); W(4)
T = {'de': ("Los geht’s", 'Master-Passwort', 'Noch einmal eingeben', 'Tresor erstellen', 'Kontakte', 'Übungschat ausprobieren', 'Nachricht', 'Verschlüsseln', 'Mehr', 'Kontaktinfo', 'Chatverlauf behalten', 'Abbrechen', 'Neue Gruppe', 'Name', 'Gruppe erstellen', 'Optionen'),
 'fr': ('Commencer', 'Mot de passe principal', 'Saisissez-le encore', 'Créer le coffre', 'Contacts', 'Essayer une discussion d’essai', 'Message', 'Chiffrer', 'Plus', 'Infos du contact', 'Garder l’historique', 'Annuler', 'Nouveau groupe', 'Nom', 'Créer le groupe', 'Réglages'),
 'ru': ('Начать', 'Мастер-пароль', 'Введите ещё раз', 'Создать хранилище', 'Контакты', 'Попробовать чат для учёбы', 'Сообщение', 'Зашифровать', 'Ещё', 'О контакте', 'Хранить историю чата', 'Отмена', 'Новая группа', 'Имя', 'Создать группу', 'Настройки'),
 'es': ('Empezar', 'Contraseña maestra', 'Escríbela otra vez', 'Crear caja fuerte', 'Contactos', 'Probar un chat de práctica', 'Mensaje', 'Cifrar', 'Más', 'Info del contacto', 'Guardar historial del chat', 'Cancelar', 'Nuevo grupo', 'Nombre', 'Crear grupo', 'Ajustes')}
for l, t in T.items():
    size(360, 780); adb('shell', 'pm', 'clear', PKG)
    adb('shell', f"""d=/data/data/{PKG}; mkdir -p $d/shared_prefs; printf '%s' '<?xml version="1.0" encoding="utf-8" standalone="yes" ?><map><boolean name="screenshots" value="true" /><boolean name="opening" value="false" /><long name="autolock" value="900000" /><string name="app_language">{l}</string></map>' > $d/shared_prefs/garble_settings.xml; u=$(stat -c %u $d); chown -R $u:$u $d/shared_prefs; chmod 771 $d/shared_prefs; chmod 660 $d/shared_prefs/garble_settings.xml; restorecon -R $d""")
    adb('shell', 'monkey', '-p', PKG, '-c', 'android.intent.category.LAUNCHER', '1'); W(9)
    tap(t[0]); W(2); tap(t[1]); typ('correcthorsebattery'); tap(t[2]); typ('correcthorsebattery'); tap(t[3]); W(14)
    tap(t[4]); W(2); tap(t[5]); W(3); tap(t[6]); typ('Hello'); tap(t[7]); W(8); back(); back(); W(1)
    tap(t[12]); W(2); tap(t[13]); typ('Weekend'); tap(t[14]); W(3); shot(f'{l}-360-code'); size(320, 640); shot(f'{l}-320-code'); ui.scroll(); shot(f'{l}-320-code2'); size(360, 780); back(); W(1)
    tap(t[4], True); W(2); shot(f'{l}-360-contacts'); size(320, 640); shot(f'{l}-320-contacts')
    tap(t[15]); W(2); shot(f'{l}-320-settings'); ui.scroll(); shot(f'{l}-320-settings2'); size(360, 780)
    tap(t[4], True); W(2); tap({'de': 'Partner zum Üben', 'fr': 'Partenaire d’essai', 'ru': 'Партнёр для учёбы', 'es': 'Socio de práctica'}[l]); W(3); shot(f'{l}-360-person'); switch(0); shot(f'{l}-360-history'); size(320, 640); W(1)
    n = [x for x, b in nodes()]; print(l, n[:12])
    if t[11] not in n: switch(0)
    shot(f'{l}-320-history')
    size(780, 360); W(2); n = [x for x, b in nodes()]
    if t[11] not in n:
        for i in range(4): ui.scroll()
        switch(0)
    shot(f'{l}-land-history'); ui.text(f'{l}-land-history')
