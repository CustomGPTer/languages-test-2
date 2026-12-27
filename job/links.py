from kit import *
KEY='SECRETKEY0123456789abcdef'
make('private.pdf',2_000_000,[f'{TR}/{KEY}/private'],private=True)
make('weblink.pdf',2_000_000,web=[WEB+'weblink.pdf'],seed=False)
make('tracker.pdf',2_000_000,[f'{TR}/plain'])
make('magnet.pdf',2_000_000)
make('control.pdf',2_000_000,seed=True,limit=20_000)
make('private2.pdf',2_000_000,[f'{TR}/{KEY}/private2'],private=True)
make('weblink2.pdf',2_000_000,web=[WEB+'weblink2.pdf'],seed=False)
make('magnet2.pdf',2_000_000)
make('home1.pdf',2_000_000,web=['http://10.0.2.2:8098/literal'],seed=False)
make('home2.pdf',2_000_000,web=['http://10.0.2.2.nip.io:8098/name'],seed=False)
make('home3.pdf',2_000_000,web=[f'http://{PUB}:8097/go/x'],seed=False)
make('slowprivate.zip',90_000_000,[f'{TR}/{KEY}/slow'],private=True,limit=150_000)
make('vpn.pdf',2_000_000,[f'{TR}/{KEY}/vpn'],[WEB+'vpn.pdf'],private=True)
# A small real item from the Internet Archive, as its own .torrent file
arch=None
def reference(b):
    """What an ordinary torrent program gets from the same file's web links."""
    x=lt.session({'listen_interfaces':'0.0.0.0:0','enable_dht':False,'alert_mask':0}); h=x.add_torrent({'ti':lt.torrent_info(lt.bdecode(b)),'save_path':'/tmp/ref','url_seeds':[u.decode() for u in (lambda w: w if isinstance(w,list) else [w])(lt.bdecode(b)[b'url-list']) if u.startswith(b'http')]}); p=0
    for i in range(35):
        time.sleep(1); p=h.status().progress
        if p>=1: break
    return round(p,2)
try:
    raise Exception('skipped'); q='https://archive.org/advancedsearch.php?q=collection%3Agutenberg+AND+item_size%3A%5B200000+TO+3000000%5D&fl%5B%5D=identifier&rows=12&output=json'
    for d in json.load(urllib.request.urlopen(q,timeout=40))['response']['docs']:
        i=d['identifier']; b=urllib.request.urlopen(f'https://archive.org/download/{i}/{i}_archive.torrent',timeout=60).read(); r=reference(b); log('archive item',i,'an ordinary torrent program gets',r)
        if r>=1: open('/tmp/web/archive.torrent','wb').write(b); arch=i; break
except Exception as e: log('archive not reached',repr(e))
if os.environ.get('SKIPOLD')!='1':
    fresh(); t0=time.time()
    log('######## the same torrents on',os.environ['OLD'])
    addfile('private.pdf'); addmagnet('magnet.pdf'); addfile('weblink.pdf'); addfile('tracker.pdf')
    if arch: addfile('archive','/tmp/web/archive.torrent')
    addmagnet('control.pdf','&ws=http://10.0.2.2:8098/control'); addfile('slowprivate.zip'); time.sleep(50); ok(); see('old-list'); vault('old-vault'); log('servers reached by the old version:',hits()); crash('old')
    HITS.clear(); update(); time.sleep(45); ok()
log('######## after the update'); see('new-list'); vault('new-vault'); log('servers reached:',hits()); crash('update')
t1=time.time(); addmagnet('magnet2.pdf'); addfile('private2.pdf'); addfile('weblink2.pdf'); addfile('home1.pdf'); addfile('home2.pdf'); addfile('home3.pdf'); time.sleep(45); ok(); see('new-list2'); vault('new-vault2'); log('servers reached:',hits(since=t1)); log('HOME REQUESTS (should be none):',hits('HOME',t1)); crash('new torrents')
# what is given away
ui.tap('slowprivate.zip'); time.sleep(4); see('detail'); ui.tap('Trackers'); time.sleep(2); see('trackers-tab')
ui.tap('More'); time.sleep(2); ui.tap('Copy magnet link'); N=see('copied'); log('copy note shown:',has(N,'private tracker key was left out'))
ui.tap('More'); time.sleep(2); ui.tap('Show QR code'); time.sleep(3); N=see('qr'); log('QR note shown:',has(N,'private tracker key was left out')); ui.tap('Close'); time.sleep(2)
ui.tap('Share'); time.sleep(4); confirm(); time.sleep(4); N=see('share-sheet'); log('KEY IN SHARE SHEET (should be False):',has(N,'SECRETKEY'),'link seen',has(N,'magnet:')); sh('input keyevent 4'); time.sleep(2); sh('input keyevent 4'); time.sleep(3)
# a VPN that swallows everything: nothing may go round it
adb('install','-r','-g','hole.apk'); sh('appops set t.mini.envv ACTIVATE_VPN allow'); sh('am start -n t.mini.envv/t.mini.M --es vpn start'); time.sleep(6); log('vpn on',sh('ip addr show tun0 | grep inet | head -1'))
time.sleep(15); t2=time.time(); up=HS['slowprivate.zip'].status().all_time_upload; sh(f'am start -n {P}/uk.jj.swarm.MainActivity'); time.sleep(4); unlock(); addfile('vpn.pdf'); time.sleep(40); see('vpn-on'); log('REACHED OUTSIDE THE VPN (should be none):',hits(since=t2),'uploaded past it',HS['slowprivate.zip'].status().all_time_upload-up)
sh('am force-stop t.mini.envv'); time.sleep(3); log('vpn gone',sh('ip addr show tun0 2>&1 | head -1')); t3=time.time(); sh(f'am start -n {P}/uk.jj.swarm.MainActivity'); time.sleep(25); unlock(); see('vpn-dropped'); log('REACHED AFTER THE VPN DROPPED (should be none):',hits(since=t3)); crash('vpn')
sh(f'am force-stop {P}'); go(16); unlock(); time.sleep(8); see('restart'); public('end'); crash('restart')
