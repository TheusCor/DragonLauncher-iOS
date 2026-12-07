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
