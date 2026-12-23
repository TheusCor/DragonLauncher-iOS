#import "DragonNativeGamepad.h"
#import <QuartzCore/QuartzCore.h>
#import "ControllerInput.h"
#import "../SurfaceViewController.h"
#import "../LauncherPreferences.h"
#import "../LauncherPrefContCfgViewController.h"
#import "../LauncherNavigationController.h"
#import "DragonTabNavigation.h"
#import "DragonNativeFocusMath.h"
#import "DragonSelectionDot.h"
#import "../glfw_keycodes.h"

@protocol DragonNativeSectionNavigation <NSObject>
@optional
- (BOOL)dragonRepeatDelete;
- (BOOL)dragonGamepadStepSection:(NSInteger)direction;
- (void)dragonCloseQuickGuide;
- (BOOL)dragonGamepadForceSelection;
- (BOOL)dragonGamepadPrefersFocusedScroll;
- (NSInteger)dragonGamepadFocusLane:(UIView *)view;
- (UIView *)dragonGamepadPickerHeaderForLane:(NSInteger)lane;
- (BOOL)dragonGamepadShortcut:(NSInteger)button focusedView:(UIView *)view;
@end

enum { DNUp=1, DNDown=2, DNLeft=4, DNRight=8, DNA=16, DNB=32, DNL=64, DNR=128, DNQuick=256, DNQuickMenu=512, DNX=1024, DNY=2048, DNL3=4096, DNLT=8192, DNRT=16384 };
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
@property(nonatomic,weak) UITableView *focusedTable;
@property(nonatomic,copy) NSIndexPath *focusedPath;
@property(nonatomic) unsigned repeatDirection;
@property(nonatomic) CFTimeInterval repeatAt, deleteAt;
@property(nonatomic) CFTimeInterval lastTick;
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
- (void)clearFocus {
    [self.outline removeFromSuperview];self.outline=nil;self.selected=nil;self.focusedTable=nil;self.focusedPath=nil;
}
- (void)clear {
    if(self.cursor)[NSNotificationCenter.defaultCenter postNotificationName:@"DragonHomePointer" object:self.window];
    [self clearFocus];[self.cursor removeFromSuperview];self.cursor=nil;self.deleteAt=0;self.repeatDirection=0;self.repeatAt=0;
}
- (void)stop {
    [self.link invalidate];self.link=nil;[self clear];self.scope=nil;self.controller=nil;self.armed=NO;self.previous=0;self.lastTick=0;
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
- (CGRect)visibleRect:(UIView *)view {
    if(!view||view.window!=self.window||CGRectIsEmpty(view.bounds))return CGRectNull;
    for(UIView *v=view;v;v=v.superview)if(v.hidden||v.alpha<.05||!v.userInteractionEnabled)return CGRectNull;
    CGRect shown=CGRectIntersection([view convertRect:view.bounds toView:self.window],self.window.bounds);
    for(UIView *v=view.superview;v&&v!=self.window;v=v.superview)
        if(v.clipsToBounds||[v isKindOfClass:UIScrollView.class])shown=CGRectIntersection(shown,[v convertRect:v.bounds toView:self.window]);
    // The active controller owns the viewport. Respect its safe area, including
    // the custom floating launcher bar, instead of highlighting behind it.
    UIView *content=self.front.isViewLoaded?self.front.view:nil;
    if(content&&(view==content||[view isDescendantOfView:content])){
        CGRect safe=content.safeAreaLayoutGuide.layoutFrame;
        if(!CGRectIsEmpty(safe))shown=CGRectIntersection(shown,[content convertRect:safe toView:self.window]);
    }
    return shown;
}
- (BOOL)visible:(UIView *)view {
    CGRect shown=[self visibleRect:view];
    if(CGRectIsNull(shown)||shown.size.width<8||shown.size.height<8)return NO;
    CGPoint p=CGPointMake(CGRectGetMidX(shown),CGRectGetMidY(shown));
    UIView *hit=[self.window hitTest:p withEvent:nil];
    return hit&&(hit==view||[hit isDescendantOfView:view]);
}
- (BOOL)supportedControl:(UIView *)view {
    if(![view isKindOfClass:UIControl.class]||!((UIControl *)view).enabled)return NO;
    if([view isKindOfClass:UIButton.class]){
        UIButton *b=(UIButton *)view;
        if(@available(iOS 14.0,*))if(b.menu&&b.showsMenuAsPrimaryAction)return NO;
        return b.allTargets.count>0;
    }
    return [view isKindOfClass:UISwitch.class]||[view isKindOfClass:UITextField.class]||[view isKindOfClass:UISlider.class]||[view isKindOfClass:UISegmentedControl.class];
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
- (UITableViewCell *)cellFor:(UIView *)v {
    for(UIView *p=v;p;p=p.superview)if([p isKindOfClass:UITableViewCell.class])return (id)p;
    return nil;
}
- (BOOL)validFocus {
    UIView *v=self.selected;if(!v||![self visible:v])return NO;
    if(self.focusedPath){
        UITableViewCell *cell=[self cellFor:v];UITableView *table=[self tableFor:v];
        if(!cell||!table||table!=self.focusedTable||![[table indexPathForCell:cell] isEqual:self.focusedPath])return NO;
    }
    return [self supportedControl:v]||([v isKindOfClass:UITableViewCell.class]&&((UITableViewCell *)v).selectionStyle!=UITableViewCellSelectionStyleNone);
}
- (void)focus:(UIView *)view {
    if(!view||![self visible:view]){[self clearFocus];return;}
    self.selected=view;self.focusedTable=[self tableFor:view];
    UITableViewCell *cell=[self cellFor:view];
    self.focusedPath=cell?[self.focusedTable indexPathForCell:cell]:nil;
    if(!self.outline){
        self.outline=[UIView new];self.outline.userInteractionEnabled=NO;self.outline.isAccessibilityElement=NO;
        self.outline.layer.borderWidth=2.5;self.outline.layer.cornerRadius=9;
        self.outline.layer.borderColor=[UIColor colorWithRed:1 green:.66 blue:.29 alpha:1].CGColor;
        [self.window addSubview:self.outline];
    }
    if([self.front respondsToSelector:@selector(dragonRepeatDelete)]){
        self.outline.backgroundColor=[UIColor colorWithRed:1 green:.02 blue:.11 alpha:.32];
        self.outline.layer.borderColor=[UIColor colorWithRed:1 green:.35 blue:.4 alpha:1].CGColor;
        self.outline.layer.cornerRadius=6;
    }
    self.outline.frame=[self visibleRect:view];
    [self.window bringSubviewToFront:self.outline];
}
- (NSArray<UIView *> *)focusItems {
    NSMutableArray<UIView *> *items=[NSMutableArray new];
    // Never include the launcher tab strip or a hidden split sidebar in
    // content focus. LB/RB owns tab navigation; touch/mouse can still tap it.
    [self collect:self.front.view into:items];
    UINavigationController *nav=self.front.navigationController;
    if(nav&&!nav.navigationBarHidden)[self collect:nav.navigationBar into:items];
    if(nav&&!nav.toolbarHidden)[self collect:nav.toolbar into:items];
    return items;
}
- (UIView *)nearestItem:(NSArray<UIView *> *)items anchor:(CGPoint)anchor inScroll:(UIScrollView *)scroll {
    UIView *best=nil;CGFloat score=CGFLOAT_MAX;
    for(UIView *v in items){
        if(scroll&&v!=scroll&&![v isDescendantOfView:scroll])continue;
        CGRect rect=[self visibleRect:v];if(CGRectIsNull(rect))continue;
        CGFloat s=DragonFocusAnchorScore(CGRectGetMidX(rect)-anchor.x,CGRectGetMidY(rect)-anchor.y);
        if(s<score){score=s;best=v;}
    }
    return best;
}
- (UIView *)firstContentItem:(NSArray<UIView *> *)items {
    if([self.front respondsToSelector:@selector(dragonRepeatDelete)]){
        for(UIView *item in items)if([item.accessibilityIdentifier.lowercaseString isEqual:@"a"]||
            [item.accessibilityIdentifier isEqual:@"1"]||[item.accessibilityIdentifier isEqual:@"fav:0"]||
            [item.accessibilityIdentifier isEqual:@"history:up"])return item;
    }
    CGRect safe=[self visibleRect:self.front.view];
    if(CGRectIsNull(safe))return items.firstObject;
    UIView *best=nil;CGFloat score=CGFLOAT_MAX;
    for(UIView *v in items){
        if(v!=self.front.view&&![v isDescendantOfView:self.front.view])continue;
        CGRect r=[self visibleRect:v];if(CGRectIsNull(r))continue;
        CGFloat s=CGRectGetMinY(r)+.08*fabs(CGRectGetMinX(r)-CGRectGetMinX(safe));
        if(s<score){score=s;best=v;}
    }
    return best?:items.firstObject;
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
- (BOOL)canScrollVertically:(UIScrollView *)s {
    if(!s||!s.scrollEnabled||s.dragging||s.tracking||s.decelerating)return NO;
    UIEdgeInsets inset=s.adjustedContentInset;
    CGRect visible=[self visibleRect:s];
    return !CGRectIsNull(visible)&&visible.size.height>16&&visible.size.width>16&&
        DragonScrollHigh(s.contentSize.height,s.bounds.size.height,inset.top,inset.bottom)>DragonScrollLow(inset.top)+1;
}
- (UIScrollView *)scrollIn:(UIView *)view {
    if(!view||view.hidden||view.alpha<.05||!view.userInteractionEnabled)return nil;
    // Prefer the outer vertical page; a horizontal carousel cannot steal RS.
    if([view isKindOfClass:UIScrollView.class]&&[self canScrollVertically:(id)view])return (id)view;
    UIScrollView *best=nil;CGFloat area=0;
    for(UIView *v in view.subviews){
        UIScrollView *candidate=[self scrollIn:v];if(!candidate)continue;
        CGRect r=[self visibleRect:candidate];CGFloat a=r.size.width*r.size.height;
        if(a>area){area=a;best=candidate;}
    }
    return best;
}
- (UIScrollView *)primaryScroll {
    return [self scrollIn:self.front.view];
}
- (UIScrollView *)directionalScroll {
    for(UIView *v=self.selected;v;v=v.superview)
        if([v isKindOfClass:UIScrollView.class]&&[self canScrollVertically:(id)v]&&
           (v==self.front.view||[v isDescendantOfView:self.front.view]))return (id)v;
    return [self primaryScroll];
}
- (BOOL)moveScroll:(UIScrollView *)scroll amount:(CGFloat)amount refocus:(BOOL)refocus {
    if(![self canScrollVertically:scroll])return NO;
    UIEdgeInsets inset=scroll.adjustedContentInset;
    CGFloat next=DragonScrollClamp(scroll.contentOffset.y+amount,scroll.contentSize.height,scroll.bounds.size.height,inset.top,inset.bottom);
    if(fabs(next-scroll.contentOffset.y)<.05)return NO;
    CGRect viewport=[self visibleRect:scroll];
    BOOL hadFocus=[self validFocus];
    CGRect old=hadFocus?[self visibleRect:self.selected]:viewport;
    CGPoint anchor=CGPointMake(CGRectGetMidX(old),CGRectGetMidY(old));
    [scroll setContentOffset:CGPointMake(scroll.contentOffset.x,next) animated:NO];
    [scroll layoutIfNeeded];
    if(self.mouseMode)return YES;
    if(hadFocus&&[self validFocus]){
        [self focus:self.selected];
    }else if(hadFocus||refocus){
        [self clearFocus];
        UIView *target=[self nearestItem:[self focusItems] anchor:anchor inScroll:scroll];
        if(target)[self focus:target];
    }else if(self.selected){[self clearFocus];}
    return YES;
}
- (BOOL)scrollAmount:(CGFloat)amount {
    // RS always scrolls the current content page, independent of focus.
    UIViewController *front=self.front;
    BOOL focused=[front respondsToSelector:@selector(dragonGamepadPrefersFocusedScroll)]&&[(id<DragonNativeSectionNavigation>)front dragonGamepadPrefersFocusedScroll];
    // Only the opt-in multi-pane picker follows focus; other screens retain primary scrolling.
    if(focused)return [self moveScroll:[self directionalScroll] amount:amount refocus:NO];
    return [self moveScroll:[self primaryScroll] amount:amount refocus:NO];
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
    UIScrollView *scroll=[self directionalScroll];if(!scroll)return NO;
    // A short step reveals the next rows rather than skipping a whole screen.
    CGRect viewport=[self visibleRect:scroll];
    CGFloat distance=MAX(44,MIN(100,viewport.size.height*.32));
    BOOL moved=[self moveScroll:scroll amount:direction*distance refocus:YES];
    if(moved){
        NSArray *items=[self focusItems];CGRect r=[self visibleRect:scroll];
        CGPoint anchor=CGPointMake(CGRectGetMidX(r),direction>0?CGRectGetMaxY(r)-18:CGRectGetMinY(r)+18);
        UIView *candidate=[self nearestItem:items anchor:anchor inScroll:scroll];
        if(candidate)[self focus:candidate];
    }
    return moved;
}
- (BOOL)stepSegment:(UISegmentedControl *)segment direction:(NSInteger)direction wrap:(BOOL)wrap {
    NSInteger count=segment.numberOfSegments;if(count<=0||!segment.enabled)return NO;
    NSInteger current=segment.selectedSegmentIndex;
    for(NSInteger i=1;i<=count;i++){
        NSInteger next=current+direction*i;
        if(wrap)next=(next+count*2)%count;
        else if(next<0||next>=count)return NO;
        if(next==current||![segment isEnabledForSegmentAtIndex:next])continue;
        segment.selectedSegmentIndex=next;[segment sendActionsForControlEvents:UIControlEventValueChanged];return YES;
    }
    return NO;
}
- (void)activate:(UIView *)v {
    if(![self visible:v])return;
    if([v isKindOfClass:UISwitch.class]){
        UISwitch *s=(id)v;if(s.enabled){[s setOn:!s.on animated:YES];[s sendActionsForControlEvents:UIControlEventValueChanged];}
    }else if([v isKindOfClass:UISegmentedControl.class]){
        [self stepSegment:(id)v direction:1 wrap:YES];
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
    if([nav.topViewController isKindOfClass:LauncherPrefContCfgViewController.class]){
        [(LauncherPrefContCfgViewController *)nav.topViewController dragonGamepadBack];return;
    }
    if([nav isKindOfClass:LauncherNavigationController.class] &&
       [(LauncherNavigationController *)nav dragonBackToLobby])return;
    if(nav.viewControllers.count>1){[nav popViewControllerAnimated:YES];return;}
    // Never bypass save/discard prompts or modalInPresentation.
    UIViewController *modal=nav?:scope;
    if(modal.presentingViewController&&!modal.modalInPresentation&&![modal isKindOfClass:UIAlertController.class])
        [modal dismissViewControllerAnimated:YES completion:nil];
}
- (void)tick {
    CFTimeInterval now=CACurrentMediaTime();double elapsed=self.lastTick>0?now-self.lastTick:1.0/30;self.lastTick=now;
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
    UIViewController *front=[self frontOf:scope];
    BOOL shortcuts=[front respondsToSelector:@selector(dragonGamepadShortcut:focusedView:)];
    if(shortcuts){if(p.buttonX.pressed)held|=DNX;if(p.buttonY.pressed)held|=DNY;if(p.leftThumbstickButton.pressed)held|=DNL3;if(p.leftTrigger.pressed)held|=DNLT;if(p.rightTrigger.pressed)held|=DNRT;}
    BOOL forced=[front respondsToSelector:@selector(dragonGamepadForceSelection)]&&[(id<DragonNativeSectionNavigation>)front dragonGamepadForceSelection];
    BOOL mouse=getPrefBool(@"control.dragon_native_mouse");if(forced)mouse=NO;
    if(scope!=self.scope||front!=self.front||controller!=self.controller||mouse!=self.mouseMode){self.front=front;[self clear];self.scope=scope;self.controller=controller;self.mouseMode=mouse;self.cursorPoint=CGPointMake(CGRectGetMidX(self.window.bounds),CGRectGetMidY(self.window.bounds));self.armed=NO;}
    float rightY=p.rightThumbstick.yAxis.value;
    if(!self.armed){if(!held&&hypot(x,y)<.18&&fabs(rightY)<.18){self.armed=YES;self.previous=0;}return;}
    unsigned edge=held&~self.previous;self.previous=held;
    if((edge&(DNQuick|DNQuickMenu))&&p.buttonOptions.pressed&&p.buttonMenu.pressed&&[front respondsToSelector:@selector(dragonCloseQuickGuide)]){[(id<DragonNativeSectionNavigation>)front dragonCloseQuickGuide];[self clear];self.armed=NO;return;}
    if(forced && [front.view.accessibilityIdentifier isEqualToString:@"dragon.lobby.choices"] && !self.selected && !edge){
        UIView *first=[self focusItems].firstObject;
        if(first)[self focus:first];
    }
    if([front respondsToSelector:@selector(dragonRepeatDelete)]){
        if(held!=DNX||![(id<DragonNativeSectionNavigation>)front dragonRepeatDelete])self.deleteAt=0;
        else if(edge&DNX)self.deleteAt=now+.44;
        else if(self.deleteAt>0&&now>=self.deleteAt){edge|=DNX;self.deleteAt=now+.09;}
        if(!self.selected&&!edge){
            UIView *initial=[self firstContentItem:[self focusItems]];
            if(initial)[self focus:initial];
        }
    }
    // Only the foreground keyboard/guide owns its explicit shortcuts.
    if(shortcuts){const unsigned bits[]={DNB,DNL3,DNX,DNY,DNQuickMenu,DNL,DNR,DNLT,DNRT};const int buttons[]={GLFW_GAMEPAD_BUTTON_B,GLFW_GAMEPAD_BUTTON_LEFT_THUMB,GLFW_GAMEPAD_BUTTON_X,GLFW_GAMEPAD_BUTTON_Y,GLFW_GAMEPAD_BUTTON_START,GLFW_GAMEPAD_BUTTON_LEFT_BUMPER,GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER,GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER,GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER};
        for(NSUInteger i=0;i<sizeof(bits)/sizeof(bits[0]);i++)if((edge&bits[i])&&[(id<DragonNativeSectionNavigation>)front dragonGamepadShortcut:buttons[i] focusedView:self.selected])return;
    }
    if(edge&(DNL|DNR)){
        int direction=DragonTabShoulderDirection((edge&DNL)!=0,(edge&DNR)!=0,(held&DNL)!=0,(held&DNR)!=0);
        if(!direction)return;
        if([self stepTabs:direction]){[self clear];self.armed=NO;return;}
        // Shoulders are page navigation, not vertical scroll. RS handles scroll.
        return;
    }
    CGFloat delta=DragonScrollDelta(rightY,elapsed);
    BOOL scrolled=fabs(delta)>.05&&[self scrollAmount:delta];
    if(mouse){
        if(edge&DNB){[self back:scope];[self clear];self.armed=NO;return;}
        if(!self.cursor){self.cursor=[UIImageView new];self.cursor.userInteractionEnabled=NO;DragonInstallSelectionDot(self.cursor);[self.window addSubview:self.cursor];}
        float dx=fabs(x)>.18?x:0,dy=fabs(y)>.18?y:0;
        if(p.dpad.left.pressed)dx=-1;if(p.dpad.right.pressed)dx=1;if(p.dpad.up.pressed)dy=1;if(p.dpad.down.pressed)dy=-1;
        CGRect bounds=self.window.bounds;
        self.cursorPoint=CGPointMake(MAX(0,MIN(bounds.size.width-1,self.cursorPoint.x+dx*9)),MAX(0,MIN(bounds.size.height-1,self.cursorPoint.y-dy*9)));
        self.cursor.frame=CGRectMake(self.cursorPoint.x,self.cursorPoint.y,18,27);
        [self.window bringSubviewToFront:self.cursor];
        if(dx||dy)[NSNotificationCenter.defaultCenter postNotificationName:@"DragonHomePointer"
            object:self.window userInfo:@{@"point":[NSValue valueWithCGPoint:self.cursorPoint]}];
        if((edge&DNA)&&!scrolled){
            DragonPointerPulse(self.cursor);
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
    if(edge&DNB){[self back:scope];[self clear];self.armed=NO;return;}
    unsigned directional=held&(DNUp|DNDown|DNLeft|DNRight);
    // Repeat only a single directional input, never A/B or shoulders.
    if(directional&&(directional&(directional-1))==0){
        if(directional!=self.repeatDirection){self.repeatDirection=directional;self.repeatAt=now+.38;}
        else if(now>=self.repeatAt){edge|=directional;self.repeatAt=now+.14;}
    }else{self.repeatDirection=0;self.repeatAt=0;}
    if(self.selected&&![self validFocus])[self clearFocus];
    if(!edge){if(self.selected)[self focus:self.selected];return;}
    if(!(edge&(DNA|DNUp|DNDown|DNLeft|DNRight)))return;
    NSArray<UIView *> *items=[self focusItems];
    UIView *current=self.selected;
    if(![items containsObject:current])current=nil;
    if(!current){UIView *first=[self firstContentItem:items];if(first)[self focus:first];return;}
    // Never confirm a newly moved target on the same tick as RS scroll.
    if(edge&DNA){if(!scrolled&&[self validFocus])[self activate:current];return;}
    if(!(edge&(DNUp|DNDown|DNLeft|DNRight)))return;
    if([current isKindOfClass:UISegmentedControl.class]&&(edge&(DNLeft|DNRight))){
        if([self stepSegment:(id)current direction:(edge&DNRight)?1:-1 wrap:NO])return;
    }
    if([current isKindOfClass:UISlider.class]&&(edge&(DNLeft|DNRight))){
        UISlider *slider=(id)current;float step=(slider.maximumValue-slider.minimumValue)/20;
        slider.value=MAX(slider.minimumValue,MIN(slider.maximumValue,slider.value+((edge&DNRight)?step:-step)));
        [slider sendActionsForControlEvents:UIControlEventValueChanged];return;
    }
    // Three-pane picker: deterministic lanes, one row at a time, never diagonal jumps.
    id<DragonNativeSectionNavigation> laneOwner=(id)self.front;
    if([laneOwner respondsToSelector:@selector(dragonGamepadFocusLane:)]){
        NSInteger lane=[laneOwner dragonGamepadFocusLane:current];
        unsigned d=edge&(DNUp|DNDown|DNLeft|DNRight);
        if(lane>=0){
            if(d&(d-1))return;
            BOOL v=(d&(DNUp|DNDown))!=0;NSInteger step=(d&(DNDown|DNRight))?1:-1;
            UITableView *table=[self tableFor:current];
            if(v&&table){NSIndexPath *path=[table indexPathForCell:[self cellFor:current]];NSInteger row=path?(NSInteger)path.row+step:-1;
                if(path&&row>=0&&row<[table numberOfRowsInSection:path.section]){NSIndexPath *next=[NSIndexPath indexPathForRow:row inSection:path.section];[table scrollToRowAtIndexPath:next atScrollPosition:UITableViewScrollPositionNone animated:NO];[table layoutIfNeeded];UITableViewCell *cell=[table cellForRowAtIndexPath:next];if(cell)[self focus:cell];}else if(path&&step<0&&[laneOwner respondsToSelector:@selector(dragonGamepadPickerHeaderForLane:)]){UIView *header=[laneOwner dragonGamepadPickerHeaderForLane:lane];if(header)[self focus:header];}return;}
            // Assignment buttons form a two-column grid within lane 2.
            if(!v&&lane==2){CGRect from=[self visibleRect:current];UIView *peer=nil;CGFloat closest=CGFLOAT_MAX;
                for(UIView *candidate in items){if(candidate==current||[laneOwner dragonGamepadFocusLane:candidate]!=lane)continue;CGRect r=[self visibleRect:candidate];if(CGRectIsNull(r))continue;CGFloat dx=(CGRectGetMidX(r)-CGRectGetMidX(from))*step;CGFloat overlap=MIN(CGRectGetMaxY(r),CGRectGetMaxY(from))-MAX(CGRectGetMinY(r),CGRectGetMinY(from));if(dx>4&&overlap>4&&dx<closest){closest=dx;peer=candidate;}}
                if(peer){[self focus:peer];return;}}
            NSInteger targetLane=v?lane:lane+step;
            if(targetLane<0||targetLane>2)return;
            CGRect from=[self visibleRect:current];UIView *target=nil;CGFloat bestLaneScore=CGFLOAT_MAX;
            for(UIView *candidate in items){if(candidate==current||[laneOwner dragonGamepadFocusLane:candidate]!=targetLane)continue;
                if([self tableFor:candidate]&&![candidate isKindOfClass:UITableViewCell.class])continue;
                CGRect r=[self visibleRect:candidate];if(CGRectIsNull(r))continue;CGFloat dy=CGRectGetMidY(r)-CGRectGetMidY(from),dx=CGRectGetMidX(r)-CGRectGetMidX(from);
                CGFloat score=v?DragonFocusScore(dx,dy,YES,(int)step):fabs(dy)+fabs(dx)*.05;
                if(score>=0&&score<bestLaneScore){bestLaneScore=score;target=candidate;}}
            if(target)[self focus:target];else if(v)[self scroll:step];return;
        }
    }
    CGRect rect=[self visibleRect:current];
    CGPoint origin=CGPointMake(CGRectGetMidX(rect),CGRectGetMidY(rect));
    UIView *best=nil;CGFloat bestScore=CGFLOAT_MAX;
    BOOL vertical=(edge&(DNUp|DNDown))!=0;
    BOOL keyboard=[front respondsToSelector:@selector(dragonRepeatDelete)];
    int sign=(edge&(vertical?DNDown:DNRight))?1:-1;
    UIScrollView *page=vertical?[self directionalScroll]:nil;
    BOOL insidePage=page&&[current isDescendantOfView:page];
    UIView *outside=nil;CGFloat outsideScore=CGFLOAT_MAX;
    for(UIView *v in items){
        if(v==current)continue;CGRect r=[self visibleRect:v];if(CGRectIsNull(r))continue;
        CGFloat score=DragonNavigationScore(CGRectGetMidX(r)-origin.x,CGRectGetMidY(r)-origin.y,
                                            vertical,sign,keyboard,v.superview==current.superview);
        if(score<0)continue;
        if(insidePage&&![v isDescendantOfView:page]){
            if(score<outsideScore){outside=v;outsideScore=score;}continue;
        }
        if(score<bestScore){best=v;bestScore=score;}
    }
    if(best)[self focus:best];
    else if(vertical&&[self scroll:sign])return;
    else if(outside)[self focus:outside];
}
@end
