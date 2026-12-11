#import "DragonNativeGamepad.h"
#import "ControllerInput.h"
#import "../SurfaceViewController.h"
#import "../LauncherPreferences.h"
#import "../LauncherPrefContCfgViewController.h"
#import "../LauncherNavigationController.h"
#import "DragonTabNavigation.h"

@protocol DragonNativeSectionNavigation <NSObject>
@optional
- (BOOL)dragonGamepadStepSection:(NSInteger)direction;
- (void)dragonCloseQuickGuide;
@end

enum { DNUp=1, DNDown=2, DNLeft=4, DNRight=8, DNA=16, DNB=32, DNL=64, DNR=128, DNQuick=256, DNQuickMenu=512 };
@interface DragonNativeGamepad ()
@property(nonatomic,weak) UIWindow *window;
@property(nonatomic,strong) CADisplayLink *link;
@property(nonatomic,strong) UIView *outline;
@property(nonatomic,weak) UIView *selected;
@property(nonatomic,weak) UIViewController *scope;
@property(nonatomic,weak) GCController *controller;
@property(nonatomic) unsigned previous;
@property(nonatomic) BOOL armed;
@property(nonatomic) BOOL mouseMode;
@property(nonatomic) CGPoint cursorPoint;
@property(nonatomic,strong) UIImageView *cursor;
@property(nonatomic,weak) UIViewController *front;
@end
@implementation DragonNativeGamepad
- (instancetype)initWithWindow:(UIWindow *)window {
    if((self=[super init])){self.window=window;}
    return self;
}
- (void)start {
    if(self.link)return;
    self.link=[CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
    self.link.preferredFramesPerSecond=30;
    [self.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
- (void)clear {
    [self.outline removeFromSuperview];self.outline=nil;self.selected=nil;
    [self.cursor removeFromSuperview];self.cursor=nil;
}
- (void)stop {
    [self.link invalidate];self.link=nil;[self clear];self.scope=nil;self.controller=nil;self.armed=NO;self.previous=0;
}
// Only the foremost native screen; never the Minecraft surface or Dragon Menu.
- (UIViewController *)modalAbove:(UIViewController *)root {
    if(root.presentedViewController&&!root.presentedViewController.isBeingDismissed)return root.presentedViewController;
    if([root isKindOfClass:UINavigationController.class]){
        UIViewController *top=((UINavigationController *)root).topViewController;
        return top? [self modalAbove:top]:nil;
    }
    for(UIViewController *child in root.childViewControllers){
        if(child.isViewLoaded&&child.view.window==self.window){
            UIViewController *presented=[self modalAbove:child];
            if(presented)return presented;
        }
    }
    return nil;
}
- (UIViewController *)nativeScope {
    UIViewController *root=self.window.rootViewController;if(!root)return nil;
    UIViewController *scope=root,*next;
    while((next=[self modalAbove:scope])&&next!=scope)scope=next;
    if(scope==root&&[root isKindOfClass:SurfaceViewController.class])return nil;
    if([scope isKindOfClass:UIAlertController.class]||scope.isBeingDismissed||scope.isBeingPresented)return nil;
    return scope;
}
- (BOOL)visible:(UIView *)view {
    if(!view||view.window!=self.window||CGRectIsEmpty(view.bounds))return NO;
    for(UIView *v=view;v;v=v.superview)if(v.hidden||v.alpha<.05||!v.userInteractionEnabled)return NO;
    CGRect rect=[view convertRect:view.bounds toView:self.window];
    CGRect shown=CGRectIntersection(rect,self.window.bounds);
    for(UIView *v=view.superview;v&&v!=self.window;v=v.superview)
        if(v.clipsToBounds)shown=CGRectIntersection(shown,[v convertRect:v.bounds toView:self.window]);
    if(CGRectIsNull(shown)||shown.size.width<8||shown.size.height<8)return NO;
    CGPoint p=CGPointMake(CGRectGetMidX(shown),CGRectGetMidY(shown));
    UIView *hit=[self.window hitTest:p withEvent:nil];
    return hit&&(hit==view||[hit isDescendantOfView:view]||[view isDescendantOfView:hit]);
}
- (BOOL)supportedControl:(UIView *)view {
    if(![view isKindOfClass:UIControl.class]||!((UIControl *)view).enabled)return NO;
    if([view isKindOfClass:UIButton.class]){
        UIButton *b=(UIButton *)view;
        if(@available(iOS 14.0,*))if(b.menu&&b.showsMenuAsPrimaryAction)return NO;
        return b.allTargets.count>0;
    }
    return [view isKindOfClass:UISwitch.class]||[view isKindOfClass:UITextField.class]||[view isKindOfClass:UISlider.class];
}
- (void)collect:(UIView *)view into:(NSMutableArray<UIView *> *)items {
    if(!view||view.hidden||view.alpha<.05||!view.userInteractionEnabled||view==self.outline)return;
    if([view isKindOfClass:UITableViewCell.class]){
        UITableViewCell *cell=(UITableViewCell *)view;
        if(cell.selectionStyle!=UITableViewCellSelectionStyleNone&&[self visible:cell])[items addObject:cell];
        // Still expose enabled switch, slider, or text field accessories.
    }
    if([self supportedControl:view]&&[self visible:view]){[items addObject:view];return;}
    for(UIView *sub in view.subviews)[self collect:sub into:items];
}
- (UITableView *)tableFor:(UIView *)v {
    for(UIView *p=v;p;p=p.superview)if([p isKindOfClass:UITableView.class])return (UITableView *)p;
    return nil;
}
- (void)focus:(UIView *)view {
    self.selected=view;
    if(!view){[self clear];return;}
    if(!self.outline){
        self.outline=[UIView new];self.outline.userInteractionEnabled=NO;self.outline.isAccessibilityElement=NO;
        self.outline.layer.borderWidth=2.5;self.outline.layer.cornerRadius=9;
        self.outline.layer.borderColor=[UIColor colorWithRed:1 green:.66 blue:.29 alpha:1].CGColor;
        [self.window addSubview:self.outline];
    }
    self.outline.frame=CGRectIntersection([view convertRect:view.bounds toView:self.window],self.window.bounds);
    [self.window bringSubviewToFront:self.outline];
}
- (UIViewController *)frontOf:(UIViewController *)scope {
    if([scope isKindOfClass:UISplitViewController.class]){
        UISplitViewController *split=(id)scope;
        // The launcher detail is explicitly a LauncherNavigationController.
        // Avoid relying on a split-column position across rotations.
        for(UIViewController *column in split.viewControllers)
            if([column isKindOfClass:LauncherNavigationController.class])return [self frontOf:column];
        UIViewController *detail=split.viewControllers.lastObject;
        if(detail)return [self frontOf:detail];
    }
    if([scope isKindOfClass:UINavigationController.class])return ((UINavigationController *)scope).topViewController?:scope;
    return scope;
}
- (UIScrollView *)scrollIn:(UIView *)view {
    if(!view||view.hidden||view.alpha<.05||!view.userInteractionEnabled)return nil;
    if([view isKindOfClass:UIScrollView.class]){
        UIScrollView *s=(id)view;
        if(s.scrollEnabled&&s.contentSize.height+s.adjustedContentInset.top+s.adjustedContentInset.bottom>s.bounds.size.height+1&&[self visible:s])return s;
    }
    for(UIView *v in view.subviews){UIScrollView *s=[self scrollIn:v];if(s)return s;}return nil;
}
- (BOOL)scrollAmount:(CGFloat)amount {
    UIScrollView *scroll=nil;
    for(UIView *v=self.selected;v;v=v.superview)if([v isKindOfClass:UIScrollView.class]){scroll=(id)v;break;}
    if(!scroll)scroll=[self scrollIn:self.front.view];
    if(!scroll)return NO;
    CGFloat low=-scroll.adjustedContentInset.top,high=MAX(low,scroll.contentSize.height-scroll.bounds.size.height+scroll.adjustedContentInset.bottom);
    CGFloat next=MIN(high,MAX(low,scroll.contentOffset.y+amount));
    if(fabs(next-scroll.contentOffset.y)<.1)return NO;
    [scroll setContentOffset:CGPointMake(scroll.contentOffset.x,next) animated:NO];
    if(self.selected&&![self visible:self.selected]){[self.outline removeFromSuperview];self.outline=nil;self.selected=nil;}
    return YES;
}
- (BOOL)stepTabs:(NSInteger)direction {
    UIViewController *front=self.front;
    if([front respondsToSelector:@selector(dragonGamepadStepSection:)]) {
        // Explicit, public app-owned selector for Studio/segmented pages.
        if([(id<DragonNativeSectionNavigation>)front dragonGamepadStepSection:direction])return YES;
    }
    UINavigationController *nav=[front isKindOfClass:UINavigationController.class]?(id)front:front.navigationController;
    if(![nav isKindOfClass:LauncherNavigationController.class]&&[self.scope isKindOfClass:UISplitViewController.class]){
        for(UIViewController *column in ((UISplitViewController *)self.scope).viewControllers)
            if([column isKindOfClass:LauncherNavigationController.class]){nav=(id)column;break;}
    }
    return [nav isKindOfClass:LauncherNavigationController.class]&&[(LauncherNavigationController *)nav dragonGamepadStepTab:direction];
}
- (BOOL)scroll:(NSInteger)direction {
    UIScrollView *scroll=nil;
    for(UIView *v=self.selected;v;v=v.superview)if([v isKindOfClass:UIScrollView.class]){scroll=(id)v;break;}
    if(!scroll)scroll=[self scrollIn:self.front.view];
    if(!scroll)return NO;
    CGFloat low=-scroll.adjustedContentInset.top,high=MAX(low,scroll.contentSize.height-scroll.bounds.size.height+scroll.adjustedContentInset.bottom);
    CGFloat next=MIN(high,MAX(low,scroll.contentOffset.y+direction*MAX(52,scroll.bounds.size.height*.65)));
    if(fabs(next-scroll.contentOffset.y)<1)return NO;
    [scroll setContentOffset:CGPointMake(scroll.contentOffset.x,next) animated:NO];
    [self clear];return YES;
}
- (void)activate:(UIView *)v {
    if(![self visible:v])return;
    if([v isKindOfClass:UISwitch.class]){
        UISwitch *s=(id)v;if(s.enabled){[s setOn:!s.on animated:YES];[s sendActionsForControlEvents:UIControlEventValueChanged];}
    }else if([v isKindOfClass:UITextField.class]){
        if(((UITextField *)v).enabled)[v becomeFirstResponder];
    }else if([v isKindOfClass:UIButton.class]&&[self supportedControl:v]){
        UIButton *b=(id)v;
        if(b.allControlEvents&UIControlEventPrimaryActionTriggered)[b sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
        else if(b.allControlEvents&UIControlEventTouchUpInside)[b sendActionsForControlEvents:UIControlEventTouchUpInside];
    }else if([v isKindOfClass:UITableViewCell.class]){
        UITableView *table=[self tableFor:v];NSIndexPath *path=[table indexPathForCell:(id)v];
        if(!path||!table.allowsSelection||![table.delegate respondsToSelector:@selector(tableView:didSelectRowAtIndexPath:)])return;
        if([table.delegate respondsToSelector:@selector(tableView:willSelectRowAtIndexPath:)])path=[table.delegate tableView:table willSelectRowAtIndexPath:path];
        if(!path)return;
        [table selectRowAtIndexPath:path animated:NO scrollPosition:UITableViewScrollPositionNone];
        [table.delegate tableView:table didSelectRowAtIndexPath:path];
    }
}
- (UINavigationController *)navigationFor:(UIView *)v scope:(UIViewController *)scope {
    for(UIResponder *r=v;r;r=r.nextResponder){
        if([r isKindOfClass:UINavigationController.class])return (id)r;
        if([r isKindOfClass:UIViewController.class]&&((UIViewController *)r).navigationController)return ((UIViewController *)r).navigationController;
    }
    if([scope isKindOfClass:UINavigationController.class])return (id)scope;
    return self.front.navigationController?:scope.navigationController;
}
- (BOOL)hasEditingView:(UIView *)view {
    if(view.isFirstResponder&&([view isKindOfClass:UITextField.class]||[view isKindOfClass:UITextView.class]))return YES;
    for(UIView *child in view.subviews)if([self hasEditingView:child])return YES;
    return NO;
}
- (void)back:(UIViewController *)scope {
    if([self hasEditingView:scope.view]){[scope.view endEditing:YES];return;}
    UINavigationController *nav=[self navigationFor:self.selected scope:scope];
    if(nav.viewControllers.count>1){[nav popViewControllerAnimated:YES];return;}
    if([nav.topViewController isKindOfClass:LauncherPrefContCfgViewController.class]){
        [(LauncherPrefContCfgViewController *)nav.topViewController dragonGamepadBack];return;
    }
    // Never bypass save/discard prompts or modalInPresentation.
    UIViewController *modal=nav?:scope;
    if(modal.presentingViewController&&!modal.modalInPresentation&&![modal isKindOfClass:UIAlertController.class])
        [modal dismissViewControllerAnimated:YES completion:nil];
}
- (void)tick {
    if(UIApplication.sharedApplication.applicationState!=UIApplicationStateActive||!getPrefBool(@"control.dragon_native_gamepad")){
        [self clear];self.scope=nil;self.armed=NO;return;
    }
    UIViewController *scope=[self nativeScope];
    if(!scope){[self clear];self.scope=nil;self.armed=NO;return;}
    GCController *controller=[ControllerInput activeControllerForMonitoring];
    if(!controller||![GCController.controllers containsObject:controller])
        for(GCController *c in GCController.controllers)if(c.extendedGamepad){controller=c;break;}
    if(!controller.extendedGamepad||![GCController.controllers containsObject:controller]){
        [self clear];self.controller=nil;self.armed=NO;return;
    }
    GCExtendedGamepad *p=controller.extendedGamepad;unsigned held=0;
    float x=p.leftThumbstick.xAxis.value,y=p.leftThumbstick.yAxis.value;
    if(p.dpad.up.pressed||y>.62)held|=DNUp;
    if(p.dpad.down.pressed||y<-.62)held|=DNDown;
    if(p.dpad.left.pressed||x<-.62)held|=DNLeft;
    if(p.dpad.right.pressed||x>.62)held|=DNRight;
    if(p.buttonA.pressed)held|=DNA;if(p.buttonB.pressed)held|=DNB;
    if(p.leftShoulder.pressed)held|=DNL;if(p.rightShoulder.pressed)held|=DNR;
    if(p.buttonOptions.pressed)held|=DNQuick;if(p.buttonMenu.pressed)held|=DNQuickMenu;
    BOOL mouse=getPrefBool(@"control.dragon_native_mouse");
    UIViewController *front=[self frontOf:scope];
    if(scope!=self.scope||front!=self.front||controller!=self.controller||mouse!=self.mouseMode){self.front=front;[self clear];self.scope=scope;self.controller=controller;self.mouseMode=mouse;self.cursorPoint=CGPointMake(CGRectGetMidX(self.window.bounds),CGRectGetMidY(self.window.bounds));self.armed=NO;}
    float rightY=p.rightThumbstick.yAxis.value;
    if(!self.armed){if(!held&&hypot(x,y)<.18&&fabs(rightY)<.18){self.armed=YES;self.previous=0;}return;}
    unsigned edge=held&~self.previous;self.previous=held;
    if((edge&(DNQuick|DNQuickMenu))&&p.buttonOptions.pressed&&p.buttonMenu.pressed&&[front respondsToSelector:@selector(dragonCloseQuickGuide)]){[(id<DragonNativeSectionNavigation>)front dragonCloseQuickGuide];[self clear];self.armed=NO;return;}
    if(edge&(DNL|DNR)){
        int direction=DragonTabShoulderDirection((edge&DNL)!=0,(edge&DNR)!=0,(held&DNL)!=0,(held&DNR)!=0);
        if(!direction)return;
        if([self stepTabs:direction]){[self clear];self.armed=NO;return;}
        // Shoulders are page navigation, not vertical scroll. RS handles scroll.
        return;
    }
    if(fabs(rightY)>.20)[self scrollAmount:-copysign((fabs(rightY)-.20)/.80*19,rightY)];
    if(mouse){
        if(edge&DNB){[self back:scope];[self clear];self.armed=NO;return;}
        if(!self.cursor){self.cursor=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"MousePointer"]];self.cursor.userInteractionEnabled=NO;[self.window addSubview:self.cursor];}
        float dx=fabs(x)>.18?x:0,dy=fabs(y)>.18?y:0;
        if(p.dpad.left.pressed)dx=-1;if(p.dpad.right.pressed)dx=1;if(p.dpad.up.pressed)dy=1;if(p.dpad.down.pressed)dy=-1;
        CGRect bounds=self.window.bounds;
        self.cursorPoint=CGPointMake(MAX(0,MIN(bounds.size.width-1,self.cursorPoint.x+dx*9)),MAX(0,MIN(bounds.size.height-1,self.cursorPoint.y-dy*9)));
        self.cursor.frame=CGRectMake(self.cursorPoint.x,self.cursorPoint.y,18,27);
        [self.window bringSubviewToFront:self.cursor];
        if(edge&DNA){
            UIView *hit=[self.window hitTest:self.cursorPoint withEvent:nil];
            if(hit&&[hit isDescendantOfView:scope.view]){
                for(UIView *v=hit;v&&v!=scope.view;v=v.superview){
                    if([self supportedControl:v]||[v isKindOfClass:UITableViewCell.class]){
                        self.selected=v;
                        [self activate:v];
                        break;
                    }
                }
            }
        }
        return;
    }
    if(!edge){if(self.selected&&![self visible:self.selected])[self clear];else if(self.selected)[self focus:self.selected];return;}
    if(edge&DNB){[self back:scope];[self clear];self.armed=NO;return;}
    NSMutableArray<UIView *> *items=[NSMutableArray new];[self collect:scope.view into:items];
    UIView *current=self.selected;
    if(![items containsObject:current])current=nil;
    if(!current){if(items.count)[self focus:items.firstObject];return;}
    if(edge&DNA){[self activate:current];return;}
    if(!(edge&(DNUp|DNDown|DNLeft|DNRight)))return;
    if([current isKindOfClass:UISlider.class]&&(edge&(DNLeft|DNRight))){
        UISlider *slider=(id)current;float step=(slider.maximumValue-slider.minimumValue)/20;
        slider.value=MAX(slider.minimumValue,MIN(slider.maximumValue,slider.value+((edge&DNRight)?step:-step)));
        [slider sendActionsForControlEvents:UIControlEventValueChanged];return;
    }
    CGRect rect=[current convertRect:current.bounds toView:self.window];
    CGPoint origin=CGPointMake(CGRectGetMidX(rect),CGRectGetMidY(rect));
    UIView *best=nil;CGFloat bestScore=CGFLOAT_MAX;
    BOOL vertical=(edge&(DNUp|DNDown))!=0;
    int sign=(edge&(DNDown|DNRight))?1:-1;
    for(UIView *v in items){
        if(v==current)continue;CGRect r=[v convertRect:v.bounds toView:self.window];
        CGFloat dx=CGRectGetMidX(r)-origin.x,dy=CGRectGetMidY(r)-origin.y;
        CGFloat along=(vertical?dy:dx)*sign,across=fabs(vertical?dx:dy);
        if(along<4)continue;CGFloat score=along+across*2;
        if(score<bestScore){best=v;bestScore=score;}
    }
    if(best)[self focus:best];else if(vertical)[self scroll:sign];
}
@end
