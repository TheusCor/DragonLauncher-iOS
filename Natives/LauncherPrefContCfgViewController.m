#import "LauncherPrefContCfgViewController.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "FileListViewController.h"
#import "customcontrols/CustomControlsUtils.h"
#import "input/ControllerInput.h"
#import "input/DragonModBindings.h"
#import "input/DragonXboxDiagram.h"
#import "input/DragonGamepadLayers.h"
#import "input/DragonQuickGuideLayout.h"
#import "DragonGlassStyle.h"
#import "glfw_keycodes.h"
#import "utils.h"
#import "ios_uikit_bridge.h"

static NSString *DGMapFolder(void){return [NSString stringWithFormat:@"%s/controlmap/gamepads",getenv("AME_HOME")];}
static NSString *DGCurrentMap(void){
    NSString *name=[PLProfiles resolveKeyForCurrentProfile:@"defaultGamepadCtrl"];
    return name.length?name.lastPathComponent:@"default.json";
}
static NSArray *DGButtons(void){
    return @[@[@"A",@(GLFW_GAMEPAD_BUTTON_A)],@[@"B",@(GLFW_GAMEPAD_BUTTON_B)],@[@"X",@(GLFW_GAMEPAD_BUTTON_X)],@[@"Y",@(GLFW_GAMEPAD_BUTTON_Y)],
        @[@"LB",@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER)],@[@"RB",@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)],@[@"LT",@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER)],@[@"RT",@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER)],
        @[@"L3",@(GLFW_GAMEPAD_BUTTON_LEFT_THUMB)],@[@"R3",@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB)],@[@"↑",@(GLFW_GAMEPAD_BUTTON_DPAD_UP)],@[@"↓",@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN)],
        @[@"←",@(GLFW_GAMEPAD_BUTTON_DPAD_LEFT)],@[@"→",@(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT)],@[@"View",@(GLFW_GAMEPAD_BUTTON_BACK)],@[@"Menu",@(GLFW_GAMEPAD_BUTTON_START)],@[@"Home",@(GLFW_GAMEPAD_BUTTON_GUIDE)]];
}
static NSString *DGButtonTitle(NSNumber *code,NSString *fallback){
    for(NSArray *b in DGButtons())if([b[1] isEqual:code])return b[0];
    return fallback?:code.stringValue;
}

