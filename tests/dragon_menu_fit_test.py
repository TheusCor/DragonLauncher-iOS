"""Compile the actual runtime sizing function, using points rather than pixels."""
from pathlib import Path
import os
import subprocess
import tempfile

source = Path("Natives/SurfaceViewController+Navigation.m").read_text()
start = source.index("typedef struct { double width, height, row, header; } DragonSideMenuSize;")
end = source.index("@implementation SurfaceViewController(Navigation)", start)
harness = source[start:end] + r"""
#include <assert.h>
int main(void){
    DragonSideMenuSize phone=DragonSideMenuFit(852-59-59,393-21);
    assert(phone.header==0 && phone.row==44 && phone.height==352);
    assert(phone.width>=316 && phone.width<=330);
    DragonSideMenuSize small=DragonSideMenuFit(568,320);
    assert(small.height==small.row*6 && small.row>=44 && small.header==0);
    DragonSideMenuSize tablet=DragonSideMenuFit(1024,768);
    assert(tablet.header==46 && tablet.height==46+8*tablet.row);
    for(int w=320;w<=1400;w+=5)for(int h=240;h<=1024;h++){
        DragonSideMenuSize m=DragonSideMenuFit(w,h);
        assert(m.width+34<=w && m.width>=286);
        assert(m.height+16<=h && m.row>=44 && m.row<=49);
        assert((int)(m.height-m.header)%(int)m.row==0);
        if(h>=368)assert(m.height==8*m.row+m.header);
        if(h<414)assert(m.header==0);
    }
    return 0;
}
"""
with tempfile.TemporaryDirectory() as temp:
    binary = Path(temp) / "menu"
    subprocess.run([os.environ.get("CC","cc"), "-std=c11", "-Wall", "-Wextra",
                    "-Werror", "-x", "c", "-", "-o", str(binary)], input=harness,
                   text=True, check=True)
    subprocess.run([str(binary)], check=True)
assert source.count("DragonSideMenuFit(bounds.size.width-safe.left-safe.right,")==2
assert "self.menuView.rowHeight=fit.row" in source
assert "self.menuView.tableHeaderView=nil" in source
assert "self.menuView.scrollEnabled=NO" not in source
for label in ["textLabel","detailTextLabel"]:
    assert f"cell.{label}.numberOfLines=1;" in source
    assert f"cell.{label}.adjustsFontSizeToFitWidth=YES;" in source
assert "cell.detailTextLabel.font=[UIFont systemFontOfSize:12" in source
assert source.count("@[@2,@4,@5,@7,@8,@3,@1,@0][indexPath.row]")==2
assert "contextMenuConfigurationForRowAtIndexPath:" in source and "path.row!=4" in source
assert "dragonActivateGamepadMenuSelection" in source
print("Dragon side menu: 8 complete iPhone 15 rows, small-screen scroll, header and control contracts passed")
