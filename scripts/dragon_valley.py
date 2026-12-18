"""Baked directional light, distant waterfall and separately animated foreground."""
from PIL import Image,ImageDraw,ImageFilter,ImageEnhance,ImageChops
import random,math

def valley(source,theme,foliage=None):
    rng=random.Random(43)
    night=theme=='night'
    warm=theme=='sunset'
    im=source.convert('RGB').copy()
    d=ImageDraw.Draw(im)
    def tone(rgb,t):
        return tuple(max(0,min(255,round(c*t))) for c in rgb)
    # A ledge continuous with the right-hand ridge. Near faces occlude the plunge pool.
    rock=(56,76,102) if night else (92,91,121) if warm else (82,111,130)
    turf=(39,91,98) if night else (92,131,49)
    pool=(35,78,114) if night else (47,124,164)
    # Irregular stepped shore and shadowed rock shelf.
    terrain=im.copy()
    for j in range(-14,16):
        x=685+j*9
        upper=174+round((abs(j)**1.29)*.70)*6+rng.randrange(-1,2)*6
        if -2<=j<=2:upper=174
        bottom=312+int(4*math.sin(j*1.4))
        if upper>bottom:continue
        bias=rng.uniform(.74,1.09)
        for v in range(upper,bottom,8):
            lit=(1.19 if j<0 else .91)*bias*(1-.002*(v-upper))
            c=tone(rock,lit*rng.uniform(.83,1.12))
            d.rectangle((x,v,x+8,v+7),c)
            d.rectangle((x,v,x+1,v+7),tone(c,1.09))
            d.rectangle((x+3,v+2,x+6,v+3),tone(c,.87))
            if abs(j)>4 and rng.random()<.10:d.rectangle((x,v,x+8,v+2),tone(turf,bias))
        d.rectangle((x,upper-4,x+8,upper+1),tone(turf,1.18*bias))
        if abs(j)>3 and rng.random()<.29:
            h=rng.randrange(12,23)
            d.rectangle((x+3,upper-h,x+5,upper-4),tone(rock,.52))
            for k in range(3):
                w=10-3*k
                d.rectangle((x+4-w,upper-h-k*5-5,x+4+w,upper-h-k*5),tone(turf,.54+.21*k))
    for j in range(-15,16):
        x=688+j*8
        bottom=354-3*round(.056*j*j+1.2*math.sin(j*.72)+rng.random())
        top=293+3*round(.035*j*j)
        for y in range(top,bottom,3):
            lit=rng.uniform(.74,1.18)*(1.2 if abs(j)<3 else .87)
            d.rectangle((x,y,x+7,y+2),tone(pool,lit))
            if rng.random()<.15:d.line((x,y,x+6,y),fill=tone(pool,1.53))
        d.rectangle((x,bottom,x+7,bottom+4),tone(rock,.86))
        d.rectangle((x,bottom+4,x+7,bottom+8),tone(turf,rng.uniform(.79,1.16)))
    # Restore trees and river banks in front of the distant waterfall.
    if foliage is not None:
        front=foliage.point([0,255,0,0]+[0]*252)
        front=front.filter(ImageFilter.MaxFilter(3))
        terrainMask=Image.new('L',im.size)
        polygon=[(540,280),(568,285),(606,322),(620,339),(645,351),(723,355),(751,339),(781,317),(823,299),(846,280),(846,411),(540,411)]
        for (x0,y0),(x1,y1) in zip(polygon,polygon[1:]):
            for x in range(x0,x1,8):
                shore=round((y0+(y1-y0)*(x-x0)/(x1-x0))/5)*5
                ImageDraw.Draw(terrainMask).rectangle((x,shore,x+7,411),fill=255)
        front=ImageChops.lighter(front,terrainMask)
        if theme=='forest':
            ImageDraw.Draw(front).polygon([(597,160),(750,160),(749,223),(739,223),(739,247),(729,247),(729,289),(718,289),(718,321),(663,321),(663,280),(643,280),(643,247),(597,247)],fill=0)
        else:
            ImageDraw.Draw(front).rectangle((660,158,715,309),fill=0)
        im.paste(terrain,(0,0),front)
        occluded=ImageChops.difference(im,terrain).convert('L').point(lambda v:255 if v else 0)
        foliage.paste(0,(0,0,1000,540),occluded)
        ImageDraw.Draw(foliage).rectangle((651,151,722,325),fill=0)
    d.rectangle((669,170,708,176),tone(pool,1.45))
    # Deep water, static behind a seamless scrolling highlight layer.
    for x in range(669,709,2):
        c=tone((49,119,170) if night else (83,162,207),rng.uniform(.75,1.24))
        d.rectangle((x,174,x+1,307),c)
    d.rectangle((669,173,708,175),(191,224,246) if not night else (109,177,221))
    mist=Image.new('RGBA',im.size)
    md=ImageDraw.Draw(mist)
    for _ in range(130):
        x=round(rng.gauss(689,26));y=round(rng.gauss(305,6))
        md.ellipse((x-10,y-8,x+10,y+8),(163,213,255,rng.randrange(48,165)))
    im.paste(mist.filter(ImageFilter.GaussianBlur(7)),(0,0),mist.getchannel('A').filter(ImageFilter.GaussianBlur(7)))
    d=ImageDraw.Draw(im)
    for _ in range(46):
        x=round(rng.gauss(689,20));y=round(rng.gauss(308,4))
        d.rectangle((x,y,x+rng.randint(2,9),y+1),tone((189,231,255),rng.uniform(.65,1.06)))
    # Dappled shadows on the banks, anchored to the landscape.
    mask=Image.new('L',im.size,255)
    sh=ImageDraw.Draw(mask)
    for side in (0,1000):
        for _ in range(95):
            x=side+rng.randint(-250,250)
            y=rng.randint(361,557)
            sh.ellipse((x-85,y-15,x+85,y+15),rng.randint(105,185))
    sh.polygon([(0,450),(195,411),(556,540),(0,540)],171)
    sh.polygon([(1000,380),(788,420),(556,540),(1000,540)],152)
    im=ImageChops.multiply(im,mask.filter(ImageFilter.GaussianBlur(6)).convert('RGB'))
    im=ImageEnhance.Contrast(im).enhance(1.13 if not night else 1.04)
    im=ImageEnhance.Color(im).enhance(1.07)
    # Preserve small light sources while cooling the shadows.
    im=im.point([max(0,min(255,int((v/255)**1.12*255*s+lift))) for s,lift in
                 ((1.01,2),(.94,4),(.99,10)) for v in range(256)])
    if not night:
        sun=(273,153) if warm else (270,74)
        light=Image.new('RGB',im.size)
        ld=ImageDraw.Draw(light)
        for r in range(215,0,-3):
            x,y=sun
            ld.ellipse((x-r,y-r,x+r,y+r),tone((255,126,36) if warm else (231,216,149),.64*(1-r/215)**2))
        im=ImageChops.screen(im,light)
    return im

