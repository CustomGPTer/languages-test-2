"""plays the open puzzle until it is solved or blocked"""
import ui,time
for i in range(30):
    N=ui.nodes(); T=[t for t,_ in N]
    if any('Puzzle blocked' in t or 'FINAL SCORE' in t for t in T): break
    d=[n for n in N if n[0].startswith(('End ','Open the table'))]
    if d: ui.subprocess.run(['adb','shell','input','tap',str((d[0][1][0]+d[0][1][2])//2),str((d[0][1][1]+d[0][1][3])//2)]); time.sleep(1.5); continue
    if any(t.startswith(('Place ','Open with','Choose end','Choose orientation')) and 'selected' not in t for t in T):
        ui.tap([t for t in T if t.startswith(('Place ','Open with','Choose end','Choose orientation')) and 'selected' not in t][0]); time.sleep(.5); continue
    if not any('legal tile' in t for t in T): ui.scroll(); continue
    ui.tap('legal tile')
print('\n'.join(T))
