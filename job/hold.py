import sys,subprocess,time
sys.argv,want=['ui.py'],sys.argv[1]
import ui
for i in range(5):
    c=[b for t,b in ui.nodes() if t==want or t.startswith(want)]
    if c:
        x,y=(c[0][0]+c[0][2])//2,(c[0][1]+c[0][3])//2; ui.adb('shell','input','swipe',str(x),str(y),str(x),str(y),'1000'); time.sleep(1.5); break
    time.sleep(2)
else: open(ui.OUT+'/ui-missing.txt','a').write('hold '+want+'\n')
