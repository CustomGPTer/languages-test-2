#!/usr/bin/env python3
"""pf.py tap <text> [last] : like ui.py tap, but upper and lower case count as the same (dialog buttons)"""
import sys,time
from ui import adb,nodes,OUT
t=sys.argv[1]; last=len(sys.argv)>2; f=lambda s:s.casefold()
for i in range(4):
    N=nodes(); c=[n for n in N if f(n[0])==f(t)] or [n for n in N if f(n[0]).startswith(f(t))] or [n for n in N if f(t) in f(n[0])]
    if c:
        b=c[-1 if last else 0][1]; adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(1.3); sys.exit()
    time.sleep(1.5)
print('NOT FOUND',t); open(OUT+'/ui-missing.txt','a').write(t+' | '+' ; '.join(n[0] for n in nodes())[:700]+'\n')
