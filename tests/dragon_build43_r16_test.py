"""Check the UIKit contracts and execute the actual scalar layout math without UIKit."""
from pathlib import Path
import subprocess
import tempfile

surface = Path("Natives/SurfaceViewController.m").read_text()
keys = surface.split("@implementation DragonGamepadKeyboardController")[1].split("@end")[0]
native = Path("Natives/input/DragonNativeGamepad.m").read_text()
monitor = Path("Natives/input/DragonGamepadMonitor.m").read_text()
home = Path("Natives/LauncherProfilesViewController.m").read_text()
assert "self.typed appendString:text" in keys and "self.typed deleteCharactersInRange" in keys
assert "self.externalText=YES" in keys and "self.typed setString" in keys
assert not any("self.typed" in line for line in keys.splitlines() if "NSUserDefaults" in line)
assert "self.editingFavorite>=0" in keys and "NSLineBreakByTruncatingHead" in keys
assert "held!=DNX" in native and "self.deleteAt>0" in native
assert "return !self.assignmentOpen && !self.commandsOpen && !self.browsingHistory" in keys
assert "DragonXboxPhoto" in monitor and "b & ~self.buttons" in monitor
assert "UIAccessibilityIsReduceMotionEnabled()" in monitor and "removeFromSuperlayer" in monitor
assert "CGRectIntersectsRect(capsule" in surface and "(!isGrabbing&&!typing)" in surface
assert "self.dragonHomeBody.axis = axis" in home and "UIContentSizeCategoryIsAccessibilityCategory" in home
assert "dragon.landscape_subtitle" not in home and "self.gameConfigDetails" in home
layout = keys.split("CGRect safe=self.view.safeAreaLayoutGuide.layoutFrame;")[1].split("self.panel.frame=")[0]
layout = layout.replace("self.assignmentOpen", "assignment")
frame = keys.split("self.panel.frame=CGRectMake(")[1].split(");")[0]
program = """
#include <math.h>
#include <assert.h>
#define MIN fmin
#define MAX fmax
#define CGFloat double
#define BOOL int
#define CGRectGetMidX(r) ((r).size.width/2)
#define CGRectGetMaxY(r) ((r).size.height)
static void check(double width,double height,int assignment){
    struct {struct {double width,height;} size;} safe={{width,height}};
""" + layout + """
    double rect[]={""" + frame + """};
    assert(rect[0]>=0 && rect[1]>=0 && rect[0]+w<=width && rect[1]+h<=height);
    assert(fabs(rect[0]+w/2-width/2)<.01);
    if(width==734 && height==372 && !assignment){
        assert(rect[1]>height/2 && w>=460 && w<510 && h<165);
    }
}
int main(void){
    for(int a=0;a<2;a++){
        check(734,372,a);check(393,759,a);check(320,548,a);check(568,300,a);
        check(1194,790,a);
    }
    return 0;
}
"""
with tempfile.TemporaryDirectory() as d:
    binary = str(Path(d)/"layout")
    subprocess.run(["cc","-std=c11","-x","c","-","-lm","-o",binary],input=program,text=True,check=True)
    subprocess.run([binary],check=True)
print("R16 keyboard geometry, monitor and Home contracts passed")

drawer = Path("Natives/LauncherMenuViewController.m").read_text()
prefs = Path("Natives/LauncherPreferencesViewController.m").read_text()
assert "self.options[i].action != nil" in drawer and "return self.visibleRoutes.count" in drawer
assert "activateRoute:self.visibleRoutes[indexPath.row].integerValue" in drawer
direct = drawer.split("- (void)openDragonPage:")[1].split("- (void)restoreHighlightedSelection")[0]
assert "[self activateRoute:index]" in direct and "selectRowAtIndexPath" not in direct
assert "self.dragonStackedValues && realUIIdiom!=UIUserInterfaceIdiomTV" in prefs
assert "if(!self.selectedMode)return;" in home and "self.touchCross.hidden" in home
assert "dragon.control_settings" not in home and "dragon.touch_next" not in home
