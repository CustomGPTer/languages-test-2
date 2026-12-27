from kit import *
KEY='SECRETKEY0123456789abcdef'
make('slow.zip',120_000_000,[f'{TR}/{KEY}/slow'],private=True,limit=200_000); make('web.pdf',2_000_000,web=[WEB+'web.pdf'],seed=False); make('later.pdf',2_000_000,[f'{TR}/{KEY}/later'],[WEB+'later.pdf'],private=True)
os.replace('new.apk','old.apk'); fresh(); log(sh(f'dumpsys package {P} | grep -m1 versionName'))
menu('Settings'); ui.tap('Wifi Networks Only'); time.sleep(2); see('settings',300); sh('input keyevent 4'); time.sleep(2)
addfile('slow.zip'); time.sleep(20); addfile('web.pdf'); time.sleep(15); ok(); see('running'); log('before the VPN:',hits(),'uploaded',HS['slow.zip'].status().all_time_upload)
adb('install','-r','-g','hole.apk'); sh('appops set t.mini.envv ACTIVATE_VPN allow'); sh('am start -n t.mini.envv/t.mini.M --es vpn start'); time.sleep(8); log('vpn on',sh('ip addr show tun0 | grep inet | head -1')); time.sleep(12)
t=time.time(); up=HS['slow.zip'].status().all_time_upload; rx=sh("cat /sys/class/net/tun0/statistics/rx_packets /sys/class/net/tun0/statistics/tx_packets | tr '\\n' ' '")
sh(f'am start -n {P}/uk.jj.swarm.MainActivity'); time.sleep(4); unlock(); addfile('later.pdf'); time.sleep(50); see('vpn-on'); log('state of the app during the VPN: see above; tun0 packets before/after',rx,'/',sh("cat /sys/class/net/tun0/statistics/rx_packets /sys/class/net/tun0/statistics/tx_packets | tr '\\n' ' '"))
log('sockets bound to the VPN:',sh(f"cat /proc/net/tcp /proc/net/tcp6 /proc/net/udp /proc/net/udp6 | grep -ic '02006F0A'"))
log('REACHED OUTSIDE THE VPN (should be none):',hits(since=t),'uploaded past it',HS['slow.zip'].status().all_time_upload-up)
sh('am force-stop t.mini.envv'); time.sleep(3); t=time.time(); up=HS['slow.zip'].status().all_time_upload; sh(f'am start -n {P}/uk.jj.swarm.MainActivity'); time.sleep(25); unlock(); see('vpn-dropped'); log('REACHED AFTER THE VPN DROPPED (should be none):',hits(since=t),'uploaded',HS['slow.zip'].status().all_time_upload-up)
ui.tap('Continue without VPN'); time.sleep(3); N=names(); log('dialog',N[-6:]); confirm(); ui.tap('Continue without VPN',True); time.sleep(3); confirm(); t=time.time(); time.sleep(30); ok(); see('carry-on'); log('after choosing to continue:',hits(since=t),'uploaded',HS['slow.zip'].status().all_time_upload-up); crash('vpn')
