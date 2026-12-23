#import "CustomControlsViewController.h"
#import "DragonGlassStyle.h"
#import "LauncherPreferences.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherPrefContCfgViewController.h"
#import "PLProfiles.h"
#import "SurfaceViewController.h"
#import "DragonOptimizer.h"
#import "input/DragonSelectionDot.h"
#import "utils.h"
#import "input/ControllerInput.h"
#import "customcontrols/ControlJoystick.h"
#import "customcontrols/CustomControlsUtils.h"
#import "input/DragonModBindings.h"
#import "input/DragonNavigationMode.h"
#import "input/DragonXboxDiagram.h"
#import "input/DragonQuickGuideLayout.h"
#import "input/DragonGamepadLayers.h"
#import "glfw_keycodes.h"

// The header is optional. Reserve the full tap height for every command.
// Work in safe-area points. Small screens scroll by complete rows.
typedef struct { double width, height, row, header; } DragonSideMenuSize;
static DragonSideMenuSize DragonSideMenuFit(double safeWidth, double safeHeight) {
    const double room=safeHeight>16 ? safeHeight-16 : 0;
    const double header=room>=46+8*44 ? 46 : 0;
    const double available=room-header;
    int rows=(int)(available/44);
    if(rows<1)rows=1;
    if(rows>8)rows=8;
    int row=(int)(available/rows);
    if(row<44)row=44;
    if(row>49)row=49;
    double height=header+rows*row;
    double width=safeWidth>358 ? 324 : safeWidth-34;
    return (DragonSideMenuSize){width>0?width:0,height>room?room:height,row,header};
}

@implementation SurfaceViewController(Navigation)
- (void)dragonOpenQuickGuide{
    if(self.presentedViewController)return;
    BOOL gameplay=isGrabbing;
    [self dragonSetMenuOpen:NO animated:NO];[ControllerInput reset];[ControllerInput initKeycodeTable];
    LauncherPrefContCfgViewController *vc=[LauncherPrefContCfgViewController new];vc.dragonInGameStudio=YES;vc.dragonOpenedInGameplay=gameplay;
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:vc];nav.modalPresentationStyle=UIModalPresentationOverFullScreen;nav.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    nav.modalInPresentation=YES;nav.interactivePopGestureRecognizer.enabled=NO;
    [self presentViewController:nav animated:YES completion:nil];
}

