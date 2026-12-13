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
#import "input/DragonXboxDiagram.h"
#import "input/DragonQuickGuideLayout.h"
#import "input/DragonGamepadLayers.h"
#import "glfw_keycodes.h"

// Read-only guide: effective runtime bindings, not a second editable profile.
static NSArray *DGGuideButtons(void){
    return @[
        @[@"LT",@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER)],@[@"LB",@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER)],
        @[@"L3",@(GLFW_GAMEPAD_BUTTON_LEFT_THUMB)],@[@"↑",@(GLFW_GAMEPAD_BUTTON_DPAD_UP)],
        @[@"←",@(GLFW_GAMEPAD_BUTTON_DPAD_LEFT)],@[@"→",@(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT)],
        @[@"↓",@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN)],@[@"View",@(GLFW_GAMEPAD_BUTTON_BACK)],@[@"Xbox",@(GLFW_GAMEPAD_BUTTON_GUIDE)],
        @[@"RT",@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER)],@[@"RB",@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)],
        @[@"Y",@(GLFW_GAMEPAD_BUTTON_Y)],@[@"X",@(GLFW_GAMEPAD_BUTTON_X)],@[@"B",@(GLFW_GAMEPAD_BUTTON_B)],
        @[@"A",@(GLFW_GAMEPAD_BUTTON_A)],@[@"R3",@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB)],@[@"Menu",@(GLFW_GAMEPAD_BUTTON_START)]
    ];
}
static UIColor *DGGuideGold(void){return [UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];}
static UILabel *DGGuideLabel(CGFloat size,UIFontWeight weight){
    UILabel *label=[UILabel new];label.font=[UIFont systemFontOfSize:size weight:weight];label.textColor=UIColor.whiteColor;
    label.adjustsFontSizeToFitWidth=YES;label.minimumScaleFactor=.75;return label;
}
@interface DragonQuickGuideController : UIViewController
@property(nonatomic,strong) NSArray *pages,*catalog;
@property(nonatomic,strong) NSDictionary *labels,*entries;
@property(nonatomic,strong) UISegmentedControl *segments;
@property(nonatomic,strong) DragonXboxDiagram *diagram;
@property(nonatomic,strong) UILabel *profileLabel,*hintLabel,*detailTitle,*detailText;
@property(nonatomic,strong) UIView *detailPanel;
@property(nonatomic,strong) UIButton *trainingButton,*closeButton,*editButton,*settingsButton;
@property(nonatomic,strong) LauncherPrefContCfgViewController *quickEditor;
@property(nonatomic,strong) NSMutableDictionary<NSNumber *,UIButton *> *cards;
@property(nonatomic,strong) NSNumber *selectedButton;
@property(nonatomic) BOOL openedInGameplay;
@end
@implementation DragonQuickGuideController
- (UIButton *)guideButton:(NSString *)title selector:(SEL)selector{
    UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];[button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];button.titleLabel.adjustsFontSizeToFitWidth=YES;
    button.tintColor=DGGuideGold();button.backgroundColor=DragonGlassCard();button.layer.cornerRadius=7;
    [button addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside];return button;
}
- (void)viewDidLoad{
    [super viewDidLoad];self.title=@"Dragon Gamepad Studio";self.view.backgroundColor=[UIColor colorWithRed:.065 green:.035 blue:.04 alpha:1];
    self.catalog=DragonReadModBindings();
    NSMutableArray *names=[NSMutableArray new],*codes=[NSMutableArray new];initKeycodeTable(names,codes);
    NSMutableDictionary *labels=[NSMutableDictionary new];for(NSUInteger i=0;i<MIN(names.count,codes.count);i++)labels[codes[i]]=names[i];
    labels[@(SPECIALBTN_MOUSEPRI)]=localize(@"dragon.gamepad.left_click",nil);
    labels[@(SPECIALBTN_MOUSESEC)]=localize(@"dragon.gamepad.right_click",nil);
    labels[@(SPECIALBTN_MOUSEMID)]=localize(@"dragon.gamepad.middle_click",nil);
    labels[@(SPECIALBTN_SCROLLUP)]=localize(@"dragon.guide.previous_item",nil);
    labels[@(SPECIALBTN_SCROLLDOWN)]=localize(@"dragon.guide.next_item",nil);
    labels[@(GLFW_KEY_UNKNOWN)]=localize(@"dragon.gamepad.unassigned",nil);
    labels[@(DragonGamepadSlots)]=localize(@"dragon.r6.slots",nil);
    labels[@0]=localize(@"dragon.gamepad.unassigned",nil);
    labels[@(-GLFW_KEY_LEFT_SHIFT)]=localize(@"dragon.gamepad.shift_toggle",nil);
    labels[@(GLFW_KEY_LEFT_CONTROL)]=@"Ctrl";labels[@(GLFW_KEY_RIGHT_CONTROL)]=@"Ctrl";
    labels[@(GLFW_KEY_LEFT_SHIFT)]=@"Shift";labels[@(GLFW_KEY_RIGHT_SHIFT)]=@"Shift";
    labels[@(GLFW_KEY_LEFT_ALT)]=@"Alt";labels[@(GLFW_KEY_RIGHT_ALT)]=@"Alt";
    self.labels=labels;
    self.pages=[ControllerInput dragonLayersEnabled]?@[@0,@1,@2,@3,@4]:@[@0,@4];
    NSArray *titles=[ControllerInput dragonLayersEnabled]?@[localize(@"dragon.guide.normal",nil),@"LB",@"RB",@"LB+RB",localize(@"controller_configurator.section.menu_mappings",nil)]:@[localize(@"dragon.guide.normal",nil),localize(@"controller_configurator.section.menu_mappings",nil)];
    self.segments=[[UISegmentedControl alloc] initWithItems:titles];
    self.segments.selectedSegmentIndex=self.openedInGameplay?0:self.pages.count-1;
    [self.segments addTarget:self action:@selector(changeSection:) forControlEvents:UIControlEventValueChanged];[self.view addSubview:self.segments];
    self.profileLabel=DGGuideLabel(11,UIFontWeightMedium);self.profileLabel.textColor=DGGuideGold();self.profileLabel.lineBreakMode=NSLineBreakByTruncatingMiddle;
    NSString *profile=[PLProfiles.current selectedProfileName];
    self.profileLabel.text=[NSString stringWithFormat:@"%@ · %@",profile.length?profile:localize(@"dragon.gamepad.profile",nil),[ControllerInput dragonLoadedMapName]];
    self.profileLabel.accessibilityLabel=self.profileLabel.text;[self.view addSubview:self.profileLabel];
    self.hintLabel=DGGuideLabel(11,UIFontWeightMedium);self.hintLabel.textColor=[UIColor colorWithWhite:.78 alpha:1];self.hintLabel.textAlignment=NSTextAlignmentCenter;self.hintLabel.numberOfLines=2;[self.view addSubview:self.hintLabel];
    self.diagram=[[DragonXboxDiagram alloc] initWithFrame:CGRectZero];__weak typeof(self) owner=self;
    self.diagram.choose=^(NSInteger code){[owner selectCode:@(code)];};[self.view addSubview:self.diagram];
    self.cards=[NSMutableDictionary new];
    for(NSArray *spec in DGGuideButtons()){
        UIButton *button=[self guideButton:@"" selector:@selector(selectCard:)];button.tag=[spec[1] integerValue];
        button.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft;
        button.contentEdgeInsets=UIEdgeInsetsMake(1,6,1,5);button.titleLabel.lineBreakMode=NSLineBreakByTruncatingTail;
        button.titleLabel.minimumScaleFactor=.80;button.titleLabel.adjustsFontSizeToFitWidth=YES;
        [self.view addSubview:button];self.cards[spec[1]]=button;
    }
    self.detailPanel=[UIView new];self.detailPanel.backgroundColor=DragonGlassCard();self.detailPanel.layer.cornerRadius=9;[self.view addSubview:self.detailPanel];
    self.detailTitle=DGGuideLabel(13,UIFontWeightSemibold);self.detailTitle.textColor=DGGuideGold();
    self.detailText=DGGuideLabel(11,UIFontWeightRegular);self.detailText.numberOfLines=2;self.detailText.lineBreakMode=NSLineBreakByTruncatingTail;
    [self.detailPanel addSubview:self.detailTitle];[self.detailPanel addSubview:self.detailText];
    self.editButton=[self guideButton:localize(@"dragon.r5.edit_copy",nil) selector:@selector(editSelectedCommand)];[self.detailPanel addSubview:self.editButton];
    self.settingsButton=[self guideButton:localize(@"Settings",nil) selector:@selector(openAdvancedStudio)];[self.view addSubview:self.settingsButton];
    self.trainingButton=[self guideButton:localize(@"dragon.gamepad.training",nil) selector:@selector(toggleTraining)];[self.view addSubview:self.trainingButton];
    self.closeButton=[self guideButton:localize(@"dragon.gamepad.close_guide",nil) selector:@selector(dragonCloseQuickGuide)];[self.view addSubview:self.closeButton];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(dragonCloseQuickGuide)];
    [self refreshRows];
}
- (NSInteger)page{return [self.pages[MAX(0,self.segments.selectedSegmentIndex)] integerValue];}
- (NSString *)keyName:(NSNumber *)code{return self.labels[code]?:code.stringValue?:@"";}
- (NSString *)actionName:(NSDictionary *)entry {
    if([entry[@"system"] isEqual:@"guide"])return @"Dragon Guide";
    if([entry[@"system"] isEqual:@"keyboard"])return localize(@"dragon.guide.keyboard",nil);
    if([entry[@"system"] isEqual:@"slots"])return localize(@"dragon.r6.slots",nil);
    if([entry[@"system"] isEqual:@"shoulder"]&&self.page>=1&&self.page<=3)return localize(@"dragon.guide.modifier",nil);
    NSString *label=entry[@"label"];if([entry[@"disabled"] boolValue])return label.length?[NSString stringWithFormat:@"%@ · %@",localize(label,nil),localize(@"dragon.gamepad.unassigned",nil)]:localize(@"dragon.gamepad.unassigned",nil);
    if(label.length)return localize(label,nil);
    NSString *action=entry[@"action"];if(action.length)return DragonBindingDisplayName(action);
    NSNumber *code=entry[@"keycode"];
    if([code intValue]==GLFW_KEY_ESCAPE)return localize(@"dragon.guide.pause_back",nil);
    if(self.page==4)return [self keyName:code];
    NSMutableOrderedSet *actions=[NSMutableOrderedSet new];
    for(NSDictionary *item in self.catalog)if([item[@"code"] isEqual:code])[actions addObject:DragonBindingDisplayName(item[@"name"])];
    if(actions.count==1)return actions.firstObject;
    return [self keyName:code];
}
- (void)refreshRows{
    NSMutableDictionary *entries=[NSMutableDictionary new],*labels=[NSMutableDictionary new];NSMutableSet *highlight=[NSMutableSet new];
    for(NSArray *spec in DGGuideButtons()){
        NSNumber *code=spec[1];NSDictionary *entry=[ControllerInput dragonGuideBindingForButton:code.integerValue page:self.page];
        entries[code]=entry;NSString *name=[self actionName:entry];labels[code]=name;
        UIButton *card=self.cards[code];NSString *suffix=[entry[@"unresolved"] boolValue]?@" !":@"";
        [card setTitle:[NSString stringWithFormat:@"%@ · %@%@",spec[0],name,suffix] forState:UIControlStateNormal];
        card.accessibilityLabel=[NSString stringWithFormat:@"%@: %@",spec[0],name];
        if([entry[@"override"] boolValue])[highlight addObject:code];
    }
    if(self.page==1||self.page==3)[highlight addObject:@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER)];
    if(self.page==2||self.page==3)[highlight addObject:@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)];
    self.entries=entries;self.diagram.guideActionLabels=labels;self.diagram.guideHighlightedButtons=highlight;
    self.hintLabel.text=self.page==4?localize(@"dragon.guide.menu_hint",nil):self.page==0?localize(@"dragon.guide.normal_hint",nil):localize(@"dragon.guide.layer_hint",nil);
    self.trainingButton.hidden=self.page!=4;
    [self.trainingButton setTitle:localize([ControllerInput dragonTrainingMode]?@"dragon.guide.training_on":@"dragon.guide.training_off",nil) forState:UIControlStateNormal];
    NSNumber *target=self.selectedButton?:@(GLFW_GAMEPAD_BUTTON_A);
    if(self.page>=1&&self.page<=3&&![entries[target][@"override"] boolValue]){
        for(NSArray *spec in DGGuideButtons())if([entries[spec[1]][@"override"] boolValue]){target=spec[1];break;}
    }
    [self selectCode:target];[self.view setNeedsLayout];
}
- (void)selectCard:(UIButton *)button{[self selectCode:@(button.tag)];}
- (BOOL)dragonGamepadShortcut:(NSInteger)button focusedView:(UIView *)view{
    if(button!=GLFW_GAMEPAD_BUTTON_X)return NO;
    for(NSNumber *code in self.cards)if(self.cards[code]==view){[self selectCode:code];break;}
    [self editSelectedCommand];return YES;
}
- (void)editSelectedCommand{
    if(!self.selectedButton||!self.editButton.enabled)return;
    LauncherPrefContCfgViewController *editor=[LauncherPrefContCfgViewController new];self.quickEditor=editor;
    __weak typeof(self) owner=self;
    UIViewController *picker=[editor dragonPickerForButton:self.selectedButton page:self.page changed:^{
        // The explicit Edit & save copy action is the user's save consent.
        [owner.quickEditor dragonSaveDraft];
    }];
    if(picker)[self.navigationController pushViewController:picker animated:YES];else self.quickEditor=nil;
}
- (void)openAdvancedStudio{
    LauncherPrefContCfgViewController *vc=[LauncherPrefContCfgViewController new];
    self.navigationController.interactivePopGestureRecognizer.enabled=NO;
    [self.navigationController pushViewController:vc animated:YES];
}
- (void)viewDidAppear:(BOOL)animated{
    [super viewDidAppear:animated];self.quickEditor=nil;
    self.navigationController.interactivePopGestureRecognizer.enabled=YES;
    NSArray *pages=[ControllerInput dragonLayersEnabled]?@[@0,@1,@2,@3,@4]:@[@0,@4];
    if(![pages isEqual:self.pages]){NSInteger old=self.page;self.pages=pages;[self.segments removeAllSegments];
        NSArray *titles=pages.count==5?@[localize(@"dragon.guide.normal",nil),@"LB",@"RB",@"LB+RB",localize(@"controller_configurator.section.menu_mappings",nil)]:@[localize(@"dragon.guide.normal",nil),localize(@"controller_configurator.section.menu_mappings",nil)];
        for(NSUInteger i=0;i<titles.count;i++)[self.segments insertSegmentWithTitle:titles[i] atIndex:i animated:NO];
        NSUInteger index=[pages indexOfObject:@(old)];self.segments.selectedSegmentIndex=index==NSNotFound?0:index;
    }
    self.catalog=DragonReadModBindings();self.profileLabel.text=[NSString stringWithFormat:@"%@ · %@",[PLProfiles.current selectedProfileName]?:@"",[ControllerInput dragonLoadedMapName]];self.profileLabel.accessibilityLabel=self.profileLabel.text;[self refreshRows];
}
- (void)selectCode:(NSNumber *)code{
    NSDictionary *entry=self.entries[code];if(!entry)return;self.selectedButton=code;self.diagram.guideSelectedButton=code;
    NSString *buttonName=@"";for(NSArray *spec in DGGuideButtons())if([spec[1] isEqual:code]){buttonName=spec[0];break;}
    self.detailTitle.text=[NSString stringWithFormat:@"%@ · %@",buttonName,[self actionName:entry]];
    NSMutableArray *parts=[NSMutableArray new];for(NSNumber *m in entry[@"modifiers"])[parts addObject:[self keyName:m]];
    if([entry[@"system"] isEqual:@"guide"])[parts addObject:@"Dragon Guide"];
    else if([entry[@"system"] isEqual:@"keyboard"])[parts addObject:localize(@"dragon.guide.keyboard",nil)];
    else [parts addObject:[self keyName:entry[@"keycode"]]];
    NSString *detail=[parts componentsJoinedByString:@" + "];
    if([entry[@"unresolved"] boolValue])detail=[detail stringByAppendingFormat:@" · %@",localize(@"dragon.layers.missing",nil)];
    else if([entry[@"inherited"] boolValue])detail=[detail stringByAppendingFormat:@" · %@",localize(@"dragon.guide.inherited",nil)];
    else if([entry[@"system"] isEqual:@"shoulder"])detail=[detail stringByAppendingFormat:@" · %@",localize(@"dragon.guide.shoulder_hint",nil)];
    if(self.page!=4&&!entry[@"action"]&&!entry[@"label"]&&!entry[@"system"]){
        NSMutableOrderedSet *actions=[NSMutableOrderedSet new];for(NSDictionary *item in self.catalog)if([item[@"code"] isEqual:entry[@"keycode"]])[actions addObject:DragonBindingDisplayName(item[@"name"])];
        if(actions.count>1)detail=[detail stringByAppendingFormat:@" · %@",[actions.array componentsJoinedByString:@" / "]];
    }
    if([entry[@"holdAcrossMenu"] boolValue])detail=[detail stringByAppendingFormat:@" · %@",localize(@"dragon.guide.hold_menu",nil)];
    self.detailText.text=detail;
    [self.editButton setTitle:[NSString stringWithFormat:localize(@"dragon.r6.edit_button",nil),buttonName] forState:UIControlStateNormal];
    self.editButton.enabled=!(self.page>=1&&self.page<=3&&!DragonLayerSupports(code.intValue))&&![entry[@"system"] isEqual:@"guide"];
    for(NSNumber *b in self.cards){
        UIButton *card=self.cards[b];BOOL selected=[b isEqual:code],changed=[self.entries[b][@"override"] boolValue];
        card.backgroundColor=selected?[UIColor colorWithRed:.39 green:.22 blue:.14 alpha:1]:changed?[UIColor colorWithRed:.33 green:.10 blue:.16 alpha:1]:DragonGlassCard();
        card.layer.borderWidth=selected?1.3:0;card.layer.borderColor=DGGuideGold().CGColor;card.tintColor=selected?UIColor.whiteColor:DGGuideGold();
    }
}
- (void)changeSection:(UISegmentedControl *)sender{(void)sender;[self refreshRows];}
- (BOOL)dragonGamepadStepSection:(NSInteger)direction{
    self.segments.selectedSegmentIndex=DragonGuideStepPage((int)self.segments.selectedSegmentIndex,(int)direction,(int)self.pages.count);
    [self refreshRows];return YES;
}
- (void)toggleTraining{[ControllerInput dragonSetTrainingMode:![ControllerInput dragonTrainingMode]];[self dragonCloseQuickGuide];}
- (void)dragonCloseQuickGuide{[self.navigationController dismissViewControllerAnimated:YES completion:nil];}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];CGRect safe=CGRectInset(self.view.safeAreaLayoutGuide.layoutFrame,8,4);
    DragonGuideLayout layout=DragonGuideMakeLayout(safe.size.width,safe.size.height);
    CGFloat x=safe.origin.x,y=safe.origin.y,w=safe.size.width;
    self.profileLabel.frame=CGRectMake(x+4,y,w-8,layout.profile);
    self.segments.frame=CGRectMake(x,y+layout.profile,w,layout.tabs);
    CGFloat bodyY=y+layout.profile+layout.tabs+layout.gap;
    CGFloat gridY=bodyY+(layout.wide?0:layout.diagramHeight+layout.gap);
    self.diagram.frame=CGRectMake(x+layout.diagramX,bodyY,layout.diagramWidth,layout.diagramHeight);
    NSArray *specs=DGGuideButtons();
    for(NSUInteger i=0;i<specs.count;i++){
        NSInteger column=i>=9?1:0,row=i>=9?i-9:i;UIButton *card=self.cards[specs[i][1]];
        card.frame=CGRectMake(x+(column?layout.rightX:0),gridY+row*layout.rowHeight,layout.columnWidth,MAX(1,layout.rowHeight-2));
        card.titleLabel.font=[UIFont systemFontOfSize:MIN(13,MAX(10,layout.rowHeight*.46)) weight:UIFontWeightMedium];
    }
    CGFloat detailY=bodyY+layout.bodyHeight+layout.gap;
    self.detailPanel.frame=CGRectMake(x,detailY,w,layout.detail);
    CGFloat editWidth=MIN(190,MAX(100,w*.27));
    self.detailTitle.frame=CGRectMake(8,2,w-editWidth-20,layout.detail*.44);
    self.detailText.frame=CGRectMake(8,layout.detail*.44,w-editWidth-20,layout.detail*.53);
    self.editButton.frame=CGRectMake(w-editWidth-4,3,editWidth,MAX(1,layout.detail-6));
    CGFloat footerY=detailY+layout.detail+layout.gap;
    self.settingsButton.frame=CGRectMake(x,footerY,w*.23-3,layout.footer);
    self.hintLabel.frame=CGRectMake(x+w*.23,footerY,w*.37,layout.footer);
    self.closeButton.frame=CGRectMake(x+w*.60,footerY,w*.40,layout.footer);
    if(!self.trainingButton.hidden){
        self.hintLabel.frame=CGRectMake(x+w*.23,footerY,w*.22,layout.footer);
        self.trainingButton.frame=CGRectMake(x+w*.45,footerY,w*.29-3,layout.footer);
        self.closeButton.frame=CGRectMake(x+w*.74,footerY,w*.26,layout.footer);
    }
}
@end

