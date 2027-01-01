# opens a copy with the free "age" tool, as someone would on a computer
import pty,os,time,sys
k,f,o,p=sys.argv[1:]; pid,fd=pty.fork()
if pid==0: os.execvp("age",["age","-d","-i",k,"-o",o,f])
time.sleep(2); os.write(fd,(p+"\n").encode()); out=b""
try:
    while True: out+=os.read(fd,1000)
except OSError: pass
s=os.waitpid(pid,0)[1]; print("PASS the age tool on a computer opens it" if s==0 and os.path.getsize(o)>20000 else "FAIL age tool: "+out.decode()[-300:])