static UIImage *DGPickerIcon(UIImage *image,NSString *fallback){
    // Normalize large or wide logos to one sharp, bounded slot without stretching.
    UIImage *source=image?:[[UIImage systemImageNamed:fallback] imageWithTintColor:[UIColor colorWithRed:.89 green:.73 blue:.58 alpha:1] renderingMode:UIImageRenderingModeAlwaysOriginal];if(!source||source.size.width<=0||source.size.height<=0)return nil;
    CGSize target=CGSizeMake(30,30);UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:target];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context){CGFloat scale=MIN(28/source.size.width,28/source.size.height);CGSize size=CGSizeMake(source.size.width*scale,source.size.height*scale);[source drawInRect:CGRectMake((30-size.width)/2,(30-size.height)/2,size.width,size.height)];}];
}
@interface DragonBindingPicker : UIViewController<UITableViewDataSource,UITableViewDelegate,UITextFieldDelegate>
@property(nonatomic,strong) UITableView *tableView;
@property(nonatomic) UITableViewStyle pickerStyle;
@property(nonatomic,strong) NSArray<NSDictionary *> *catalog;
@property(nonatomic,strong) NSArray<NSDictionary *> *manual;
@property(nonatomic,strong) NSArray<NSDictionary *> *shownCatalog;
@property(nonatomic,strong) NSArray<NSDictionary *> *shownManual,*quick,*shownQuick,*otherManual;
@property(nonatomic,copy) void(^picked)(NSNumber *);
@property(nonatomic,copy) void(^pickedEntry)(NSDictionary *,BOOL);
@property(nonatomic) BOOL allowsMenuHold,holdAcrossMenu;
@property(nonatomic,strong) UISegmentedControl *category;
@property(nonatomic,copy) NSString *searchText;
@property(nonatomic,copy) NSString *expandedMod;
@property(nonatomic,strong) NSMutableSet *favoriteMods;
@property(nonatomic,copy) NSString *favoriteModsKey;
@property(nonatomic,strong) NSArray *visibleModRows;
@property(nonatomic) BOOL supportsSync;
@property(nonatomic,copy) void(^renameBinding)(NSString *);
@property(nonatomic,copy) NSString *customName;
@property(nonatomic,strong) UILabel *pickerHelp,*holdLabel;
@property(nonatomic,strong) UISwitch *holdSwitch;
@property(nonatomic,strong) UIButton *renameButton,*favoriteFilter;
@property(nonatomic) BOOL onlyFavorites,metadataLoading;
@property(nonatomic,strong) NSNumber *targetButton;
@property(nonatomic) NSInteger targetLayer;
@property(nonatomic,copy) NSString *currentAction;
@property(nonatomic,strong) UITextField *fixedSearch;
@property(nonatomic,strong) UISegmentedControl *wideFilters;
@property(nonatomic,strong) UIView *wideWorkspace,*modPane,*actionPane,*assignmentPane;
@property(nonatomic,strong) UITableView *modTable,*actionTable;
@property(nonatomic,strong) UILabel *modTitle,*actionTitle,*selectedTitle,*selectedKey,*targetTitle,*sourceTitle;
@property(nonatomic,strong) UIButton *confirmButton,*noneButton,*inheritButton,*wideRename;
@property(nonatomic,strong) UISwitch *wideHold;
@property(nonatomic,strong) UIScrollView *assignmentScroll;
@property(nonatomic,strong) DragonXboxDiagram *previewDiagram;
@property(nonatomic,strong) NSLayoutConstraint *previewHeight;
@property(nonatomic,strong) UILabel *wideHoldLabel;
@property(nonatomic,strong) NSArray<NSDictionary *> *wideGroups,*wideActions;
@property(nonatomic,copy) NSString *selectedGroup;
@property(nonatomic,strong) NSDictionary *selectedEntry;
@property(nonatomic) BOOL wide;
- (instancetype)initWithStyle:(UITableViewStyle)style;
- (void)commitEntry:(NSDictionary *)entry manualChoice:(BOOL)manualChoice;
@end
static UIColor *DGPickerBackground(void){return [UIColor colorWithRed:.075 green:.048 blue:.055 alpha:1];}
static UIColor *DGPickerWine(void){return [UIColor colorWithRed:.27 green:.085 blue:.115 alpha:1];}
static UIColor *DGPickerGold(void){return [UIColor colorWithRed:.89 green:.73 blue:.58 alpha:1];}
static UILabel *DGPickerLabel(NSString *text,CGFloat size,BOOL bold){
    UILabel *l=[UILabel new];l.text=text;l.font=[UIFont systemFontOfSize:size weight:bold?UIFontWeightSemibold:UIFontWeightRegular];l.textColor=UIColor.whiteColor;l.numberOfLines=2;l.lineBreakMode=NSLineBreakByWordWrapping;return l;
}
static UIButton *DGPickerButton(NSString *title,id target,SEL action){
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];[b setTitle:title forState:UIControlStateNormal];[b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];b.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];b.titleLabel.adjustsFontSizeToFitWidth=YES;b.titleLabel.minimumScaleFactor=.75;b.backgroundColor=DGPickerWine();b.layer.cornerRadius=7;b.layer.borderWidth=.5;b.layer.borderColor=DGPickerGold().CGColor;[b addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];return b;
}
@implementation DragonBindingPicker
- (instancetype)initWithStyle:(UITableViewStyle)style{if((self=[super initWithNibName:nil bundle:nil]))self.pickerStyle=style;return self;}
- (void)viewDidLoad{
    [super viewDidLoad];self.title=localize(@"dragon.r12.controls",nil);self.view.backgroundColor=DGPickerBackground();self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.tableView=[[UITableView alloc] initWithFrame:CGRectZero style:self.pickerStyle];self.tableView.dataSource=self;self.tableView.delegate=self;
    self.tableView.backgroundColor=DGPickerBackground();self.tableView.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;[self.view addSubview:self.tableView];
    self.fixedSearch=[UITextField new];self.fixedSearch.placeholder=localize(@"dragon.r12.search",nil);self.fixedSearch.font=[UIFont systemFontOfSize:14];self.fixedSearch.textColor=UIColor.whiteColor;self.fixedSearch.borderStyle=UITextBorderStyleRoundedRect;self.fixedSearch.backgroundColor=[UIColor colorWithWhite:.16 alpha:1];self.fixedSearch.clearButtonMode=UITextFieldViewModeWhileEditing;self.fixedSearch.returnKeyType=UIReturnKeySearch;self.fixedSearch.delegate=self;[self.fixedSearch addTarget:self action:@selector(refreshPickerSearch) forControlEvents:UIControlEventEditingChanged];[self.view addSubview:self.fixedSearch];
    self.shownCatalog=self.catalog;self.metadataLoading=YES;
    self.tableView.rowHeight=UITableViewAutomaticDimension;self.tableView.estimatedRowHeight=58;
    NSString *directory=DragonBindingModsDirectory();self.favoriteModsKey=[@"dragon.mod.favorites." stringByAppendingString:directory?:@""];
    self.favoriteMods=[NSMutableSet setWithArray:[NSUserDefaults.standardUserDefaults arrayForKey:self.favoriteModsKey]?:@[]];
    NSArray *snapshot=self.catalog;__weak typeof(self) owner=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{NSArray *enriched=DragonEnrichBindingCatalog(snapshot,directory);dispatch_async(dispatch_get_main_queue(),^{DragonBindingPicker *vc=owner;if(!vc)return;vc.catalog=enriched;vc.metadataLoading=NO;[vc refreshPickerSearch];[vc updatePickerHelp];});});
    NSArray *priority=@[@(DragonGamepadSlots),@(GLFW_KEY_LEFT_SHIFT),@(GLFW_KEY_RIGHT_SHIFT),@(-GLFW_KEY_LEFT_SHIFT),@(DragonGamepadKeyboard),@(SPECIALBTN_MOUSEPRI),@(SPECIALBTN_MOUSESEC),@(GLFW_KEY_ESCAPE),@(GLFW_KEY_ENTER),@0];
    NSMutableArray *quick=[NSMutableArray new],*other=[self.manual mutableCopy];
    for(NSNumber *code in priority)for(NSDictionary *entry in self.manual)if([entry[@"code"] isEqual:code]&&![entry[@"modifiers"] count]){[quick addObject:entry];[other removeObject:entry];}
    self.quick=quick;self.otherManual=other;self.shownQuick=quick;self.shownManual=other;
    CGFloat renameY=self.allowsMenuHold?84:38;
    UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,MAX(1,self.tableView.bounds.size.width),renameY+(self.renameBinding?36:0)+40)];
    self.category=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.r7.quick",nil),@"Minecraft",@"DBC",localize(@"dragon.r7.mods",nil),localize(@"dragon.r7.keys",nil)]];
    self.category.frame=CGRectMake(8,2,304,32);self.category.autoresizingMask=UIViewAutoresizingFlexibleWidth;
    self.category.selectedSegmentIndex=0;[self.category addTarget:self action:@selector(categoryChanged:) forControlEvents:UIControlEventValueChanged];[header addSubview:self.category];self.tableView.tableHeaderView=header;
    if(self.allowsMenuHold){
        UILabel *label=[[UILabel alloc] initWithFrame:CGRectMake(16,36,220,48)];label.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        label.text=localize(@"dragon.studio.hold_menu",nil);label.font=[UIFont systemFontOfSize:13];label.numberOfLines=2;self.holdLabel=label;
        UISwitch *toggle=[[UISwitch alloc] initWithFrame:CGRectMake(254,44,52,32)];toggle.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin;
        self.holdSwitch=toggle;toggle.on=self.holdAcrossMenu;[toggle addTarget:self action:@selector(toggleHold:) forControlEvents:UIControlEventValueChanged];
        [header addSubview:label];[header addSubview:toggle];self.tableView.tableHeaderView=header;
    }
    if(self.renameBinding){UIButton *rename=[UIButton buttonWithType:UIButtonTypeSystem];self.renameButton=rename;rename.frame=CGRectMake(8,renameY,304,32);rename.autoresizingMask=UIViewAutoresizingFlexibleWidth;[rename setTitle:localize(@"dragon.r9.rename",nil) forState:UIControlStateNormal];rename.backgroundColor=DragonGlassCard();rename.layer.cornerRadius=7;[rename addTarget:self action:@selector(renameCurrent) forControlEvents:UIControlEventTouchUpInside];[header addSubview:rename];}
    self.pickerHelp=[UILabel new];self.pickerHelp.font=[UIFont systemFontOfSize:12];self.pickerHelp.textColor=UIColor.secondaryLabelColor;self.pickerHelp.numberOfLines=2;[header addSubview:self.pickerHelp];
    self.favoriteFilter=[UIButton buttonWithType:UIButtonTypeSystem];self.favoriteFilter.backgroundColor=DragonGlassCard();self.favoriteFilter.layer.cornerRadius=7;
    [self.favoriteFilter addTarget:self action:@selector(toggleFavoriteFilter) forControlEvents:UIControlEventTouchUpInside];[header addSubview:self.favoriteFilter];
    [self updatePickerHelp];[self buildWidePicker];[self refreshPickerSearch];
}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];
    CGRect safe=CGRectInset(self.view.safeAreaLayoutGuide.layoutFrame,8,4);
    if(safe.size.width<1||safe.size.height<1)return;
    BOOL wide=safe.size.width>=650&&safe.size.height>=210;
    self.wide=wide;self.wideWorkspace.hidden=!wide;self.wideFilters.hidden=!wide;self.tableView.hidden=wide;
    CGFloat bar=38,searchWidth=wide?MIN(250,safe.size.width*.34):safe.size.width;
    self.fixedSearch.frame=CGRectMake(CGRectGetMaxX(safe)-searchWidth,safe.origin.y,searchWidth,34);
    self.wideFilters.frame=CGRectMake(safe.origin.x,safe.origin.y,MAX(1,safe.size.width-searchWidth-8),34);
    CGRect content=CGRectMake(safe.origin.x,safe.origin.y+bar,safe.size.width,MAX(1,safe.size.height-bar));
    self.tableView.frame=content;self.wideWorkspace.frame=content;
    if(wide){[self layoutWidePicker];return;}
    UIView *header=self.tableView.tableHeaderView;if(!header)return;
    CGFloat width=self.tableView.bounds.size.width;UIEdgeInsets tableInsets=self.tableView.safeAreaInsets;
    CGFloat x=tableInsets.left+12,w=MAX(1,width-tableInsets.left-tableInsets.right-24);
    CGFloat y=6;self.category.frame=CGRectMake(x,y,w,34);y+=40;
    if(self.allowsMenuHold){self.holdLabel.frame=CGRectMake(x,y,MAX(1,w-66),42);self.holdSwitch.frame=CGRectMake(x+w-52,y+5,52,32);y+=46;}
    if(self.renameButton){self.renameButton.frame=CGRectMake(x,y,w,32);y+=36;}
    CGFloat fw=self.favoriteFilter.hidden?0:MIN(126,w*.35);
    self.pickerHelp.frame=CGRectMake(x,y,MAX(1,w-fw-(fw?8:0)),36);
    self.favoriteFilter.frame=CGRectMake(x+w-fw,y+2,fw,32);y+=40;
    if(fabs(header.frame.size.width-width)>.5||fabs(header.frame.size.height-y)>.5){header.frame=CGRectMake(0,0,width,y);self.tableView.tableHeaderView=header;}
}
- (void)updatePickerHelp{
    BOOL mods=self.category.selectedSegmentIndex==3;
    self.favoriteFilter.hidden=!mods;
    [self.favoriteFilter setTitle:localize(self.onlyFavorites?@"dragon.r10.all_mods":@"dragon.r10.favorites",nil) forState:UIControlStateNormal];
    self.pickerHelp.text=localize(mods?(self.metadataLoading?@"dragon.r10.loading":@"dragon.r10.mods_help"):@"dragon.r10.search_help",nil);
    [self.view setNeedsLayout];
}
- (void)toggleFavoriteFilter{self.onlyFavorites=!self.onlyFavorites;self.visibleModRows=nil;[self updatePickerHelp];[self.tableView reloadData];}
- (void)renameCurrent{
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(@"dragon.r9.rename",nil) message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field){field.placeholder=localize(@"dragon.r9.auto_name",nil);field.text=self.customName;}];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"Cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){NSString *name=[alert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];if(name.length>48)name=[name substringToIndex:48];self.customName=name;if(self.renameBinding)self.renameBinding(name);}]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)toggleHold:(UISwitch *)sender{self.holdAcrossMenu=sender.on;self.holdSwitch.on=sender.on;self.wideHold.on=sender.on;}
- (BOOL)dragonGamepadStepSection:(NSInteger)direction{
    if(self.wide){NSInteger count=self.wideFilters.numberOfSegments;self.wideFilters.selectedSegmentIndex=(self.wideFilters.selectedSegmentIndex+direction+count)%count;[self wideFilterChanged];return YES;}
    NSInteger page=self.category.selectedSegmentIndex;self.category.selectedSegmentIndex=(page+direction+5)%5;[self categoryChanged:self.category];return YES;
}
- (void)categoryChanged:(UISegmentedControl *)sender{(void)sender;[self updatePickerHelp];[self.tableView reloadData];[self.tableView setContentOffset:CGPointMake(0,-self.tableView.adjustedContentInset.top) animated:NO];}
- (BOOL)textFieldShouldReturn:(UITextField *)textField{[textField resignFirstResponder];return YES;}
- (void)refreshPickerSearch{
    NSString *query=[self.fixedSearch.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];self.searchText=query;
    NSPredicate *filter=[NSPredicate predicateWithBlock:^BOOL(NSDictionary *entry,NSDictionary *bindings){
        (void)bindings;return !query.length||[entry[@"name"] localizedCaseInsensitiveContainsString:query]||[DragonBindingFriendlyName(entry[@"name"]) localizedCaseInsensitiveContainsString:query]||[entry[@"display"] localizedCaseInsensitiveContainsString:query]||[entry[@"modName"] localizedCaseInsensitiveContainsString:query]||[entry[@"value"] localizedCaseInsensitiveContainsString:query];
    }];
    self.visibleModRows=nil;self.shownCatalog=[self.catalog filteredArrayUsingPredicate:filter];
    self.shownQuick=[self.quick filteredArrayUsingPredicate:filter];self.shownManual=[self.otherManual filteredArrayUsingPredicate:filter];[self.tableView reloadData];[self reloadWideGroups];
}
- (NSArray *)entriesForSection:(NSInteger)s{
    NSInteger page=self.category.selectedSegmentIndex;
    if(self.searchText.length)return s==0?self.shownQuick:s==1?self.shownCatalog:self.shownManual;
    if(s==0)return page==0?self.shownQuick:@[];
    if(s==2)return page==4?self.shownManual:@[];
    if(page<1||page>3)return @[];
    if(page==3)return [self modRows];
    return [self.shownCatalog filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *entry,NSDictionary *bindings){(void)bindings;return DragonBindingCategory(entry[@"name"])==page-1;}]];
}
- (NSArray *)modRows{
    if(self.visibleModRows)return self.visibleModRows;
    NSMutableDictionary *groups=[NSMutableDictionary new];
    for(NSDictionary *e in self.shownCatalog){if(DragonBindingCategory(e[@"name"])==0)continue;NSString *mid=e[@"modID"]?:@"__other";if(self.onlyFavorites&&![self.favoriteMods containsObject:mid])continue;if(!groups[mid])groups[mid]=[NSMutableArray new];[groups[mid] addObject:e];}
    NSArray *ids=[groups.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){BOOL af=[self.favoriteMods containsObject:a],bf=[self.favoriteMods containsObject:b];if(af!=bf)return af?NSOrderedAscending:NSOrderedDescending;NSString *an=[groups[a] firstObject][@"modName"]?:localize(@"dragon.r9.other",nil),*bn=[groups[b] firstObject][@"modName"]?:localize(@"dragon.r9.other",nil);return [an localizedCaseInsensitiveCompare:bn];}];
    NSMutableArray *rows=[NSMutableArray new];for(NSString *mid in ids){NSArray *items=groups[mid];NSDictionary *first=items.firstObject;NSMutableDictionary *header=[@{@"group":mid,@"name":first[@"modName"]?:localize(@"dragon.r9.other",nil),@"value":[NSString stringWithFormat:@"%lu",(unsigned long)items.count]} mutableCopy];if(first[@"modIcon"])header[@"modIcon"]=first[@"modIcon"];header[@"expanded"]=@([self.expandedMod isEqual:mid]);[rows addObject:header];if([self.expandedMod isEqual:mid])[rows addObjectsFromArray:items];}
    self.visibleModRows=rows.copy;return self.visibleModRows;
}
- (BOOL)dragonGamepadShortcut:(NSInteger)button focusedView:(UIView *)view{
    if(self.wide&&button==GLFW_GAMEPAD_BUTTON_X&&[view isKindOfClass:UITableViewCell.class]){
        NSIndexPath *path=[self.modTable indexPathForCell:(UITableViewCell *)view];if(path&&path.row<self.wideGroups.count){NSDictionary *g=self.wideGroups[path.row];if([g[@"favoriteAllowed"] boolValue]){[self toggleFavoriteMod:g[@"group"]];return YES;}}
    }
    if(button!=GLFW_GAMEPAD_BUTTON_X||self.category.selectedSegmentIndex!=3||self.searchText.length||![view isKindOfClass:UITableViewCell.class])return NO;
    NSIndexPath *path=[self.tableView indexPathForCell:(UITableViewCell *)view];if(!path||path.section!=1)return NO;
    NSArray *rows=[self entriesForSection:1];if(path.row>=rows.count)return NO;NSString *mid=rows[path.row][@"group"];if(!mid)return NO;
    [self toggleFavoriteMod:mid];return YES;
}
- (void)favoriteTapped:(UIButton *)sender{[self toggleFavoriteMod:sender.accessibilityIdentifier];}
- (void)toggleFavoriteMod:(NSString *)mid{if([self.favoriteMods containsObject:mid])[self.favoriteMods removeObject:mid];else [self.favoriteMods addObject:mid];[NSUserDefaults.standardUserDefaults setObject:self.favoriteMods.allObjects forKey:self.favoriteModsKey];self.visibleModRows=nil;[self.tableView reloadData];[self reloadWideGroups];}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return tableView==self.tableView?3:1;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)s{if(tableView==self.modTable)return self.wideGroups.count;if(tableView==self.actionTable)return self.wideActions.count;return [self entriesForSection:s].count;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)s{if(tableView!=self.tableView)return nil;if(![self entriesForSection:s].count)return nil;return localize(s==0?@"dragon.r6.quick_actions":s==1?@"dragon.r7.detected":@"dragon.r7.keys",nil);}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)s{return tableView==self.tableView&&s==1&&self.category.selectedSegmentIndex>=1&&self.category.selectedSegmentIndex<=3&&![self entriesForSection:s].count?localize(@"dragon.r7.empty",nil):nil;}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    if(tableView!=self.tableView)return [self wideCell:tableView path:path];
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"binding"]?:[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"binding"];
    NSDictionary *item=[self entriesForSection:path.section][path.row];
    cell.imageView.image=nil;cell.accessoryType=UITableViewCellAccessoryNone;cell.accessoryView=nil;cell.indentationLevel=0;cell.backgroundColor=DragonGlassCard();cell.textLabel.numberOfLines=2;cell.textLabel.lineBreakMode=NSLineBreakByWordWrapping;cell.detailTextLabel.numberOfLines=2;cell.detailTextLabel.lineBreakMode=NSLineBreakByWordWrapping;cell.imageView.contentMode=UIViewContentModeScaleAspectFit;
    if(item[@"group"]){NSString *mid=item[@"group"];BOOL open=[self.expandedMod isEqual:mid];cell.textLabel.text=[NSString stringWithFormat:@"%@  %@",[self.favoriteMods containsObject:mid]?@"★":@"",item[@"name"]];cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",item[@"value"],localize(@"dragon.r9.actions",nil)];cell.imageView.image=DGPickerIcon(item[@"modIcon"],@"shippingbox");UIButton *star=[UIButton buttonWithType:UIButtonTypeSystem];star.frame=CGRectMake(0,0,44,44);star.accessibilityIdentifier=mid;star.accessibilityLabel=localize(@"dragon.r10.favorites",nil);[star setImage:[UIImage systemImageNamed:[self.favoriteMods containsObject:mid]?@"star.fill":@"star"] forState:UIControlStateNormal];[star addTarget:self action:@selector(favoriteTapped:) forControlEvents:UIControlEventTouchUpInside];cell.accessoryView=star;cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",item[@"value"],localize(open?@"dragon.r10.collapse":@"dragon.r10.expand",nil)];return cell;}
    if(path.section==1&&self.category.selectedSegmentIndex==3&&!self.searchText.length)cell.indentationLevel=1;
    if(path.section==1&&!(self.category.selectedSegmentIndex==3&&!self.searchText.length))cell.imageView.image=DGPickerIcon(item[@"modIcon"],@"keyboard");
    NSString *name=item[@"display"]?:DragonBindingFriendlyName(item[@"name"]);if(path.section!=1&&[item[@"disabled"] boolValue])name=@"NONE";cell.textLabel.text=name;cell.textLabel.numberOfLines=2;cell.textLabel.lineBreakMode=NSLineBreakByWordWrapping;NSString *detail=[item[@"unbound"] boolValue]?localize(@"dragon.r8.unbound",nil):item[@"value"];
    if(path.section==1&&![item[@"unbound"] boolValue]){
        NSString *key=nil;for(NSDictionary *entry in self.manual)if([entry[@"code"] isEqual:item[@"code"]]&&![entry[@"modifiers"] count]){key=entry[@"name"];break;}
        if(key.length){NSMutableArray *parts=[NSMutableArray new];for(NSNumber *modifier in item[@"modifiers"]){int k=modifier.intValue;[parts addObject:k==GLFW_KEY_LEFT_CONTROL?@"Ctrl":k==GLFW_KEY_LEFT_SHIFT?@"Shift":k==GLFW_KEY_LEFT_ALT?@"Alt":modifier.stringValue];}[parts addObject:key];detail=[parts componentsJoinedByString:@" + "];}
    }cell.detailTextLabel.text=detail;cell.accessibilityLabel=[NSString stringWithFormat:@"%@ · %@",name,detail];return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path{
    if(tableView==self.modTable){if(path.row>=self.wideGroups.count)return;self.selectedGroup=self.wideGroups[path.row][@"group"];self.selectedEntry=nil;[self reloadWideActions];[self.modTable reloadData];return;}
    if(tableView==self.actionTable){if(path.row>=self.wideActions.count)return;self.selectedEntry=self.wideActions[path.row];[self updateWideAssignment];[self.actionTable reloadData];return;}
    NSDictionary *entry=[self entriesForSection:path.section][path.row];
    if(entry[@"group"]){NSString *mid=entry[@"group"];self.expandedMod=[self.expandedMod isEqual:mid]?nil:mid;self.visibleModRows=nil;[tableView reloadData];return;}
    [tableView deselectRowAtIndexPath:path animated:NO];[self commitEntry:entry manualChoice:path.section!=1];
}
- (void)commitEntry:(NSDictionary *)entry manualChoice:(BOOL)manualChoice{
    if(!entry)return;[self.view endEditing:YES];
    if([entry[@"unbound"] boolValue]){
        if(self.supportsSync&&!manualChoice&&self.pickedEntry){self.pickedEntry(entry,NO);[self.navigationController popViewControllerAnimated:YES];return;}
        UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"dragon.r8.unbound",nil) message:localize(@"dragon.r8.unbound_hint",nil) preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:a animated:YES completion:nil];return;
    }
    if(self.pickedEntry){
        NSMutableDictionary *choice=[entry mutableCopy];
        int key=[choice[@"code"] intValue];
        if(self.allowsMenuHold&&self.holdAcrossMenu&&DragonLayerPrefixValid(key)&&!DragonLayerModifierValid(key)&&![choice[@"modifiers"] count])choice[@"holdAcrossMenu"]=@YES;
        self.pickedEntry(choice,manualChoice);
    }
    else if(self.picked)self.picked(entry[@"code"]);
    [self.navigationController popViewControllerAnimated:YES];
}
- (UIView *)makeWidePane{
    UIView *p=[UIView new];p.backgroundColor=DGPickerBackground();p.layer.cornerRadius=9;p.layer.borderWidth=.65;p.layer.borderColor=[UIColor colorWithRed:.40 green:.20 blue:.24 alpha:1].CGColor;p.clipsToBounds=YES;[self.wideWorkspace addSubview:p];return p;
}
- (UITableView *)makeWideTable:(UIView *)pane{
    UITableView *t=[[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];t.delegate=self;t.dataSource=self;t.backgroundColor=UIColor.clearColor;t.separatorColor=[UIColor colorWithWhite:1 alpha:.09];t.rowHeight=UITableViewAutomaticDimension;t.estimatedRowHeight=44;t.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;t.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;[pane addSubview:t];return t;
}
- (void)buildWidePicker{
    self.wideFilters=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.r12.all",nil),@"Minecraft",@"DBC",localize(@"dragon.r7.mods",nil),localize(@"dragon.r7.keys",nil),@"★"]];
    self.wideFilters.selectedSegmentIndex=0;self.wideFilters.selectedSegmentTintColor=DGPickerWine();[self.wideFilters setTitleTextAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold]} forState:UIControlStateNormal];[self.wideFilters addTarget:self action:@selector(wideFilterChanged) forControlEvents:UIControlEventValueChanged];[self.view addSubview:self.wideFilters];
    self.wideWorkspace=[UIView new];[self.view addSubview:self.wideWorkspace];self.modPane=[self makeWidePane];self.actionPane=[self makeWidePane];self.assignmentPane=[self makeWidePane];
    self.modTitle=DGPickerLabel(@"Mods",14,YES);self.actionTitle=DGPickerLabel(localize(@"dragon.r12.controls",nil),14,YES);
    [self.modPane addSubview:self.modTitle];[self.actionPane addSubview:self.actionTitle];self.modTable=[self makeWideTable:self.modPane];self.actionTable=[self makeWideTable:self.actionPane];
    UILabel *heading=DGPickerLabel(localize(@"dragon.r12.assignment",nil),14,YES);heading.tag=1201;[self.assignmentPane addSubview:heading];
    self.assignmentScroll=[UIScrollView new];self.assignmentScroll.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;[self.assignmentPane addSubview:self.assignmentScroll];
    UIStackView *stack=[UIStackView new];stack.axis=UILayoutConstraintAxisVertical;stack.spacing=3;stack.alignment=UIStackViewAlignmentFill;stack.translatesAutoresizingMaskIntoConstraints=NO;[self.assignmentScroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[[stack.leadingAnchor constraintEqualToAnchor:self.assignmentScroll.contentLayoutGuide.leadingAnchor constant:8],[stack.trailingAnchor constraintEqualToAnchor:self.assignmentScroll.contentLayoutGuide.trailingAnchor constant:-8],[stack.topAnchor constraintEqualToAnchor:self.assignmentScroll.contentLayoutGuide.topAnchor constant:4],[stack.bottomAnchor constraintEqualToAnchor:self.assignmentScroll.contentLayoutGuide.bottomAnchor constant:-8],[stack.widthAnchor constraintEqualToAnchor:self.assignmentScroll.frameLayoutGuide.widthAnchor constant:-16]]];
    self.selectedTitle=DGPickerLabel(@"—",13,YES);self.selectedTitle.numberOfLines=0;self.sourceTitle=DGPickerLabel(@"",11,NO);self.sourceTitle.textColor=DGPickerGold();self.selectedKey=DGPickerLabel(@"—",11,YES);self.selectedKey.numberOfLines=0;self.targetTitle=DGPickerLabel(@"",11,YES);self.targetTitle.numberOfLines=0;self.targetTitle.textColor=DGPickerGold();
    [stack addArrangedSubview:self.selectedTitle];[stack addArrangedSubview:self.sourceTitle];[stack addArrangedSubview:self.selectedKey];[stack addArrangedSubview:self.targetTitle];
    self.confirmButton=DGPickerButton(localize(@"dragon.r12.link",nil),self,@selector(confirmWide));
    UIStackView *buttons=[UIStackView new];buttons.axis=UILayoutConstraintAxisHorizontal;buttons.spacing=5;buttons.distribution=UIStackViewDistributionFillEqually;
    self.noneButton=DGPickerButton(@"NONE",self,@selector(wideNone));self.wideRename=DGPickerButton(localize(@"dragon.r9.rename",nil),self,@selector(renameCurrent));self.wideRename.hidden=!self.renameBinding;[buttons addArrangedSubview:self.confirmButton];[buttons addArrangedSubview:self.noneButton];[buttons.heightAnchor constraintEqualToConstant:34].active=YES;[stack addArrangedSubview:buttons];
    UIStackView *secondary=[UIStackView new];secondary.axis=UILayoutConstraintAxisHorizontal;secondary.spacing=5;secondary.distribution=UIStackViewDistributionFillEqually;[secondary addArrangedSubview:self.wideRename];
    if(self.allowsMenuHold){self.inheritButton=DGPickerButton(localize(@"dragon.layers.inherit",nil),self,@selector(wideInherit));[secondary addArrangedSubview:self.inheritButton];UIStackView *hold=[UIStackView new];hold.axis=UILayoutConstraintAxisHorizontal;hold.spacing=4;hold.alignment=UIStackViewAlignmentCenter;UILabel *label=DGPickerLabel(localize(@"dragon.r13.hold_menu",nil),10,NO);self.wideHoldLabel=label;label.numberOfLines=2;[label setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];self.wideHold=[UISwitch new];self.wideHold.on=self.holdAcrossMenu;[self.wideHold addTarget:self action:@selector(toggleHold:) forControlEvents:UIControlEventValueChanged];[hold addArrangedSubview:label];[hold addArrangedSubview:self.wideHold];[secondary.heightAnchor constraintEqualToConstant:34].active=YES;[stack addArrangedSubview:secondary];[stack addArrangedSubview:hold];}else if(self.renameBinding){[secondary.heightAnchor constraintEqualToConstant:34].active=YES;[stack addArrangedSubview:secondary];}
    self.previewDiagram=[[DragonXboxDiagram alloc] initWithFrame:CGRectZero];self.previewDiagram.userInteractionEnabled=NO;self.previewDiagram.accessibilityElementsHidden=YES;self.previewDiagram.guideActionLabels=@{};self.previewDiagram.guideSelectedButton=self.targetButton;NSMutableSet *highlights=[NSMutableSet new];if(self.targetLayer==1||self.targetLayer==3)[highlights addObject:@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER)];if(self.targetLayer==2||self.targetLayer==3)[highlights addObject:@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)];self.previewDiagram.guideHighlightedButtons=highlights;
    self.previewHeight=[self.previewDiagram.heightAnchor constraintEqualToConstant:60];self.previewHeight.active=YES;[stack addArrangedSubview:self.previewDiagram];self.previewDiagram.hidden=!self.targetButton;
    self.wideWorkspace.hidden=YES;self.wideFilters.hidden=YES;
}
- (void)layoutWidePicker{
    CGFloat w=self.wideWorkspace.bounds.size.width,h=self.wideWorkspace.bounds.size.height,gap=6;
    CGFloat left=floor((w-gap*2)*.27),right=floor((w-gap*2)*.33),mid=w-gap*2-left-right;
    self.previewHeight.constant=MAX(46,MIN(78,h-174));
    self.modPane.frame=CGRectMake(0,0,left,h);self.actionPane.frame=CGRectMake(left+gap,0,mid,h);self.assignmentPane.frame=CGRectMake(left+mid+gap*2,0,right,h);
    self.modTitle.frame=CGRectMake(8,2,left-16,26);self.actionTitle.frame=CGRectMake(8,2,mid-16,26);[self.assignmentPane viewWithTag:1201].frame=CGRectMake(8,2,right-16,26);
    self.modTable.frame=CGRectMake(0,28,left,MAX(1,h-28));self.actionTable.frame=CGRectMake(0,28,mid,MAX(1,h-28));self.assignmentScroll.frame=CGRectMake(0,28,right,MAX(1,h-28));
}
- (void)wideFilterChanged{self.selectedGroup=nil;self.selectedEntry=nil;[self reloadWideGroups];}
- (NSString *)wideName:(NSDictionary *)entry{return [entry[@"disabled"] boolValue]?@"NONE":entry[@"display"]?:DragonBindingFriendlyName(entry[@"name"]);}
- (NSString *)wideKey:(NSDictionary *)entry{
    if(!entry)return @"—";if([entry[@"unbound"] boolValue]||[entry[@"disabled"] boolValue])return @"NONE";
    if([entry[@"pickerManual"] boolValue])return entry[@"value"]?:@"—";
    NSString *key=nil;for(NSDictionary *e in self.manual)if([e[@"code"] isEqual:entry[@"code"]]&&![e[@"modifiers"] count]){key=e[@"name"];break;}
    if(!key.length)return entry[@"value"]?:@"—";NSMutableArray *parts=[NSMutableArray new];for(NSNumber *modifier in entry[@"modifiers"]){int k=modifier.intValue;[parts addObject:k==GLFW_KEY_LEFT_CONTROL?@"Ctrl":k==GLFW_KEY_LEFT_SHIFT?@"Shift":k==GLFW_KEY_LEFT_ALT?@"Alt":modifier.stringValue];}[parts addObject:key];return [parts componentsJoinedByString:@" + "];
}
- (void)reloadWideGroups{
    if(!self.wideWorkspace)return;
    // Carry old DBC mod favorites into the unified family only once, after metadata loads.
    NSString *migrationKey=[self.favoriteModsKey stringByAppendingString:@".r13-dbc"];
    if(!self.metadataLoading&&migrationKey.length&&![NSUserDefaults.standardUserDefaults boolForKey:migrationKey]){
        for(NSDictionary *entry in self.catalog){NSString *mid=entry[@"modID"];if(mid.length&&(DragonBindingCategory(entry[@"name"])==1||[entry[@"dbcFamily"] boolValue])&&[self.favoriteMods containsObject:mid]){[self.favoriteMods addObject:@"__dbc"];break;}}
        [NSUserDefaults.standardUserDefaults setObject:self.favoriteMods.allObjects forKey:self.favoriteModsKey];[NSUserDefaults.standardUserDefaults setBool:YES forKey:migrationKey];
    }
    NSInteger tab=self.wideFilters.selectedSegmentIndex;NSMutableDictionary *groups=[NSMutableDictionary new];NSMutableArray *order=[NSMutableArray new];
    void(^add)(NSString *,NSString *,UIImage *,NSDictionary *,BOOL,BOOL)=^(NSString *gid,NSString *name,UIImage *image,NSDictionary *entry,BOOL manual,BOOL favorite){
        NSMutableDictionary *group=groups[gid];if(!group){group=[@{@"group":gid,@"name":name,@"items":[NSMutableArray new],@"favoriteAllowed":@(favorite)} mutableCopy];if(image)group[@"modIcon"]=image;groups[gid]=group;[order addObject:gid];}else if(image&&!group[@"modIcon"])group[@"modIcon"]=image;
        NSMutableDictionary *item=[entry mutableCopy];item[@"pickerManual"]=@(manual);[group[@"items"] addObject:item];
    };
    if(tab==0){for(NSDictionary *e in self.shownQuick)add(@"__quick",localize(@"dragon.r7.quick",nil),nil,e,YES,NO);}
    if(tab==4||(tab==0&&self.searchText.length)){for(NSDictionary *e in self.shownManual)add(@"__keys",localize(@"dragon.r7.keys",nil),nil,e,YES,NO);}
    if(tab!=4)for(NSDictionary *e in self.shownCatalog){
        NSInteger cat=DragonBindingCategory(e[@"name"]);if([e[@"dbcFamily"] boolValue])cat=1;if((tab==1&&cat!=0)||(tab==2&&cat!=1)||(tab==3&&cat==0))continue;
        NSString *gid=cat==0?@"__minecraft":cat==1?@"__dbc":e[@"modID"]?:@"__other";
        NSString *name=cat==0?@"Minecraft":cat==1?@"Dragon Block C":e[@"modName"]?:localize(@"dragon.r9.other",nil);
        BOOL favorite=![gid isEqual:@"__other"];if(tab==5&&(!favorite||![self.favoriteMods containsObject:gid]))continue;
        add(gid,name,e[@"modIcon"],e,NO,favorite);
    }
    [order sortUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
        if([a isEqual:@"__quick"]!=[b isEqual:@"__quick"])return [a isEqual:@"__quick"]?NSOrderedAscending:NSOrderedDescending;
        BOOL af=[self.favoriteMods containsObject:a],bf=[self.favoriteMods containsObject:b];if(af!=bf)return af?NSOrderedAscending:NSOrderedDescending;
        if([a isEqual:@"__other"]!=[b isEqual:@"__other"])return [a isEqual:@"__other"]?NSOrderedDescending:NSOrderedAscending;
        return [groups[a][@"name"] localizedCaseInsensitiveCompare:groups[b][@"name"]];
    }];
    NSMutableArray *result=[NSMutableArray new];for(NSString *gid in order)[result addObject:groups[gid]];
    self.wideGroups=result.copy;
    if(!groups[self.selectedGroup?:@""]){
        self.selectedGroup=nil;self.selectedEntry=nil;
        if(self.currentAction.length)for(NSDictionary *g in self.wideGroups){for(NSDictionary *e in g[@"items"])if(![e[@"pickerManual"] boolValue]&&[e[@"name"] isEqual:self.currentAction]){self.selectedGroup=g[@"group"];self.selectedEntry=e;break;}if(self.selectedGroup)break;}
        if(!self.selectedGroup)self.selectedGroup=[self.wideGroups firstObject][@"group"];
    }
    self.modTitle.text=[NSString stringWithFormat:@"%@ · %lu",tab==4?localize(@"dragon.r7.keys",nil):localize(@"dragon.r7.mods",nil),(unsigned long)self.wideGroups.count];[self.modTable reloadData];[self reloadWideActions];
}
- (void)reloadWideActions{
    NSDictionary *group=nil;for(NSDictionary *g in self.wideGroups)if([g[@"group"] isEqual:self.selectedGroup]){group=g;break;}
    self.wideActions=group[@"items"]?:@[];
    if(![self.wideActions containsObject:self.selectedEntry?:@{}])self.selectedEntry=self.wideActions.firstObject;
    self.actionTitle.text=group?[NSString stringWithFormat:@"%@ · %lu",group[@"name"],(unsigned long)self.wideActions.count]:localize(@"dragon.r7.empty",nil);
    [self.actionTable reloadData];[self.actionTable setContentOffset:CGPointZero animated:NO];[self updateWideAssignment];
}
- (UITableViewCell *)wideCell:(UITableView *)table path:(NSIndexPath *)path{
    BOOL isMod=table==self.modTable;NSDictionary *item=isMod?self.wideGroups[path.row]:self.wideActions[path.row];
    UITableViewCell *cell=[table dequeueReusableCellWithIdentifier:@"wide"]?:[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"wide"];
    BOOL chosen=isMod?[item[@"group"] isEqual:self.selectedGroup]:[item isEqual:self.selectedEntry];
    cell.backgroundColor=chosen?DGPickerWine():DGPickerBackground();cell.textLabel.textColor=UIColor.whiteColor;cell.textLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightMedium];cell.textLabel.numberOfLines=0;cell.textLabel.lineBreakMode=NSLineBreakByWordWrapping;
    cell.detailTextLabel.numberOfLines=0;cell.detailTextLabel.lineBreakMode=NSLineBreakByWordWrapping;cell.detailTextLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];cell.detailTextLabel.textColor=DGPickerGold();cell.detailTextLabel.adjustsFontSizeToFitWidth=YES;cell.detailTextLabel.minimumScaleFactor=.75;
    cell.accessoryView=nil;cell.imageView.contentMode=UIViewContentModeScaleAspectFit;
    if(isMod){cell.textLabel.text=item[@"name"];cell.detailTextLabel.text=[NSString stringWithFormat:@"%lu",(unsigned long)[item[@"items"] count]];cell.imageView.image=DGPickerIcon(item[@"modIcon"],[item[@"group"] isEqual:@"__minecraft"]?@"cube":[item[@"group"] isEqual:@"__dbc"]?@"bolt.circle":[item[@"group"] isEqual:@"__keys"]?@"keyboard":[item[@"group"] isEqual:@"__quick"]?@"bolt":@"shippingbox");if([item[@"favoriteAllowed"] boolValue]){UIButton *star=[UIButton buttonWithType:UIButtonTypeSystem];star.frame=CGRectMake(0,0,30,36);star.tintColor=DGPickerGold();star.accessibilityIdentifier=item[@"group"];star.accessibilityLabel=localize(@"dragon.r10.favorites",nil);[star setImage:[UIImage systemImageNamed:[self.favoriteMods containsObject:item[@"group"]]?@"star.fill":@"star"] forState:UIControlStateNormal];[star addTarget:self action:@selector(favoriteTapped:) forControlEvents:UIControlEventTouchUpInside];cell.accessoryView=star;}}
    else{cell.textLabel.text=[self wideName:item];cell.detailTextLabel.text=[self wideKey:item];cell.imageView.image=nil;}
    cell.accessibilityLabel=[NSString stringWithFormat:@"%@, %@",cell.textLabel.text?:@"",cell.detailTextLabel.text?:@""];return cell;
}
- (void)updateWideAssignment{
    NSDictionary *e=self.selectedEntry;self.selectedTitle.text=e?[self wideName:e]:@"—";NSString *source=nil;for(NSDictionary *g in self.wideGroups)if([g[@"group"] isEqual:self.selectedGroup]){source=g[@"name"];break;}
    self.sourceTitle.text=source?:@"";self.sourceTitle.hidden=YES; // Group already visible in the adjacent pane.
    self.selectedKey.text=e?[NSString stringWithFormat:@"%@: %@",localize([e[@"pickerManual"] boolValue]?@"dragon.r7.keys":@"dragon.r12.minecraft_key",nil),[self wideKey:e]]:@"—";
    NSString *button=self.targetButton?DGButtonTitle(self.targetButton,@"—"):@"—";NSString *prefix=self.targetLayer==1?@"LB + ":self.targetLayer==2?@"RB + ":self.targetLayer==3?@"LB + RB + ":self.targetLayer==4?@"Menus · ":@"";
    self.targetTitle.text=[NSString stringWithFormat:@"Xbox: %@%@",prefix,button];
    self.confirmButton.enabled=e!=nil;self.confirmButton.alpha=e?1:.4;
}
- (void)confirmWide{if(self.selectedEntry)[self commitEntry:self.selectedEntry manualChoice:[self.selectedEntry[@"pickerManual"] boolValue]];}
- (void)wideNone{
    for(NSDictionary *e in self.manual)if([e[@"disabled"] boolValue]){[self commitEntry:e manualChoice:YES];return;}
    if(!self.allowsMenuHold)for(NSDictionary *e in self.manual)if([e[@"code"] intValue]==0){[self commitEntry:e manualChoice:YES];return;}
}
- (void)wideInherit{if(!self.allowsMenuHold)return;for(NSDictionary *e in self.manual)if([e[@"code"] intValue]==0&&![e[@"disabled"] boolValue]){[self commitEntry:e manualChoice:YES];return;}}
- (BOOL)dragonGamepadPrefersFocusedScroll{return self.wide;}
- (UIView *)dragonGamepadPickerHeaderForLane:(NSInteger)lane{return lane==0?self.wideFilters:self.fixedSearch;}
- (NSInteger)dragonGamepadFocusLane:(UIView *)view{
    if(!self.wide||!view)return -1;
    if([view isDescendantOfView:self.modPane])return 0;
    if([view isDescendantOfView:self.actionPane])return 1;
    if([view isDescendantOfView:self.assignmentPane])return 2;
    return -1;
}
@end

