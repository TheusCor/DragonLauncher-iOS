#import "CustomControlsViewController.h"
#import "DragonGlassStyle.h"
#import "LauncherPreferences.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherPrefContCfgViewController.h"
#import "PLProfiles.h"
#import "SurfaceViewController.h"
#import "utils.h"
#import "input/ControllerInput.h"
#import "customcontrols/ControlJoystick.h"
#import "customcontrols/CustomControlsUtils.h"
#import "input/DragonModBindings.h"
#import "input/DragonNavigationMode.h"
#import "glfw_keycodes.h"

// Read-only, reflects active mappings rather than a hard-coded DBC preset.
@interface DragonQuickGuideController : UITableViewController
@property(nonatomic) BOOL gameplay;
@property(nonatomic,strong) NSArray *rows;
@property(nonatomic,strong) NSArray *catalog;
@property(nonatomic,strong) NSDictionary *labels;
@property(nonatomic,strong) UISegmentedControl *segments;
@end
@implementation DragonQuickGuideController
- (void)viewDidLoad{
    [super viewDidLoad];DragonStyleTable(self.tableView,@"DragonBackdrop");self.title=@"Dragon Quick Guide";self.gameplay=YES;self.catalog=DragonReadModBindings();
    NSMutableArray *names=[NSMutableArray new],*codes=[NSMutableArray new];initKeycodeTable(names,codes);
    NSMutableDictionary *labels=[NSMutableDictionary new];for(NSUInteger i=0;i<MIN(names.count,codes.count);i++)labels[codes[i]]=names[i];
    labels[@(SPECIALBTN_MOUSEPRI)]=localize(@"dragon.gamepad.left_click",nil);
    labels[@(SPECIALBTN_MOUSESEC)]=localize(@"dragon.gamepad.right_click",nil);
    labels[@(SPECIALBTN_MOUSEMID)]=localize(@"dragon.gamepad.middle_click",nil);
    labels[@0]=localize(@"dragon.gamepad.unassigned",nil);
    labels[@(-GLFW_KEY_LEFT_SHIFT)]=localize(@"dragon.gamepad.shift_toggle",nil);
    self.labels=labels;
    self.segments=[[UISegmentedControl alloc] initWithItems:@[localize(@"controller_configurator.section.game_mappings",nil),localize(@"controller_configurator.section.menu_mappings",nil)]];
    self.segments.selectedSegmentIndex=0;[self.segments addTarget:self action:@selector(changeSection:) forControlEvents:UIControlEventValueChanged];self.navigationItem.titleView=self.segments;
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(dragonCloseQuickGuide)];
    [self refreshRows];
}
- (void)refreshRows{
    NSMutableDictionary *byButton=[NSMutableDictionary new];
    for(id entry in [ControllerInput dragonMappingForGameplay:self.gameplay])if([entry isKindOfClass:NSDictionary.class]&&[entry[@"gamepad_button"] isKindOfClass:NSNumber.class]&&[entry[@"keycode"] isKindOfClass:NSNumber.class])byButton[entry[@"gamepad_button"]]=entry;
    self.rows=[byButton.allValues sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){return [a[@"gamepad_button"] compare:b[@"gamepad_button"]];}];[self.tableView reloadData];
}
- (void)changeSection:(UISegmentedControl *)sender{self.gameplay=sender.selectedSegmentIndex==0;[self refreshRows];}
- (BOOL)dragonGamepadStepSection:(NSInteger)direction{(void)direction;self.segments.selectedSegmentIndex=1-self.segments.selectedSegmentIndex;[self changeSection:self.segments];return YES;}
- (void)dragonCloseQuickGuide{[self.navigationController dismissViewControllerAnimated:YES completion:nil];}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return 2;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return section?self.rows.count:2;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section{return section?localize(@"dragon.gamepad.profile",nil):@"Dragon Quick Guide";}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.numberOfLines=0;cell.detailTextLabel.numberOfLines=0;
    if(!path.section){cell.textLabel.text=path.row?localize(@"dragon.gamepad.training",nil):localize(@"dragon.gamepad.close_guide",nil);cell.detailTextLabel.text=path.row?localize([ControllerInput dragonTrainingMode]?@"dragon.gamepad.training_on":@"dragon.gamepad.training_off",nil):@"B · View + Menu";return cell;}
    NSDictionary *entry=self.rows[path.row];NSNumber *code=entry[@"keycode"];int button=[entry[@"gamepad_button"] intValue];
    NSDictionary *titles=@{@(GLFW_GAMEPAD_BUTTON_A):@"A",@(GLFW_GAMEPAD_BUTTON_B):@"B",@(GLFW_GAMEPAD_BUTTON_X):@"X",@(GLFW_GAMEPAD_BUTTON_Y):@"Y",@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER):@"LB",@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER):@"RB",@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER):@"LT",@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER):@"RT",@(GLFW_GAMEPAD_BUTTON_LEFT_THUMB):@"L3",@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB):@"R3",@(GLFW_GAMEPAD_BUTTON_DPAD_UP):@"↑",@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN):@"↓",@(GLFW_GAMEPAD_BUTTON_DPAD_LEFT):@"←",@(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT):@"→",@(GLFW_GAMEPAD_BUTTON_BACK):@"View",@(GLFW_GAMEPAD_BUTTON_START):@"Menu",@(GLFW_GAMEPAD_BUTTON_GUIDE):@"Xbox"};
    cell.textLabel.text=titles[@(button)]?:[entry[@"gamepad_button"] stringValue];
    NSMutableArray *actions=[NSMutableArray new];for(NSDictionary *item in self.catalog)if([item[@"code"] isEqual:code])[actions addObject:DragonBindingDisplayName(item[@"name"])];
    NSString *label=self.labels[code]?:code.stringValue;
    cell.detailTextLabel.text=actions.count?[NSString stringWithFormat:@"%@ · %@",[actions componentsJoinedByString:@" / "],label]:label;
    if(button==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu"))cell.detailTextLabel.text=@"Dragon Guide";
    cell.selectionStyle=UITableViewCellSelectionStyleNone;return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path{
    [tableView deselectRowAtIndexPath:path animated:NO];if(path.section)return;
    if(path.row)[ControllerInput dragonSetTrainingMode:![ControllerInput dragonTrainingMode]];
    [self dragonCloseQuickGuide];
}
@end

@implementation SurfaceViewController(Navigation)
- (void)dragonOpenQuickGuide{
    if(self.presentedViewController)return;
    [self dragonSetMenuOpen:NO animated:NO];[ControllerInput reset];
    DragonQuickGuideController *vc=[[DragonQuickGuideController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:vc];nav.modalPresentationStyle=UIModalPresentationOverFullScreen;nav.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    [self presentViewController:nav animated:YES completion:nil];
}

// The side menu stays independent of the runtime HUD button. A dedicated
// small handle consumes its own touch; the game surface is not transformed.
- (void)initCategory_Navigation {
    self.menuArray = @[@"game.menu.force_close", @"game.menu.log_output", @"game.menu.custom_controls", @"Settings", @"Dragon Gamepad Studio", @"dragon.gamepad.menu_mode", @"Dragon Quick Guide", @"Dragon Input"];
    self.dragonMenuShield = [[UIControl alloc] initWithFrame:self.view.bounds];
    self.dragonMenuShield.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    self.dragonMenuShield.backgroundColor=[UIColor colorWithWhite:0 alpha:.24];
    self.dragonMenuShield.hidden=YES;
    [self.dragonMenuShield addTarget:self action:@selector(actionOpenNavigationMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.dragonMenuShield];

    self.menuView=[[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.menuView.dataSource=self;
    self.menuView.delegate=self;
    self.menuView.hidden=YES;
    self.menuView.backgroundColor=[UIColor colorWithRed:.12 green:.065 blue:.09 alpha:.98];
    self.menuView.layer.cornerRadius=18;
    self.menuView.layer.cornerCurve=kCACornerCurveContinuous;
    self.menuView.layer.borderWidth=.6;
    self.menuView.layer.borderColor=[UIColor colorWithRed:.89 green:.72 blue:.53 alpha:.42].CGColor;
    self.menuView.clipsToBounds=YES;
    self.menuView.rowHeight=49;
    self.menuView.separatorColor=[UIColor colorWithWhite:1 alpha:.10];
    self.menuView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    self.menuView.alwaysBounceVertical=NO;
    self.menuView.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    UILabel *title=[[UILabel alloc] initWithFrame:CGRectMake(0,0,200,46)];
    title.text=@"DRAGON GUIDE";
    title.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    title.textAlignment=NSTextAlignmentCenter;
    title.textColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    UIView *guideHeader=[[UIView alloc] initWithFrame:CGRectMake(0,0,200,46)];
    UIImageView *logo=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];logo.contentMode=UIViewContentModeScaleAspectFit;logo.translatesAutoresizingMaskIntoConstraints=NO;
    title.translatesAutoresizingMaskIntoConstraints=NO;[guideHeader addSubview:logo];[guideHeader addSubview:title];
    [NSLayoutConstraint activateConstraints:@[[logo.leadingAnchor constraintEqualToAnchor:guideHeader.leadingAnchor constant:14],[logo.centerYAnchor constraintEqualToAnchor:guideHeader.centerYAnchor],[logo.widthAnchor constraintEqualToConstant:30],[logo.heightAnchor constraintEqualToConstant:30],[title.leadingAnchor constraintEqualToAnchor:logo.trailingAnchor constant:8],[title.trailingAnchor constraintEqualToAnchor:guideHeader.trailingAnchor constant:-12],[title.centerYAnchor constraintEqualToAnchor:guideHeader.centerYAnchor]]];
    self.menuView.tableHeaderView=guideHeader;
    [self.view addSubview:self.menuView];
}
- (void)setupCategory_Navigation {
    self.edgeGesture=[[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(handleRightEdge:)];
    self.edgeGesture.edges=UIRectEdgeRight;
    self.edgeGesture.delegate=self;
    // Observe the real screen edge independently of whichever HUD view is on top.
    self.edgeGesture.cancelsTouchesInView=YES;
    [self.view addGestureRecognizer:self.edgeGesture];

    if (realUIIdiom!=UIUserInterfaceIdiomTV) {
        UIButton *handle=[UIButton buttonWithType:UIButtonTypeSystem];
        handle.backgroundColor=[UIColor colorWithRed:.10 green:.065 blue:.075 alpha:.72];
        handle.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
        handle.layer.cornerRadius=10;
        handle.layer.borderWidth=.5;
        handle.layer.borderColor=[UIColor colorWithWhite:1 alpha:.22].CGColor;
        [handle setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
        handle.accessibilityLabel=localize(@"dragon.game.side_menu",nil);
        [handle addTarget:self action:@selector(actionOpenNavigationMenu) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleRightEdge:)];
        pan.maximumNumberOfTouches=1;
        [handle addGestureRecognizer:pan];
        handle.hidden=YES;
        self.dragonMenuHandle=handle;
        [self.view addSubview:handle];
    }
    [self layoutDragonMenu];
}
- (CGRect)dragonMenuFrameForOpen:(BOOL)open {
    CGRect bounds=self.view.bounds;
    UIEdgeInsets safe=self.view.safeAreaInsets;
    CGFloat width=MIN(286,MAX(172,(bounds.size.width-safe.left-safe.right)*.38));
    width=MIN(width,MAX(100,bounds.size.width-safe.left-safe.right-34));
    CGFloat height=MIN(46+49*self.menuArray.count,MAX(60,bounds.size.height-safe.top-safe.bottom-16));
    CGFloat y=safe.top+(bounds.size.height-safe.top-safe.bottom-height)/2;
    CGFloat x=open ? bounds.size.width-safe.right-width-30 : bounds.size.width+8;
    return CGRectMake(x,y,width,height);
}
- (void)layoutDragonMenu {
    if (!self.menuView) return;
    self.dragonMenuShield.frame=self.view.bounds;
    self.menuView.frame=[self dragonMenuFrameForOpen:self.dragonMenuOpen];
    CGRect bounds=self.view.bounds;
    CGFloat centerY=CGRectGetMidY(bounds);
    CGFloat x=CGRectGetMaxX(bounds)-MAX(22,self.view.safeAreaInsets.right);
    // Respect the screen edge while avoiding the home indicator.
    self.dragonMenuHandle.frame=CGRectMake(x,centerY-37,22,74);
    if (self.dragonMenuHandle) [self.view bringSubviewToFront:self.dragonMenuHandle];
}
- (void)dragonSetMenuOpen:(BOOL)open animated:(BOOL)animated {
    if (open && self.presentedViewController) return;
    if (self.dragonMenuOpen==open && self.menuView.hidden==!open) {
        self.dragonMenuHandle.hidden=!open;
        return;
    }
    [self dragonCancelFloatingMovement];
    [ControlJoystick resetMenuCursor];
    [ControllerInput reset];
    self.dragonMenuOpen=open;
    if(!open&&self.menuView.indexPathForSelectedRow)[self.menuView deselectRowAtIndexPath:self.menuView.indexPathForSelectedRow animated:NO];
    if (open) {
        self.dragonMenuHandle.hidden=NO;
        self.dragonMenuShield.alpha=0;
        self.dragonMenuShield.hidden=NO;
        self.menuView.hidden=NO;
        [self.view bringSubviewToFront:self.dragonMenuShield];
        [self.view bringSubviewToFront:self.menuView];
        if (self.dragonMenuHandle) [self.view bringSubviewToFront:self.dragonMenuHandle];
    }
    [self.dragonMenuHandle setImage:[UIImage systemImageNamed:open?@"chevron.right":@"chevron.left"] forState:UIControlStateNormal];
    [UIView animateWithDuration:animated && !UIAccessibilityIsReduceMotionEnabled()?.22:0
        delay:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionCurveEaseOut
        animations:^{
            self.menuView.frame=[self dragonMenuFrameForOpen:open];
            self.dragonMenuShield.alpha=open?1:0;
        } completion:^(BOOL finished){
            if (self.dragonMenuOpen!=open) return;
            self.menuView.hidden=!open;
            self.dragonMenuShield.hidden=!open;
            self.dragonMenuHandle.hidden=!open;
            [self setNeedsUpdateOfHomeIndicatorAutoHidden];
            [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
            [self setNeedsStatusBarAppearanceUpdate];
        }];
}
- (void)handleRightEdge:(UIPanGestureRecognizer *)sender {
    CGPoint translation=[sender translationInView:self.view];
    CGPoint velocity=[sender velocityInView:self.view];
    if (sender.state==UIGestureRecognizerStateBegan) {
        [self dragonCancelFloatingMovement];
    } else if (sender.state==UIGestureRecognizerStateChanged) {
        if (!self.dragonMenuOpen && sender==self.edgeGesture) {
            self.dragonMenuHandle.hidden=!(translation.x < -10 && fabs(translation.x)>fabs(translation.y));
        }
    } else if (sender.state==UIGestureRecognizerStateEnded) {
        BOOL horizontal=fabs(translation.x)>=fabs(translation.y);
        if (horizontal && (translation.x < -16 || velocity.x < -180)) {
            [self dragonSetMenuOpen:YES animated:YES];
        } else if (horizontal && (translation.x > 16 || velocity.x > 180)) {
            [self dragonSetMenuOpen:NO animated:YES];
        } else {
            self.dragonMenuHandle.hidden=!self.dragonMenuOpen;
        }
    } else if (sender.state==UIGestureRecognizerStateCancelled || sender.state==UIGestureRecognizerStateFailed) {
        self.dragonMenuHandle.hidden=!self.dragonMenuOpen;
    }
}

- (void)actionForceClose {
    UIAlertController* alert = [UIAlertController alertControllerWithTitle:nil
        message:localize(@"game.menu.confirm.force_close", nil)
        preferredStyle:UIAlertControllerStyleAlert];

    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel", nil) style:UIAlertActionStyleDefault handler:nil];
    [alert addAction:cancelAction];

    UIAlertAction* okAction = [UIAlertAction actionWithTitle:localize(@"OK", nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction * action) {
        [UIView animateWithDuration:0.4 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
            self.rootView.center = CGPointMake(self.rootView.bounds.size.width/-2, self.rootView.center.y);
            self.menuView.frame = CGRectMake(self.view.frame.size.width, 0, 0, 0);
        } completion:^(BOOL finished) {
            if (fatalExitGroup == nil) {
                exit(0);
            } else {
                dispatch_group_leave(fatalExitGroup);
            }
        }];
    }];
    [alert addAction:okAction];

    [self presentViewController:alert animated:YES completion:nil];
}

- (void)actionOpenCustomControls {
    [self dragonSetMenuOpen:NO animated:NO];
    [self.ctrlView removeAllButtons];
    CustomControlsViewController *vc = [[CustomControlsViewController alloc] init];
    vc.editingInGame=YES;
    __weak SurfaceViewController *owner=self;
    vc.onGameEditorDismiss=^{
        [owner performSelector:@selector(loadCustomControls)];
    };
    vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
    vc.setDefaultCtrl = ^(NSString *name){
        if (PLProfiles.current.selectedProfile) {
            PLProfiles.current.selectedProfile[@"defaultTouchCtrl"]=name;
            [PLProfiles.current save];
        } else setPrefObject(@"control.default_ctrl",name);
    };
    vc.getDefaultCtrl = ^{
        return [PLProfiles resolveKeyForCurrentProfile:@"defaultTouchCtrl"];
    };
    [self presentViewController:vc animated:NO completion:nil];
}

- (void)actionOpenPreferences {
    [self dragonSetMenuOpen:NO animated:NO];
    LauncherPreferencesViewController *vc = [[LauncherPreferencesViewController alloc] init];
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)actionOpenNavigationMenu {
    [self dragonSetMenuOpen:!self.dragonMenuOpen animated:YES];
}
- (void)dragonToggleGamepadMenu {
    if(self.presentedViewController||!self.menuView)return;
    [self actionOpenNavigationMenu];
    if(self.dragonMenuOpen&&self.menuArray.count)
        [self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]
            animated:NO scrollPosition:UITableViewScrollPositionNone];
}
- (void)dragonMoveGamepadMenuSelection:(NSInteger)direction {
    if(!self.dragonMenuOpen||self.presentedViewController||!self.menuArray.count)return;
    NSIndexPath *selection=self.menuView.indexPathForSelectedRow;
    NSInteger row=selection?selection.row+direction:0;
    NSInteger count=(NSInteger)self.menuArray.count;
    row=MAX(0,MIN(count-1,row));
    [self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]
        animated:NO scrollPosition:UITableViewScrollPositionMiddle];
}
- (void)dragonActivateGamepadMenuSelection {
    if(!self.dragonMenuOpen||self.presentedViewController)return;
    NSIndexPath *selection=self.menuView.indexPathForSelectedRow;
    if(!selection){[self dragonMoveGamepadMenuSelection:0];return;}
    [self tableView:self.menuView didSelectRowAtIndexPath:selection];
}

- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    if (!self.menuView.hidden) {
        return 0;
    }
    return UIRectEdgeBottom | UIRectEdgeRight;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return self.menuView.hidden &&
        getPrefBool(@"debug.debug_hide_home_indicator");
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.menuArray.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];

    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cell"];
    }
    cell.backgroundColor=UIColor.clearColor;
    UIView *selected=[UIView new];
    selected.backgroundColor=[UIColor colorWithRed:.58 green:.31 blue:.19 alpha:.96];
    cell.selectedBackgroundView=selected;
    // Visual ordering prioritizes controls, while Runtime menu command IDs stay unchanged.
    NSInteger command=[@[@2,@4,@6,@5,@7,@3,@1,@0][indexPath.row] integerValue];
    cell.textLabel.text=command==5?localize(@"dragon.gamepad.navigation_mode",nil):command==2?@"HUD Studio":localize(self.menuArray[command],nil);
    cell.detailTextLabel.text=command==5?(DragonNavigationIsSelection()?localize(@"dragon.gamepad.select_short",nil):@"Mouse"):nil;
    cell.detailTextLabel.textColor=[UIColor colorWithRed:.93 green:.75 blue:.59 alpha:1];
    if(command==7){cell.textLabel.text=@"Dragon Input";cell.detailTextLabel.text=localize(getPrefBool(@"control.dragon_gamepad_monitor")?@"dragon.gamepad.enabled_short":@"dragon.gamepad.disabled_short",nil);}
    cell.textLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.textLabel.numberOfLines=2;
    cell.textLabel.textColor=command==0?[UIColor colorWithRed:1 green:.44 blue:.44 alpha:1]:UIColor.whiteColor;
    cell.backgroundColor=[UIColor colorWithRed:.20 green:.10 blue:.14 alpha:.62];
    cell.selectedBackgroundView.layer.cornerRadius=9;
    cell.imageView.image=[UIImage systemImageNamed:@[@"power",@"doc.text",@"slider.horizontal.3",@"gearshape",@"gamecontroller",@"cursorarrow",@"list.bullet.rectangle",@"eye"][command]];
    cell.imageView.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    cell.accessoryView=nil;cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    if(command==5){cell.textLabel.text=localize(@"dragon.gamepad.mode_short",nil);cell.accessoryType=UITableViewCellAccessoryNone;cell.accessoryView=DragonNavigationSegment(self,@selector(dragonGuideModeChanged:));}
    if(command==7){UISwitch *toggle=[UISwitch new];toggle.on=getPrefBool(@"control.dragon_gamepad_monitor");toggle.onTintColor=[UIColor colorWithRed:.64 green:.12 blue:.22 alpha:1];[toggle addTarget:self action:@selector(dragonGuideMonitorChanged:) forControlEvents:UIControlEventValueChanged];cell.accessoryType=UITableViewCellAccessoryNone;cell.accessoryView=toggle;}

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    [self didSelectMenuItem:[@[@2,@4,@6,@5,@7,@3,@1,@0][indexPath.row] intValue]];
}

