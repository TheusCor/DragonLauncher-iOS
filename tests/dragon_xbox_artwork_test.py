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