def forest_layers(source,theme):
    from dragon_home_landscapes import render_home_landscape
    mask=Image.new('L',source.size)
    render_home_landscape(theme,foliage=mask)
    scene=valley(source,theme,mask)
    # Four independent groups by depth and side. Neutralize clear pixels.
    layers=[]
    for i in range(4):
        alpha=mask.point([0,255,0,0]+[0]*252 if i<2 else [0,0,255,255]+[0]*252)
        cut=ImageDraw.Draw(alpha)
        cut.rectangle((0,0,499,539) if i%2 else (500,0,999,539),fill=0)
        cut.rectangle((0,413,999,539),fill=0)
        leaf=Image.new('RGBA',source.size)
        leaf.paste(scene,(0,0),alpha)
        layers.append(leaf)
    return scene,layers

def highlights():
    r=random.Random(305)
    a=Image.new('RGBA',(40,64))
    d=ImageDraw.Draw(a)
    for x in range(0,40,2):
        for j in range(3):
            y=r.randrange(64);h=r.randrange(4,24)
            for shift in (-64,0):
                d.rectangle((x,y+shift,x+1,y+shift+h),(213,247,255,r.randrange(35,173)))
    strip=Image.new('RGBA',(40,256))
    for y in range(0,256,64):strip.paste(a,(0,y))
    return strip

def branch(theme,side):
    rng=random.Random(442+side)
    a=Image.new('RGBA',(256,188))
    d=ImageDraw.Draw(a)
    night=theme=='night'
    edge=(42,98,103) if night else (130,177,38) if theme=='sunset' else (65,151,46)
    for x0,y0,s in [(0,70,72),(54,75,63),(0,120,66),(102,47,65),(143,51,54),(187,45,46),(82,105,37),(131,91,36)]:
        for y in range(0,s,3):
            for x in range(0,s,3):
                if rng.random()<.19:continue
                t=(.36+.68*x/s+.22*math.sin(y*.35+x*.29))*rng.uniform(.56,1.26)
                if y>s*.78:t*=.54
                d.rectangle((x0+x,y0+y,x0+x+2,y0+y+2),tuple(min(255,int(c*t)) for c in edge)+(245,))
    return a.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if side else a
