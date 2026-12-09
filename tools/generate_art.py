"""Original pixel sprites and synthetic audio, standard library only."""
import struct,zlib,math,wave
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'assets'
def png(path,w,h,pixels):
    def chunk(k,b): return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b)&0xffffffff)
    raw=b''.join(b'\0'+bytes(pixels[y*w*4:(y+1)*w*4]) for y in range(h))
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
for name,color in [('cinder',(239,95,62)),('vale',(56,206,191))]:
    w,h=64*8,64;p=[0]*(w*h*4)
    def rect(frame,x,y,rw,rh,c):
        for yy in range(max(0,y),min(h,y+rh)):
            for xx in range(max(0,x),min(64,x+rw)):
                k=(yy*w+frame*64+xx)*4;p[k:k+4]=[*c,255]
    for f in range(8):
        bob=f%2; crouch=8 if f==4 else 0
        skin=(229,173,124); dark=(23,30,50); light=(255,222,155)
        rect(f,23,12+crouch+bob,15,14,skin);rect(f,21,9+crouch+bob,18,7,dark)
        rect(f,33,17+crouch+bob,3,2,light)
        rect(f,20,26+crouch,20,20-crouch,color);rect(f,21,42,18,5,dark)
        rect(f,20-(f%2)*2,46,8,14,dark);rect(f,33+(f%2)*2,46,8,14,dark)
        rect(f,18-(f%2)*2,58,12,4,color);rect(f,33+(f%2)*2,58,12,4,color)
        if f in (2,3,6):
            rect(f,37,28+crouch,22,7,color);rect(f,56,27+crouch,7,9,skin)
        elif f==5:
            rect(f,37,17,7,22,color);rect(f,37,12,7,8,skin)
        else:
            rect(f,37,28+crouch,7,15,color);rect(f,39,24+crouch,7,8,skin)
        rect(f,14,29+crouch,8,14,color);rect(f,14,39+crouch,8,7,skin)
        rect(f,22,28+crouch,3,11,light)
    png(root/f'{name}.png',w,h,p)
for name,freq in [('hit',100),('block',440),('start',660)]:
    with wave.open(str(root/f'{name}.wav'),'wb') as out:
        out.setparams((1,2,22050,0,'NONE','not compressed'))
        values=[]
        for i in range(4400):
            t=i/22050; env=(1-i/4400)**3
            v=math.sin(2*math.pi*(freq*t-100*t*t))+.35*math.sin(i*1.7)
            values.append(struct.pack('<h',int(10000*env*v)))
        out.writeframes(b''.join(values))