static void DGApplyBaseChoice(NSMutableDictionary *entry,NSDictionary *choice,BOOL manualChoice){
    for(NSString *field in @[@"action",@"dragonSync",@"dragonNone",@"modifiers",@"autoName"])[entry removeObjectForKey:field];
    NSNumber *code=choice[@"code"]?:@0;entry[@"keycode"]=code;
    if(!manualChoice){entry[@"action"]=choice[@"name"];entry[@"dragonSync"]=@YES;if([choice[@"display"] length])entry[@"autoName"]=choice[@"display"];}
    else if(!code.intValue)entry[@"dragonNone"]=@YES;
    else if([choice[@"modifiers"] count])entry[@"modifiers"]=choice[@"modifiers"];
}
// Layer data is a separate, optional extension of the existing per-profile JSON.
static NSDictionary *DGLayerMap(NSDictionary *root,NSInteger layer){
    NSDictionary *all=[root[@"dragonLayers"] isKindOfClass:NSDictionary.class]?root[@"dragonLayers"]:@{};
    id map=all[[@(layer) stringValue]];
    return [map isKindOfClass:NSDictionary.class]?map:@{};
}
static void DGSetLayerEntry(NSMutableDictionary *root,NSInteger layer,NSNumber *button,NSDictionary *entry){
    NSMutableDictionary *all=[root[@"dragonLayers"] isKindOfClass:NSDictionary.class]?[root[@"dragonLayers"] mutableCopy]:[NSMutableDictionary new];
    NSMutableDictionary *map=[DGLayerMap(root,layer) mutableCopy];NSString *key=button.stringValue;
    if(entry)map[key]=entry;else [map removeObjectForKey:key];
    if(map.count)all[[@(layer) stringValue]]=map;else [all removeObjectForKey:[@(layer) stringValue]];
    if(all.count)root[@"dragonLayers"]=all;else [root removeObjectForKey:@"dragonLayers"];
}
static NSString *DGLayerName(NSInteger layer){return layer==1?@"LB":layer==2?@"RB":@"LB + RB";}
static NSString *DGNormalizeAction(NSString *name){
    return [[[name lowercaseString] componentsSeparatedByCharactersInSet:[[NSCharacterSet alphanumericCharacterSet] invertedSet]] componentsJoinedByString:@""];
}
static NSDictionary *DGRecognizedAction(NSArray *catalog,NSArray *terms){
    NSMutableDictionary *matches=[NSMutableDictionary new];
    for(NSDictionary *entry in catalog){
        NSString *name=entry[@"name"];if(![name isKindOfClass:NSString.class])continue;
        NSString *full=DGNormalizeAction(name),*tail=DGNormalizeAction([name componentsSeparatedByString:@"."].lastObject);
        for(NSString *term in terms){
            NSString *normalized=DGNormalizeAction(term);
            if([full isEqualToString:normalized]||[tail isEqualToString:normalized]){
                if(DragonResolveModBinding(catalog,name))matches[name]=entry;break;
            }
        }
    }
    return matches.count==1?matches.allValues.firstObject:nil;
}
// Explicit DBC preset based on the owner's DBC_Mobile_V7_Gavetas HUD:
// known keycodes are fallbacks only when a unique instance action is unavailable.
// The previous saved map stays on disk; this modifies only the draft copy.
static NSUInteger DGFillDBC(NSMutableDictionary *mapping,NSArray *catalog,BOOL replace){
    NSNumber *ctrl=@(GLFW_KEY_LEFT_CONTROL);
    NSArray *spec=@[
        @[@1,@(GLFW_GAMEPAD_BUTTON_X),@"dragon.dbc.charge",@(GLFW_KEY_C),@[],@[@"charge",@"ki charge",@"charge energy",@"release energy",@"energy release"]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_Y),@"dragon.dbc.technique",@(SPECIALBTN_MOUSEMID),@[],@[@"select technique",@"ki technique",@"technique selection",@"change technique",@"next technique"]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER),@"dragon.dbc.lock",@(GLFW_KEY_Z),@[],@[@"lock on",@"lockon",@"target lock"]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER),@"dragon.dbc.fire",@(SPECIALBTN_MOUSESEC),@[ctrl],@[]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_B),@"dragon.dbc.turbo",@(GLFW_KEY_R),@[],@[@"turbo"]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_A),@"dragon.dbc.reduce",@(GLFW_KEY_C),@[ctrl],@[]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_DPAD_UP),@"dragon.dbc.transform",@(GLFW_KEY_G),@[],@[@"ascend",@"ascending",@"transform"]],
        @[@1,@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN),@"dragon.dbc.descend",@(GLFW_KEY_H),@[],@[@"descend",@"descend form"]],
        @[@2,@(GLFW_GAMEPAD_BUTTON_X),@"dragon.dbc.map",@(GLFW_KEY_M),@[],@[@"open map",@"world map",@"open_map",@"world_map"]],
        @[@2,@(GLFW_GAMEPAD_BUTTON_Y),@"dragon.dbc.waypoint",@0,@[],@[@"new waypoint",@"new_waypoint",@"gui.xaero_new_waypoint",@"xaero_new_waypoint",@"key.xaero.new_waypoint"]],
        @[@2,@(GLFW_GAMEPAD_BUTTON_B),@"dragon.dbc.chat",@(GLFW_KEY_T),@[],@[@"chat"]],
        @[@2,@(GLFW_GAMEPAD_BUTTON_DPAD_UP),@"dragon.dbc.scouter",@(GLFW_KEY_F4),@[],@[@"scouter",@"ki sense"]],
        @[@2,@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN),@"dragon.dbc.info",@(GLFW_KEY_K),@[],@[@"info panel"]],
        @[@3,@(GLFW_GAMEPAD_BUTTON_X),@"dragon.dbc.actions",@(GLFW_KEY_X),@[],@[@"action menu",@"action_menu"]],
        @[@3,@(GLFW_GAMEPAD_BUTTON_Y),@"dragon.dbc.sagas",@(GLFW_KEY_L),@[],@[@"sagas",@"saga system",@"saga menu",@"mission system",@"mission system screen",@"story system",@"story system screen"]],
        @[@3,@(GLFW_GAMEPAD_BUTTON_A),@"dragon.dbc.sheet",@(GLFW_KEY_V),@[],@[@"character sheet",@"attributes",@"character_sheet"]],
        @[@3,@(GLFW_GAMEPAD_BUTTON_B),@"dragon.dbc.extras",@(GLFW_KEY_E),@[ctrl],@[]]
    ];
    // Retire the old preset duplicates only; never delete unrelated custom layer bindings.
    if(replace){
        for(NSArray *old in @[@[@(GLFW_GAMEPAD_BUTTON_A),@"dragon.dbc.perspective"],@[@(GLFW_GAMEPAD_BUTTON_DPAD_LEFT),@"dragon.dbc.drop"]]){
            NSDictionary *entry=DGLayerMap(mapping,2)[[old[0] stringValue]];
            if([entry isKindOfClass:NSDictionary.class]&&[entry[@"label"] isEqual:old[1]])DGSetLayerEntry(mapping,2,old[0],nil);
        }
    }
    NSNumber *vanillaInventory=DragonResolveModBinding(catalog,@"key.inventory");
    NSDictionary *inventory=vanillaInventory?@{@"name":@"key.inventory",@"code":vanillaInventory}:DGRecognizedAction(catalog,@[@"inventory"]);
    NSDictionary *fn=DGRecognizedAction(catalog,@[@"2nd fn",@"2nd fn key",@"2nd function",@"2nd function key",@"second function",@"second function key"]);
    NSUInteger added=0;
    for(NSArray *s in spec){
        NSInteger layer=[s[0] integerValue];NSNumber *button=s[1];
        if(!replace&&DGLayerMap(mapping,layer)[button.stringValue])continue;
        NSString *label=s[2];
        NSDictionary *recognized=DGRecognizedAction(catalog,s[5]);
        if([label isEqual:@"dragon.dbc.waypoint"]&&!recognized)
            recognized=DGRecognizedAction(catalog,@[@"waypoint",@"waypoints",@"open waypoint menu",@"waypoint menu",@"gui.xaero_waypoints",@"xaero_waypoints"]);
        if([label isEqual:@"dragon.dbc.extras"])recognized=inventory;
        NSNumber *code=recognized[@"code"]?:s[3];
        // Never turn an unrecognized waypoint combination into the normal Y/flight action.
        if(!code.intValue){
            if([label isEqual:@"dragon.dbc.waypoint"])DGSetLayerEntry(mapping,layer,button,@{@"keycode":@0,@"label":label,@"disabled":@YES});
            continue;
        }
        NSMutableDictionary *binding=[@{@"keycode":code,@"label":label} mutableCopy];
        if(recognized)binding[@"action"]=recognized[@"name"];
        if([s[4] count])binding[@"modifiers"]=s[4];
        if([label isEqual:@"dragon.dbc.actions"]||[label isEqual:@"dragon.dbc.extras"])binding[@"holdAcrossMenu"]=@YES;
        if([label isEqual:@"dragon.dbc.extras"]&&DragonLayerPrefixValid([fn[@"code"] intValue])&&![fn[@"code"] isEqual:code]){
            [binding removeObjectForKey:@"modifiers"];
            if(DragonLayerModifierValid([fn[@"code"] intValue]))binding[@"modifiers"]=@[fn[@"code"]];
            else binding[@"prefixKeys"]=@[fn[@"code"]];
        }
        DGSetLayerEntry(mapping,layer,button,binding);added++;
    }
    mapping[@"dragonLayersEnabled"]=@YES;return added;
}
// A single picker is used by the compact panel and the legacy layer list.
static DragonBindingPicker *DGMakeLayerPicker(NSMutableDictionary *mapping,NSArray *catalog,NSArray *keys,NSInteger layer,NSNumber *button,void(^changed)(void)){
    DragonBindingPicker *picker=[[DragonBindingPicker alloc] initWithStyle:UITableViewStyleInsetGrouped];picker.catalog=catalog;
    NSMutableArray *manual=[@[
        @{@"name":localize(@"dragon.layers.inherit",nil),@"value":@"0",@"code":@0},
        @{@"name":localize(@"dragon.studio.no_action",nil),@"value":@"—",@"code":@(GLFW_KEY_UNKNOWN),@"disabled":@YES}
    ] mutableCopy];
    for(NSDictionary *entry in keys)if([entry[@"code"] intValue]!=0&&[entry[@"code"] intValue]!=DragonGamepadKeyboard&&[entry[@"code"] intValue]!=DragonGamepadSlots)[manual addObject:entry];
    for(NSArray *mod in @[@[@"Ctrl",@(GLFW_KEY_LEFT_CONTROL)],@[@"Shift",@(GLFW_KEY_LEFT_SHIFT)],@[@"Alt",@(GLFW_KEY_LEFT_ALT)]]){
        for(NSDictionary *entry in keys){
            NSNumber *code=entry[@"code"];int k=code.intValue;
            if(k==0||k==DragonGamepadKeyboard||k==DragonGamepadSlots||k==-GLFW_KEY_LEFT_SHIFT||DragonLayerModifierValid(k))continue;
            NSString *name=[NSString stringWithFormat:@"%@ + %@",mod[0],entry[@"name"]];
            [manual addObject:@{@"name":name,@"value":name,@"code":code,@"modifiers":@[mod[1]]}];
        }
    }
    picker.manual=manual;picker.allowsMenuHold=YES;picker.supportsSync=YES;
    NSDictionary *current=DGLayerMap(mapping,layer)[button.stringValue];
    picker.targetButton=button;picker.targetLayer=layer;picker.currentAction=current[@"action"];
    picker.holdAcrossMenu=[current isKindOfClass:NSDictionary.class]&&([current[@"holdAcrossMenu"] boolValue]||[current[@"label"] isEqual:@"dragon.dbc.actions"]);
    picker.pickedEntry=^(NSDictionary *entry,BOOL manualChoice){
        NSNumber *code=entry[@"code"];NSDictionary *binding=nil;
        if([entry[@"disabled"] boolValue])binding=@{@"keycode":@0,@"disabled":@YES};
        else if(code.intValue!=0||!manualChoice){
            NSMutableDictionary *value=[@{@"keycode":code?:@0} mutableCopy];
            if(!manualChoice){value[@"action"]=entry[@"name"];value[@"dragonSync"]=@YES;if([entry[@"display"] length])value[@"autoName"]=entry[@"display"];}
            if([entry[@"modifiers"] isKindOfClass:NSArray.class])value[@"modifiers"]=entry[@"modifiers"];
            if([entry[@"holdAcrossMenu"] boolValue])value[@"holdAcrossMenu"]=@YES;
            binding=value;
        }
        if(binding){NSString *name=DGLayerMap(mapping,layer)[button.stringValue][@"customName"];if(name.length){NSMutableDictionary *named=[binding mutableCopy];named[@"customName"]=name;binding=named;}}
        DGSetLayerEntry(mapping,layer,button,binding);if(changed)changed();
    };
    picker.customName=current[@"customName"];
    picker.renameBinding=^(NSString *name){NSDictionary *old=DGLayerMap(mapping,layer)[button.stringValue];if(!old)return;NSMutableDictionary *named=[old mutableCopy];if(name.length)named[@"customName"]=name;else [named removeObjectForKey:@"customName"];DGSetLayerEntry(mapping,layer,button,named);if(changed)changed();};
    return picker;
}