// The side menu stays independent of the runtime HUD button. A dedicated
// small handle consumes its own touch; the game surface is not transformed.
- (void)initCategory_Navigation {
    self.menuArray = @[@"game.menu.force_close", @"game.menu.log_output", @"game.menu.custom_controls", @"Settings", @"Dragon Gamepad Studio", @"dragon.gamepad.menu_mode", @"Dragon Quick Guide", @"Dragon Input", @"Dragon Performance"];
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
    self.menuView.estimatedRowHeight=0;
    self.menuView.estimatedSectionHeaderHeight=0;
    self.menuView.estimatedSectionFooterHeight=0;
    self.menuView.showsVerticalScrollIndicator=YES;
    self.menuView.separatorColor=[UIColor colorWithWhite:1 alpha:.10];
    self.menuView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    self.menuView.alwaysBounceVertical=NO;
    self.menuView.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    [self.view addSubview:self.menuView];
}
- (UIView *)dragonSideMenuHeader {
    UILabel *title=[[UILabel alloc] initWithFrame:CGRectMake(0,0,200,46)];
    title.text=@"DRAGON GUIDE";
    title.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    title.textAlignment=NSTextAlignmentCenter;
    title.textColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    UIView *guideHeader=[[UIView alloc] initWithFrame:CGRectMake(0,0,200,46)];
    UIImageView *logo=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];logo.contentMode=UIViewContentModeScaleAspectFit;logo.translatesAutoresizingMaskIntoConstraints=NO;
    title.translatesAutoresizingMaskIntoConstraints=NO;[guideHeader addSubview:logo];[guideHeader addSubview:title];
    [NSLayoutConstraint activateConstraints:@[[logo.leadingAnchor constraintEqualToAnchor:guideHeader.leadingAnchor constant:14],[logo.centerYAnchor constraintEqualToAnchor:guideHeader.centerYAnchor],[logo.widthAnchor constraintEqualToConstant:30],[logo.heightAnchor constraintEqualToConstant:30],[title.leadingAnchor constraintEqualToAnchor:logo.trailingAnchor constant:8],[title.trailingAnchor constraintEqualToAnchor:guideHeader.trailingAnchor constant:-12],[title.centerYAnchor constraintEqualToAnchor:guideHeader.centerYAnchor]]];
    return guideHeader;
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
    DragonSideMenuSize fit=DragonSideMenuFit(bounds.size.width-safe.left-safe.right,
                                             bounds.size.height-safe.top-safe.bottom);
    CGFloat width=fit.width,height=fit.height;
    CGFloat y=safe.top+(bounds.size.height-safe.top-safe.bottom-height)/2;
    CGFloat x=open ? bounds.size.width-safe.right-width-30 : bounds.size.width+8;
    return CGRectMake(x,y,width,height);
}
- (void)layoutDragonMenu {
    if (!self.menuView) return;
    self.dragonMenuShield.frame=self.view.bounds;
    self.menuView.frame=[self dragonMenuFrameForOpen:self.dragonMenuOpen];
    CGRect bounds=self.view.bounds;
    UIEdgeInsets safe=self.view.safeAreaInsets;
    DragonSideMenuSize fit=DragonSideMenuFit(bounds.size.width-safe.left-safe.right,
                                             bounds.size.height-safe.top-safe.bottom);
    if(self.menuView.rowHeight!=fit.row)self.menuView.rowHeight=fit.row;
    if(fit.header && !self.menuView.tableHeaderView)self.menuView.tableHeaderView=[self dragonSideMenuHeader];
    if(!fit.header && self.menuView.tableHeaderView)self.menuView.tableHeaderView=nil;
    if(!self.dragonPerfPage && fit.height>=fit.header+8*fit.row && self.menuView.contentOffset.y!=0)
        [self.menuView setContentOffset:CGPointZero animated:NO];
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
    if(!open && self.dragonPerfPage){
        self.dragonPerfPage=0;
        self.dragonPerfRows=nil;
        [self.menuView reloadData];
    }
    if(!open&&self.menuView.indexPathForSelectedRow)[self.menuView deselectRowAtIndexPath:self.menuView.indexPathForSelectedRow animated:NO];
    if (open) {
        self.dragonMenuHandle.hidden=NO;
        self.dragonMenuShield.alpha=0;
        self.dragonMenuShield.hidden=NO;
        self.menuView.hidden=NO;
        NSIndexPath *reportPath=[NSIndexPath indexPathForRow:4 inSection:0];
        [self.menuView cellForRowAtIndexPath:reportPath].detailTextLabel.text=[self dragonReportStatus];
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
    NSInteger count=[self.menuView numberOfRowsInSection:0];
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

- (BOOL)dragonPerfFocused {
    return self.dragonMenuOpen && !self.dragonPerfPage && !self.presentedViewController &&
        self.menuView.indexPathForSelectedRow.row==4;
}

// Reuse the side table so presenting a modal never suspends gamepad routing.
// Each row carries an immutable action identifier, independent of its position.
- (void)dragonOpenPerfPage:(NSInteger)page {
    if(!self.dragonMenuOpen || self.presentedViewController)return;
    NSMutableArray *rows=[NSMutableArray array];
    if(page==1){
        if([self dragonReportActive]){
            [rows addObject:@[@"stop",@"Encerrar e salvar"]];
        }else{
            [rows addObject:@[@"guided",@"Teste guiado · 6 min"]];
            [rows addObject:@[@"stable",@"Estabilidade · 4 min"]];
            [rows addObject:@[@"compare",@"Comparar monitor · 4 min"]];
            [rows addObject:@[@"short",@"Medir 2 minutos"]];
            [rows addObject:@[@"long",@"Medir 20 minutos"]];
            [rows addObject:@[@"policy",@"Monitor e consumo"]];
        }
        [rows addObject:@[@"cursor",[NSString stringWithFormat:@"Cursor · %d pt",DragonPointerDiameter()]]];
        [rows addObject:@[@"result",@"X · Ver resultado"]];
        if([self dragonReportReady])[rows addObject:@[@"share",@"Compartilhar JSON"]];
    }else if(page==2){
        NSString *summary=[self dragonPerfResultText];
        if(summary.length){
            for(NSString *line in [summary componentsSeparatedByString:@"\n"])
                if(line.length)[rows addObject:@[@"info",line]];
            if([self dragonReportReady])[rows addObject:@[@"share",@"Compartilhar JSON"]];
        }else{
            [rows addObject:@[@"info",[self dragonReportActive]?[self dragonReportStatus]:@"Sem resultado disponível"]];
        }
    }else if(page==3){
        NSArray *names=@[@"Adaptativo",@"Economia",@"Padrão P4"];
        for(int i=0;i<3;i++)[rows addObject:@[@"profile",names[i],@(i),@(i==DragonSelectedProfile())]];
        [rows addObject:@[@"thermal",@"Limite térmico 45/30",@0,@(DragonThermalGuardEnabled())]];
        [rows addObject:@[@"probe",@"Sonda Java 8 · próxima partida",@0,@(DragonProbeEnabled())]];
        [rows addObject:@[@"info",DragonProbeLaunched()?@"Sonda solicitada nesta partida":@"Sem sonda nesta partida"]];
    }else if(page==4){
        for(int size=12;size<=20;size+=4)
            [rows addObject:@[@"diameter",[NSString stringWithFormat:@"Cursor · %d pt",size],@(size),@(size==DragonPointerDiameter())]];
    }
    if(page)[rows addObject:@[@"back",@"B · Voltar"]];
    self.dragonPerfPage=page;
    self.dragonPerfRows=rows;
    [self.menuView reloadData];
    [self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:page?0:4 inSection:0]
        animated:NO scrollPosition:UITableViewScrollPositionTop];
}
- (void)dragonRefreshPerfPage {
    if(self.dragonPerfPage)[self dragonOpenPerfPage:self.dragonPerfPage];
}
- (void)dragonPerfBack {
    [self dragonOpenPerfPage:self.dragonPerfPage==1?0:1];
}
- (void)dragonPerformPerfAction:(NSIndexPath *)path {
    if(!self.dragonMenuOpen || path.row>=self.dragonPerfRows.count)return;
    NSArray *row=self.dragonPerfRows[path.row];
    NSString *action=row[0];
    if([action isEqualToString:@"back"])[self dragonPerfBack];
    else if([action isEqualToString:@"result"])[self dragonOpenPerfPage:2];
    else if([action isEqualToString:@"policy"])[self dragonOpenPerfPage:3];
    else if([action isEqualToString:@"cursor"])[self dragonOpenPerfPage:4];
    else if([action isEqualToString:@"share"])[self dragonShareReport];
    else if([action isEqualToString:@"diameter"]){
        DragonSetPointerDiameter([row[2] intValue]);
        [self dragonPerfBack];
    }else if([action isEqualToString:@"profile"] || [action isEqualToString:@"thermal"] || [action isEqualToString:@"probe"]){
        if([action isEqualToString:@"probe"])DragonSetProbe(!DragonProbeEnabled());
        else if([action isEqualToString:@"thermal"])DragonSetThermalGuard(!DragonThermalGuardEnabled());
        else [NSUserDefaults.standardUserDefaults setInteger:[row[2] intValue] forKey:@"org.theuscor.dragonlauncher.hudPolicy"];
        [self dragonRefreshPerformanceVisibility];
        [self dragonRefreshPerfPage];
        [self.menuView selectRowAtIndexPath:path animated:NO scrollPosition:UITableViewScrollPositionNone];
    }else if([action isEqualToString:@"stop"]){
        [self dragonReportDuration:0];
        [self dragonRefreshPerfPage];
    }else if(![action isEqualToString:@"info"]){
        NSNumber *duration=@{@"guided":@360,@"stable":@241,@"compare":@240,@"long":@1200,@"short":@120}[action];
        if(duration){
            [self dragonReportDuration:duration.unsignedIntegerValue];
            [self dragonSetMenuOpen:NO animated:NO];
        }
    }
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if(self.dragonPerfPage)return self.dragonPerfRows.count;
    return 8;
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
    if(self.dragonPerfPage){
        NSArray *row=self.dragonPerfRows[indexPath.row];
        BOOL info=[row[0] isEqualToString:@"info"];
        cell.backgroundColor=[UIColor colorWithRed:.20 green:.10 blue:.14 alpha:.62];
        cell.accessoryView=nil;
        cell.accessoryType=row.count>3 && [row[3] boolValue]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
        cell.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
        cell.imageView.image=nil;
        cell.textLabel.text=row[1];
        cell.textLabel.numberOfLines=info?2:1;
        cell.textLabel.font=[UIFont systemFontOfSize:info?13:15 weight:UIFontWeightMedium];
        cell.textLabel.adjustsFontSizeToFitWidth=YES;
        cell.textLabel.minimumScaleFactor=.8;
        cell.textLabel.textColor=UIColor.whiteColor;
        cell.detailTextLabel.text=nil;
        if([row[0] isEqualToString:@"guided"]){
            cell.detailTextLabel.text=DragonProbeLaunched()?@"Sonda Java solicitada":@"Sem sonda nesta partida";
            cell.detailTextLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
            cell.detailTextLabel.textColor=[UIColor colorWithRed:.93 green:.75 blue:.59 alpha:1];
            cell.detailTextLabel.adjustsFontSizeToFitWidth=YES;
        }
        return cell;
    }
    // Visual ordering prioritizes controls, while Runtime menu command IDs stay unchanged.
    NSInteger command=[@[@2,@4,@5,@7,@8,@3,@1,@0][indexPath.row] integerValue];
    cell.textLabel.text=command==5?localize(@"dragon.gamepad.navigation_mode",nil):command==2?@"HUD Studio":localize(self.menuArray[command],nil);
    // The selected segment already identifies the mode.
    cell.detailTextLabel.text=nil;
    cell.detailTextLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    cell.detailTextLabel.numberOfLines=1;
    cell.detailTextLabel.adjustsFontSizeToFitWidth=YES;
    cell.detailTextLabel.minimumScaleFactor=.85;
    cell.detailTextLabel.textColor=[UIColor colorWithRed:.93 green:.75 blue:.59 alpha:1];
    if(command==7){cell.textLabel.text=@"Dragon Input";cell.detailTextLabel.text=localize(getPrefBool(@"control.dragon_gamepad_monitor")?@"dragon.gamepad.enabled_short":@"dragon.gamepad.disabled_short",nil);}
    cell.textLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    cell.textLabel.numberOfLines=1;
    cell.textLabel.adjustsFontSizeToFitWidth=YES;
    cell.textLabel.minimumScaleFactor=.8;
    cell.textLabel.textColor=command==0?[UIColor colorWithRed:1 green:.44 blue:.44 alpha:1]:UIColor.whiteColor;
    cell.backgroundColor=[UIColor colorWithRed:.20 green:.10 blue:.14 alpha:.62];
    cell.selectedBackgroundView.layer.cornerRadius=9;
    cell.imageView.image=[UIImage systemImageNamed:@[@"power",@"doc.text",@"slider.horizontal.3",@"gearshape",@"gamecontroller",@"cursorarrow",@"list.bullet.rectangle",@"eye",@"gauge.with.dots.needle.50percent"][command]];
    cell.imageView.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    cell.accessoryView=nil;cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    if(command==5){cell.textLabel.text=localize(@"dragon.gamepad.mode_short",nil);cell.accessoryType=UITableViewCellAccessoryNone;cell.accessoryView=DragonNavigationSegment(self,@selector(dragonGuideModeChanged:));}
    if(command==7){UISwitch *toggle=[UISwitch new];toggle.on=getPrefBool(@"control.dragon_gamepad_monitor");toggle.onTintColor=[UIColor colorWithRed:.64 green:.12 blue:.22 alpha:1];[toggle addTarget:self action:@selector(dragonGuideMonitorChanged:) forControlEvents:UIControlEventValueChanged];cell.accessoryType=UITableViewCellAccessoryNone;cell.accessoryView=toggle;}

    if(command==8){cell.textLabel.text=@"Dragon Performance";cell.detailTextLabel.text=[self dragonReportStatus];
        UISwitch *toggle=[UISwitch new];toggle.on=getPrefBool(@"control.dragon_performance_monitor");toggle.onTintColor=[UIColor colorWithRed:.64 green:.12 blue:.22 alpha:1];[toggle addTarget:self action:@selector(dragonPerformanceChanged:) forControlEvents:UIControlEventValueChanged];cell.accessoryType=UITableViewCellAccessoryNone;cell.accessoryView=toggle;}
    return cell;
}
// Long press on the existing row. Single tap, gamepad and switch keep their original behavior.
- (UIContextMenuConfiguration *)tableView:(UITableView *)tableView contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)path point:(CGPoint)point API_AVAILABLE(ios(13.0)) {
    if(self.dragonPerfPage || tableView!=self.menuView || path.row!=4)return nil;
    __weak SurfaceViewController *owner=self;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested){
        NSMutableArray<UIMenuElement *> *items=[NSMutableArray array];
        if([owner dragonReportActive]){
            [items addObject:[UIAction actionWithTitle:@"Encerrar e salvar" image:nil identifier:nil
                handler:^(UIAction *a){[owner dragonReportDuration:0];}]];
        }else{
            [items addObject:[UIAction actionWithTitle:@"Teste guiado · 6 min" image:nil identifier:nil
                handler:^(UIAction *a){
                    [owner dragonReportDuration:360];
                    [owner dragonSetMenuOpen:NO animated:NO];
                }]];
            [items addObject:[UIAction actionWithTitle:@"Estabilidade · 4 min" image:nil identifier:nil
                handler:^(UIAction *a){[owner dragonReportDuration:241];}]];
            [items addObject:[UIAction actionWithTitle:@"Medir 2 minutos" image:nil identifier:nil
                handler:^(UIAction *a){[owner dragonReportDuration:120];}]];
            [items addObject:[UIAction actionWithTitle:@"Medir 20 minutos" image:nil identifier:nil
                handler:^(UIAction *a){[owner dragonReportDuration:1200];}]];
            [items addObject:[UIAction actionWithTitle:@"Comparar monitor · 4 min" image:nil identifier:nil
                handler:^(UIAction *a){[owner dragonReportDuration:240];}]];
            NSArray *names=@[@"Adaptativo",@"Economia",@"Padrão P4"];
            NSMutableArray *policies=[NSMutableArray array];
            for(int idx=0;idx<3;idx++){
                UIAction *choice=[UIAction actionWithTitle:names[idx] image:nil identifier:nil handler:^(UIAction *action){
                    [NSUserDefaults.standardUserDefaults setInteger:idx forKey:@"org.theuscor.dragonlauncher.hudPolicy"];
                    [owner dragonRefreshPerformanceVisibility];
                }];
                choice.state=idx==DragonSelectedProfile()?UIMenuElementStateOn:UIMenuElementStateOff;
                [policies addObject:choice];
            }
            UIAction *thermal=[UIAction actionWithTitle:@"Limite térmico 45/30" image:nil identifier:nil handler:^(UIAction *a){
                DragonSetThermalGuard(!DragonThermalGuardEnabled());
                [owner dragonRefreshPerformanceVisibility];
            }];
            thermal.state=DragonThermalGuardEnabled()?UIMenuElementStateOn:UIMenuElementStateOff;
            [policies addObject:thermal];
            UIAction *probe=[UIAction actionWithTitle:@"Sonda Java 8 · próxima partida" image:nil identifier:nil handler:^(UIAction *a){
                DragonSetProbe(!DragonProbeEnabled());
            }];
            probe.state=DragonProbeEnabled()?UIMenuElementStateOn:UIMenuElementStateOff;
            [policies addObject:probe];
            UIAction *status=[UIAction actionWithTitle:DragonProbeLaunched()?@"Sonda solicitada nesta partida":@"Sem sonda nesta partida"
                image:nil identifier:nil handler:^(UIAction *a){}];
            status.attributes=UIMenuElementAttributesDisabled;
            [policies addObject:status];
            [items addObject:[UIMenu menuWithTitle:@"Monitor e consumo" children:policies]];
            if([owner dragonReportReady]){
                [items addObject:[UIAction actionWithTitle:@"Ver resultado" image:[UIImage systemImageNamed:@"chart.bar"] identifier:nil
                    handler:^(UIAction *a){[owner dragonShowReport];}]];
                [items addObject:[UIAction actionWithTitle:@"Compartilhar último JSON" image:[UIImage systemImageNamed:@"square.and.arrow.up"] identifier:nil
                    handler:^(UIAction *a){[owner dragonShareReport];}]];
            }
        }
        NSMutableArray *sizes=[NSMutableArray array];
        for(int size=12;size<=20;size+=4){
            UIAction *pick=[UIAction actionWithTitle:[NSString stringWithFormat:@"%d pt",size] image:nil identifier:nil
                handler:^(UIAction *action){DragonSetPointerDiameter(size);}];
            pick.state=size==DragonPointerDiameter()?UIMenuElementStateOn:UIMenuElementStateOff;
            [sizes addObject:pick];
        }
        [items addObject:[UIMenu menuWithTitle:@"Tamanho do cursor" children:sizes]];
        NSString *title=[owner dragonReportActive]?[owner dragonReportStatus]:
            (DragonProbeLaunched()?@"Sonda Java solicitada":@"Sem sonda nesta partida");
        return [UIMenu menuWithTitle:title children:items];
    }];
}
- (void)dragonPerformanceChanged:(UISwitch *)sender{
    setPrefBool(@"control.dragon_performance_monitor",sender.on);[self dragonRefreshPerformanceVisibility];
    [self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:4 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if(self.dragonPerfPage){[self dragonPerformPerfAction:indexPath];return;}
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    [self didSelectMenuItem:[@[@2,@4,@5,@7,@8,@3,@1,@0][indexPath.row] intValue]];
}

- (void)dragonGuideModeChanged:(UISegmentedControl *)sender{
    [ControllerInput reset];DragonSetNavigationSelection(sender.selectedSegmentIndex==1);[self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:2 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];
}
- (void)dragonGuideMonitorChanged:(UISwitch *)sender{
    setPrefBool(@"control.dragon_gamepad_monitor",sender.on);[self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:3 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];[self dragonRefreshMonitorVisibility];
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
        case 4:[self dragonOpenQuickGuide];break;
        case 5:
            [ControllerInput reset];
            DragonSetNavigationSelection(!DragonNavigationIsSelection());
            [self.menuView reloadData];
            [self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:2 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];
            break;
        case 6:[self dragonOpenQuickGuide];break;
        case 8:
            setPrefBool(@"control.dragon_performance_monitor",!getPrefBool(@"control.dragon_performance_monitor"));[self dragonRefreshPerformanceVisibility];[self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:4 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];break;
        case 7:
            setPrefBool(@"control.dragon_gamepad_monitor",!getPrefBool(@"control.dragon_gamepad_monitor"));
            [self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:3 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];[self dragonRefreshMonitorVisibility];break;
    }
}

- (void)viewWillTransitionToSize_Navigation:(CGRect)frame {
    [self layoutDragonMenu];
}

@end
