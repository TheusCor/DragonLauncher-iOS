"""Compile the production UV math without UIKit. Run from the repository root."""
from pathlib import Path
import os, re, subprocess, tempfile

src = Path("Natives/DragonLobby.h").read_text()
rig = Path("Natives/DragonRig.inc").read_text()
box = src.split("- (void)box:", 1)[1].split("- (void)applySkin:", 1)[0]
apply = src.split("- (void)applySkin:(UIImage *)skin {", 1)[1]

# Keep the projection and atlas lookup identical to the shipping implementation.
def extract(pattern, section):
    found = re.search(pattern, section, re.S)
    assert found, f"Update UV harness for changed production code: {pattern}"
    return found[1]

atlas = extract(r"(CGRect base\[\].*?CGRect outer\[\].*?;)", apply)
rects = extract(r"(CGFloat u=uv\.origin\.x.*?)(?=\s*CGFloat W=)", box)
side = extract(r"int side=(.*?);", box)
mirror = extract(r"BOOL mirror=(.*?);", apply)
base = extract(r"uv:base\[(.*?)\]", apply)
layers = extract(r"const CGRect \*detail=\((.*?)\)\?&outer\[i\]:NULL;", apply)
offset = extract(r"CGRect detail=(CGRectOffset.*?);", box)
detect = extract(r"(static BOOL DLSlimArmNet.*?\n\})", src)
assert apply.count("[self box:") == 1 and "outer:detail" in apply
assert "inflate" not in box and "paint.frame=surface.bounds" in box
assert "surface=flipped;" in box and "CALayer *surface=face;" in box
assert box.index("[self.frontSkin addSublayer:self.lids]") < box.index("[surface addSublayer:paint]")
assert "paint.transform" not in box and "paint.zPosition" not in box
assert "CGImageCreateWithImageInRect(image,detail)" in box
home = Path("Natives/LauncherProfilesViewController.m").read_text()
assert "self.figure.slimArms=DLLocalSlim(local.CGImage)" in home
assert "home.figure.slimArms=result.slim" in home
split = extract(r"(DragonBone bone=DragonBones\[i\];.*?)(?=\s*CATransformLayer \*piece)", apply)
program = r"""
#include <stdio.h>
typedef double CGFloat;
typedef int BOOL;
#define NO 0
#define YES 1
#include <assert.h>
""" + detect + r"""
typedef struct { double x,y; } CGPoint;
typedef struct { double width,height; } CGSize;
typedef struct { CGPoint origin; CGSize size; } CGRect;
#define CGRectMake(x,y,w,h) ((CGRect){{x,y},{w,h}})
typedef struct { CGFloat x,pivot,offset,w,h,d; } DragonBone;
static CGRect CGRectOffset(CGRect r,double x,double y) {
    r.origin.x+=x;
    r.origin.y+=y;
    return r;
}
static const DragonBone DragonBones[] = {
""" + rig + r"""
};
int main(void) {
    unsigned char alpha[256]={0};
    assert(!DLSlimArmNet(alpha));
    alpha[15*16+13]=255;
    assert(DLSlimArmNet(alpha));
    alpha[4*16+14]=255;
    assert(!DLSlimArmNet(alpha));
    alpha[4*16+14]=0;
    alpha[2*16+15]=128;
    assert(!DLSlimArmNet(alpha));
""" + atlas + r"""
for (int height=32; height<=64; height+=32)
for (int slim=0; slim<2; ++slim)
for (int i=0; i<6; ++i) {
    int legacy=height==32,arm=i==2||i==3;
    int mirror=""" + mirror + r""";
    for (int layer=0; layer<=(""" + layers + r"""); ++layer)
    for (int segment=0; segment<=arm; ++segment) {
        const CGRect *ink=&outer[i];
        CGRect uv=base[""" + base + r"""];
""" + split.replace("self.slimArms", "slim") + r"""
        DragonBone b=bone;
""" + rects + r"""
        for (int k=0; k<6; ++k) {
            int side=""" + side + r""";
            const CGRect *outer=ink;
            CGRect r=layer?""" + offset + r""":rects[side];
            printf("%d %d %d %d %d %d %d %g %g %g %g\n",height,slim,i,layer,segment,k,mirror,
                r.origin.x,r.origin.y,r.size.width,r.size.height);
        }
    }
}
return 0;
}
"""
with tempfile.TemporaryDirectory() as directory:
    source, binary = Path(directory)/"uv.c", Path(directory)/"uv"
    source.write_text(program)
    subprocess.run([os.environ.get("CC","cc"),"-std=c11","-Wall","-Wextra","-Werror",
                    "-Wno-missing-braces",str(source),"-o",str(binary)], check=True)
    rows = subprocess.check_output([str(binary)], text=True).splitlines()

# Atlas net origin and unsegmented box dimensions, independent of front UVs.
nets = (((0,0),(16,16),(40,16),(32,48),(0,16),(16,48)),
        ((32,0),(16,32),(40,32),(48,48),(0,32),(0,48)))
expected = {}
for height in (32,64):
    for slim in (0,1):  # A stale slim flag must be ignored for a legacy image.
        for i in range(6):
            arm = i in (2,3)
            reflected = height == 32 and i in (3,5)
            w = 8 if i < 2 else 3 if arm and slim and height == 64 else 4
            d = 8 if i == 0 else 4
            h = 6 if arm else 8 if i == 0 else 12
            for layer in range(2 if height==64 or i==0 else 1):
                x,y = nets[layer][i-int(reflected)]
                for segment in range(2 if arm else 1):
                    v = y+d+segment*h
                    left,right = (x,v,d,h),(x+d+w,v,d,h)
                    if reflected: left,right = right,left
                    faces = ((x+d,v,w,h),(x+2*d+w,v,w,h),left,right,
                             (x+d,v,w,1) if segment else (x+d,y,w,d),
                             (x+d,v+h-1,w,1) if arm and not segment else (x+d+w,y,w,d))
                    for k,rect in enumerate(faces):
                        expected[height,slim,i,layer,segment,k] = (int(reflected),*rect)
for row in rows:
    key = tuple(map(int,row.split()[:6]))
    value = tuple(map(float,row.split()[6:]))
    _,x,y,w,h = value
    assert 0<=x<x+w<=64 and 0<=y<y+h<=key[0], (key,value)
    want = expected.pop(key)
    assert value == want, (key,value,want)
assert not expected, list(expected)[:3]
print(f"{len(rows)} skin UV crops passed: classic, slim, legacy, mirror, elbow caps and outer layers")
