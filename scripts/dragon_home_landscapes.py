"""Original static voxel illustrations for the home carousel (Pillow only)."""
import math
import random
from PIL import Image, ImageDraw, ImageFilter


def render_home_landscape(theme, textures=None, foliage=None):
    W, H = 1000, 540
    palette = {
        'sunset': ((34, 73, 200), (255, 144, 103), (255, 223, 152), (126, 183, 35), (103, 77, 52), (68, 143, 30), (68, 119, 153), (128, 119, 180)),
        'forest': ((20, 108, 220), (193, 225, 218), (255, 248, 207), (106, 182, 46), (117, 86, 55), (54, 146, 38), (54, 132, 166), (157, 197, 192)),
        'night': ((10, 19, 48), (73, 98, 144), (215, 230, 255), (64, 99, 89), (66, 64, 70), (38, 75, 83), (30, 63, 104), (70, 91, 126)),
    }
    sky, horizon, sun, grass, dirt, leaves, water, fog = palette[theme]
    rng = random.Random({'sunset': 72, 'forest': 103, 'night': 228}[theme])
    def mix(a, b, t):
        t = max(0., min(1., t))
        return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
    def mul(c, f): return tuple(max(0,min(255,round(v*f))) for v in c)
    im = Image.new('RGB', (W,H)); d = ImageDraw.Draw(im)
    for y in range(H): d.line((0,y,W,y), fill=mix(sky,horizon,min(1,y/280)))
    sx, sy = {'sunset': (273,153), 'forest': (270,74), 'night': (309,99)}[theme]
    halo = Image.new('RGBA',(W,H)); hd = ImageDraw.Draw(halo)
    for radius in range(160, 12, -4):
        hd.ellipse((sx-radius,sy-radius,sx+radius,sy+radius), fill=(*sun, round(172*(1-radius/164)**1.6)))
    im = Image.alpha_composite(im.convert('RGBA'),halo).convert('RGB'); d = ImageDraw.Draw(im)
    d.rectangle((sx-23,sy-23,sx+23,sy+23),fill=sun)
    if theme == 'night':
        for _ in range(85):
            x,y=rng.randrange(W),rng.randrange(10,185); size=rng.choice((1,1,2,3))
            d.rectangle((x,y,x+size,y+size),fill=mix(sky,sun,rng.uniform(.38,.86)))
    else:
        for _ in range(19):
            x,y=rng.randrange(-90,W),rng.randrange(22,168)
            w=rng.randrange(25,160); hh=rng.randrange(4,11)
            cloud=mix(horizon,(255,228,209),rng.uniform(.20,.55))
            d.rectangle((x,y,x+w,y+hh),fill=cloud)
            if rng.random()<.6: d.rectangle((x+w*.24,y-hh,x+w*.76,y),fill=cloud)
    # Broken snow line and shaded western faces across a stepped skyline.
    for peak, summit, slope in [(826,119,.62),(605,152,.71),(736,76,.89),(106,145,.8)]:
        for x in range(0,W,6):
            rise=abs(x-peak)*slope
            y=int((summit+rise+6*math.sin(x*.15)+4*math.cos(x*.29))//5)*5
            if y>235: continue
            light=x<peak+9*math.sin(x*.11)
            stone=mix(fog,sky,.36 if light else .65)
            snow=mix(sun,(240,244,255),.72) if light else mix(fog,(190,200,246),.38)
            for row in range(y,245,5):
                ridge=row-y<max(0,34-rise*.47+9*math.sin(x*.23))
                tone=mix(snow if ridge else stone,fog,(row-55)/210)
                d.rectangle((x,row,x+5,row+4),fill=mul(tone,1+.04*math.sin(x*.8+row*.05)))
    # Distant stepped ridges, kept separate from the lit foreground terrain.
    for j in range(3):
        pts=[(0,H)]; base=251+j*12
        for x in range(0,W+12,8):
            v=base-(36+j*8)*max(0, .55+.46*math.sin(x*.012+j*2.4)+.25*math.sin(x*.032+1.9*j))
            v=round(v/4)*4
            pts.extend([(x,v),(x+8,v)])
        pts.append((W,H)); d.polygon(pts, fill=mix(fog, mul(sky,.68), .12+j*.13))
    # Perspective camera, blocks retain flat, pixel-like surfaces.
    cam_y, cam_z, focal, hy = 13.5, -12., 700., 248.
    def project(v):
        x,y,z=v; q=focal/(z-cam_z)
        return (W*.5+x*q,hy+(cam_y-y)*q)
    def river(z): return 4.7*math.sin(z*.093+({'sunset':0,'forest':1.3,'night':-.8}[theme]))
    def height(x,z):
        dist=abs(x-river(z)); bank=max(0,dist-4)
        ridges=1.7*math.sin(x*.19+z*.12)+1.3*math.cos(z*.21-x*.13)+.8*math.sin(x*.42+z*.31)
        hills=bank*.19 + 1.8*math.sin(z*.055+abs(x)*.04)**2
        if theme=='night': hills+=max(0,bank-11)*.15
        if dist<3.1+math.sin(z*.16): return 1
        return max(3,min(20,round(3+hills+ridges)))
    xmin,xmax,zmin,zmax=-48,49,-3,103
    ground={(x,z):height(x,z) for z in range(zmin,zmax+1) for x in range(xmin,xmax+1)}
    trees={}
    for z in range(3,80):
        for x in range(-42,43):
            h=ground[x,z]
            if (abs(x)<z*.31+2 and theme!="forest") or h<4 or abs(x-river(z))<6 or rng.random()>(.025 if theme=='forest' else .015): continue
            if any((x+dx,h+2,z+dz) in trees for dx in range(-2,3) for dz in range(-2,3)): continue
            trunk=rng.choice((4,5,6)); pine=theme=='night' or rng.random()<.32
            for y in range(h,h+trunk): trees[x,y,z]='wood'
            for dy in range(-2,2):
                radius=(2 if dy<0 else 1) if not pine else (2 if dy==-2 else 1 if dy<1 else 0)
                for dx in range(-radius,radius+1):
                    for dz in range(-radius,radius+1):
                        if abs(dx)==radius and abs(dz)==radius and radius>0 and rng.random()<.55: continue
                        pos=(x+dx,h+trunk+dy,z+dz)
                        if pos not in trees and pos[1]>=ground.get((pos[0],pos[2]),0): trees[pos]='leaf'
    faces=[]
    def add_face(vs,base,light,seed,texture=True):
        z=sum(v[2] for v in vs)/4; x=sum(v[0] for v in vs)/4
        pts=[project(v) for v in vs]
        if max(p[0] for p in pts)<0 or min(p[0] for p in pts)>W or max(p[1] for p in pts)<0 or min(p[1] for p in pts)>H: return
        t=min(.78,max(0,(z-9)/98)); color=mix(mul(base,light),fog,t)
        # Sort far to near; at the same depth, draw the outward face first.
        faces.append((z+abs(x)*.002,pts,color,seed,texture))
    def top(x,y,z): return [(x,y,z),(x+1,y,z),(x+1,y,z+1),(x,y,z+1)]
    def front(x,y,z): return [(x,y,z),(x+1,y,z),(x+1,y+1,z),(x,y+1,z)]
    def side(x,y,z): return [(x,y,z),(x,y,z+1),(x,y+1,z+1),(x,y+1,z)]
    for (x,z),h in ground.items():
        seed=(x*92837111+z*689287499)&0xffffffff
        if h<3:
            reflected=mix(water,horizon,.20 if theme!='night' else .12)
            if abs(x-river(z))<1.1: reflected=mix(reflected,sun,.12)
            add_face(top(x,2.8,z),reflected,1,seed); continue
        base=mix(grass,(207,218,214),.85) if theme=='night' and h>=12 else grass
        add_face(top(x,h,z),base,1.03,seed,"grass_top")
        for nx,nz,fx,kind in [(x,z-1,x,'front'),(x-1,z,x,'side'),(x+1,z,x+1,'side')]:
            if kind=='side' and ((nx<x and x<0) or (nx>x and x>=0)): continue
            low=max(2,ground.get((nx,nz),h))
            for y in range(low,h):
                color=mix(dirt,base,.50) if y==h-1 else (dirt if y>=h-3 else mix(dirt,(94,98,98),.64))
                add_face(front(x,y,z) if kind=='front' else side(fx,y,z),color,.76 if kind=='front' else .57,seed+y*37,"bank" if y==h-1 else "dirt")
    def occupied(x,y,z): return y<ground.get((x,z),0) or (x,y,z) in trees
    for (x,y,z),kind in trees.items():
        c=leaves if kind=='leaf' else dirt
        seed=(x*73856093+y*19349663+z*83492791)&0xffffffff
        if not occupied(x,y+1,z): add_face(top(x,y+1,z),c,1.34,seed,kind)
        if not occupied(x,y,z-1): add_face(front(x,y,z),c,1.01,seed+1,kind)
        if x>=0 and not occupied(x-1,y,z): add_face(side(x,y,z),c,.67,seed+2,kind)
        if x<0 and not occupied(x+1,y,z): add_face(side(x+1,y,z),c,.71,seed+3,kind)
    def interp(p,u,v):
        return tuple((1-v)*((1-u)*p[0][i]+u*p[1][i])+v*((1-u)*p[3][i]+u*p[2][i]) for i in (0,1))
    mask=ImageDraw.Draw(foliage) if foliage is not None else None
    for depth,pts,color,seed,tex in sorted(faces,key=lambda f:f[0],reverse=True):
        # Same projection and painter order as the baked terrain. Trunks, ground
        # and nearer faces write zero and occlude the leaves behind them.
        if mask:
            group=1 if depth<38 else 2 if depth<62 else 3
            mask.polygon(pts,fill=group if tex=="leaf" else 0)
        r=random.Random(seed); c=mul(color,r.uniform(.91,1.08)); d.polygon(pts,fill=c)
        size=max(math.dist(pts[i],pts[(i+1)%4]) for i in range(4))
        if textures and size>9 and tex in textures:
            tile=textures[tex]
            n=16 if size>=22 else 8
            light=(.92 if tex=="leaf" else 1.02)*(.85+r.random()*.3)
            if tex=="leaf":light*=max(.6,min(1.38,c[1]/leaves[1]))
            for j in range(n):
                for i in range(n):
                    red,green,blue,a=tile.getpixel((16*i//n,15-16*j//n))
                    if a==0:continue
                    u,v=i/n,j/n;k=1/n
                    shade=mul((red,green,blue),light)
                    d.polygon([interp(pts,u,v),interp(pts,u+k,v),interp(pts,u+k,v+k),interp(pts,u,v+k)], fill=mix(shade,c,.22))
        elif size>11 and tex in ("leaf","wood","bank"):
            n=12 if size>25 else 6
            for i in range(n):
                cap=r.randrange(1,4)
                for j in range(n):
                    if tex=="leaf" and r.random()<.23:continue
                    shade=r.uniform(.66,1.34)
                    if tex=="wood":shade*=.72 if i%3==0 else 1
                    tone=c
                    if tex=="bank":tone=mul(grass,.82) if j>=n-cap else mul(dirt,.85)
                    u,v=i/n,j/n
                    k=1/n
                    d.polygon([interp(pts,u,v),interp(pts,u+k,v),interp(pts,u+k,v+k),interp(pts,u,v+k)],fill=mul(tone,shade))
        elif tex and size>12:
            for _ in range(5 if size>25 else 2):
                u,v=r.randrange(4)/4,r.randrange(4)/4; s=.25
                patch=[interp(pts,u,v),interp(pts,u+s,v),interp(pts,u+s,v+s),interp(pts,u,v+s)]
                d.polygon(patch,fill=mul(c,r.uniform(.82,1.18)))
    # Grassy overlook under the player, with stepped edges and pixel flowers.
    for x in range(0,W,40):
        y=420+int(abs(x-480)/140)*10
        turf=mul(grass,1.18 if theme!='night' else .86)
        d.rectangle((x,y,x+39,H),fill=mul(turf,rng.uniform(.87,1.07)))
        for _ in range(30):
            u=x+4*rng.randrange(9); v=y+4*rng.randrange(28)
            d.rectangle((u,v,u+7,v+3),fill=mul(turf,rng.uniform(.74,1.2)))
        if abs(x-480)>88:
            for k in range(6):
                a=x+k*6; b=y+rng.randrange(0,12)
                d.rectangle((a,b-rng.randrange(8,26),a+4,b),fill=mul(turf,rng.uniform(.57,1.35)))
            if rng.random()<.49:
                d.rectangle((x+12,y-31,x+16,y+3),fill=mul(leaves,.9))
                petal=rng.choice([(244,70,55),(249,225,161),(255,248,226)])
                d.rectangle((x+6,y-36,x+22,y-26),fill=mul(petal,.6 if theme=='night' else 1))
                d.rectangle((x+12,y-34,x+16,y-30),fill=sun)
    if textures:
        from PIL import ImageEnhance
        for i in range(0,W,64):
            y=420+int(abs(i-480)/140)*10
            tile=textures['grass_top'].resize((64,32),Image.Resampling.NEAREST)
            for b in range(y,H,32):
                light=(1.04 if i<510 else .9)-.001*(b-420)+rng.uniform(-.07,.08)
                im.paste(ImageEnhance.Brightness(tile).enhance(light),(i,b))
            if abs(i-480)>98:
                for j in range(2):
                    tuft=textures['tallgrass' if rng.random()<.78 else 'flower_rose'].resize((44,44),Image.Resampling.NEAREST)
                    im.paste(tuft,(i+j*24,y-34),tuft)
    # Backlit canopy framing the sky, dappled edges and gaps between leaves.
    for flip in (False,True):
        for row in range(4):
            for col in range(6-row):
                x=col*42 if not flip else W-42-col*42
                y=42*row-12-(20 if flip else 0)
                if col==5-row and rng.random()<.45:continue
                if textures:
                    leaf=textures['leaf'].resize((42,42),Image.Resampling.NEAREST)
                    leaf=ImageEnhance.Brightness(leaf).enhance(.72+.14*col-.10*row)
                    shadow=ImageEnhance.Brightness(leaf).enhance(.46)
                    im.paste(shadow,(x-4,y-8),shadow)
                    im.paste(leaf,(x,y),leaf)
                    continue
                for a in range(0,42,3):
                    for b in range(0,42,3):
                        if rng.random()<.09:continue
                        light=(.48 if b>=33 else 1.04)+.10*col-.14*row
                        if (a//9+b//9+col)%3==0: light+=.21
                        tone=mix(leaves,sun,.16 if theme!="night" else .035)
                        d.rectangle((x+a,y+b,x+a+2,y+b+2), fill=mul(tone,light*rng.uniform(.65,1.34)))
    return im

if __name__=='__main__':
    from pathlib import Path
    for theme in ('sunset','forest','night'):
        render_home_landscape(theme).save(Path(__file__).with_name(theme+'.jpg'),quality=91)

