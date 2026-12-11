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