- (void)dragonGuideModeChanged:(UISegmentedControl *)sender{
    [ControllerInput reset];DragonSetNavigationSelection(sender.selectedSegmentIndex==1);[self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:3 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];
}
- (void)dragonGuideMonitorChanged:(UISwitch *)sender{
    setPrefBool(@"control.dragon_gamepad_monitor",sender.on);[self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:4 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];[self dragonRefreshMonitorVisibility];
}
- (void)didSelectMenuItem:(int)item {
    [self dragonCancelFloatingMovement];
    switch (item) {
        case 0:
            [self actionForceClose];
            break;
        case 1:
            [self dragonSetMenuOpen:NO animated:NO];
            [self.logOutputView actionToggleLogOutput];
            break;
        case 2:
            [self actionOpenCustomControls];
            break;
        case 3:
            [self actionOpenPreferences];
            break;
        case 4:{
            [self dragonSetMenuOpen:NO animated:NO];
            LauncherPrefContCfgViewController *vc=[LauncherPrefContCfgViewController new];
            UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:vc];
            nav.modalPresentationStyle=UIModalPresentationOverFullScreen;nav.modalInPresentation=YES;
            [self presentViewController:nav animated:YES completion:nil];
            break;
        }
        case 5:
            [ControllerInput reset];
            DragonSetNavigationSelection(!DragonNavigationIsSelection());
            [self.menuView reloadData];
            [self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:3 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];
            break;
        case 6:[self dragonOpenQuickGuide];break;
        case 7:
            setPrefBool(@"control.dragon_gamepad_monitor",!getPrefBool(@"control.dragon_gamepad_monitor"));
            [self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:4 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];[self dragonRefreshMonitorVisibility];break;
    }
}

- (void)viewWillTransitionToSize_Navigation:(CGRect)frame {
    [self layoutDragonMenu];
}

@end
