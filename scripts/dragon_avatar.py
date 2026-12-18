"""Custom pixel painting adapted from the owner's lobby video. No game files."""
from PIL import Image
import random

def paint():
    im=Image.new('RGBA',(64,64))
    rng=random.Random(20)
    def patch(x,y,w,h,hexcolor,grain=9):
        rgb=bytes.fromhex(hexcolor)
        for i in range(x,x+w):
            for j in range(y,y+h):
                n=rng.randint(-grain,grain)
                im.putpixel((i,j),tuple(max(0,min(255,k+n)) for k in rgb)+(255,))
    patch(0,0,32,16,'35221a')
    patch(0,11,24,5,'ad704d')
    patch(8,10,8,6,'b77a57')
    for x in (8,15): patch(x,10,1,1,'382018')
    for x in (1,18): patch(x,11,5,2,'3e241c')
    for x in (9,13): patch(x,12,2,1,'f4f4f3',0)
    for x in (10,13): patch(x,12,1,1,'494286',0)
    patch(11,13,2,1,'884332')
    patch(10,14,4,2,'49261c')
    patch(11,14,2,1,'a45646')
    patch(16,16,24,16,'02adad')
    patch(22,20,4,1,'a76142')
    patch(23,21,2,1,'995337')
    for x in (21,24,27,34): patch(x,24,1,7,'039d9e')
    for x,y in ((40,16),(32,48)):
        patch(x,y,16,16,'07b7b1')
        patch(x,y+8,16,8,'af6d4d',13)
        patch(x+8,y,4,4,'ae6d51')
    for x,y in ((0,16),(16,48)):
        patch(x,y,16,16,'403e9d')
        patch(x,y+11,16,1,'363689')
        patch(x,y+14,16,2,'3a3541')
        patch(x+8,y,4,4,'2e2b31')
    return im

if __name__=='__main__':paint().save('DragonClassic.png')