@interface DragonLayerPage : UITableViewController
@property(nonatomic,strong) NSMutableDictionary *mapping;
@property(nonatomic,strong) NSArray *catalog,*manual;
@property(nonatomic,strong) NSDictionary *codeLabels;
@property(nonatomic) NSInteger layer;
@property(nonatomic,strong) NSArray *buttons;
@end
@implementation DragonLayerPage
- (void)viewDidLoad{
    [super viewDidLoad];self.title=DGLayerName(self.layer);DragonStyleTable(self.tableView,@"DragonBackdrop");
    NSMutableArray *buttons=[NSMutableArray new];for(NSArray *b in DGButtons())if(DragonLayerSupports([b[1] intValue]))[buttons addObject:b];self.buttons=buttons;
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return self.buttons.count;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section{return localize(@"dragon.layers.commands",nil);}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section{return localize(@"dragon.layers.inherit_help",nil);}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"layer"]?:[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"layer"];
    NSArray *button=self.buttons[path.row];cell.textLabel.text=[NSString stringWithFormat:@"%@ + %@",DGLayerName(self.layer),button[0]];
    id entry=DGLayerMap(self.mapping,self.layer)[[button[1] stringValue]];
    NSString *label=localize(@"dragon.layers.inherit",nil);
    if([entry isKindOfClass:NSDictionary.class]&&[entry[@"disabled"] boolValue])label=localize(@"dragon.gamepad.unassigned",nil);
    else if([entry isKindOfClass:NSDictionary.class]){
        NSString *action=[entry[@"action"] isKindOfClass:NSString.class]?entry[@"action"]:nil;
        NSNumber *code=action.length?DragonResolveModBinding(self.catalog,action):([entry[@"keycode"] isKindOfClass:NSNumber.class]?entry[@"keycode"]:nil);
        if(action.length&&!code)label=[NSString stringWithFormat:@"%@ · %@",DragonBindingDisplayName(action),localize(@"dragon.layers.missing",nil)];
        else if(code){
            NSString *key=self.codeLabels[code]?:code.stringValue;
            NSString *presetLabel=[entry[@"label"] isKindOfClass:NSString.class]?localize(entry[@"label"],nil):nil;
            NSMutableArray *parts=[NSMutableArray new];
            if([entry[@"modifiers"] isKindOfClass:NSArray.class])for(id m in entry[@"modifiers"])
                if([m isKindOfClass:NSNumber.class]&&DragonLayerModifierValid([m intValue]))[parts addObject:self.codeLabels[m]?:[m stringValue]];
            if([entry[@"prefixKeys"] isKindOfClass:NSArray.class])for(id m in entry[@"prefixKeys"])
                if([m isKindOfClass:NSNumber.class]&&DragonLayerPrefixValid([m intValue]))[parts addObject:self.codeLabels[m]?:[m stringValue]];
            [parts addObject:key];NSString *chord=[parts componentsJoinedByString:@" + "];
            label=presetLabel.length?[NSString stringWithFormat:@"%@ · %@",presetLabel,chord]:action.length?[NSString stringWithFormat:@"%@ · %@",DragonBindingDisplayName(action),chord]:chord;
            NSUInteger conflicts=0;for(NSDictionary *item in self.catalog)if([item[@"code"] isEqual:code])conflicts++;
            if(conflicts>1)label=[label stringByAppendingFormat:@" · %@",localize(@"dragon.layers.shared_key",nil)];
        }
    }
    cell.detailTextLabel.text=label;cell.detailTextLabel.numberOfLines=3;cell.textLabel.numberOfLines=2;
    cell.backgroundColor=DragonGlassCard();cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path{
    [tableView deselectRowAtIndexPath:path animated:NO];NSNumber *button=self.buttons[path.row][1];
    __weak typeof(self) owner=self;
    DragonBindingPicker *picker=DGMakeLayerPicker(self.mapping,self.catalog,self.manual,self.layer,button,^{[owner.tableView reloadData];});
    [self.navigationController pushViewController:picker animated:YES];
}
@end
@interface DragonLayerEditor : UITableViewController
@property(nonatomic,strong) NSMutableDictionary *mapping;
@property(nonatomic,strong) NSArray *catalog,*manual;
@property(nonatomic,strong) NSDictionary *codeLabels;
@end
@implementation DragonLayerEditor
- (void)viewDidLoad{[super viewDidLoad];self.title=localize(@"dragon.layers.title",nil);DragonStyleTable(self.tableView,@"DragonBackdrop");}
- (void)viewWillAppear:(BOOL)animated{[super viewWillAppear:animated];[self.tableView reloadData];}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return 2;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return section?3:2;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section{return localize(section?@"dragon.layers.title":@"dragon.layers.settings",nil);}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section{return localize(section?@"dragon.layers.save_help":@"dragon.layers.how",nil);}
- (void)toggleLayers:(UISwitch *)sender{self.mapping[@"dragonLayersEnabled"]=@(sender.on);}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.backgroundColor=DragonGlassCard();cell.textLabel.numberOfLines=2;cell.detailTextLabel.numberOfLines=3;
    if(path.section){
        NSInteger layer=path.row+1;cell.textLabel.text=DGLayerName(layer);cell.detailTextLabel.text=[NSString stringWithFormat:localize(@"dragon.layers.count",nil),(unsigned long)DGLayerMap(self.mapping,layer).count];cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    }else if(path.row==0){
        cell.textLabel.text=localize(@"dragon.layers.enable",nil);UISwitch *toggle=[UISwitch new];toggle.on=[self.mapping[@"dragonLayersEnabled"] isKindOfClass:NSNumber.class]&&[self.mapping[@"dragonLayersEnabled"] boolValue];[toggle addTarget:self action:@selector(toggleLayers:) forControlEvents:UIControlEventValueChanged];cell.accessoryView=toggle;cell.selectionStyle=UITableViewCellSelectionStyleNone;
    }else{
        cell.textLabel.text=localize(@"dragon.layers.dbc",nil);cell.detailTextLabel.text=localize(@"dragon.layers.dbc_detail",nil);cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    }return cell;
}
- (void)seedDBC{
    NSUInteger added=DGFillDBC(self.mapping,self.catalog,NO);
    [self.tableView reloadData];
    NSString *message=[NSString stringWithFormat:localize(@"dragon.layers.dbc_result_r2",nil),(unsigned long)added];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"dragon.layers.dbc",nil) message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:a animated:YES completion:nil];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path{
    [tableView deselectRowAtIndexPath:path animated:NO];
    if(!path.section){if(path.row==1)[self seedDBC];return;}
    DragonLayerPage *page=[[DragonLayerPage alloc] initWithStyle:UITableViewStyleInsetGrouped];
    page.mapping=self.mapping;page.catalog=self.catalog;page.manual=self.manual;page.codeLabels=self.codeLabels;page.layer=path.row+1;
    [self.navigationController pushViewController:page animated:YES];
}
@end

