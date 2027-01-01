import sys,zlib,struct
def px(f):
    b=open(f,'rb').read(); w,h=struct.unpack('>II',b[16:24]); i=8; d=b''
    while i<len(b):
        n=struct.unpack('>I',b[i:i+4])[0]
        if b[i+4:i+8]==b'IDAT': d+=b[i+8:i+8+n]
        i+=12+n
    return w,h,zlib.decompress(d)
a,b=px('/tmp/a.png'),px('/tmp/b.png'); n=sum(1 for x,y in zip(a[2][::97],b[2][::97]) if x!=y); t=len(a[2][::97])
print(('PASS' if n>t*.01 else 'FAIL'),sys.argv[1],'moving:',round(100*n/t,1),'% of the screen changed')