@implementation SurfaceViewController(Navigation)
- (void)dragonOpenQuickGuide{
    if(self.presentedViewController)return;
    BOOL gameplay=isGrabbing;
    [self dragonSetMenuOpen:NO animated:NO];[ControllerInput reset];
    DragonQuickGuideController *vc=[DragonQuickGuideController new];vc.openedInGameplay=gameplay;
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
    CGFloat height=MIN(46+49*7,MAX(60,bounds.size.height-safe.top-safe.bottom-16));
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
    NSInteger count=7;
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
    return 7;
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
    NSInteger command=[@[@2,@4,@5,@7,@3,@1,@0][indexPath.row] integerValue];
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
    [self didSelectMenuItem:[@[@2,@4,@5,@7,@3,@1,@0][indexPath.row] intValue]];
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
        case 7:
            setPrefBool(@"control.dragon_gamepad_monitor",!getPrefBool(@"control.dragon_gamepad_monitor"));
            [self.menuView reloadData];[self.menuView selectRowAtIndexPath:[NSIndexPath indexPathForRow:3 inSection:0] animated:NO scrollPosition:UITableViewScrollPositionNone];[self dragonRefreshMonitorVisibility];break;
    }
}

- (void)viewWillTransitionToSize_Navigation:(CGRect)frame {
    [self layoutDragonMenu];
}

@end