@interface LauncherPrefContCfgViewController ()
@property(nonatomic,strong) NSMutableDictionary *mapping;
@property(nonatomic,strong) NSDictionary *baseline;
@property(nonatomic,copy) NSString *fileName;
@property(nonatomic,strong) NSArray *catalog;
@property(nonatomic,strong) NSArray *manual;
@property(nonatomic,strong) NSDictionary *codeLabels;
@property(nonatomic) NSInteger diagramSection;
@property(nonatomic,strong) UISegmentedControl *diagramSegments;
@property(nonatomic,strong) DragonXboxDiagram *controllerDiagram;
@property(nonatomic,strong) UIButton *diagramEye;
@property(nonatomic,strong) UIButton *headerSave,*layerToggle,*editButton,*trainingButton;
@property(nonatomic,strong) NSNumber *selectedVisualButton;
@property(nonatomic,strong) UILabel *visualHint;
@property(nonatomic,strong) NSMutableDictionary<NSNumber *,UIButton *> *visualCards;
@end
@implementation LauncherPrefContCfgViewController
- (void)viewDidLoad{
    [super viewDidLoad];self.title=@"Dragon Gamepad Studio";
    self.tableView=[[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    self.navigationItem.title=@"Dragon Gamepad Studio";
    self.tableView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentAutomatic;
    DragonStyleTable(self.tableView,@"DragonBackdrop");
    // Single focusable Save button in the header.
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(exitButtonSelector)];
    self.catalog=DragonReadModBindings();
    NSMutableArray *names=[NSMutableArray new],*values=[NSMutableArray new],*entries=[NSMutableArray new];
    NSMutableDictionary *labels=[NSMutableDictionary new];initKeycodeTable(names,values);
    for(NSUInteger i=0;i<MIN(names.count,values.count);i++){
        int key=[values[i] intValue];
        if(key!=0&&key!=DragonGamepadKeyboard&&!(key>0&&key<=GLFW_KEY_LAST)&&key!=SPECIALBTN_MOUSEPRI&&key!=SPECIALBTN_MOUSESEC&&key!=SPECIALBTN_MOUSEMID&&key!=SPECIALBTN_SCROLLUP&&key!=SPECIALBTN_SCROLLDOWN)continue;
        labels[values[i]]=names[i];[entries addObject:@{@"name":names[i],@"value":[values[i] stringValue],@"code":values[i]}];
    }
    [entries addObject:@{@"name":localize(@"dragon.guide.keyboard",nil),@"value":@"Dragon",@"code":@(DragonGamepadKeyboard)}];
    [entries addObject:@{@"name":localize(@"dragon.r6.slots",nil),@"value":localize(@"dragon.r6.slots_hint",nil),@"code":@(DragonGamepadSlots)}];
    NSNumber *shift=@(-GLFW_KEY_LEFT_SHIFT);NSString *shiftLabel=localize(@"dragon.gamepad.shift_toggle",nil);
    labels[shift]=shiftLabel;[entries addObject:@{@"name":shiftLabel,@"value":shift.stringValue,@"code":shift}];
    NSDictionary *friendly=@{@(GLFW_KEY_LEFT_SHIFT):localize(@"dragon.r6.shift_left",nil),@(GLFW_KEY_RIGHT_SHIFT):localize(@"dragon.r6.shift_right",nil),@(GLFW_KEY_LEFT_CONTROL):localize(@"dragon.r6.ctrl_left",nil),@(GLFW_KEY_RIGHT_CONTROL):localize(@"dragon.r6.ctrl_right",nil),@(DragonGamepadSlots):localize(@"dragon.r6.slots",nil),@(SPECIALBTN_MOUSEPRI):localize(@"dragon.gamepad.left_click",nil),@(SPECIALBTN_MOUSESEC):localize(@"dragon.gamepad.right_click",nil),@(SPECIALBTN_MOUSEMID):localize(@"dragon.gamepad.middle_click",nil),@(DragonGamepadKeyboard):localize(@"dragon.guide.keyboard",nil),@0:localize(@"dragon.gamepad.unassigned",nil)};
    for(NSNumber *key in friendly)labels[key]=friendly[key];
    for(NSUInteger i=0;i<entries.count;i++){NSDictionary *entry=entries[i];if(friendly[entry[@"code"]])entries[i]=@{@"name":friendly[entry[@"code"]],@"value":entry[@"value"],@"code":entry[@"code"]};}
    BOOL hasNone=NO;for(NSDictionary *entry in entries)if([entry[@"code"] intValue]==0){hasNone=YES;break;}
    if(!hasNone)[entries addObject:@{@"name":@"NONE",@"value":localize(@"dragon.studio.no_action",nil),@"code":@0}];
    for(NSUInteger i=0;i<entries.count;i++)if([entries[i][@"code"] intValue]==0)entries[i]=@{@"name":@"NONE",@"value":localize(@"dragon.studio.no_action",nil),@"code":@0};
    self.manual=entries;self.codeLabels=labels;[self loadMap:DGCurrentMap()];
    self.diagramSection=self.dragonInGameStudio&&!self.dragonOpenedInGameplay?2:1;
    UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,MAX(1,self.tableView.bounds.size.width),308)];
    UISegmentedControl *seg=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.guide.normal",nil),@"LB",@"RB",@"LB+RB",localize(@"controller_configurator.section.menu_mappings",nil)]];
    self.diagramSegments=seg;seg.selectedSegmentIndex=self.diagramSection==2?4:0;
    [seg setTitleTextAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]} forState:UIControlStateNormal];[seg addTarget:self action:@selector(diagramMode:) forControlEvents:UIControlEventValueChanged];[header addSubview:seg];
    DragonXboxDiagram *diagram=[[DragonXboxDiagram alloc] initWithFrame:CGRectZero];self.controllerDiagram=diagram;
    diagram.markingsHidden=getPrefBool(@"control.dragon_gamepad_diagram_hidden");
    UIButton *eye=[UIButton buttonWithType:UIButtonTypeSystem];self.diagramEye=eye;eye.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    [eye addTarget:self action:@selector(toggleDiagramMarkings:) forControlEvents:UIControlEventTouchUpInside];[header addSubview:eye];[self refreshDiagramEye];
    __weak typeof(self) owner=self;diagram.choose=^(NSInteger code){if(owner.dragonInGameStudio)[owner selectVisualButton:@(code)];else [owner editVisualButton:@(code)];};[header addSubview:diagram];
    self.visualCards=[NSMutableDictionary new];
    for(NSArray *item in [self visualButtonOrder]){
        UIButton *card=[UIButton buttonWithType:UIButtonTypeSystem];card.tag=[item[1] integerValue];card.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft;
        card.contentEdgeInsets=UIEdgeInsetsMake(1,5,1,4);card.titleLabel.adjustsFontSizeToFitWidth=YES;card.titleLabel.minimumScaleFactor=.75;card.titleLabel.lineBreakMode=NSLineBreakByTruncatingTail;
        card.backgroundColor=DragonGlassCard();card.layer.cornerRadius=9;
        card.layer.borderColor=[UIColor colorWithWhite:1 alpha:.14].CGColor;
        card.layer.borderWidth=.5;card.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
        [card addTarget:self action:@selector(tapVisualCard:) forControlEvents:UIControlEventTouchUpInside];[header addSubview:card];self.visualCards[item[1]]=card;
    }
    self.visualHint=[UILabel new];self.visualHint.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];self.visualHint.textColor=[UIColor colorWithWhite:.8 alpha:1];self.visualHint.numberOfLines=2;
    [header addSubview:self.visualHint];
    if(self.dragonInGameStudio){
        self.editButton=[UIButton buttonWithType:UIButtonTypeSystem];self.editButton.backgroundColor=DragonGlassCard();self.editButton.layer.cornerRadius=7;self.editButton.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];self.editButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];self.editButton.titleLabel.adjustsFontSizeToFitWidth=YES;
        [self.editButton addTarget:self action:@selector(editSelectedVisualButton) forControlEvents:UIControlEventTouchUpInside];[header addSubview:self.editButton];
        self.trainingButton=[UIButton buttonWithType:UIButtonTypeSystem];self.trainingButton.backgroundColor=DragonGlassCard();self.trainingButton.layer.cornerRadius=7;self.trainingButton.tintColor=self.editButton.tintColor;self.trainingButton.titleLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];self.trainingButton.titleLabel.adjustsFontSizeToFitWidth=YES;
        [self.trainingButton addTarget:self action:@selector(toggleStudioTraining) forControlEvents:UIControlEventTouchUpInside];[header addSubview:self.trainingButton];self.selectedVisualButton=@(GLFW_GAMEPAD_BUTTON_A);
    }
    self.layerToggle=[UIButton buttonWithType:UIButtonTypeSystem];self.layerToggle.backgroundColor=DragonGlassCard();self.layerToggle.layer.cornerRadius=8;
    self.layerToggle.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];self.layerToggle.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];self.layerToggle.titleLabel.adjustsFontSizeToFitWidth=YES;
    [self.layerToggle addTarget:self action:@selector(toggleVisualLayers) forControlEvents:UIControlEventTouchUpInside];[header addSubview:self.layerToggle];
    UIButton *save=[UIButton buttonWithType:UIButtonTypeSystem];[save setTitle:localize(@"dragon.gamepad.save_profile",nil) forState:UIControlStateNormal];
    self.headerSave=save;save.backgroundColor=[UIColor colorWithRed:.58 green:.12 blue:.19 alpha:1];save.tintColor=UIColor.whiteColor;save.layer.cornerRadius=14;save.titleLabel.adjustsFontSizeToFitWidth=YES;save.titleLabel.minimumScaleFactor=.72;
    [save addTarget:self action:@selector(actionMenuSave) forControlEvents:UIControlEventTouchUpInside];[header addSubview:save];self.tableView.tableHeaderView=header;
    [self refreshVisualMap];[self layoutStudioHeader];
}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];[self layoutStudioHeader];
}
- (NSArray *)visualButtonOrder{
    NSArray *order=@[@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER),@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER),@(GLFW_GAMEPAD_BUTTON_LEFT_THUMB),
        @(GLFW_GAMEPAD_BUTTON_DPAD_UP),@(GLFW_GAMEPAD_BUTTON_DPAD_LEFT),@(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT),@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN),
        @(GLFW_GAMEPAD_BUTTON_BACK),@(GLFW_GAMEPAD_BUTTON_GUIDE),@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER),@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER),
        @(GLFW_GAMEPAD_BUTTON_Y),@(GLFW_GAMEPAD_BUTTON_X),@(GLFW_GAMEPAD_BUTTON_B),@(GLFW_GAMEPAD_BUTTON_A),@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB),@(GLFW_GAMEPAD_BUTTON_START)];
    NSMutableArray *items=[NSMutableArray new];for(NSNumber *code in order)[items addObject:@[DGButtonTitle(code,nil),code]];return items;
}
- (BOOL)visualLayersEnabled{return [self.mapping[@"dragonLayersEnabled"] isKindOfClass:NSNumber.class]&&[self.mapping[@"dragonLayersEnabled"] boolValue];}
- (NSMutableDictionary *)baseEntryForButton:(NSNumber *)button section:(NSInteger)section{
    for(NSMutableDictionary *entry in [self visibleEntries:section])if([entry[@"gamepad_button"] isEqual:button])return entry;
    return nil;
}
- (NSString *)visualBaseName:(NSNumber *)button section:(NSInteger)section{
    if(button.intValue==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu"))return @"Dragon Guide";
    NSDictionary *entry=[self baseEntryForButton:button section:section];if([entry[@"customName"] length])return entry[@"customName"];if([entry[@"dragonNone"] boolValue])return @"NONE";if([entry[@"dragonSync"] boolValue])return entry[@"autoName"]?:DragonBindingFriendlyName(entry[@"action"]);NSNumber *code=[entry[@"keycode"] isKindOfClass:NSNumber.class]?entry[@"keycode"]:@0;
    if(section==2)return self.codeLabels[code]?:code.stringValue;
    NSMutableOrderedSet *actual=[NSMutableOrderedSet new];
    for(NSDictionary *item in self.catalog)if(code.intValue!=0&&[item[@"code"] isEqual:code])[actual addObject:DragonBindingDisplayName(item[@"name"])];
    return actual.count==1?actual.firstObject:(self.codeLabels[code]?:code.stringValue);
}
- (NSString *)visualLayerName:(NSDictionary *)entry button:(NSNumber *)button{
    if(![entry isKindOfClass:NSDictionary.class])return [NSString stringWithFormat:@"%@ · %@",localize(@"dragon.guide.inherited",nil),[self visualBaseName:button section:1]];
    if([entry[@"customName"] length])return entry[@"customName"];
    if([entry[@"disabled"] isKindOfClass:NSNumber.class]&&[entry[@"disabled"] boolValue])return localize(@"dragon.studio.no_action",nil);
    NSString *action=[entry[@"action"] isKindOfClass:NSString.class]?entry[@"action"]:nil;
    NSNumber *code=action.length?DragonResolveModBinding(self.catalog,action):([entry[@"keycode"] isKindOfClass:NSNumber.class]?entry[@"keycode"]:nil);
    if(action.length&&!code)return localize(@"dragon.layers.missing",nil);
    NSString *label=[entry[@"label"] isKindOfClass:NSString.class]?localize(entry[@"label"],nil):nil;
    if(label.length)return label;
    if(action.length)return entry[@"autoName"]?:DragonBindingFriendlyName(action);
    NSMutableArray *parts=[NSMutableArray new];
    for(NSString *field in @[@"modifiers",@"prefixKeys"])if([entry[field] isKindOfClass:NSArray.class])
        for(id m in entry[field])if([m isKindOfClass:NSNumber.class])[parts addObject:self.codeLabels[m]?:[m stringValue]];
    if(code)[parts addObject:self.codeLabels[code]?:code.stringValue];
    return parts.count?[parts componentsJoinedByString:@" + "]:localize(@"dragon.gamepad.unassigned",nil);
}
- (BOOL)dragonShowsLiveBindings{return self.dragonInGameStudio&&[self.fileName isEqualToString:[ControllerInput dragonLoadedMapName]]&&[self.baseline isEqual:[self snapshot]];}
- (NSString *)liveBindingName:(NSDictionary *)entry page:(NSInteger)page{
    NSString *system=entry[@"system"];
    if([system isEqual:@"guide"])return @"Dragon Guide";
    if([system isEqual:@"keyboard"])return localize(@"dragon.guide.keyboard",nil);
    if([system isEqual:@"slots"])return localize(@"dragon.r6.slots",nil);
    if([system isEqual:@"shoulder"]&&page>=1&&page<=3)return localize(@"dragon.guide.modifier",nil);
    if([entry[@"customName"] length])return ([entry[@"unresolved"] boolValue]||[entry[@"disabled"] boolValue])?[NSString stringWithFormat:@"%@ · NONE",entry[@"customName"]]:entry[@"customName"];
    NSString *label=entry[@"label"];
    if([entry[@"unresolved"] boolValue])return [NSString stringWithFormat:@"%@ · NONE",entry[@"autoName"]?:DragonBindingFriendlyName(entry[@"action"])];
    if([entry[@"disabled"] boolValue])return localize(@"dragon.studio.no_action",nil);
    if(label.length)return localize(label,nil);
    NSString *action=entry[@"action"];if(action.length)return entry[@"autoName"]?:DragonBindingFriendlyName(action);
    NSNumber *code=entry[@"keycode"]?:@0;
    if(page!=4&&code.intValue!=0){NSMutableOrderedSet *names=[NSMutableOrderedSet new];for(NSDictionary *item in self.catalog)if([item[@"code"] isEqual:code])[names addObject:DragonBindingDisplayName(item[@"name"])];if(names.count==1)return names.firstObject;}
    return self.codeLabels[code]?:code.stringValue;
}
- (void)refreshVisualMap{
    if(!self.visualCards)return;
    NSInteger page=self.diagramSegments.selectedSegmentIndex;BOOL layer=page>=1&&page<=3,enabled=[self visualLayersEnabled];
    NSMutableDictionary *labels=[NSMutableDictionary new];NSMutableSet *highlights=[NSMutableSet new];
    BOOL live=[self dragonShowsLiveBindings]&&(!layer||enabled);
    for(NSArray *item in [self visualButtonOrder]){
        NSNumber *button=item[1];UIButton *card=self.visualCards[button];BOOL reserved=layer&&!DragonLayerSupports(button.intValue);
        BOOL guide=button.intValue==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu");
        NSDictionary *entry=layer?DGLayerMap(self.mapping,page)[button.stringValue]:nil;
        NSString *name=reserved?localize(@"dragon.studio.reserved",nil):layer?[self visualLayerName:entry button:button]:[self visualBaseName:button section:page==4?2:1];
        if(live&&!reserved){NSDictionary *effective=[ControllerInput dragonGuideBindingForButton:button.integerValue page:page];name=[self liveBindingName:effective page:page];}
        labels[button]=name;card.enabled=!reserved&&!guide;
        [card setTitle:[NSString stringWithFormat:@"%@ · %@",item[0],name] forState:UIControlStateNormal];
        card.accessibilityLabel=[NSString stringWithFormat:@"%@: %@",item[0],name];
        BOOL changed=layer&&[entry isKindOfClass:NSDictionary.class];
        if(changed)[highlights addObject:button];
        card.backgroundColor=changed?[UIColor colorWithRed:.33 green:.10 blue:.16 alpha:1]:DragonGlassCard();
        card.alpha=reserved?.46:1;
        BOOL selected=self.dragonInGameStudio&&[button isEqual:self.selectedVisualButton];
        card.layer.borderWidth=selected?1.3:0;card.layer.borderColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1].CGColor;
        if(selected)card.backgroundColor=[UIColor colorWithRed:.39 green:.22 blue:.14 alpha:1];
    }
    if(page==1||page==3)[highlights addObject:@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER)];
    if(page==2||page==3)[highlights addObject:@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)];
    self.controllerDiagram.guideActionLabels=labels;self.controllerDiagram.guideHighlightedButtons=highlights;
    self.visualHint.text=self.dragonInGameStudio?nil:[self.fileName stringByDeletingPathExtension];
    if(self.dragonInGameStudio){
        NSNumber *button=self.selectedVisualButton?:@(GLFW_GAMEPAD_BUTTON_A);NSString *buttonName=DGButtonTitle(button,nil);
        self.controllerDiagram.guideSelectedButton=button;
        NSString *status=localize(live?@"dragon.r8.live":@"dragon.r8.draft",nil);
        NSMutableArray *parts=[NSMutableArray new];if(live){NSDictionary *entry=[ControllerInput dragonGuideBindingForButton:button.integerValue page:page];for(NSNumber *m in entry[@"modifiers"])[parts addObject:self.codeLabels[m]?:m.stringValue];if([entry[@"holdAcrossMenu"] boolValue])[parts addObject:localize(@"dragon.guide.hold_menu",nil)];}
        self.visualHint.text=[NSString stringWithFormat:@"%@ · %@\n%@%@",buttonName,labels[button]?:@"",status,parts.count?[NSString stringWithFormat:@" · %@",[parts componentsJoinedByString:@" + "]]:@""];
        self.editButton.enabled=self.visualCards[button].enabled;
        [self.editButton setTitle:[NSString stringWithFormat:localize(@"dragon.r6.edit_button",nil),buttonName] forState:UIControlStateNormal];
        self.trainingButton.hidden=page!=4;self.trainingButton.enabled=[self dragonShowsLiveBindings];
        [self.trainingButton setTitle:localize([ControllerInput dragonTrainingMode]?@"dragon.guide.training_on":@"dragon.guide.training_off",nil) forState:UIControlStateNormal];
    }
    [self.layerToggle setTitle:localize(enabled?@"dragon.studio.layers_on":@"dragon.studio.layers_off",nil) forState:UIControlStateNormal];
    self.headerSave.titleLabel.adjustsFontSizeToFitWidth=YES;
    self.layerToggle.backgroundColor=enabled?[UIColor colorWithRed:.30 green:.17 blue:.13 alpha:1]:DragonGlassCard();
}
- (void)toggleVisualLayers{self.mapping[@"dragonLayersEnabled"]=@(![self visualLayersEnabled]);[self refreshVisualMap];[self.tableView reloadData];}
- (void)selectVisualButton:(NSNumber *)button{if(!self.visualCards[button].enabled)return;self.selectedVisualButton=button;[self refreshVisualMap];}
- (void)tapVisualCard:(UIButton *)button{if(self.dragonInGameStudio)[self selectVisualButton:@(button.tag)];else [self editVisualButton:@(button.tag)];}
- (BOOL)dragonGamepadShortcut:(NSInteger)button focusedView:(UIView *)view{
    if(!self.dragonInGameStudio||button!=GLFW_GAMEPAD_BUTTON_X)return NO;
    for(NSNumber *code in self.visualCards)if(self.visualCards[code]==view){[self selectVisualButton:code];break;}
    if(view&&view!=self.editButton&&![self.visualCards.allValues containsObject:view])return NO;
    [self editSelectedVisualButton];return YES;
}
- (void)editSelectedVisualButton{
    if(!self.editButton.enabled||!self.selectedVisualButton)return;
    BOOL saveCopy=[self dragonShowsLiveBindings];__weak typeof(self) owner=self;
    UIViewController *picker=[self dragonPickerForButton:self.selectedVisualButton page:self.diagramSegments.selectedSegmentIndex changed:^{if(saveCopy)[owner dragonSaveDraft];else [owner refreshVisualMap];}];
    if(picker)[self.navigationController pushViewController:picker animated:YES];
}
- (void)toggleStudioTraining{if(![self dragonShowsLiveBindings])return;[ControllerInput dragonSetTrainingMode:![ControllerInput dragonTrainingMode]];[self exitButtonSelector];}
- (void)dragonCloseQuickGuide{if(self.dragonInGameStudio)[self exitButtonSelector];}
- (void)editVisualButton:(NSNumber *)button{
    NSInteger page=self.diagramSegments.selectedSegmentIndex;
    if(page>=1&&page<=3){
        if(!DragonLayerSupports(button.intValue))return;
        self.controllerDiagram.guideSelectedButton=button;__weak typeof(self) owner=self;
        DragonBindingPicker *picker=DGMakeLayerPicker(self.mapping,self.catalog,self.manual,page,button,^{[owner refreshVisualMap];});
        [self.navigationController pushViewController:picker animated:YES];return;
    }
    if(button.intValue==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu"))return;
    self.controllerDiagram.guideSelectedButton=button;
    [self editBaseEntry:[self baseEntryForButton:button section:page==4?2:1] section:page==4?2:1];
}
- (void)layoutStudioHeader{
    UIView *header=self.tableView.tableHeaderView;if(!header||!self.controllerDiagram)return;
    CGRect bounds=self.tableView.bounds;UIEdgeInsets safe=self.tableView.safeAreaInsets;
    CGFloat width=bounds.size.width;if(width<1)return;
    CGFloat usable=MAX(1,width-safe.left-safe.right-16),x=safe.left+8;
    CGFloat visible=MAX(210,bounds.size.height-self.tableView.adjustedContentInset.top-self.tableView.adjustedContentInset.bottom-4);
    // Match Quick Guide geometry, while retaining a scrollable settings area below.
    // Tiny viewports scroll instead of squeezing nine rows into unreadable targets.
    CGFloat total=usable>=480 && usable>visible*1.35 ? MAX(324,MIN(visible,360)) : MAX(570,MIN(visible,690));
    DragonGuideLayout l=DragonGuideMakeLayout(usable,total);
    CGRect frame=CGRectMake(0,0,width,total+4);
    if(fabs(header.frame.size.width-width)>.5||fabs(header.frame.size.height-frame.size.height)>.5){header.frame=frame;self.tableView.tableHeaderView=header;}
    self.diagramSegments.frame=CGRectMake(x,4,MAX(1,usable-38),l.profile+l.tabs-4);
    self.diagramEye.frame=CGRectMake(x+usable-36,2,36,l.profile+l.tabs);
    CGFloat bodyY=l.profile+l.tabs+l.gap,gridY=bodyY+(l.wide?0:l.diagramHeight+l.gap);
    self.controllerDiagram.frame=CGRectMake(x+l.diagramX,bodyY,l.diagramWidth,l.diagramHeight);
    NSArray *specs=[self visualButtonOrder];for(NSUInteger i=0;i<specs.count;i++){
        NSUInteger col=i>=9?1:0,row=i>=9?i-9:i;UIButton *card=self.visualCards[specs[i][1]];
        card.frame=CGRectMake(x+(col?l.rightX:0),gridY+row*l.rowHeight,l.columnWidth,MAX(1,l.rowHeight-2));
        card.titleLabel.font=[UIFont systemFontOfSize:MIN(13,MAX(10,l.rowHeight*.46)) weight:UIFontWeightMedium];
    }
    CGFloat detailY=bodyY+l.bodyHeight+l.gap;
    self.visualHint.frame=CGRectMake(x+4,detailY,MAX(1,usable*.62-8),l.detail);
    self.layerToggle.frame=CGRectMake(x+usable*.64,detailY+2,usable*.36,MAX(1,l.detail-4));
    self.headerSave.frame=CGRectMake(x,detailY+l.detail+l.gap,usable,l.footer);
    if(self.dragonInGameStudio){
        self.visualHint.frame=CGRectMake(x+4,detailY,MAX(1,usable*.72-8),l.detail);
        self.editButton.frame=CGRectMake(x+usable*.73,detailY+2,usable*.27,MAX(1,l.detail-4));
        CGFloat footerY=detailY+l.detail+l.gap,layerWidth=usable*.28,trainingWidth=self.trainingButton.hidden?0:usable*.24;
        self.layerToggle.frame=CGRectMake(x,footerY,layerWidth-3,l.footer);
        self.trainingButton.frame=CGRectMake(x+layerWidth,footerY,MAX(0,trainingWidth-3),l.footer);
        self.headerSave.frame=CGRectMake(x+layerWidth+trainingWidth,footerY,usable-layerWidth-trainingWidth,l.footer);
    }
}
- (void)refreshDiagramEye{
    BOOL hidden=self.controllerDiagram.markingsHidden;
    UIImageSymbolConfiguration *small=[UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightMedium];
    [self.diagramEye setImage:[UIImage systemImageNamed:hidden?@"eye.slash":@"eye" withConfiguration:small] forState:UIControlStateNormal];
    self.diagramEye.accessibilityLabel=localize(hidden?@"dragon.gamepad.show_markings":@"dragon.gamepad.hide_markings",nil);
}
- (void)toggleDiagramMarkings:(UIButton *)sender{
    (void)sender;self.controllerDiagram.markingsHidden=!self.controllerDiagram.markingsHidden;
    setPrefBool(@"control.dragon_gamepad_diagram_hidden",self.controllerDiagram.markingsHidden);[self refreshDiagramEye];
}
- (void)viewDidAppear:(BOOL)animated{
    [super viewDidAppear:animated];if(self.navigationController.viewControllers.count>1)self.navigationItem.hidesBackButton=YES;[self refreshVisualMap];[self.tableView reloadData];if(self.dragonOfferPresetOnAppear){self.dragonOfferPresetOnAppear=NO;[self offerDBC];}
}
- (void)diagramMode:(UISegmentedControl *)sender{self.diagramSection=sender.selectedSegmentIndex==4?2:1;self.controllerDiagram.guideSelectedButton=nil;[self refreshVisualMap];[self.tableView reloadData];[self.view setNeedsLayout];}
- (BOOL)dragonGamepadStepSection:(NSInteger)direction{self.diagramSegments.selectedSegmentIndex=DragonGuideStepPage((int)self.diagramSegments.selectedSegmentIndex,(int)direction,5);[self diagramMode:self.diagramSegments];if(self.dragonInGameStudio)[self.tableView setContentOffset:CGPointMake(0,-self.tableView.adjustedContentInset.top) animated:NO];return YES;}
- (void)loadMap:(NSString *)file{
    self.fileName=file.lastPathComponent;
    NSData *data=[NSData dataWithContentsOfFile:[DGMapFolder() stringByAppendingPathComponent:self.fileName]];
    id root=data?[NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil]:nil;
    if(![root isKindOfClass:NSMutableDictionary.class]||![root[@"mGameMappingList"] isKindOfClass:NSMutableArray.class]||![root[@"mMenuMappingList"] isKindOfClass:NSMutableArray.class]){
        self.fileName=@"default.json";data=[NSData dataWithContentsOfFile:[DGMapFolder() stringByAppendingPathComponent:self.fileName]];
        root=data?[NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil]:nil;
    }
    if(![root isKindOfClass:NSMutableDictionary.class])root=[NSMutableDictionary new];
    self.mapping=root;if(!self.mapping[@"version"])self.mapping[@"version"]=@1;
    for(NSString *key in @[@"mGameMappingList",@"mMenuMappingList"]){
        if(![self.mapping[key] isKindOfClass:NSMutableArray.class])self.mapping[key]=[NSMutableArray new];
        NSMutableArray *list=self.mapping[key];
        for(NSArray *b in DGButtons()){
            BOOL found=NO;for(id entry in list)if([entry isKindOfClass:NSDictionary.class]&&[entry[@"gamepad_button"] isEqual:b[1]]){found=YES;break;}
            if(!found)[list addObject:[@{@"name":b[0],@"gamepad_button":b[1],@"keycode":@0} mutableCopy]];
        }
    }
    self.baseline=[self snapshot];self.title=@"Dragon Gamepad Studio";[self refreshVisualMap];[self.tableView reloadData];
}
- (NSDictionary *)snapshot{
    NSData *data=[NSJSONSerialization dataWithJSONObject:self.mapping options:0 error:nil];
    return data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:@{};
}
- (NSMutableArray *)list:(NSInteger)section{return self.mapping[section==1?@"mGameMappingList":@"mMenuMappingList"];}
- (NSArray *)visibleEntries:(NSInteger)section{
    NSMutableArray *result=[NSMutableArray new];
    for(NSArray *button in DGButtons()){
        NSMutableDictionary *last=nil;
        for(id entry in [self list:section])if([entry isKindOfClass:NSMutableDictionary.class]&&[entry[@"gamepad_button"] isEqual:button[1]])last=entry;
        if(last)[result addObject:last];
    }
    return result;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return 4;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return section==3?2:section?0:4;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section{
    if(section==3)return localize(@"controller_configurator.section.controller_style",nil);
    if(section)return nil;
    return section==0?localize(@"dragon.gamepad.profile",nil):localize(section==1?@"controller_configurator.section.game_mappings":@"controller_configurator.section.menu_mappings",nil);
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section{
    return nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"studio"]?:[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"studio"];
    cell.backgroundColor=DragonGlassCard();cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;cell.textLabel.numberOfLines=2;cell.detailTextLabel.numberOfLines=2;cell.selectionStyle=UITableViewCellSelectionStyleDefault;
    cell.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(12,14,12,14);
    cell.imageView.tintColor=[UIColor colorWithRed:.92 green:.78 blue:.61 alpha:1];
    cell.imageView.image=[UIImage systemImageNamed:path.section!=0?@"gamecontroller":@[@"folder",@"bolt",@"info.circle",@"square.stack"][path.row]];
    if(path.section==3){
        NSString *style=path.row?@"playstation":@"xbox";
        cell.textLabel.text=localize([@"controller_configurator.title.type." stringByAppendingString:style],nil);
        cell.detailTextLabel.text=nil;
        cell.accessoryType=[getPrefObject(@"control.controller_type") isEqualToString:style]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
    }else if(!path.section&&path.row==3){
        cell.textLabel.text=localize(@"dragon.layers.title",nil);cell.detailTextLabel.text=localize(([self.mapping[@"dragonLayersEnabled"] isKindOfClass:NSNumber.class]&&[self.mapping[@"dragonLayersEnabled"] boolValue])?@"dragon.layers.active":@"dragon.layers.inactive",nil);
    }else if(!path.section&&path.row==2){
        cell.textLabel.text=localize(@"dragon.gamepad.licenses",nil);cell.detailTextLabel.text=nil;
    }else if(!path.section){
        cell.textLabel.text=localize(path.row==1?@"dragon.gamepad.dbc_preset":@"controller_configurator.title.current",nil);
        cell.detailTextLabel.text=path.row==1?localize(@"dragon.gamepad.dbc_detail",nil):self.fileName;
    }else{
        NSDictionary *entry=[self visibleEntries:path.section][path.row];NSNumber *code=entry[@"keycode"];
        NSString *title=DGButtonTitle(entry[@"gamepad_button"],entry[@"name"]);
        if([getPrefObject(@"control.controller_type") isEqualToString:@"playstation"]){
            NSDictionary *ps=@{@"A":@"×",@"B":@"○",@"X":@"□",@"Y":@"△",@"LB":@"L1",@"RB":@"R1",@"LT":@"L2",@"RT":@"R2",@"View":@"Create",@"Menu":@"Options",@"Home":@"PS"};
            title=ps[title]?:title;
        }
        cell.textLabel.text=title;
        NSString *label=self.codeLabels[code]?:[code description]?:@"—";
        NSMutableArray *actual=[NSMutableArray new];for(NSDictionary *entry in self.catalog)if([entry[@"code"] isEqual:code])[actual addObject:DragonBindingDisplayName(entry[@"name"])];
        if(actual.count==1)label=[NSString stringWithFormat:@"%@ · %@",actual.firstObject,label];
        else if(actual.count>1)label=[NSString stringWithFormat:@"%@ · %@",label,[actual componentsJoinedByString:@" / "]];
        // Do not claim a mod action solely because its default key matches. 

        if([entry[@"gamepad_button"] intValue]==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu")){
            cell.detailTextLabel.text=@"Dragon Menu";cell.accessoryType=UITableViewCellAccessoryNone;cell.selectionStyle=UITableViewCellSelectionStyleNone;
        }else cell.detailTextLabel.text=label;
    }
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path{
    [tableView deselectRowAtIndexPath:path animated:NO];
    if(path.section==3){setPrefObject(@"control.controller_type",path.row?@"playstation":@"xbox");[self.tableView reloadData];return;}
    if(!path.section){if(path.row==3){[self openLayers];return;}if(path.row==2){[self showArtworkCredits];return;}if(path.row==1)[self offerDBC];else [self actionMenuLoad];return;}
    if(path.section==1||path.section==2)[self editBaseEntry:[self visibleEntries:path.section][path.row] section:path.section];
}
- (UIViewController *)dragonPickerForButton:(NSNumber *)button page:(NSInteger)page changed:(void(^)(void))changed{
    [self loadViewIfNeeded];
    if(page>=1&&page<=3){
        if(!DragonLayerSupports(button.intValue))return nil;
        return DGMakeLayerPicker(self.mapping,self.catalog,self.manual,page,button,changed);
    }
    NSInteger section=page==4?2:1;
    NSMutableDictionary *entry=[self baseEntryForButton:button section:section];
    if(!entry||(button.intValue==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu")))return nil;
    DragonBindingPicker *picker=[[DragonBindingPicker alloc] initWithStyle:UITableViewStyleInsetGrouped];picker.catalog=self.catalog;
    picker.manual=section==2?self.manual:[self.manual filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *item,NSDictionary *bindings){(void)bindings;return [item[@"code"] intValue]!=DragonGamepadKeyboard&&[item[@"code"] intValue]!=DragonGamepadSlots;}]];
    picker.supportsSync=YES;picker.customName=entry[@"customName"];picker.targetButton=button;picker.targetLayer=page;picker.currentAction=entry[@"action"];
    picker.pickedEntry=^(NSDictionary *choice,BOOL manualChoice){DGApplyBaseChoice(entry,choice,manualChoice);if(changed)changed();};
    picker.renameBinding=^(NSString *name){if(name.length)entry[@"customName"]=name;else [entry removeObjectForKey:@"customName"];if(changed)changed();};return picker;
}
- (BOOL)dragonSaveDraft{return [self saveProfile];}
- (void)editBaseEntry:(NSMutableDictionary *)entry section:(NSInteger)section{
    if(!entry||([entry[@"gamepad_button"] intValue]==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu")))return;
    DragonBindingPicker *picker=[[DragonBindingPicker alloc] initWithStyle:UITableViewStyleInsetGrouped];picker.catalog=self.catalog;
    if(section==2)picker.manual=self.manual;
    else picker.manual=[self.manual filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *item,NSDictionary *bindings){(void)bindings;return [item[@"code"] intValue]!=DragonGamepadKeyboard&&[item[@"code"] intValue]!=DragonGamepadSlots;}]];
    __weak typeof(self) owner=self;
    picker.supportsSync=YES;picker.customName=entry[@"customName"];picker.targetButton=entry[@"gamepad_button"];picker.targetLayer=section==2?4:0;picker.currentAction=entry[@"action"];
    picker.pickedEntry=^(NSDictionary *choice,BOOL manualChoice){DGApplyBaseChoice(entry,choice,manualChoice);owner.title=@"Dragon Gamepad Studio";[owner refreshVisualMap];[owner.tableView reloadData];};
    picker.renameBinding=^(NSString *name){if(name.length)entry[@"customName"]=name;else [entry removeObjectForKey:@"customName"];[owner refreshVisualMap];};
    [self.navigationController pushViewController:picker animated:YES];
}
- (void)openLayers{
    DragonLayerEditor *editor=[[DragonLayerEditor alloc] initWithStyle:UITableViewStyleInsetGrouped];editor.mapping=self.mapping;editor.catalog=self.catalog;editor.manual=self.manual;editor.codeLabels=self.codeLabels;
    [self.navigationController pushViewController:editor animated:YES];
}
- (NSNumber *)catalogKey:(NSArray<NSString *> *)terms fallback:(int)fallback{
    NSMutableSet *matches=[NSMutableSet new];
    for(NSDictionary *item in self.catalog){
        if([item[@"unbound"] boolValue])continue;NSString *name=[item[@"name"] lowercaseString];
        for(NSString *term in terms)if([name isEqualToString:term]||[name hasSuffix:[@"." stringByAppendingString:term]]){[matches addObject:item[@"code"]];break;}
    }
    return matches.count==1?matches.anyObject:@(fallback);
}
- (void)setPresetButton:(int)button key:(NSNumber *)key section:(NSInteger)section{
    for(NSMutableDictionary *entry in [self visibleEntries:section])if([entry[@"gamepad_button"] intValue]==button){DGApplyBaseChoice(entry,@{@"code":key},YES);break;}
}
- (void)showArtworkCredits{
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(@"dragon.gamepad.licenses",nil) message:@"Xbox Wireless Controller Carbon Black.jpg\nDer. Bellemer · CC BY-SA 4.0\nWikimedia Commons\nRecorte, transparência e composição: Dragon Launcher.\nhttps://creativecommons.org/licenses/by-sa/4.0/" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.gamepad.photo_source",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://commons.wikimedia.org/wiki/File:Xbox_Wireless_Controller_Carbon_Black.jpg"] options:@{} completionHandler:nil];}]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:alert animated:YES completion:nil];
}
- (void)offerDBC{
    UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"dragon.gamepad.dbc_preset",nil) message:localize(@"dragon.gamepad.dbc_warning",nil) preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"Cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"dragon.dbc.apply",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){[self applyDBC];}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)applyDBC{
    NSDictionary *game=@{
        @(GLFW_GAMEPAD_BUTTON_A):[self catalogKey:@[@"jump"] fallback:GLFW_KEY_SPACE],
        @(GLFW_GAMEPAD_BUTTON_B):[self catalogKey:@[@"sneak"] fallback:GLFW_KEY_LEFT_SHIFT],
        @(GLFW_GAMEPAD_BUTTON_X):(DragonResolveModBinding(self.catalog,@"key.inventory")?:[self catalogKey:@[@"inventory"] fallback:GLFW_KEY_E]),
        @(GLFW_GAMEPAD_BUTTON_Y):[self catalogKey:@[@"fly",@"flight",@"energy control/flight"] fallback:GLFW_KEY_F],
        @(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER):@(SPECIALBTN_MOUSESEC),@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER):@(SPECIALBTN_MOUSEPRI),
        @(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER):@(SPECIALBTN_SCROLLUP),@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER):@(SPECIALBTN_SCROLLDOWN),
        @(GLFW_GAMEPAD_BUTTON_LEFT_THUMB):@(GLFW_KEY_LEFT_CONTROL),@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB):[self catalogKey:@[@"turbo"] fallback:GLFW_KEY_R],
        @(GLFW_GAMEPAD_BUTTON_DPAD_UP):[self catalogKey:@[@"ascend",@"ascending"] fallback:GLFW_KEY_G],
        @(GLFW_GAMEPAD_BUTTON_DPAD_DOWN):[self catalogKey:@[@"descend"] fallback:GLFW_KEY_H],
        @(GLFW_GAMEPAD_BUTTON_DPAD_LEFT):[self catalogKey:@[@"drop"] fallback:GLFW_KEY_Q],
        @(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT):[self catalogKey:@[@"toggleperspective"] fallback:GLFW_KEY_F5],
        @(GLFW_GAMEPAD_BUTTON_BACK):[self catalogKey:@[@"character sheet",@"attributes",@"character_sheet"] fallback:GLFW_KEY_V],
        @(GLFW_GAMEPAD_BUTTON_START):@(GLFW_KEY_ESCAPE)
    };
    for(NSNumber *b in game)if([game[b] intValue]!=0)[self setPresetButton:b.intValue key:game[b] section:1];
    NSDictionary *menu=@{@(GLFW_GAMEPAD_BUTTON_A):@(SPECIALBTN_MOUSEPRI),@(GLFW_GAMEPAD_BUTTON_B):@(GLFW_KEY_ESCAPE),@(GLFW_GAMEPAD_BUTTON_X):@(SPECIALBTN_MOUSESEC),@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER):@(SPECIALBTN_MOUSEPRI),@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER):@(SPECIALBTN_MOUSESEC),@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER):@(SPECIALBTN_SCROLLUP),@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER):@(SPECIALBTN_SCROLLDOWN),@(GLFW_GAMEPAD_BUTTON_Y):@(DragonGamepadKeyboard),@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB):@(GLFW_KEY_LEFT_SHIFT),@(GLFW_GAMEPAD_BUTTON_LEFT_THUMB):@(DragonGamepadSlots)};
    for(NSNumber *b in menu)[self setPresetButton:b.intValue key:menu[b] section:2];
    DGFillDBC(self.mapping,self.catalog,YES);
    [self refreshVisualMap];[self.tableView reloadData];
    if([self saveProfile]){
        UIAlertController *done=[UIAlertController alertControllerWithTitle:localize(@"dragon.dbc.ready",nil) message:localize(@"dragon.dbc.ready_detail",nil) preferredStyle:UIAlertControllerStyleAlert];
        [done addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:done animated:YES completion:nil];
    }
}
- (void)chooseFile{
    FileListViewController *vc=[FileListViewController new];vc.dragonReadOnly=YES;vc.listPath=DGMapFolder();__weak typeof(self) owner=self;
    vc.whenItemSelected=^(NSString *name){NSString *file=name.lastPathComponent;if(![file.pathExtension.lowercaseString isEqualToString:@"json"])file=[file stringByAppendingPathExtension:@"json"];[owner loadMap:file];};
    vc.modalPresentationStyle=UIModalPresentationPopover;vc.preferredContentSize=CGSizeMake(350,300);
    vc.popoverPresentationController.sourceView=self.tableView;
    vc.popoverPresentationController.sourceRect=[self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]];
    [self presentViewController:vc animated:YES completion:nil];
}
- (void)actionMenuLoad{
    if([self.baseline isEqual:[self snapshot]]){[self chooseFile];return;}
    UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"custom_controls.control_menu.exit.warn",nil) message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"Cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.discard_changes",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){[self chooseFile];}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (BOOL)saveProfile{
    NSError *error=nil;NSData *data=[NSJSONSerialization dataWithJSONObject:self.mapping options:NSJSONWritingPrettyPrinted error:&error];
    // Always save a fresh copy; never overwrite another profile or default.json.
    NSString *file=[NSString stringWithFormat:@"dragon-studio-%@.json",NSUUID.UUID.UUIDString];
    if(!data||![NSFileManager.defaultManager createDirectoryAtPath:DGMapFolder() withIntermediateDirectories:YES attributes:nil error:&error]||
        ![data writeToFile:[DGMapFolder() stringByAppendingPathComponent:file] options:NSDataWritingAtomic error:&error]){
        showDialog(localize(@"custom_controls.control_menu.save.error.write",nil),error.localizedDescription);return NO;
    }
    NSMutableDictionary *profile=PLProfiles.current.selectedProfile;
    if(profile){profile[@"defaultGamepadCtrl"]=file;[PLProfiles.current save];}
    else setPrefObject(@"control.default_gamepad_ctrl",file);
    self.fileName=file;self.baseline=[self snapshot];[ControllerInput reset];[ControllerInput initKeycodeTable];[self refreshVisualMap];[self.tableView reloadData];self.title=@"Dragon Gamepad Studio ✓";return YES;
}
- (void)actionMenuSave{[self saveProfile];}
- (void)dragonGamepadBack{[self exitButtonSelector];}
- (void)dragonFinishStudio{
    if(self.navigationController.viewControllers.count>1)[self.navigationController popViewControllerAnimated:YES];
    else [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}
- (void)exitButtonSelector{
    if([self.baseline isEqual:[self snapshot]]){
        [self dragonFinishStudio];return;
    }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"custom_controls.control_menu.exit.warn",nil) message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"Cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.discard_changes",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){[self dragonFinishStudio];}]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.save",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){if([self saveProfile])[self dragonFinishStudio];}]];
    [self presentViewController:a animated:YES completion:nil];
}
@end
