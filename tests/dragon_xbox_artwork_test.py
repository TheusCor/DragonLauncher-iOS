from pathlib import Path
import sys
from PIL import Image,ImageDraw
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"scripts"))
from dragon_xbox_artwork import controller_cutout,gamepad_hero
im=Image.new("RGB",(200,120),"white")
d=ImageDraw.Draw(im);d.rounded_rectangle((20,20,180,100),radius=18,fill=(25,25,25));d.ellipse((90,40,110,60),fill="white")
cut=controller_cutout(im)
assert cut.size==im.size and cut.mode=="RGBA"
assert cut.getpixel((0,0))[3]==0 and cut.getpixel((100,50))[3]==255
assert gamepad_hero(im,cut).size==(1000,500)
print("Xbox cutout preserves light interior details and transparent backdrop")

# A pale gray floor between the grips is not an edge-flood candidate.
shadow=Image.new("RGB",(200,120),(225,225,225));dr=ImageDraw.Draw(shadow);dr.rectangle((20,10,180,113),fill=(25,25,25));dr.rectangle((66,91,140,119),fill=(90,90,90));dr.ellipse((93,20,107,34),fill="white")
trim=controller_cutout(shadow,trim_xbox_shadow=True)
assert trim.getpixel((100,110))[3]==0 and trim.getpixel((100,27))[3]==255
print("Calibrated Xbox shadow trim passed")

# Validate the actual generated PNG when the pinned download is available.
asset=Path("Natives/Assets.xcassets/DragonXboxPhoto.imageset/xbox.png")
if asset.exists():
    actual=Image.open(asset).convert("RGBA")
    assert actual.getpixel((actual.width//2,round(actual.height*.92)))[3]<5
    assert actual.getpixel((round(actual.width*.535),round(actual.height*.16)))[3]>200
    print("Actual Xbox asset: transparent grip gap and opaque emblem")
# Verify all normalized overlay rects stay inside the photo and remain distinct.
import re
source=Path("Natives/input/DragonXboxDiagram.m").read_text()
coords=source.split("photoCenters[][4]=",1)[1].split(";",1)[0]
rects=[tuple(map(float,match)) for match in re.findall(r"\{([.\d]+),([.\d]+),([.\d]+),([.\d]+)\}",coords)]
assert len(rects)==17 and len(set(rects))==17
for x,y,w,h in rects: assert 0<=x-w/2<x+w/2<=1 and 0<=y-h/2<y+h/2<=1
print("17 calibrated overlay positions within photo bounds")

# No overlapping shoulder/face button hit areas in the calibrated photo.
for i,j in ((0,2),(1,3),(3,10)):
    x,y,w,h=rects[i];u,v,a,b=rects[j]
    assert abs(x-u)>=(w+a)/2 or abs(y-v)>=(h+b)/2,(i,j)
print("Shoulder and face-button hit areas do not overlap")
