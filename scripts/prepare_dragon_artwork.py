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
