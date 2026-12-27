from kit import *
KEY='SECRETKEY0123456789abcdef'
make('film.mp4',3_000_000); make('stuck.pdf',2_000_000,seed=False); make('private.pdf',2_000_000,[f'{TR}/{KEY}/private'],private=True); make('filetorrent.zip',2_000_000,[f'{TR}/plain'])
fresh(); menu('Settings'); ui.tap('Keep downloads private'); time.sleep(3); confirm(); see('public-on',500); sh('input keyevent 4'); time.sleep(2)
addmagnet('film.mp4'); addmagnet('stuck.pdf'); addfile('private.pdf'); addfile('filetorrent.zip'); time.sleep(60); ok(); see('old-list'); public('before update'); crash('old')
update(); time.sleep(15); ok(); see('new-list'); public('after update'); crash('update')
menu('Settings'); ui.tap('Review older downloads'); time.sleep(3); see('review',500); ui.tap('COPY INSIDE',True); time.sleep(4)
for i in range(4): N=names(); m=[x for x in N if x.startswith(('Copied inside','Ready to start','Could not be'))]; log('message',m); time.sleep(3)
SES.pause(); sh('input keyevent 4'); time.sleep(3); ok(); see('after-copy'); public('after copy')
h=SES.add_torrent({'ti':lt.torrent_info('/tmp/web/stuck.pdf.torrent'),'save_path':'/tmp/web'}); HS['stuck.pdf']=h; SES.resume(); time.sleep(8)
for n in ('stuck.pdf','private.pdf','filetorrent.zip','film.mp4'):
    ok()
    if not has(names(),n): log(n,'not in the list'); continue
    ui.tap(n); time.sleep(3); see('open-'+n[:5],420); ui.tap('Pause or resume'); time.sleep(5); ok(); sh('input keyevent 4'); time.sleep(3)
time.sleep(60); ok(); see('finished'); vault('vault'); public('finished'); log('servers reached',hits()); crash('resume')
sh(f'am force-stop {P}'); go(16); unlock(); time.sleep(8); see('restart'); crash('restart')
