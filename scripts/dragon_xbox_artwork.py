"""Cut out the real Xbox photograph; compose with original voxel scenery."""
from collections import deque
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math

def controller_cutout(source, trim_xbox_shadow=False):
    im=source.convert("RGB"); w,h=im.size; px=im.load()
    seen=bytearray(w*h); q=deque()
    def add(x,y):
        i=y*w+x
        if seen[i]: return
        r,g,b=px[x,y]
        if min(r,g,b)<125 or max(r,g,b)-min(r,g,b)>48: return
        seen[i]=1; q.append((x,y))
    for x in range(w): add(x,0);add(x,h-1)
    for y in range(h): add(0,y);add(w-1,y)
    while q:
        x,y=q.popleft()
        if x: add(x-1,y)
        if x+1<w: add(x+1,y)
        if y: add(x,y-1)
        if y+1<h: add(x,y+1)
    alpha=Image.frombytes("L",(w,h),bytes(0 if v else 255 for v in seen))
    alpha=alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.65))
    if not alpha.getbbox() or sum(seen)<w*h*.08: raise ValueError("No separable photo backdrop")
    if trim_xbox_shadow:
        # Calibrated to the pinned Carbon Black crop, not a generic controller.
        # Exclude the pale floor/shadow between grips even when it is too dark
        # for the edge flood. Preserve the original image coordinate space.
        silhouette=Image.new("L",(w,h),0)
        outline=[(0,0),(1,0),(1,.90),(.96,.96),(.92,.975),(.88,.967),(.83,.932),(.78,.859),(.735,.792),(.704,.758),(.665,.747),(.358,.747),(.326,.759),(.285,.799),(.24,.86),(.19,.922),(.145,.961),(.12,.973),(.075,.96),(0,.90)]
        ImageDraw.Draw(silhouette).polygon([(round(x*(w-1)),round(y*(h-1))) for x,y in outline],fill=255)
        alpha=ImageChops.multiply(alpha,silhouette.filter(ImageFilter.GaussianBlur(.6)))
        # Remove bright matte contamination at the edge, retain interior emblem.
        edge=ImageChops.subtract(alpha,alpha.filter(ImageFilter.MinFilter(5)))
        mask=edge.load();outpx=im.load()
        for y in range(h):
            for x in range(w):
                if mask[x,y]>0:
                    rr,gg,bb=outpx[x,y]
                    if min(rr,gg,bb)>100 and max(rr,gg,bb)-min(rr,gg,bb)<35:
                        outpx[x,y]=tuple(round(c*.60) for c in (rr,gg,bb))
    out=im.convert("RGBA");out.putalpha(alpha)
    return out

def gamepad_hero(scene, controller=None):
    w,h=1000,500
    scene=scene.convert("RGB").resize((w,h),Image.Resampling.LANCZOS)
    im=Image.new("RGB",(w,h));pixels=im.load();src=scene.load()
    for y in range(h):
        for x in range(w):
            glow=math.exp(-((x-w*.72)/(w*.44))**2*2-((y-h*.38)/(h*.76))**2*2)
            blend=min(.75,max(0,(x/w-.22)*1.35))*(.35+.65*y/h)
            base=(int(14+69*glow),int(8+7*glow),int(13+18*glow))
            pixels[x,y]=tuple(int(a*(1-blend)+b*blend) for a,b in zip(base,src[x,y]))
    im=im.convert("RGBA")
    if controller is not None:
        crop=controller.crop(controller.getbbox());crop.thumbnail((565,410),Image.Resampling.LANCZOS)
        x=w-crop.width-30;y=(h-crop.height)//2
        shadow=Image.new("RGBA",(w,h));d=ImageDraw.Draw(shadow);d.ellipse((x+15,y+crop.height-50,w-15,y+crop.height+25),fill=(0,0,0,200))
        im=Image.alpha_composite(im,shadow.filter(ImageFilter.GaussianBlur(24)))
        im.alpha_composite(crop,(x,y))
    return im.convert("RGB")
