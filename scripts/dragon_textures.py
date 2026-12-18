"""Optional local art preparation. Use a supplied textures archive, never upload raw assets.
python scripts/dragon_textures.py <zip> then blender -b -P scripts/dragon_rig.py
"""
from PIL import Image, ImageOps, ImageEnhance
import sys, zipfile, io
from pathlib import Path
from dragon_home_landscapes import render_home_landscape

archive=zipfile.ZipFile(sys.argv[1])
def read_tile(name):
    entry=archive.getinfo('textures/'+('entity/' if name=='steve' else 'blocks/')+name+'.png')
    if entry.file_size>262144: raise ValueError(name)
    image=Image.open(io.BytesIO(archive.read(entry)))
    if image.size!=((64,32) if name=='steve' else (16,16)): raise ValueError(name)
    return image.convert('RGBA')

im=read_tile('steve')
s=Image.new("RGBA",(64,64));s.paste(im,(0,0))
for x,dest in [(0,16),(40,32)]:
 for u,v,w,h,du in [(4,0,4,4,4),(8,0,4,4,8),(0,4,4,12,8),(4,4,4,12,4),(8,4,4,12,0),(12,4,4,12,12)]:
    s.paste(ImageOps.mirror(im.crop((x+u,16+v,x+u+w,16+v+h))),(dest+du,48+v))
s.save('DragonClassic.png')
for theme in ('sunset','forest','night'):
    night=theme=='night'
    tex={}
    for name in 'grass_side grass_side_overlay grass_top log_oak log_spruce leaves_oak leaves_spruce dirt tallgrass flower_rose'.split():
        tile=read_tile(name)
        if name in ['leaves_oak','leaves_spruce','grass_top','grass_side_overlay','tallgrass']:
            col=('#1b3916','#97df39') if 'leaves' in name else ('#43691a','#c6f643')
            if theme=='forest':col=('#113d0d','#80ee44')
            if night:col=('#142036','#41908e')
            rgb=ImageOps.colorize(tile.convert('L'),*col,blackpoint=22,whitepoint=185)
            rgb.putalpha(tile.getchannel('A'));tile=rgb
        elif night:tile=ImageEnhance.Brightness(tile).enhance(.52)
        tex[name]=tile
    tex['bank']=Image.alpha_composite(tex['grass_side'],tex['grass_side_overlay'])
    tex['leaf']=tex['leaves_spruce' if night else 'leaves_oak']
    tex['wood']=tex['log_spruce' if night else 'log_oak']
    im=render_home_landscape(theme,tex)
    im.save('branding/valley-'+theme+'.jpg',quality=92,optimize=True)
