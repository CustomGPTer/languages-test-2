import os,sys,time,subprocess,re
import ui
OUT,API,P=os.environ['OUT'],int(os.environ['API']),os.environ['PKG']; F='/storage/emulated/0/'
sh=lambda *a: ui.adb('shell',*a)
def say(*a): print(time.strftime('%T'),*a,flush=True)
_n=ui.nodes
def nodes():
    ui.adb('shell','rm','-f','/sdcard/u.xml'); r=_n()
    if not r: say('screen not readable:',ui.adb('shell','uiautomator','dump','/sdcard/u.xml').strip()[:200])
    return r
ui.nodes=nodes
def names(): return [t for t,_ in ui.nodes()]
def tap(t,last=False):
    ok=ui.tap(t,last); say('tap',t,'ok' if ok else 'NOT FOUND'); return ok
def shot(n):
    ui.shot(f'{API}-{n}'); q=f'{OUT}/shots/{API}-{n}.png'
    if os.path.getsize(q)<100: say('screencap:',sh('screencap','-p','/sdcard/s.png')[:120]); ui.adb('pull','/sdcard/s.png',q)
    open(f'{OUT}/text-{API}-{n}.txt','w').write('\n'.join(names()))
def has(what,*w):
    n=names()
    for x in w: say('CHECK',what,x,'yes' if any(x in t for t in n) else 'NO')
def go():
    sh('monkey','-p',P,'-c','android.intent.category.LAUNCHER','1'); time.sleep(7)
def hold(t):
    for i in range(6):
        c=[b for n,b in ui.nodes() if n.startswith(t)]
        if c:
            b=c[-1]; x,y=(b[0]+b[2])//2,(b[1]+b[3])//2; sh('input','swipe',str(x),str(y),str(x),str(y),'2600'); say('hold',t,'ok'); return
        ui.scroll()
    say('hold',t,'NOT FOUND')
def up():
    for i in range(6): ui.scroll(True)
def install(a): say('install',a,ui.adb('install','-r',a).strip()[-20:]); say(re.findall(r'versionName=\S+|versionCode=\d+',sh('dumpsys','package',P))[:2])
def file(n): sh('mkdir','-p',F+'Download/Paper'); sh('dd','if=/dev/urandom',f'of={F}Download/Paper/{n}','bs=1024','count=300')
def there(n): return n in sh('ls',F+'Download/Paper')
def erase(n,browse,review1,review2,tick,holdto,done):
    file(n); say('file there before',there(n)); tap(browse); time.sleep(1); tap('Download'); tap('Paper'); shot('browse-'+n)
    c=[b for t,b in ui.nodes() if t.endswith(n) or t.startswith(n)]
    if c: b=c[-1]; sh('input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(1)
    tap(review1); time.sleep(1); tap(review2,True); time.sleep(2); shot('confirm-'+n); tap(tick); hold(holdto); time.sleep(9)
    if API<30:
        ui.shot(f'{API}-done-{n}'); say('file there after',there(n)); sh('am','force-stop',P); go(); return
    shot('done-'+n); has('erased '+n,done); say('file there after',there(n))
install('old.apk')
if API>=30: sh('appops','set',P,'MANAGE_EXTERNAL_STORAGE','allow'); sh('pm','grant',P,'android.permission.POST_NOTIFICATIONS')
else:
    for q in('READ','WRITE'): sh('pm','grant',P,f'android.permission.{q}_EXTERNAL_STORAGE')
sh('mkdir','-p',F+'Documents')
go(); tap('Explore IShred'); tap('GOT IT'); tap('Settings'); tap('Colour theme'); tap('Light'); tap('Hide screenshots',True); tap('Default method'); tap('Seven-pass'); tap('Reserved free space'); tap('4 GiB'); shot('old-settings')
tap('Tools'); tap('Protected folders'); tap('Type a folder path'); sh('input','text','Documents'); time.sleep(1); tap('PROTECT'); time.sleep(1); shot('old-protected')
tap('Home'); erase('one.bin','Browse files','Review selection','Review selection','I have reviewed','Hold to erase','Completed')
tap('Reports'); shot('old-reports'); sh('am','force-stop',P)
install('app.apk'); go(); shot('new-home'); tap('Settings'); shot('new-settings1'); has('kept','Light'); tap('Reserved free space'); sh('input','keyevent','4'); time.sleep(1); shot('new-settings2'); has('kept','Seven-pass overwrite','4 GiB')
tap('Tools'); tap('Protected folders'); shot('new-protected'); has('kept','Documents'); tap('Reports'); shot('new-reports'); has('kept','Completed','1 completed'); tap('Completed'); time.sleep(1); shot('new-report'); has('old report','Seven-pass overwrite','one.bin') ; sh('input','keyevent','4'); time.sleep(1)
tap('Settings'); tap('Language'); shot('language-list'); tap('Deutsch',True); time.sleep(3); shot('de-settings'); has('german','Sprache','Deutsch')
tap('Berichte'); shot('de-reports'); has('german','Abgeschlossen'); tap('Abgeschlossen'); time.sleep(1); shot('de-report'); has('old report in german','Siebenmal überschreiben','Gültig'); sh('input','keyevent','4'); time.sleep(1)
tap('Start'); erase('two.bin','Dateien durchsuchen','Auswahl prüfen','Auswahl prüfen','Ich habe die Auswahl','Zum Löschen halten','Abgeschlossen')
tap('Berichte'); shot('de-reports2'); say('CHECK both reports there',sum(x.startswith('Abgeschlossen') for x in names())); tap('Einstellungen'); tap('Sprache'); tap('हिन्दी',True); time.sleep(3); shot('hi-settings'); has('hindi','भाषा','हिन्दी'); tap('रिपोर्ट'); shot('hi-reports'); has('hindi','पूरा हुआ')
sh('am','force-stop',P); go(); shot('hi-home'); has('hindi after a restart','होम'); tap('सेटिंग्स'); tap('भाषा'); tap('अपने-आप',True); time.sleep(3); shot('auto-settings'); has('automatic','Language','Automatic')
tap('Enable optional app lock'); time.sleep(1); shot('lock-ask'); tap('New PIN'); sh('input','text','264813'); tap('Repeat PIN'); sh('input','text','264813'); time.sleep(1); tap('ENABLE LOCK',True); time.sleep(8); shot('lock-on'); has('lock','App lock enabled')
up(); tap('Language'); tap('Türkçe',True); time.sleep(3); shot('tr-locked'); has('still open after changing language','Türkçe','Dil'); sh('input','keyevent','3'); time.sleep(2); go(); shot('tr-lockscreen'); has('locks on leaving','IShred kilidini aç'); say('last thing done')
