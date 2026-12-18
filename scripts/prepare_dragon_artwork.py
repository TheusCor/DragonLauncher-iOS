"""Build app icon variants from the approved Dragon Launcher artwork.

The source is a compact 256 px JPEG crop of the approved 1254 px concept.
It retains the approved emblem and palette; the full-resolution master
should replace this transport-sized source in a later artwork-only update.
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Natives/Assets.xcassets"
RES = ROOT / "Natives/resources"
source = Image.open(ROOT / "branding/dragon-approved.jpg").convert("RGB")
assert source.size == (256, 256)
icon = source.resize((1024, 1024), Image.Resampling.LANCZOS)
r, g, b = source.split()
mask = ImageChops.subtract(r, b).point(lambda x: max(0, min(255, (x-13)*5)))
mask = mask.filter(ImageFilter.GaussianBlur(0.35))
alpha = mask.resize((1024, 1024), Image.Resampling.LANCZOS)
dark = icon.copy()
dark.putalpha(alpha)
tinted = Image.merge("RGB", (alpha, alpha, alpha))

light_dir = ASSETS / "AppIcon-Light.appiconset"
icon.save(light_dir / "1024x1024.png")
dark.save(light_dir / "1024x1024-Transparent.png")
tinted.save(light_dir / "1024x1024-Monochrome-White.png")
for name in ("Dark", "Development"):
    icon.save(ASSETS / f"AppIcon-{name}.appiconset" / f"AppIcon-{name}_1024x1024.png")
for name in ("AppIcon", "AppIcon-Light", "AppIcon-Dark", "AppIcon-Development"):
    for suffix, size in (("60x60@2x.png", 120), ("60x60@3x.png", 180), ("76x76@2x~ipad.png", 152)):
        icon.resize((size, size), Image.Resampling.LANCZOS).save(RES / (name + suffix))
profile = dark.resize((256, 256), Image.Resampling.LANCZOS)
profile.save(ASSETS / "DefaultProfile.imageset/256x256-Transparent.png")
print("Dragon artwork prepared: standard, dark, tinted, legacy and profile icons")

# Original, deterministic voxel-style sunset landscape; generated at build time.
# No external images or network requests are needed for the artwork.
import json
import random
from PIL import ImageDraw

def image_asset(name, image, filename):
    folder = ASSETS / (name + ".imageset")
    folder.mkdir(parents=True, exist_ok=True)
    image.save(folder / filename)
    (folder / "Contents.json").write_text(json.dumps({
        "images": [{"filename": filename, "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1}
    }, indent=2) + "\n")

image_asset("DragonLaunchMark", profile.resize((148, 148), Image.Resampling.LANCZOS), "mark.png")
colors = ASSETS / "DragonLaunchBackground.colorset"
colors.mkdir(parents=True, exist_ok=True)
(colors / "Contents.json").write_text(json.dumps({
    "colors": [{"idiom": "universal", "color": {"color-space": "srgb",
        "components": {"red": "0.078", "green": "0.078", "blue": "0.078", "alpha": "1.000"}}}],
    "info": {"author": "xcode", "version": 1}
}, indent=2) + "\n")

w, h = 320, 136
scene = Image.new("RGB", (w, h))
draw = ImageDraw.Draw(scene)
rng = random.Random(221)
for y in range(h):
    t = min(1, y/93)
    draw.line((0,y,w,y), fill=tuple(round(a+(b-a)*t) for a,b in zip((20,20,28),(126,48,49))))
# Square sun and atmospheric bands.
draw.rectangle((227,24,255,52), fill=(224,155,112))
for x in range(0,w,16):
    if rng.random() < .5:
        y = rng.randint(11,38)
        draw.rectangle((x,y,x+rng.randint(12,32),y+2),fill=(75,39,48))
# Block-built ridges, far to near, with stepped silhouettes.
for base_y, amp, step, color in [(77,38,8,(76,46,55)),(93,36,6,(48,37,44)),(114,42,8,(33,34,39))]:
    height = base_y
    for x in range(0,w,step):
        height = max(base_y-amp,min(base_y, height+rng.choice((-step,0,step))))
        draw.rectangle((x,height,x+step-1,h),fill=color)
        if rng.random() < .48:
            draw.rectangle((x,height,x+step-1,height+2),fill=tuple(min(255,c+10) for c in color))
# Foreground terrain and blocky pine trees.
for x0,y0 in [(0,101),(28,113),(64,121),(230,118),(266,103),(304,91)]:
    draw.rectangle((x0,y0,x0+24,h),fill=(24,27,30))
    trunk_x=x0+10
    draw.rectangle((trunk_x,y0-16,trunk_x+3,y0),fill=(48,35,34))
    for i in range(3):
        half=3+i*3
        yy=y0-24+i*5
        draw.rectangle((trunk_x+1-half,yy,trunk_x+2+half,yy+5),fill=(28,36,37))
# Subtle voxel highlights and a valley river.
draw.polygon([(138,136),(180,136),(168,123),(155,115),(158,107),(153,107),(149,119)],fill=(71,49,53))
for x in range(0,w,4):
    y=rng.randrange(123,136)
    if rng.random()<.28:
        draw.rectangle((x,y,x+2,y+1),fill=(42,43,45))
image_asset("DragonLandscape", scene.resize((960,408), Image.Resampling.NEAREST), "landscape.png")
print("Dragon launch screen and original landscape prepared")


# Richer original voxel artwork and static launcher backdrops, no runtime GPU shader.
# Use a painter's algorithm over a height field; the warm sun and cool night
# variants share the geometry but use different palettes.
import math

def mix(a, b, t):
    t = max(0, min(1, t))
    return tuple(int(x+(y-x)*t) for x,y in zip(a,b))

def voxel_scene(night=False, dawn=False):
    W,H = 800,450
    im = Image.new("RGB",(W,H))
    d = ImageDraw.Draw(im)
    sky1, sky2 = ((13,18,48),(76,71,126)) if night else ((30,13,28),(225,106,65))
    for y in range(H):
        d.line((0,y,W,y),fill=mix(sky1,sky2,y/(H*.77)))
    if dawn:
        sky1, sky2 = (40,48,87),(245,173,124)
        for y in range(H):
            d.line((0,y,W,y),fill=mix(sky1,sky2,y/(H*.77)))
    sun = (211,222,255) if night else (255,212,144)
    sx, sy = (185,118) if dawn else (595,90)
    glow = Image.new("RGBA",(W,H))
    gd = ImageDraw.Draw(glow)
    for rad in range(128,0,-4):
        gd.ellipse((sx-rad,sy-rad,sx+rad,sy+rad),fill=(*sun,int(35*(1-rad/132))))
    im=Image.alpha_composite(im.convert("RGBA"),glow).convert("RGB")
    d=ImageDraw.Draw(im)
    d.rectangle((sx-26,sy-26,sx+26,sy+26),fill=sun)
    rand=random.Random(83 if dawn else 61)
    for _ in range(25):
        cx,cy=rand.randrange(W),rand.randrange(30,190)
        if night: d.rectangle((cx,cy,cx+2,cy+2),fill=(163,172,207))
        else:
            cw=rand.randrange(20,110)
            d.rectangle((cx,cy,cx+cw,cy+3),fill=mix(sky2,sky1,.62))
    for ridge,base,amp,col in [(0,233,64,(92,53,74)),(1,286,85,(64,46,59)),(2,331,70,(43,39,48))]:
        pts=[(0,H)]
        for x in range(0,W+16,16):
            y=base-int(amp*(.5+.5*math.sin(x*.009+ridge*2)+.19*math.sin(x*.034+ridge)))
            pts.extend([(x,y),(x+16,y)])
        pts.append((W,H))
        d.polygon(pts,fill=mix(col,(32,40,76),.48 if night else 0))
    def point(x,z,y):
        return (400+(x-z)*15,292+(x+z)*7-y*19)
    def block(x,z,y,top,left,right):
        p0=point(x,z,y); p1=point(x+1,z,y); p2=point(x+1,z+1,y); p3=point(x,z+1,y)
        q1=point(x+1,z,y-1);q2=point(x+1,z+1,y-1);q3=point(x,z+1,y-1)
        d.polygon([p0,p1,p2,p3],fill=top)
        d.polygon([p1,q1,q2,p2],fill=right)
        d.polygon([p3,p2,q2,q3],fill=left)
    for x,z in sorted(((x,z) for x in range(-15,17) for z in range(-12,20)),key=lambda v:sum(v)):
        height=round(1.9*math.sin(x*.28+(1.6 if dawn else 0))+1.7*math.cos(z*.26)+1.1*math.sin((x+z)*.34))
        green=(57,84,60) if night else (100,119,50)
        tint=rand.uniform(0,.23)
        top=mix(green,(155,153,91),tint)
        left=mix((64,49,40),(28,31,49),.55 if night else 0)
        right=mix(left,(15,18,25),.32)
        for level in range(height-3,height+1):
            block(x,z,level,top,left,right)
        if rand.random()<.027 and height>0:
            for k in range(1,4): block(x,z,height+k,(98,75,48),(60,42,33),(40,31,29))
            for k in range(3,5):
                for dx,dz in sorted(((i,j) for i in (-1,0,1) for j in (-1,0,1)),key=lambda v:sum(v)):
                    if k==4 and abs(dx)+abs(dz)>1: continue
                    leaves=mix(green,(25,43,32),.32)
                    block(x+dx,z+dz,height+k,leaves,mix(leaves,(12,24,21),.3),mix(leaves,(12,24,21),.5))
    return im

sunset=voxel_scene(False)
night=voxel_scene(True)
image_asset("DragonLandscape",sunset,"landscape.png")
image_asset("DragonControlLandscape",night,"night.png")
image_asset("DragonDawnLandscape",voxel_scene(dawn=True),"dawn.png")

def backdrop(with_scene):
    W,H=540,960
    bg=Image.new("RGB",(W,H))
    pix=bg.load()
    for y in range(H):
        for x in range(W):
            hot=math.exp(-(((x-W*.30)/(W*.76))**2+((y-H*.10)/(H*.38))**2)*2)
            lower=math.exp(-(((x-W*.86)/(W*.70))**2+((y-H*.84)/(H*.50))**2)*2)
            pix[x,y]=(int(12+54*hot+22*lower),int(8+7*hot+5*lower),int(12+13*hot+8*lower))
    if with_scene:
        terrain=sunset.resize((W,round(W*450/800)),Image.Resampling.LANCZOS)
        layer=Image.new("RGB",(W,H))
        layer.paste(terrain,(0,H-terrain.height))
        mask=Image.new("L",(W,H)); md=ImageDraw.Draw(mask)
        for y in range(H-terrain.height,H):
            md.line((0,y,W,y),fill=int(105*min(1,(y-(H-terrain.height))/150)))
        bg=Image.composite(layer,bg,mask)
    return bg

image_asset("DragonBackdrop",backdrop(False),"backdrop.png")
image_asset("DragonProfileBackdrop",backdrop(True),"profiles.png")
print("Liquid Glass edition backdrops and voxel scenes prepared")

# Build home-only artwork without changing the existing control/profile backgrounds.
from dragon_home_landscapes import render_home_landscape
from dragon_valley import forest_layers, branch, highlights
image_asset("DragonStream",highlights(),"stream.png")
for theme, asset in (("sunset", "DragonHomeSunset"), ("forest", "DragonHomeForest"), ("night", "DragonHomeNight")):
    # Prefer final composited artwork, never a raw archive or standalone game textures.
    panorama = Path(__file__).resolve().parent.parent / "branding" / ("valley-" + theme + ".jpg")
    artwork = Image.open(panorama).convert("RGB") if panorama.exists() else render_home_landscape(theme)
    assert artwork.size == (1000, 540)
    scene, crowns=forest_layers(artwork,theme)
    image_asset(asset,scene,theme+".png")
    for i,crown in enumerate(crowns):
        x=(i%2)*500
        mask=crown.crop((x,112,x+500,418)).getchannel("A")
        tile=Image.new("RGBA",mask.size,"white")
        tile.putalpha(mask)
        image_asset(asset+"Tree"+str(i),tile,theme+"Tree"+str(i)+".png")
    for side, suffix in enumerate(("Left","Right")):
        image_asset(asset+suffix,branch(theme,side),theme+suffix+".png")
print("Three high-resolution home landscapes prepared")

# Real Xbox Series Carbon Black photograph, Der. Bellemer, CC BY-SA 4.0.
# Keep the original immutable checksum; the cropped derivative retains the same licence.
# Optional fallback keeps offline builds usable; no runtime network request.
import hashlib, io, urllib.request
try:
    url="https://upload.wikimedia.org/wikipedia/commons/7/7c/Xbox_Wireless_Controller_Carbon_Black.jpg"
    request=urllib.request.Request(url,headers={"User-Agent":"DragonLauncherBuild/1.0 (https://github.com/TheusCor/DragonLauncher-iOS)"})
    with urllib.request.urlopen(request,timeout=25) as response:
        data=response.read(6000000)
    if hashlib.sha1(data).hexdigest()!="548a924fc5db067d8dcc00a2a92271ce86f8f1c5": raise ValueError("Unexpected Xbox photo checksum")
    source=Image.open(io.BytesIO(data)).convert("RGB")
    w,h=source.size
    crop=source.crop((round(.14*w),round(.12*h),round(.87*w),round(.81*h)))
    crop.thumbnail((1000,1000),Image.Resampling.LANCZOS)
    from dragon_xbox_artwork import controller_cutout, gamepad_hero
    cutout=controller_cutout(crop,trim_xbox_shadow=True)
    assert cutout.size==crop.size and cutout.mode=="RGBA"
    assert cutout.getpixel((cutout.width//2,round(cutout.height*.92)))[3] < 5
    image_asset("DragonXboxPhoto",cutout,"xbox.png")
    image_asset("DragonGamepadHero",gamepad_hero(sunset),"hero.jpg")
    print("Licensed Xbox photograph prepared")
except Exception as exc:
    print("::warning::Xbox photograph unavailable; using existing vector fallback: "+str(exc))
    from dragon_xbox_artwork import gamepad_hero
    image_asset("DragonGamepadHero",gamepad_hero(sunset),"hero.jpg")

from dragon_avatar import paint
image_asset("DragonClassic",paint(),"classic.png")
