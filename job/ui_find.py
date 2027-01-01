import re,subprocess,time
def at(rx):
    for _ in range(4):
        subprocess.run(['adb','shell','uiautomator dump --windows /sdcard/w.xml || uiautomator dump /sdcard/w.xml'],capture_output=True,timeout=60,stdin=subprocess.DEVNULL); x=subprocess.run(['adb','shell','cat /sdcard/w.xml'],capture_output=True,text=True,timeout=60,stdin=subprocess.DEVNULL).stdout
        for m in re.finditer(r'<node [^>]*>',x):
            s=m.group(0); g=lambda k:(re.search(k+r'="([^"]*)"',s) or [0,''])[1]
            if re.search(rx,g('text') or g('content-desc')) and 'android.view.View' in g('class'):
                b=list(map(int,re.findall(r'\d+',g('bounds')))); return f'{(b[0]+b[2])//2} {(b[1]+b[3])//2}'
        time.sleep(1)
    return ''
