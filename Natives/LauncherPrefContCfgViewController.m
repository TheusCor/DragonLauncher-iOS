#import "LauncherPrefContCfgViewController.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "FileListViewController.h"
#import "customcontrols/CustomControlsUtils.h"
#import "input/ControllerInput.h"
#import "input/DragonModBindings.h"
#import "input/DragonXboxDiagram.h"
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

@interface DragonBindingPicker : UITableViewController<UISearchResultsUpdating>
@property(nonatomic,strong) NSArray<NSDictionary *> *catalog;
@property(nonatomic,strong) NSArray<NSDictionary *> *manual;
@property(nonatomic,strong) NSArray<NSDictionary *> *shownCatalog;
@property(nonatomic,strong) NSArray<NSDictionary *> *shownManual;
@property(nonatomic,copy) void(^picked)(NSNumber *);
@end
@implementation DragonBindingPicker
- (void)viewDidLoad{
    [super viewDidLoad];self.title=localize(@"dragon.gamepad.choose",nil);
    UISearchController *search=[[UISearchController alloc] initWithSearchResultsController:nil];
    search.searchResultsUpdater=self;search.obscuresBackgroundDuringPresentation=NO;
    self.navigationItem.searchController=search;self.navigationItem.hidesSearchBarWhenScrolling=NO;
    self.definesPresentationContext=YES;self.shownCatalog=self.catalog;self.shownManual=self.manual;
}
- (void)updateSearchResultsForSearchController:(UISearchController *)searchController{
    NSString *query=searchController.searchBar.text;
    NSPredicate *filter=[NSPredicate predicateWithBlock:^BOOL(NSDictionary *entry,NSDictionary *bindings){
        (void)bindings;return !query.length||[entry[@"name"] localizedCaseInsensitiveContainsString:query]||[entry[@"value"] localizedCaseInsensitiveContainsString:query];
    }];
    self.shownCatalog=[self.catalog filteredArrayUsingPredicate:filter];
    self.shownManual=[self.manual filteredArrayUsingPredicate:filter];[self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return 2;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)s{return s?self.shownManual.count:self.shownCatalog.count;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)s{return localize(s?@"dragon.gamepad.manual":@"dragon.gamepad.mod_commands",nil);}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)s{return !s&&!self.catalog.count?localize(@"dragon.gamepad.no_commands",nil):nil;}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"binding"]?:[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"binding"];
    NSDictionary *item=(path.section?self.shownManual:self.shownCatalog)[path.row];
    cell.textLabel.text=DragonBindingDisplayName(item[@"name"]);cell.textLabel.numberOfLines=2;cell.detailTextLabel.text=item[@"value"];return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path{
    NSDictionary *entry=(path.section?self.shownManual:self.shownCatalog)[path.row];
    if(self.picked)self.picked(entry[@"code"]);self.navigationItem.searchController.active=NO;
    [self.navigationController popViewControllerAnimated:YES];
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
@property(nonatomic,strong) UIButton *headerSave;
@end
@implementation LauncherPrefContCfgViewController
- (void)viewDidLoad{
    [super viewDidLoad];self.title=@"Dragon Gamepad Studio";
    self.tableView=[[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    self.navigationItem.title=@"Dragon Gamepad Studio";
    self.tableView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentAutomatic;
    DragonStyleTable(self.tableView,@"DragonBackdrop");
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemSave target:self action:@selector(actionMenuSave)];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(exitButtonSelector)];
    self.catalog=DragonReadModBindings();
    NSMutableArray *names=[NSMutableArray new],*values=[NSMutableArray new],*entries=[NSMutableArray new];
    NSMutableDictionary *labels=[NSMutableDictionary new];initKeycodeTable(names,values);
    for(NSUInteger i=0;i<MIN(names.count,values.count);i++){
        int key=[values[i] intValue];
        if(key!=0&&!(key>0&&key<=GLFW_KEY_LAST)&&key!=SPECIALBTN_MOUSEPRI&&key!=SPECIALBTN_MOUSESEC&&key!=SPECIALBTN_MOUSEMID&&key!=SPECIALBTN_SCROLLUP&&key!=SPECIALBTN_SCROLLDOWN)continue;
        labels[values[i]]=names[i];[entries addObject:@{@"name":names[i],@"value":[values[i] stringValue],@"code":values[i]}];
    }
    NSNumber *shift=@(-GLFW_KEY_LEFT_SHIFT);NSString *shiftLabel=localize(@"dragon.gamepad.shift_toggle",nil);
    labels[shift]=shiftLabel;[entries addObject:@{@"name":shiftLabel,@"value":shift.stringValue,@"code":shift}];
    NSDictionary *friendly=@{@(SPECIALBTN_MOUSEPRI):localize(@"dragon.gamepad.left_click",nil),@(SPECIALBTN_MOUSESEC):localize(@"dragon.gamepad.right_click",nil),@(SPECIALBTN_MOUSEMID):localize(@"dragon.gamepad.middle_click",nil),@0:localize(@"dragon.gamepad.unassigned",nil)};
    for(NSNumber *key in friendly)labels[key]=friendly[key];
    for(NSUInteger i=0;i<entries.count;i++){NSDictionary *entry=entries[i];if(friendly[entry[@"code"]])entries[i]=@{@"name":friendly[entry[@"code"]],@"value":entry[@"value"],@"code":entry[@"code"]};}
    self.manual=entries;self.codeLabels=labels;[self loadMap:DGCurrentMap()];
    self.diagramSection=1;
    UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,MAX(1,self.tableView.bounds.size.width),308)];
    UISegmentedControl *seg=[[UISegmentedControl alloc] initWithItems:@[localize(@"controller_configurator.section.game_mappings",nil),localize(@"controller_configurator.section.menu_mappings",nil)]];
    self.diagramSegments=seg;seg.selectedSegmentIndex=0;
    [seg setTitleTextAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]} forState:UIControlStateNormal];[seg addTarget:self action:@selector(diagramMode:) forControlEvents:UIControlEventValueChanged];[header addSubview:seg];
    DragonXboxDiagram *diagram=[[DragonXboxDiagram alloc] initWithFrame:CGRectZero];self.controllerDiagram=diagram;
    diagram.markingsHidden=getPrefBool(@"control.dragon_gamepad_diagram_hidden");
    UIButton *eye=[UIButton buttonWithType:UIButtonTypeSystem];self.diagramEye=eye;eye.tintColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    [eye addTarget:self action:@selector(toggleDiagramMarkings:) forControlEvents:UIControlEventTouchUpInside];[header addSubview:eye];[self refreshDiagramEye];
    __weak typeof(self) owner=self;diagram.choose=^(NSInteger code){
        typeof(self) strong=owner;if(!strong)return;
        NSArray *list=[strong visibleEntries:strong.diagramSection];for(NSUInteger i=0;i<list.count;i++)if([list[i][@"gamepad_button"] integerValue]==code){[strong tableView:strong.tableView didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:strong.diagramSection]];break;}
    };[header addSubview:diagram];
    UIButton *save=[UIButton buttonWithType:UIButtonTypeSystem];[save setTitle:localize(@"dragon.gamepad.save_profile",nil) forState:UIControlStateNormal];
    self.headerSave=save;save.backgroundColor=[UIColor colorWithRed:.58 green:.12 blue:.19 alpha:1];save.tintColor=UIColor.whiteColor;save.layer.cornerRadius=10;
    [save addTarget:self action:@selector(actionMenuSave) forControlEvents:UIControlEventTouchUpInside];[header addSubview:save];self.tableView.tableHeaderView=header;
    [self layoutStudioHeader];
}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];[self layoutStudioHeader];
}
- (void)layoutStudioHeader{
    UIView *header=self.tableView.tableHeaderView;if(!header||!self.controllerDiagram)return;
    CGRect bounds=self.tableView.bounds;UIEdgeInsets safe=self.tableView.safeAreaInsets;
    CGFloat width=bounds.size.width;if(width<1)return;
    CGFloat usable=MAX(1,width-safe.left-safe.right-24),content=MIN(usable,660),x=safe.left+12+(usable-content)/2;
    CGFloat visible=MAX(100,bounds.size.height-self.tableView.adjustedContentInset.top-self.tableView.adjustedContentInset.bottom);
    BOOL wide=width>bounds.size.height;
    CGFloat diagramHeight=wide?MAX(90,MIN(190,visible-108)):MAX(140,MIN(280,content*.66));
    CGFloat total=8+32+6+diagramHeight+8+42+10;
    CGRect frame=CGRectMake(0,0,width,total);
    if(fabs(header.frame.size.width-width)>.5||fabs(header.frame.size.height-total)>.5){header.frame=frame;self.tableView.tableHeaderView=header;}
    self.diagramSegments.frame=CGRectMake(x,8,MAX(1,content-44),32);
    self.diagramEye.frame=CGRectMake(x+content-40,4,40,40);
    self.controllerDiagram.frame=CGRectMake(x,46,content,diagramHeight);
    self.headerSave.frame=CGRectMake(x,54+diagramHeight,content,42);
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
    [super viewDidAppear:animated];if(self.dragonOfferPresetOnAppear){self.dragonOfferPresetOnAppear=NO;[self offerDBC];}
}
- (void)diagramMode:(UISegmentedControl *)sender{self.diagramSection=sender.selectedSegmentIndex+1;[self.tableView reloadData];}
- (BOOL)dragonGamepadStepSection:(NSInteger)direction{(void)direction;self.diagramSegments.selectedSegmentIndex=1-self.diagramSegments.selectedSegmentIndex;[self diagramMode:self.diagramSegments];return YES;}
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
    self.baseline=[self snapshot];[self.tableView reloadData];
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
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return section==3?2:section?(section==self.diagramSection?[self visibleEntries:section].count:0):4;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section{
    if(section==3)return localize(@"controller_configurator.section.controller_style",nil);
    if(section&&section!=self.diagramSection)return nil;
    return section==0?localize(@"dragon.gamepad.profile",nil):localize(section==1?@"controller_configurator.section.game_mappings":@"controller_configurator.section.menu_mappings",nil);
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section{
    return section==0?localize(@"dragon.gamepad.profile_footer",nil):nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path{
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"studio"]?:[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"studio"];
    cell.backgroundColor=DragonGlassCard();cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;cell.textLabel.numberOfLines=2;cell.detailTextLabel.numberOfLines=2;cell.selectionStyle=UITableViewCellSelectionStyleDefault;
    if(path.section==3){
        NSString *style=path.row?@"playstation":@"xbox";
        cell.textLabel.text=localize([@"controller_configurator.title.type." stringByAppendingString:style],nil);
        cell.detailTextLabel.text=nil;
        cell.accessoryType=[getPrefObject(@"control.controller_type") isEqualToString:style]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
    }else if(!path.section&&path.row==3){
        cell.textLabel.text=localize(@"dragon.gamepad.licenses",nil);cell.detailTextLabel.text=nil;
    }else if(!path.section){
        cell.textLabel.text=localize(path.row==2?@"dragon.gamepad.dbc_preset":path.row?@"dragon.gamepad.save_profile":@"controller_configurator.title.current",nil);
        cell.detailTextLabel.text=path.row==2?localize(@"dragon.gamepad.dbc_detail",nil):path.row?([PLProfiles.current selectedProfileName]?:@"Default"):self.fileName;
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
    if(!path.section){if(path.row==3){[self showArtworkCredits];return;}if(path.row==2)[self offerDBC];else if(path.row)[self actionMenuSave];else [self actionMenuLoad];return;}
    NSMutableDictionary *entry=[self visibleEntries:path.section][path.row];
    if([entry[@"gamepad_button"] intValue]==GLFW_GAMEPAD_BUTTON_GUIDE&&getPrefBool(@"control.dragon_gamepad_home_menu"))return;
    DragonBindingPicker *picker=[[DragonBindingPicker alloc] initWithStyle:UITableViewStyleInsetGrouped];
    picker.catalog=self.catalog;picker.manual=self.manual;__weak typeof(self) owner=self;
    picker.picked=^(NSNumber *code){entry[@"keycode"]=code;[owner.tableView reloadData];};
    [self.navigationController pushViewController:picker animated:YES];
}
- (NSNumber *)catalogKey:(NSArray<NSString *> *)terms fallback:(int)fallback{
    NSMutableSet *matches=[NSMutableSet new];
    for(NSDictionary *item in self.catalog){
        NSString *name=[item[@"name"] lowercaseString];
        for(NSString *term in terms)if([name isEqualToString:term]||[name hasSuffix:[@"." stringByAppendingString:term]]){[matches addObject:item[@"code"]];break;}
    }
    return matches.count==1?matches.anyObject:@(fallback);
}
- (void)setPresetButton:(int)button key:(NSNumber *)key section:(NSInteger)section{
    for(NSMutableDictionary *entry in [self visibleEntries:section])if([entry[@"gamepad_button"] intValue]==button){entry[@"keycode"]=key;break;}
}
- (void)showArtworkCredits{
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(@"dragon.gamepad.licenses",nil) message:@"Xbox Wireless Controller Carbon Black.jpg\nDer. Bellemer · CC BY-SA 4.0\nWikimedia Commons\nRecorte, transparência e composição: Dragon Launcher.\nhttps://creativecommons.org/licenses/by-sa/4.0/" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.gamepad.photo_source",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://commons.wikimedia.org/wiki/File:Xbox_Wireless_Controller_Carbon_Black.jpg"] options:@{} completionHandler:nil];}]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleCancel handler:nil]];[self presentViewController:alert animated:YES completion:nil];
}
- (void)offerDBC{
    UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"dragon.gamepad.dbc_preset",nil) message:localize(@"dragon.gamepad.dbc_warning",nil) preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"Cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){[self applyDBC];}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)applyDBC{
    NSDictionary *game=@{
        @(GLFW_GAMEPAD_BUTTON_A):[self catalogKey:@[@"jump"] fallback:GLFW_KEY_SPACE],
        @(GLFW_GAMEPAD_BUTTON_B):[self catalogKey:@[@"fly",@"flight"] fallback:GLFW_KEY_F],
        @(GLFW_GAMEPAD_BUTTON_X):[self catalogKey:@[@"charge",@"ki charge",@"release energy",@"energy release"] fallback:GLFW_KEY_C],
        @(GLFW_GAMEPAD_BUTTON_Y):[self catalogKey:@[@"inventory"] fallback:GLFW_KEY_E],
        @(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER):@(SPECIALBTN_MOUSESEC),@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER):@(SPECIALBTN_MOUSEPRI),
        @(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER):@(SPECIALBTN_SCROLLUP),@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER):@(SPECIALBTN_SCROLLDOWN),
        @(GLFW_GAMEPAD_BUTTON_LEFT_THUMB):@(GLFW_KEY_LEFT_CONTROL),@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB):[self catalogKey:@[@"turbo"] fallback:GLFW_KEY_R],
        @(GLFW_GAMEPAD_BUTTON_DPAD_UP):[self catalogKey:@[@"ascend",@"ascending"] fallback:GLFW_KEY_G],
        @(GLFW_GAMEPAD_BUTTON_DPAD_DOWN):[self catalogKey:@[@"descend"] fallback:GLFW_KEY_H],
        @(GLFW_GAMEPAD_BUTTON_DPAD_LEFT):[self catalogKey:@[@"open_map",@"world_map",@"open map",@"world map"] fallback:0],
        @(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT):[self catalogKey:@[@"waypoint",@"new_waypoint",@"new waypoint",@"waypoints"] fallback:0],
        @(GLFW_GAMEPAD_BUTTON_BACK):[self catalogKey:@[@"character sheet",@"attributes",@"character_sheet"] fallback:GLFW_KEY_V],
        @(GLFW_GAMEPAD_BUTTON_START):@(GLFW_KEY_ESCAPE)
    };
    for(NSNumber *b in game)if([game[b] intValue]!=0)[self setPresetButton:b.intValue key:game[b] section:1];
    NSDictionary *menu=@{@(GLFW_GAMEPAD_BUTTON_A):@(SPECIALBTN_MOUSEPRI),@(GLFW_GAMEPAD_BUTTON_B):@(GLFW_KEY_ESCAPE),@(GLFW_GAMEPAD_BUTTON_X):@(SPECIALBTN_MOUSESEC),@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER):@(SPECIALBTN_MOUSEPRI),@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER):@(SPECIALBTN_MOUSESEC),@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER):@(SPECIALBTN_SCROLLUP),@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER):@(SPECIALBTN_SCROLLDOWN)};
    for(NSNumber *b in menu)[self setPresetButton:b.intValue key:menu[b] section:2];
    [self.tableView reloadData];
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
    self.fileName=file;self.baseline=[self snapshot];[ControllerInput reset];[ControllerInput initKeycodeTable];[self.tableView reloadData];self.title=@"Dragon Gamepad Studio ✓";return YES;
}
- (void)actionMenuSave{[self saveProfile];}
- (void)dragonGamepadBack{[self exitButtonSelector];}
- (void)exitButtonSelector{
    if([self.baseline isEqual:[self snapshot]]){
        [self.navigationController dismissViewControllerAnimated:YES completion:nil];return;
    }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:localize(@"custom_controls.control_menu.exit.warn",nil) message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"Cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.discard_changes",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){[self.navigationController dismissViewControllerAnimated:YES completion:nil];}]];
    [a addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.save",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){if([self saveProfile])[self.navigationController dismissViewControllerAnimated:YES completion:nil];}]];
    [self presentViewController:a animated:YES completion:nil];
}
@end
