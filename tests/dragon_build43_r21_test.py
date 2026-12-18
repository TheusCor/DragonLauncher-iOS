from pathlib import Path
from PIL import Image
home=Path('Natives/LauncherProfilesViewController.m').read_text()
for s in ('textures/entity/steve.png','textures/entity/player/wide/steve.png',
          'entry.uncompressedSize>262144','home.skinGeneration==ticket',
          'if(data || !dir.length)return;', 'QOS_CLASS_UTILITY'):
    assert s in home,s
assert home.index('if(data || !dir.length)return;')<home.index('UIImage *classic=DragonClientSkin(dir)')
assert 'extractFilesTo' not in home
for name in ('sunset','forest','night'):
    with Image.open('branding/valley-'+name+'.jpg') as im:
        assert im.size==(1000,540) and im.format=='JPEG'
        im.verify()
print('R21 client skin precedence, read-only lookup and textured panoramas passed')
