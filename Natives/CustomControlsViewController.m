#import "CustomControlsViewController.h"
#import "DragonGlassStyle.h"
#import "customcontrols/DragonStudioGeometry.h"
#import "customcontrols/DragonSmartHUD.h"
#import "DBNumberedSlider.h"
#import "FileListViewController.h"
#import "LauncherPreferences.h"
#import "ios_uikit_bridge.h"

#import "customcontrols/ControlDrawer.h"
#import "customcontrols/ControlJoystick.h"
#import "customcontrols/CustomControlsUtils.h"

#include "glfw_keycodes.h"
#include "utils.h"

static NSMutableDictionary *DragonHUDCopy(NSDictionary *source) {
    NSData *data = source ? [NSJSONSerialization dataWithJSONObject:source options:0 error:nil] : nil;
    return data ? [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil] : nil;
}
static NSString *DragonHUDName(NSString *raw) {
    NSString *name = [raw stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if ([name.lowercaseString hasSuffix:@".json"]) name = [name stringByDeletingPathExtension];
    if (!name.length || name.length > 80 || [name isEqualToString:@"."] || [name isEqualToString:@".."] ||
        [name rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/\\:"]].location != NSNotFound ||
        [name rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound) return nil;
    return name;
}
static NSString *DragonHUDPath(NSString *name) {
    return [[NSString stringWithFormat:@"%s/controlmap",getenv("AME_HOME")] stringByAppendingPathComponent:[name stringByAppendingPathExtension:@"json"]];
}


// Lightweight reflective editor chrome, without sampling the live Minecraft framebuffer.
@interface DragonStudioGlassSurface : UIVisualEffectView
@property(nonatomic,strong) CAGradientLayer *reflection;
@end
@implementation DragonStudioGlassSurface
- (void)layoutSubviews {
    [super layoutSubviews];
    if(self.reflection&&!CGRectEqualToRect(self.reflection.frame,self.contentView.bounds)){
        [CATransaction begin];[CATransaction setDisableActions:YES];
        self.reflection.frame=self.contentView.bounds;
        [CATransaction commit];
    }
}
@end
static UIVisualEffectView *DragonStudioGlass(CGFloat radius) {
    DragonStudioGlassSurface *surface=[[DragonStudioGlassSurface alloc] initWithEffect:nil];
    BOOL reduced=UIAccessibilityIsReduceTransparencyEnabled();
    surface.backgroundColor=[UIColor colorWithRed:.065 green:.065 blue:.08 alpha:reduced?1:.91];
    surface.layer.cornerRadius=radius;
    surface.layer.cornerCurve=kCACornerCurveContinuous;
    surface.layer.borderWidth=.75;
    surface.layer.borderColor=[UIColor colorWithWhite:1 alpha:.15].CGColor;
    surface.clipsToBounds=YES;
    if(!reduced){
        CAGradientLayer *reflection=[CAGradientLayer layer];
        reflection.startPoint=CGPointMake(.1,0);reflection.endPoint=CGPointMake(.65,1);
        reflection.colors=@[(id)[UIColor colorWithWhite:1 alpha:.19].CGColor,(id)[UIColor colorWithWhite:1 alpha:.045].CGColor,(id)[UIColor colorWithWhite:1 alpha:.005].CGColor,(id)[UIColor colorWithWhite:1 alpha:.075].CGColor];
        reflection.locations=@[@0,@.20,@.65,@1];
        [surface.contentView.layer insertSublayer:reflection atIndex:0];
        surface.reflection=reflection;
    }
    return surface;
}

@interface DragonHUDKeyPicker : UITableViewController <UISearchBarDelegate>
@property(nonatomic,strong) NSMutableArray<NSNumber *> *values, *keys;
@property(nonatomic,strong) NSMutableArray<NSString *> *names;
@property(nonatomic,strong) NSArray<NSNumber *> *visibleRows;
@property(nonatomic,strong) UISegmentedControl *slots;
@property(nonatomic,strong) UISearchBar *search;
@property(nonatomic,copy) void (^onApply)(NSArray<NSNumber *> *);
@end
@implementation DragonHUDKeyPicker
- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.tintColor=DragonGlassRed();
    self.title=localize(@"dragon.hud.keys",nil);
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(apply)];
    self.names=[NSMutableArray new]; self.values=[NSMutableArray new];
    initKeycodeTable(self.names,self.values);
    NSDictionary *friendly=@{@"SPECIALBTN_MENU":@"dragon.keys.runtime",@"SPECIALBTN_SCROLLDOWN":@"dragon.keys.scroll_down",@"SPECIALBTN_SCROLLUP":@"dragon.keys.scroll_up",@"SPECIALBTN_VIRTUALMOUSE":@"dragon.keys.virtual_mouse",@"SPECIALBTN_MOUSEMID":@"dragon.keys.middle",@"SPECIALBTN_MOUSESEC":@"dragon.keys.right",@"SPECIALBTN_MOUSEPRI":@"dragon.keys.left",@"SPECIALBTN_TOGGLECTRL":@"dragon.keys.toggle",@"SPECIALBTN_KEYBOARD":@"dragon.keys.keyboard",@"SPACE":@"dragon.keys.space",@"ESCAPE":@"dragon.keys.escape",@"LEFT_CONTROL":@"dragon.keys.ctrl",@"LEFT_SHIFT":@"dragon.keys.shift"};
    for(NSUInteger i=0;i<self.names.count;i++)if(friendly[self.names[i]])self.names[i]=localize(friendly[self.names[i]],nil);
    for (NSNumber *key in self.keys) if (![self.values containsObject:key]) {
        [self.values addObject:key];
        [self.names addObject:[NSString stringWithFormat:@"Key %@",key]];
    }
    self.slots=[[UISegmentedControl alloc] initWithItems:@[@"1",@"2",@"3",@"4"]];
    self.slots.selectedSegmentIndex=0;
    [self.slots addTarget:self action:@selector(slotChanged) forControlEvents:UIControlEventValueChanged];
    self.search=[[UISearchBar alloc] init];
    self.search.delegate=self;
    self.search.placeholder=localize(@"dragon.hud.search_keys",nil);
    UIView *head=[[UIView alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,96)];
    self.slots.frame=CGRectMake(12,8,MAX(100,head.bounds.size.width-24),32);
    self.slots.autoresizingMask=UIViewAutoresizingFlexibleWidth;
    self.search.frame=CGRectMake(0,44,head.bounds.size.width,48);
    self.search.autoresizingMask=UIViewAutoresizingFlexibleWidth;
    [head addSubview:self.slots]; [head addSubview:self.search];
    self.tableView.tableHeaderView=head;
    self.tableView.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;
    self.tableView.rowHeight=44;
    [self filterRows:@""];
}
- (void)filterRows:(NSString *)query {
    NSMutableArray *rows=[NSMutableArray new];
    for (NSUInteger i=0;i<self.names.count;i++) {
        NSString *name=self.names[i];
        if (!query.length || [name localizedCaseInsensitiveContainsString:query] ||
            [[self.values[i] stringValue] containsString:query]) [rows addObject:@(i)];
    }
    self.visibleRows=rows;
    [self.tableView reloadData];
}
- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText { [self filterRows:searchText]; }
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar { [searchBar resignFirstResponder]; }
- (void)slotChanged { [self.tableView reloadData]; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.visibleRows.count; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"dragon.key"];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"dragon.key"];
    NSUInteger row=[self.visibleRows[indexPath.row] unsignedIntegerValue];
    NSNumber *value=self.values[row];
    cell.textLabel.text=[value isEqual:@0]?localize(@"dragon.hud.no_key",nil):self.names[row];
    cell.detailTextLabel.text=[value stringValue];
    cell.accessoryType=[value isEqual:self.keys[self.slots.selectedSegmentIndex]]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    self.keys[self.slots.selectedSegmentIndex]=self.values[[self.visibleRows[indexPath.row] unsignedIntegerValue]];
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [tableView reloadData];
}
- (void)cancel { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)apply {
    if (self.onApply) self.onApply(self.keys.copy);
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

// A native multi-select checklist. Changes are staged until Done.
@interface DragonHUDModePicker : UITableViewController <UISearchBarDelegate>
@property(nonatomic,strong) NSArray<NSString *> *names;
@property(nonatomic,strong) NSMutableIndexSet *picked;
@property(nonatomic,strong) NSIndexSet *locked;
@property(nonatomic,copy) NSArray<NSNumber *> *controlCategories;
@property(nonatomic,strong) UISegmentedControl *controlFilter;
@property(nonatomic,strong) UILabel *selectionCount;
@property(nonatomic,strong) UISearchBar *controlSearch;
@property(nonatomic,copy) void (^onChoose)(NSUInteger);
@property(nonatomic,copy) void (^onApply)(NSIndexSet *);
@property(nonatomic,copy) NSString *modeName,*modeIcon;
@property(nonatomic,strong) UITextField *modeNameField;
@property(nonatomic,strong) UIButton *modeIconButton;
@property(nonatomic) unsigned modeScope;
@property(nonatomic,strong) UISegmentedControl *modeScopeControl;
@property(nonatomic,copy) BOOL (^onModeApply)(NSString *,NSString *,NSIndexSet *,unsigned);
@end
@implementation DragonHUDModePicker
- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.tintColor=DragonGlassRed();
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(apply)];
    if(self.onModeApply){
        UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,self.controlCategories?250:130)];
        self.modeNameField=[[UITextField alloc] initWithFrame:CGRectMake(16,8,MAX(100,header.bounds.size.width-88),40)];
        self.modeNameField.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        self.modeNameField.borderStyle=UITextBorderStyleRoundedRect;
        self.modeNameField.placeholder=localize(@"dragon.smart.mode_name",nil);self.modeNameField.text=self.modeName;
        [header addSubview:self.modeNameField];
        self.modeIconButton=[UIButton buttonWithType:UIButtonTypeSystem];
        self.modeIconButton.frame=CGRectMake(header.bounds.size.width-60,8,44,40);
        self.modeIconButton.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin;
        [self.modeIconButton setImage:[UIImage systemImageNamed:self.modeIcon?:@"sparkles"] forState:UIControlStateNormal];
        self.modeIconButton.accessibilityLabel=localize(@"dragon.smart.mode_icon",nil);
        [self.modeIconButton addTarget:self action:@selector(pickModeIcon:) forControlEvents:UIControlEventTouchUpInside];
        [header addSubview:self.modeIconButton];
        self.modeScopeControl=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.smart.in_game",nil),localize(@"dragon.smart.in_menu",nil),localize(@"dragon.smart.both_contexts",nil)]];
        self.modeScopeControl.frame=CGRectMake(16,52,MAX(100,header.bounds.size.width-32),32);
        self.modeScopeControl.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        self.modeScopeControl.selectedSegmentIndex=DragonSmartScope(self.modeScope)-1;
        [header addSubview:self.modeScopeControl];
        UILabel *hint=[[UILabel alloc] initWithFrame:CGRectMake(16,89,MAX(100,header.bounds.size.width-32),36)];
        hint.autoresizingMask=UIViewAutoresizingFlexibleWidth;hint.font=[UIFont systemFontOfSize:12];hint.textColor=UIColor.secondaryLabelColor;hint.numberOfLines=2;
        hint.text=localize(@"dragon.smart.pick_controls_hint",nil);[header addSubview:hint];
        if(self.controlCategories){
            self.controlFilter=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.smart.filter_all",nil),localize(@"dragon.smart.filter_essential",nil),localize(@"dragon.smart.filter_extra",nil),localize(@"dragon.smart.filter_pinned",nil)]];
            self.controlFilter.frame=CGRectMake(16,127,MAX(100,header.bounds.size.width-32),32);
            self.controlFilter.autoresizingMask=UIViewAutoresizingFlexibleWidth;
            self.controlFilter.selectedSegmentIndex=0;
            [self.controlFilter addTarget:self action:@selector(changeControlFilter:) forControlEvents:UIControlEventValueChanged];
            [header addSubview:self.controlFilter];
            UIStackView *bulk=[[UIStackView alloc] init];
            bulk.frame=CGRectMake(16,164,MAX(100,header.bounds.size.width-32),28);
            bulk.autoresizingMask=UIViewAutoresizingFlexibleWidth;bulk.axis=UILayoutConstraintAxisHorizontal;bulk.spacing=6;bulk.distribution=UIStackViewDistributionFillEqually;
            for(NSUInteger i=0;i<2;i++){
                UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];
                [button setTitle:localize(i?@"dragon.smart.clear_all":@"dragon.smart.select_all",nil) forState:UIControlStateNormal];
                button.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];button.titleLabel.adjustsFontSizeToFitWidth=YES;button.tag=i;
                [button addTarget:self action:@selector(bulkSelection:) forControlEvents:UIControlEventTouchUpInside];
                [bulk addArrangedSubview:button];
            }
            self.selectionCount=[UILabel new];self.selectionCount.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];self.selectionCount.textColor=UIColor.secondaryLabelColor;
            self.selectionCount.textAlignment=NSTextAlignmentCenter;self.selectionCount.adjustsFontSizeToFitWidth=YES;
            [bulk addArrangedSubview:self.selectionCount];[header addSubview:bulk];
            self.controlSearch=[self studioSearchBar];self.controlSearch.frame=CGRectMake(0,194,header.bounds.size.width,48);[header addSubview:self.controlSearch];
            [self updateSelectionCount];
        }
        self.tableView.tableHeaderView=header;self.tableView.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;
    }else if(self.onChoose){
        self.navigationItem.rightBarButtonItem=nil;
        UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,90)];
        self.controlSearch=[self studioSearchBar];self.controlSearch.frame=CGRectMake(0,0,header.bounds.size.width,48);[header addSubview:self.controlSearch];
        self.controlFilter=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.smart.filter_all",nil),localize(@"dragon.smart.filter_essential",nil),localize(@"dragon.smart.filter_extra",nil),localize(@"dragon.smart.filter_pinned",nil)]];
        self.controlFilter.frame=CGRectMake(16,50,MAX(100,header.bounds.size.width-32),32);self.controlFilter.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        self.controlFilter.selectedSegmentIndex=0;[self.controlFilter addTarget:self action:@selector(changeControlFilter:) forControlEvents:UIControlEventValueChanged];
        [header addSubview:self.controlFilter];self.tableView.tableHeaderView=header;self.tableView.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;
    }
}
- (UISearchBar *)studioSearchBar {
    UISearchBar *search=[UISearchBar new];search.placeholder=localize(@"dragon.studio.search_controls",nil);
    search.searchBarStyle=UISearchBarStyleMinimal;search.delegate=self;search.autoresizingMask=UIViewAutoresizingFlexibleWidth;return search;
}
- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {[self.tableView reloadData];}
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {[searchBar resignFirstResponder];}
- (BOOL)controlMatchesSearch:(NSUInteger)index {
    NSString *query=[self.controlSearch.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return !query.length||[self.names[index] rangeOfString:query options:NSCaseInsensitiveSearch|NSDiacriticInsensitiveSearch].location!=NSNotFound;
}
- (void)pickModeIcon:(UIButton *)source {
    UIAlertController *sheet=[UIAlertController alertControllerWithTitle:localize(@"dragon.smart.mode_icon",nil) message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *icons=DragonSmartModeIcons();
    for(NSUInteger i=0;i<icons.count;i++){
        NSString *icon=icons[i];
        NSString *title=localize([NSString stringWithFormat:@"dragon.smart.icon_%lu",(unsigned long)i],nil);
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){self.modeIcon=icon;[self.modeIconButton setImage:[UIImage systemImageNamed:icon] forState:UIControlStateNormal];}]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView=source;sheet.popoverPresentationController.sourceRect=source.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}
// Indexes always refer to the original control array, never to a filtered row.
- (NSArray<NSNumber *> *)visibleControlCategories {
    if(!self.controlCategories)return @[@0];
    NSInteger filter=self.controlFilter?self.controlFilter.selectedSegmentIndex:0;
    NSMutableArray *groups=[NSMutableArray new];
    for(NSNumber *category in @[@1,@2,@3]){
        if(filter>0&&filter!=category.integerValue)continue;
        for(NSUInteger i=0;i<self.names.count;i++)if([self.controlCategories[i] isEqual:category]&&[self controlMatchesSearch:i]){[groups addObject:category];break;}
    }
    return groups;
}
- (NSArray<NSNumber *> *)controlIndexesInSection:(NSInteger)section {
    NSArray *groups=[self visibleControlCategories];
    if(section<0||section>=groups.count)return @[];
    NSNumber *category=groups[section];
    NSMutableArray *indexes=[NSMutableArray new];
    for(NSUInteger i=0;i<self.names.count;i++)
        if((!self.controlCategories||[self.controlCategories[i] isEqual:category])&&[self controlMatchesSearch:i])[indexes addObject:@(i)];
    return indexes;
}
- (void)updateSelectionCount {
    self.selectionCount.text=[NSString stringWithFormat:localize(@"dragon.smart.selection_count",nil),(unsigned long)self.picked.count,(unsigned long)self.names.count];
}
- (void)changeControlFilter:(UISegmentedControl *)sender {
    (void)sender;
    [self.tableView reloadData];
}
- (void)bulkSelection:(UIButton *)sender {
    // Both actions operate on all controls, including rows hidden by a filter.
    for(NSUInteger i=0;i<self.names.count;i++){
        BOOL locked=[self.locked containsIndex:i];
        BOOL selected=DragonSmartBulkSelected(sender.tag==0,locked,[self.picked containsIndex:i]);
        if(selected)[self.picked addIndex:i];else [self.picked removeIndex:i];
    }
    [self updateSelectionCount];[self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {return [self visibleControlCategories].count;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {return [self controlIndexesInSection:section].count;}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if(!self.controlCategories)return nil;
    NSArray *groups=[self visibleControlCategories];
    if(section<0||section>=groups.count)return nil;
    NSArray *keys=@[@"dragon.smart.filter_all",@"dragon.smart.filter_essential",@"dragon.smart.filter_extra",@"dragon.smart.filter_pinned"];
    return [NSString stringWithFormat:@"%@ · %lu",localize(keys[[groups[section] unsignedIntegerValue]],nil),(unsigned long)[self controlIndexesInSection:section].count];
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"dragon.mode"];
    if(!cell)cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"dragon.mode"];
    NSUInteger index=[[self controlIndexesInSection:indexPath.section][indexPath.row] unsignedIntegerValue];
    cell.textLabel.text=self.names[index];
    cell.textLabel.numberOfLines=2;
    cell.textLabel.textColor=[self.locked containsIndex:index]?UIColor.secondaryLabelColor:UIColor.labelColor;
    cell.accessoryType=self.onChoose?UITableViewCellAccessoryDisclosureIndicator:([self.picked containsIndex:index]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone);
    cell.selectionStyle=[self.locked containsIndex:index]?UITableViewCellSelectionStyleNone:UITableViewCellSelectionStyleDefault;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSUInteger i=[[self controlIndexesInSection:indexPath.section][indexPath.row] unsignedIntegerValue];
    if(self.onChoose){void (^choose)(NSUInteger)=[self.onChoose copy];[self dismissViewControllerAnimated:YES completion:^{choose(i);}];return;}
    if(![self.locked containsIndex:i]){
        if([self.picked containsIndex:i])[self.picked removeIndex:i];else [self.picked addIndex:i];
        [self updateSelectionCount];
        [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
    }
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}
- (void)cancel {[self dismissViewControllerAnimated:YES completion:nil];}
- (void)apply {
    if(self.onModeApply&&!self.onModeApply(self.modeNameField.text?:@"",self.modeIcon?:@"sparkles",self.picked.copy,(unsigned)self.modeScopeControl.selectedSegmentIndex+1))return;
    if(self.onApply)self.onApply(self.picked.copy);
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

@implementation ControlHandleView
// Nothing
@end

@interface CustomControlsViewController () <UIGestureRecognizerDelegate, UIPopoverPresentationControllerDelegate>{
}

@property(nonatomic) NSString* currentFileName;
@property(nonatomic) CGRect selectedPoint;
@property(nonatomic) UINavigationBar* navigationBar;
@property(nonatomic, strong) UIScrollView *hudToolbar;
@property(nonatomic,strong) UIVisualEffectView *hudChrome;
@property(nonatomic,strong) UIButton *hudAdd;
@property(nonatomic,strong) UILabel *hudTitle;
@property(nonatomic,strong) UILabel *hudHint;
@property(nonatomic,strong) UIVisualEffectView *hudInspector;
@property(nonatomic,strong) UILabel *hudInspectorName, *hudSizeLabel, *hudOpacityLabel;
@property(nonatomic,strong) UISlider *hudSizeSlider, *hudOpacitySlider;
@property(nonatomic) BOOL hudInspectorOpen, hudLoadedExisting;
@property(nonatomic, strong) UIButton *hudUndo, *hudRedo, *hudSelection, *hudSnap, *hudPreview;
@property(nonatomic, strong) CAShapeLayer *hudGrid;
@property(nonatomic, strong) UIView *hudOutline;
@property(nonatomic, strong) NSDictionary *savedLayout;
@property(nonatomic) NSInteger previewMode;
@property(nonatomic,strong) UIView *hudCanvas;
@property(nonatomic,strong) UIImageView *hudScene;
@property(nonatomic,strong) UIVisualEffectView *studioSidebar,*studioActions;
@property(nonatomic,strong) UILabel *studioLayoutName,*studioEmpty;
@property(nonatomic,strong) UIStackView *studioInspectorStack,*studioLayoutPage,*studioProfilesPage,*studioVisualPage,*studioControlsPage,*studioLayoutTools,*studioLayoutSelection,*studioVisualSelection,*studioControlsSelection,*studioProfilesEmpty;
@property(nonatomic,strong) UIView *studioSelectedHeading,*studioVisualEmpty,*studioControlsEmpty;
@property(nonatomic,strong) UIVisualEffectView *studioTabChrome;
@property(nonatomic,strong) UISegmentedControl *studioTabs;
@property(nonatomic,strong) UIScrollView *studioInspectorScroll;
@property(nonatomic,strong) UILabel *studioPosition;
@property(nonatomic) NSInteger studioPage;
@property(nonatomic,strong) UIButton *studioClose,*studioDuplicate,*studioRemove,*studioEdit,*studioAppearance;
@property(nonatomic,strong) UISegmentedControl *studioFilter;
@property(nonatomic) BOOL studioWide;
@property(nonatomic) CGFloat studioScale;
@property(nonatomic) CGRect studioInspectorFrame;
@property(nonatomic) NSInteger studioVisibility;
@property(nonatomic,strong) CAShapeLayer *smartZonesLayer;
@property(nonatomic) BOOL smartShowZones;
@property(nonatomic,strong) UIView *smartZoneTouch;
@property(nonatomic) NSInteger smartZoneIndex;
@property(nonatomic) CGRect smartZoneStart;
@property(nonatomic) CGPoint smartZonePanStart;
@property(nonatomic) BOOL smartZoneResize;
@property(nonatomic,strong) UIButton *studioSmart;
@property(nonatomic,strong) UIView *studioViewport;
@property(nonatomic,strong) CAShapeLayer *studioSafeOutline,*studioScreenOutline;
@property(nonatomic,strong) UIButton *studioGridButton,*studioSnapButton,*studioSafeButton,*studioScopeButton,*studioZoomButton,*studioExpandButton;
@property(nonatomic,strong) UILabel *studioInspectorHeading;
@property(nonatomic) BOOL studioExpanded,studioGridVisible,studioSafeVisible;
@property(nonatomic) CGFloat studioZoom;
@property(nonatomic) CGPoint studioPan,studioPinchPrevious;
@property(nonatomic,weak) UIPinchGestureRecognizer *studioViewportPinch;
@property(nonatomic,weak) UIPanGestureRecognizer *studioViewportPan;
@property(nonatomic) CGRect studioViewportFrame,studioMoveStart;
@property(nonatomic) BOOL studioDragging;
@property(nonatomic,weak) UIPanGestureRecognizer *studioDragGesture;
@property(nonatomic,strong) UIButton *studioDrawerToggle,*studioModeEdit,*studioProfileContext,*studioProfileReset;
@property(nonatomic,strong) UIStackView *studioUniversalPanel;
@property(nonatomic,copy) NSString *studioUniversalSignature;
@property(nonatomic) unsigned studioModePreview;
@property(nonatomic) BOOL studioUniversalWide;
@property(nonatomic,weak) ControlDrawer *studioActiveDrawer;
@property(nonatomic,strong) UILabel *studioDrawerOwner;
@property(nonatomic,weak) ControlButton *hudQuickTarget;
@property(nonatomic,weak) UISlider *hudQuickSlider;
@property(nonatomic,strong) NSMutableDictionary *hudQuickBefore;
@property(nonatomic) CGRect studioLastGridBounds,studioLastGridControl,studioLastGridSafe;

@end

@implementation CustomControlsViewController
#define isInGame self.editingInGame

- (void)viewDidLoad
{
    [super viewDidLoad];
    [self.undoManager removeAllActions];
    self.view.backgroundColor = [UIColor colorWithWhite:0.04 alpha:0.38];
    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.tintColor=DragonGlassRed();
    isControlModifiable = YES;

    [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
    [self setNeedsUpdateOfHomeIndicatorAutoHidden];

    UIEdgeInsets insets = UIApplication.sharedApplication.windows.firstObject.safeAreaInsets;

    self.studioScale=1;
    self.studioZoom=1;
    self.studioGridVisible=YES;
    self.studioSafeVisible=YES;
    self.studioExpanded=isInGame;
    if (!isInGame) {
        UIImageView *backdrop=DragonBackdrop(@"DragonBackdrop");
        backdrop.frame=self.view.bounds;
        [self.view addSubview:backdrop];
    }
    UILabel *guideLabel = [[UILabel alloc] initWithFrame:self.view.frame];
    self.hudHint=guideLabel;
    guideLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    guideLabel.numberOfLines = 0;
    guideLabel.textAlignment = NSTextAlignmentCenter;
    guideLabel.textColor = UIColor.whiteColor;
    guideLabel.text = localize(@"dragon.hud.studio_hint", nil);
    guideLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    guideLabel.alpha=.55;
    guideLabel.userInteractionEnabled=NO;
    [self.view addSubview:guideLabel]; 

    // Keep the original full-screen coordinate system inside a scaled parent.
    // The preview transform never changes control sizes or dynamic expressions.
    self.studioViewport=[[UIView alloc] initWithFrame:self.view.bounds];
    self.studioViewport.clipsToBounds=YES;
    [self.view addSubview:self.studioViewport];
    self.hudCanvas=[[UIView alloc] initWithFrame:self.view.bounds];
    self.hudCanvas.backgroundColor=UIColor.clearColor;
    [self.studioViewport addSubview:self.hudCanvas];
    UIPanGestureRecognizer *viewportPan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(studioPanPreview:)];
    viewportPan.minimumNumberOfTouches=2;viewportPan.maximumNumberOfTouches=2;
    viewportPan.delegate=self;
    [self.studioViewport addGestureRecognizer:viewportPan];self.studioViewportPan=viewportPan;
    UIPinchGestureRecognizer *viewportPinch=[[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(studioPinchPreview:)];
    viewportPinch.delegate=self;
    [self.studioViewport addGestureRecognizer:viewportPinch];self.studioViewportPinch=viewportPinch;
    if (!isInGame) {
        self.hudScene=DragonBackdrop(@"DragonHomeSunset");
        if(!CGRectEqualToRect(self.hudScene.frame,self.hudCanvas.bounds))self.hudScene.frame=self.hudCanvas.bounds;
        [self.hudCanvas addSubview:self.hudScene];
        self.hudCanvas.clipsToBounds=YES;
    }
    self.ctrlView=[[ControlLayout alloc] initWithFrame:getSafeArea(self.view.frame)];
    self.ctrlView.dragonSnapMode=2;
    self.ctrlView.layer.borderColor=UIColor.labelColor.CGColor;
    [self.hudCanvas addSubview:self.ctrlView];

    // Prepare the navigation bar for safe area customization
    UINavigationItem *navigationItem = [[UINavigationItem alloc] init];
    UISegmentedControl *segmentedControl = [[UISegmentedControl alloc] initWithItems:@[@"None", @"Default", @"Custom"]];
    [segmentedControl addTarget:self action:@selector(changeSafeAreaSelection:) forControlEvents:UIControlEventValueChanged];
    [segmentedControl setEnabled:(insets.left+insets.right)>0 forSegmentAtIndex:1];
    [self loadSafeAreaSelectionFor:segmentedControl];
    navigationItem.titleView = segmentedControl;
    navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(actionMenuSafeAreaCancel)];
    navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(actionMenuSafeAreaDone)];
    self.navigationBar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, 44.0)];
    self.navigationBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.navigationBar.hidden = YES;
    self.navigationBar.items = @[navigationItem];
    self.navigationBar.translucent = YES;
    [self.view addSubview:self.navigationBar];

    CGFloat buttonScale = getPrefFloat(@"control.button_scale") / 100.0;

    self.resizeView = [[ControlHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
    self.resizeView.backgroundColor = [UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    self.resizeView.layer.cornerRadius = self.resizeView.frame.size.width / 2;
    self.resizeView.clipsToBounds = YES;
    self.resizeView.hidden = YES;
    [self.resizeView addGestureRecognizer:[[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onTouch:)]];
    [self.view addSubview:self.resizeView];

    UIPanGestureRecognizer *panGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panControlArea:)];
    panGesture.delegate = self;
    panGesture.maximumNumberOfTouches = 1;
    [self.ctrlView addGestureRecognizer:panGesture];

    UIPinchGestureRecognizer *pinchGesture = [[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(pinchControlArea:)];
    pinchGesture.delegate = self;
    [self.ctrlView addGestureRecognizer:pinchGesture];

    UILongPressGestureRecognizer *longpressGesture = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(showControlPopover:)];
    longpressGesture.minimumPressDuration = 0.5;
    [self.ctrlView addGestureRecognizer:longpressGesture];
    NSString *fileName = self.getDefaultCtrl();
    self.currentFileName = [fileName stringByDeletingPathExtension];
    if (![self loadControlFile:fileName]) {
        self.currentFileName = @"Dragon HUD";
        [self.ctrlView loadControlLayout:[@{@"version":@8, @"scaledAt":@(getPrefFloat(@"control.button_scale")),
            @"mControlDataList":[NSMutableArray new], @"mDrawerDataList":[NSMutableArray new],
            @"mJoystickDataList":[NSMutableArray new]} mutableCopy]];
    }
    self.savedLayout = DragonHUDCopy(self.ctrlView.layoutDictionary);
    [self buildHUDToolbar];
    for (NSString *name in @[NSUndoManagerDidUndoChangeNotification,NSUndoManagerDidRedoChangeNotification,NSUndoManagerDidCloseUndoGroupNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(hudUndoChanged:) name:name object:self.undoManager];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    isControlModifiable = YES;
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self refreshHUDToolbar];
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (self.isBeingDismissed) {
        if(self.hudQuickSlider)[self hudQuickPropertyEnd:self.hudQuickSlider];
        isControlModifiable = NO;
        if (isInGame && self.onGameEditorDismiss) {
            void (^reload)(void)=self.onGameEditorDismiss;
            self.onGameEditorDismiss=nil;
            reload();
        }
    }
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)hudUndoChanged:(NSNotification *)note { [self refreshHUDToolbar]; }
- (void)attachHUDGestures:(ControlButton *)button {
    [button addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(showControlPopover:)]];
    UIPanGestureRecognizer *drag=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onTouch:)];
    drag.maximumNumberOfTouches=1;
    [button addGestureRecognizer:drag];
}
- (UIButton *)hudTool:(NSString *)key icon:(NSString *)icon action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    UIColor *gold = [UIColor colorWithWhite:.94 alpha:1];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = [UIButtonConfiguration tintedButtonConfiguration];
        config.title = localize(key,nil);
        config.image = [UIImage systemImageNamed:icon];
        config.imagePadding = 5;
        config.contentInsets = NSDirectionalEdgeInsetsMake(8,10,8,10);
        config.baseForegroundColor = gold;
        config.background.backgroundColor=[UIColor colorWithWhite:1 alpha:.085];
        config.background.strokeColor=[UIColor colorWithWhite:1 alpha:.16];
        config.background.strokeWidth=.65;
        config.cornerStyle=UIButtonConfigurationCornerStyleMedium;
        button.configuration = config;
    } else {
        [button setTitle:localize(key,nil) forState:UIControlStateNormal];
        [button setImage:[UIImage systemImageNamed:icon] forState:UIControlStateNormal];
        button.tintColor = gold;
        button.contentEdgeInsets = UIEdgeInsetsMake(5,10,5,10);
    }
    [button addTarget:self action:action forControlEvents:UIControlEventPrimaryActionTriggered];
    return button;
}
- (UIButton *)hudIconTool:(NSString *)key icon:(NSString *)icon action:(SEL)action {
    UIButton *button=[self hudTool:key icon:icon action:action];
    button.accessibilityLabel=localize(key,nil);
    if (@available(iOS 15.0,*)) {
        UIButtonConfiguration *config=button.configuration;
        config.title=nil;
        config.imagePadding=0;
        config.contentInsets=NSDirectionalEdgeInsetsMake(5,5,5,5);
        button.configuration=config;
    } else {
        [button setTitle:nil forState:UIControlStateNormal];
        button.contentEdgeInsets=UIEdgeInsetsMake(5,5,5,5);
    }
    [button.widthAnchor constraintEqualToConstant:40].active=YES;
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:40].active=YES;
    return button;
}
- (void)hudSetTitle:(NSString *)title forButton:(UIButton *)button {
    if (!button) return;
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = button.configuration;
        if (![config.title isEqualToString:title]) { config.title = title; button.configuration = config; }
    } else if (![button.currentTitle isEqualToString:title]) {
        [button setTitle:title forState:UIControlStateNormal];
    }
}
- (void)buildHUDToolbar {
    self.hudGrid = [CAShapeLayer layer];
    self.hudGrid.strokeColor = [UIColor colorWithWhite:1 alpha:.2].CGColor;
    self.hudGrid.lineWidth = .5;
    self.hudGrid.hidden = YES;
    [self.hudCanvas.layer insertSublayer:self.hudGrid above:self.ctrlView.layer];
    self.studioScreenOutline=[CAShapeLayer layer];
    self.studioScreenOutline.fillColor=UIColor.clearColor.CGColor;
    self.studioScreenOutline.strokeColor=[UIColor colorWithWhite:1 alpha:.65].CGColor;
    self.studioScreenOutline.lineWidth=1;
    [self.hudCanvas.layer addSublayer:self.studioScreenOutline];
    self.studioSafeOutline=[CAShapeLayer layer];
    self.studioSafeOutline.fillColor=UIColor.clearColor.CGColor;
    self.studioSafeOutline.strokeColor=[UIColor colorWithRed:1 green:.82 blue:.49 alpha:1].CGColor;
    self.studioSafeOutline.lineWidth=1.5;
    self.studioSafeOutline.lineDashPattern=@[@6,@4];
    [self.hudCanvas.layer addSublayer:self.studioSafeOutline];
    self.hudOutline = [UIView new];
    self.hudOutline.userInteractionEnabled = NO;
    self.hudOutline.layer.borderWidth = 2;
    self.hudOutline.layer.borderColor = [UIColor colorWithRed:1 green:.67 blue:.28 alpha:1].CGColor;
    self.hudOutline.hidden = YES;
    [self.view insertSubview:self.hudOutline belowSubview:self.resizeView];
    self.hudUndo = [self hudIconTool:@"dragon.hud.undo" icon:@"arrow.uturn.backward" action:@selector(hudUndoAction)];
    self.hudRedo = [self hudIconTool:@"dragon.hud.redo" icon:@"arrow.uturn.forward" action:@selector(hudRedoAction)];
    self.hudSelection = [self hudIconTool:@"dragon.hud.properties" icon:@"slider.horizontal.3" action:@selector(hudInspectorAction)];
    self.hudSnap = [self hudTool:@"dragon.hud.snap_auto" icon:@"grid" action:@selector(hudSnapAction:)];
    self.hudPreview = [self hudTool:@"dragon.studio.test" icon:@"play.fill" action:@selector(hudPreviewAction:)];
    self.hudAdd=[self hudIconTool:@"dragon.hud.add" icon:@"plus" action:@selector(hudAddActions:)];
    self.hudTitle=[UILabel new];
    self.hudTitle.text=@"HUD Studio";
    self.hudTitle.textColor=UIColor.whiteColor;
    self.hudTitle.font=[UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    self.hudTitle.accessibilityTraits=UIAccessibilityTraitHeader;
    self.hudTitle.adjustsFontSizeToFitWidth=YES;
    self.hudTitle.minimumScaleFactor=.70;
    self.hudTitle.lineBreakMode=NSLineBreakByTruncatingTail;
    [self.hudTitle setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [self.hudTitle setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIButton *more=[self hudIconTool:@"dragon.hud.more" icon:@"ellipsis" action:@selector(hudMoreActions:)];
    UIButton *save=[self hudTool:@"dragon.hud.apply" icon:@"checkmark" action:@selector(hudApplyAction)];
    if (@available(iOS 15.0,*)) {
        UIButtonConfiguration *config=[UIButtonConfiguration filledButtonConfiguration];
        config.title=localize(@"dragon.hud.apply",nil);
        config.image=[UIImage systemImageNamed:@"checkmark"];
        config.imagePadding=5;
        config.baseBackgroundColor=DragonGlassRed();
        config.baseForegroundColor=UIColor.whiteColor;
        config.cornerStyle=UIButtonConfigurationCornerStyleCapsule;
        save.configuration=config;
    }
    UIStackView *bar=[[UIStackView alloc] initWithArrangedSubviews:@[
        [self hudIconTool:@"dragon.hud.exit" icon:@"chevron.left" action:@selector(actionMenuExit)],
        self.hudTitle,self.hudUndo,self.hudRedo,self.hudSelection,self.hudPreview,more,save
    ]];
    bar.axis=UILayoutConstraintAxisHorizontal;
    bar.alignment=UIStackViewAlignmentCenter;
    bar.spacing=5;
    bar.translatesAutoresizingMaskIntoConstraints=NO;
    self.hudChrome=DragonStudioGlass(24);
    self.hudChrome.translatesAutoresizingMaskIntoConstraints=NO;
    [self.view addSubview:self.hudChrome];
    self.hudToolbar=[UIScrollView new];
    self.hudToolbar.translatesAutoresizingMaskIntoConstraints=NO;
    self.hudToolbar.showsHorizontalScrollIndicator=NO;
    self.hudToolbar.scrollEnabled=YES;
    self.hudToolbar.backgroundColor=UIColor.clearColor;
    [self.hudChrome.contentView addSubview:self.hudToolbar];
    [self.hudToolbar addSubview:bar];
    UILayoutGuide *safe=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.hudChrome.topAnchor constraintEqualToAnchor:safe.topAnchor constant:4],
        [self.hudChrome.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],
        [self.hudChrome.widthAnchor constraintEqualToAnchor:safe.widthAnchor constant:-12],
        [self.hudChrome.heightAnchor constraintEqualToConstant:48],
        [self.hudToolbar.leadingAnchor constraintEqualToAnchor:self.hudChrome.contentView.leadingAnchor constant:5],
        [self.hudToolbar.trailingAnchor constraintEqualToAnchor:self.hudChrome.contentView.trailingAnchor constant:-5],
        [self.hudToolbar.topAnchor constraintEqualToAnchor:self.hudChrome.contentView.topAnchor],
        [self.hudToolbar.bottomAnchor constraintEqualToAnchor:self.hudChrome.contentView.bottomAnchor],
        [bar.leadingAnchor constraintEqualToAnchor:self.hudToolbar.contentLayoutGuide.leadingAnchor constant:4],
        [bar.trailingAnchor constraintEqualToAnchor:self.hudToolbar.contentLayoutGuide.trailingAnchor constant:-4],
        [bar.topAnchor constraintEqualToAnchor:self.hudToolbar.contentLayoutGuide.topAnchor],
        [bar.bottomAnchor constraintEqualToAnchor:self.hudToolbar.contentLayoutGuide.bottomAnchor],
        [bar.heightAnchor constraintEqualToAnchor:self.hudToolbar.frameLayoutGuide.heightAnchor],
        [bar.widthAnchor constraintGreaterThanOrEqualToAnchor:self.hudToolbar.frameLayoutGuide.widthAnchor constant:-8]
    ]];
    [self buildHUDInspector];
    self.smartZonesLayer=[CAShapeLayer layer];
    self.smartZonesLayer.fillColor=[UIColor colorWithRed:1 green:.30 blue:.22 alpha:.14].CGColor;
    self.smartZonesLayer.strokeColor=[UIColor colorWithRed:1 green:.66 blue:.51 alpha:.85].CGColor;
    self.smartZonesLayer.lineWidth=1.5;
    self.smartZonesLayer.lineDashPattern=@[@6,@4];
    self.smartZonesLayer.hidden=YES;
    [self.hudCanvas.layer insertSublayer:self.smartZonesLayer above:self.hudGrid];
    self.smartZoneTouch=[[UIView alloc] initWithFrame:self.ctrlView.frame];
    self.smartZoneTouch.backgroundColor=UIColor.clearColor;
    self.smartZoneTouch.hidden=YES;
    self.smartZoneIndex=-1;
    UIPanGestureRecognizer *zonePan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(studioZonePan:)];
    zonePan.maximumNumberOfTouches=1;
    [self.smartZoneTouch addGestureRecognizer:zonePan];
    [self.hudCanvas addSubview:self.smartZoneTouch];
    [self buildStudioWorkspace];
    [self buildStudioTabs];
    [self refreshHUDToolbar];
}
- (UILabel *)hudInspectorLabel:(NSString *)title {
    UILabel *label=[UILabel new];
    label.text=title;
    label.font=[UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    label.textColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    label.numberOfLines=1;
    label.adjustsFontSizeToFitWidth=YES;
    return label;
}
- (UIStackView *)studioPageStack:(NSArray<UIView *> *)views {
    UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:views];stack.axis=UILayoutConstraintAxisVertical;stack.spacing=9;return stack;
}
- (UIStackView *)studioSection:(NSString *)key views:(NSArray<UIView *> *)views {
    UILabel *title=[self hudInspectorLabel:localize(key,nil)];title.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];title.numberOfLines=2;
    UIStackView *stack=[self studioPageStack:[@[title] arrayByAddingObjectsFromArray:views]];
    stack.layoutMarginsRelativeArrangement=YES;stack.layoutMargins=UIEdgeInsetsMake(10,10,10,10);
    stack.backgroundColor=[UIColor colorWithWhite:1 alpha:.035];stack.layer.cornerRadius=12;stack.layer.borderWidth=.5;stack.layer.borderColor=[UIColor colorWithWhite:1 alpha:.10].CGColor;
    return stack;
}
- (UILabel *)studioHint:(NSString *)key {
    UILabel *label=[self hudInspectorLabel:localize(key,nil)];label.textColor=[UIColor colorWithWhite:.73 alpha:1];label.font=[UIFont systemFontOfSize:12];label.numberOfLines=0;label.adjustsFontSizeToFitWidth=NO;return label;
}
- (void)buildHUDInspector {
    self.hudInspector=DragonStudioGlass(19);
    self.hudInspector.hidden=YES;
    self.hudInspectorName=[self hudInspectorLabel:localize(@"dragon.hud.properties",nil)];
    self.hudInspectorName.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];self.hudInspectorName.textColor=UIColor.whiteColor;
    self.hudSizeLabel=[self hudInspectorLabel:@""];
    self.hudOpacityLabel=[self hudInspectorLabel:@""];
    self.hudSizeSlider=[UISlider new];
    self.hudSizeSlider.minimumValue=16;
    self.hudSizeSlider.maximumValue=180;
    self.hudOpacitySlider=[UISlider new];
    self.hudOpacitySlider.minimumValue=0;
    self.hudOpacitySlider.maximumValue=100;
    for (UISlider *slider in @[self.hudSizeSlider,self.hudOpacitySlider]) {
        slider.tintColor=DragonGlassRed();
        slider.continuous=YES;
        [slider addTarget:self action:@selector(hudQuickPropertyBegin:) forControlEvents:UIControlEventTouchDown];
        [slider addTarget:self action:@selector(hudQuickPropertyChanged:) forControlEvents:UIControlEventValueChanged];
        [slider addTarget:self action:@selector(hudQuickPropertyEnd:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
        [slider.heightAnchor constraintEqualToConstant:34].active=YES;
    }
    UIButton *close=[self hudIconTool:@"dragon.hud.close" icon:@"xmark" action:@selector(hudInspectorAction)];
    self.studioClose=close;
    UIStackView *heading=[[UIStackView alloc] initWithArrangedSubviews:@[self.hudInspectorName,close]];
    heading.alignment=UIStackViewAlignmentCenter;
    [self.hudInspectorName setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIButton *advanced=[self hudTool:@"dragon.hud.keys" icon:@"keyboard" action:@selector(studioMapKeys)];
    UIButton *actions=[self hudIconTool:@"dragon.hud.more" icon:@"ellipsis" action:@selector(hudSelectedActions:)];
    UIStackView *bottom=[[UIStackView alloc] initWithArrangedSubviews:@[advanced,actions]];
    bottom.axis=UILayoutConstraintAxisHorizontal;
    bottom.distribution=UIStackViewDistributionFill;
    bottom.spacing=4;
    self.studioInspectorHeading=[self hudInspectorLabel:localize(@"dragon.hud.properties",nil)];
    self.studioInspectorHeading.font=[UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    UIStackView *propertiesActions=[[UIStackView alloc] initWithArrangedSubviews:@[
        [self hudIconTool:@"dragon.hud.style_short" icon:@"paintpalette" action:@selector(studioAppearanceActions:)],
        [self hudIconTool:@"dragon.hud.duplicate" icon:@"square.on.square" action:@selector(actionMenuBtnCopy)],
        [self hudIconTool:@"Remove" icon:@"trash" action:@selector(studioConfirmRemove:)]
    ]];
    propertiesActions.axis=UILayoutConstraintAxisHorizontal;propertiesActions.spacing=4;
    propertiesActions.distribution=UIStackViewDistributionEqualSpacing;
    self.studioDrawerOwner=[self hudInspectorLabel:@""];
    self.studioDrawerOwner.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    self.studioDrawerOwner.numberOfLines=1;
    self.studioDrawerOwner.lineBreakMode=NSLineBreakByTruncatingTail;
    self.studioDrawerOwner.hidden=YES;
    self.studioDrawerToggle=[self hudTool:@"dragon.studio.drawer_open" icon:@"folder" action:@selector(studioToggleSelectedDrawer)];
    self.studioDrawerToggle.hidden=YES;
    self.studioModeEdit=[self hudTool:@"dragon.smart.manage_modes" icon:@"square.stack" action:@selector(studioModeInspector:)];
    self.studioModeEdit.hidden=YES;
    self.studioProfileContext=[self hudTool:@"dragon.smart.control_context" icon:@"eye" action:@selector(studioProfileContextActions:)];
    self.studioProfileReset=[self hudTool:@"dragon.smart.reset_position" icon:@"arrow.uturn.backward" action:@selector(studioResetProfilePosition:)];
    self.studioProfileContext.hidden=self.studioProfileReset.hidden=YES;
    self.studioUniversalPanel=[UIStackView new];self.studioUniversalPanel.axis=UILayoutConstraintAxisVertical;self.studioUniversalPanel.spacing=8;self.studioUniversalPanel.hidden=YES;
    self.studioSelectedHeading=heading;
    self.studioPosition=[self hudInspectorLabel:@""];self.studioPosition.numberOfLines=2;
    self.studioLayoutTools=[self studioSection:@"dragon.studio.canvas_tools" views:@[]];
    self.studioLayoutSelection=[self studioSection:@"dragon.studio.position" views:@[self.studioPosition,self.studioDrawerOwner,self.studioDrawerToggle,self.studioProfileReset,[self studioHint:@"dragon.studio.move_hint"]]];
    self.studioLayoutPage=[self studioPageStack:@[self.studioLayoutSelection,self.studioLayoutTools,[self studioSection:@"dragon.studio.files" views:@[[self hudTool:@"dragon.hud.layouts" icon:@"square.stack" action:@selector(hudLayoutActions:)],[self hudTool:@"dragon.hud.export" icon:@"square.and.arrow.up" action:@selector(hudExport:)]]]]];
    self.studioProfilesEmpty=[self studioSection:@"dragon.smart.title" views:@[[self studioHint:@"dragon.studio.profiles_hint"],[self hudTool:@"dragon.smart.manage_modes" icon:@"square.stack" action:@selector(studioOpenProfiles:)]]];
    self.studioProfilesPage=[self studioPageStack:@[self.studioProfilesEmpty,self.studioUniversalPanel,[self hudTool:@"dragon.studio.profile_settings" icon:@"gearshape" action:@selector(studioSmartActions:)]]];
    self.studioVisualSelection=[self studioPageStack:@[[self studioSection:@"dragon.studio.dimensions" views:@[self.hudSizeLabel,self.hudSizeSlider]],[self studioSection:@"dragon.hud.appearance" views:@[self.hudOpacityLabel,self.hudOpacitySlider,[self hudTool:@"dragon.studio.style_shape" icon:@"paintpalette" action:@selector(studioAppearanceActions:)],[self hudTool:@"dragon.studio.advanced_style" icon:@"slider.horizontal.3" action:@selector(actionMenuBtnEdit)]]]]];
    self.studioVisualEmpty=[self studioHint:@"dragon.hud.select_hint"];
    self.studioVisualPage=[self studioPageStack:@[self.studioVisualEmpty,self.studioVisualSelection]];
    self.studioControlsSelection=[self studioPageStack:@[[self studioSection:@"dragon.studio.binding" views:@[bottom,[self hudTool:@"dragon.studio.control_settings" icon:@"slider.horizontal.3" action:@selector(actionMenuBtnEdit)]]],[self studioSection:@"dragon.studio.visibility" views:@[self.studioModeEdit,self.studioProfileContext,[self hudTool:@"dragon.studio.base_visibility" icon:@"eye" action:@selector(actionMenuBtnEdit)]]],[self studioSection:@"dragon.studio.quick_actions" views:@[propertiesActions]]]];
    self.studioControlsEmpty=[self studioHint:@"dragon.hud.select_hint"];
    self.studioControlsPage=[self studioPageStack:@[[self studioSection:@"dragon.studio.library" views:@[[self hudTool:@"dragon.studio.search_controls" icon:@"magnifyingglass" action:@selector(studioListControls:)],[self hudTool:@"dragon.hud.add" icon:@"plus" action:@selector(hudAddActions:)]]],self.studioControlsEmpty,self.studioControlsSelection]];
    UIStackView *stack=[self studioPageStack:@[self.studioInspectorHeading,heading,self.studioLayoutPage,self.studioProfilesPage,self.studioVisualPage,self.studioControlsPage]];
    stack.spacing=11;stack.translatesAutoresizingMaskIntoConstraints=NO;
    self.studioProfilesPage.hidden=self.studioVisualPage.hidden=self.studioControlsPage.hidden=YES;
    self.studioInspectorStack=stack;
    UIScrollView *scroll=[UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints=NO;
    scroll.showsVerticalScrollIndicator=YES;self.studioInspectorScroll=scroll;
    [self.hudInspector.contentView addSubview:scroll];
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.hudInspector.contentView.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.hudInspector.contentView.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.hudInspector.contentView.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.hudInspector.contentView.bottomAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:6],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:10],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-10],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-6],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-20]
    ]];
    self.studioEmpty=[self hudInspectorLabel:localize(@"dragon.hud.select_hint",nil)];
    self.studioEmpty.hidden=YES;self.studioEmpty.numberOfLines=0;
    self.studioEmpty.textAlignment=NSTextAlignmentCenter;
    self.studioEmpty.translatesAutoresizingMaskIntoConstraints=NO;
    [self.hudInspector.contentView addSubview:self.studioEmpty];
    [NSLayoutConstraint activateConstraints:@[
        [self.studioEmpty.leadingAnchor constraintEqualToAnchor:self.hudInspector.contentView.leadingAnchor constant:12],
        [self.studioEmpty.trailingAnchor constraintEqualToAnchor:self.hudInspector.contentView.trailingAnchor constant:-12],
        [self.studioEmpty.centerYAnchor constraintEqualToAnchor:self.hudInspector.contentView.centerYAnchor]
    ]];
    [self.view addSubview:self.hudInspector];
}

- (UIButton *)studioSidebarTool:(NSString *)key icon:(NSString *)icon action:(SEL)action {
    UIButton *button=[self hudTool:key icon:icon action:action];
    button.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeading;
    if (@available(iOS 15.0,*)) {
        UIButtonConfiguration *config=button.configuration;
        config.contentInsets=NSDirectionalEdgeInsetsMake(5,7,5,5);
        config.imagePlacement=NSDirectionalRectEdgeTop;
        config.imagePadding=2;
        config.titleTextAttributesTransformer=^NSDictionary *(NSDictionary *incoming) {
            NSMutableDictionary *attributes=[incoming mutableCopy];
            attributes[NSFontAttributeName]=[UIFont systemFontOfSize:9 weight:UIFontWeightMedium];
            return attributes;
        };
        button.configuration=config;
    }
    [button.heightAnchor constraintEqualToConstant:41].active=YES;
    return button;
}
- (void)buildStudioWorkspace {
    self.studioSidebar=DragonMaterialPanel();
    self.studioSidebar.hidden=YES;
    self.studioLayoutName=[self hudInspectorLabel:@""];
    self.studioLayoutName.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    self.studioLayoutName.textAlignment=NSTextAlignmentCenter;
    UIButton *library=[self studioSidebarTool:@"dragon.hud.controls" icon:@"gamecontroller" action:@selector(studioListControls:)];
    if (@available(iOS 15.0,*)) {
        UIButtonConfiguration *c=library.configuration; c.baseBackgroundColor=DragonGlassRed(); c.baseForegroundColor=UIColor.whiteColor; library.configuration=c;
    }
    self.studioAppearance=[self studioSidebarTool:@"dragon.hud.style_short" icon:@"paintpalette" action:@selector(studioAppearanceActions:)];
    self.studioSmart=[self studioSidebarTool:@"dragon.smart.title" icon:@"sparkles" action:@selector(studioSmartActions:)];
    UIStackView *side=[[UIStackView alloc] initWithArrangedSubviews:@[
        self.studioLayoutName,library,
        [self studioSidebarTool:@"dragon.hud.add" icon:@"plus" action:@selector(hudAddActions:)],
        [self studioSidebarTool:@"dragon.hud.layouts" icon:@"square.stack" action:@selector(hudLayoutActions:)],
        self.studioAppearance,
        [self studioSidebarTool:@"dragon.hud.keys" icon:@"keyboard" action:@selector(studioMapKeys)],
        self.studioSmart
    ]];
    side.axis=UILayoutConstraintAxisVertical; side.spacing=4;
    side.translatesAutoresizingMaskIntoConstraints=NO;
    UIScrollView *scroll=[UIScrollView new]; scroll.translatesAutoresizingMaskIntoConstraints=NO;
    [self.studioSidebar.contentView addSubview:scroll]; [scroll addSubview:side];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.studioSidebar.contentView.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.studioSidebar.contentView.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.studioSidebar.contentView.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.studioSidebar.contentView.trailingAnchor],
        [side.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:7],
        [side.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-7],
        [side.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:5],
        [side.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-5],
        [side.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-10]
    ]];
    [self.view addSubview:self.studioSidebar];
    self.studioActions=DragonStudioGlass(21);
    self.studioActions.hidden=YES;
    self.studioFilter=[[UISegmentedControl alloc] initWithItems:@[
        localize(@"dragon.hud.all",nil),localize(@"dragon.hud.game",nil),localize(@"dragon.hud.menu",nil)]];
    self.studioFilter.selectedSegmentIndex=0;
    [self.studioFilter addTarget:self action:@selector(studioFilterChanged:) forControlEvents:UIControlEventValueChanged];
    self.studioEdit=[self hudIconTool:@"Edit" icon:@"pencil" action:@selector(actionMenuBtnEdit)];
    self.studioDuplicate=[self hudIconTool:@"dragon.hud.duplicate" icon:@"square.on.square" action:@selector(actionMenuBtnCopy)];
    self.studioRemove=[self hudIconTool:@"Remove" icon:@"trash" action:@selector(studioConfirmRemove:)];
    self.studioGridButton=[self hudTool:@"dragon.hud.grid" icon:@"grid" action:@selector(studioGridAction)];
    self.studioSnapButton=[self hudTool:@"dragon.refined.snap_short" icon:@"point.topleft.down.to.point.bottomright.curvepath" action:@selector(studioToggleSnap)];
    self.studioSafeButton=[self hudTool:@"dragon.refined.bounds_short" icon:@"shield" action:@selector(studioToggleSafe)];
    self.studioSnapButton.accessibilityLabel=localize(@"dragon.refined.snap",nil);
    self.studioSafeButton.accessibilityLabel=localize(@"dragon.refined.safe_outline",nil);
    self.studioScopeButton=[self hudTool:@"dragon.refined.scope_safe" icon:@"rectangle" action:@selector(studioToggleScope)];
    self.studioZoomButton=[self hudTool:@"dragon.refined.zoom" icon:@"magnifyingglass" action:@selector(studioZoomAction)];
    self.studioExpandButton=[self hudIconTool:@"dragon.refined.expand" icon:@"arrow.up.left.and.arrow.down.right" action:@selector(studioExpandAction)];
    for(UIButton *b in @[self.studioGridButton,self.studioSnapButton,self.studioSafeButton,self.studioScopeButton,self.studioZoomButton]){
        if(@available(iOS 15.0,*)){
            UIButtonConfiguration *c=b.configuration;
            c.contentInsets=NSDirectionalEdgeInsetsMake(5,5,5,5);c.imagePadding=3;
            c.titleTextAttributesTransformer=^NSDictionary *(NSDictionary *incoming){
                NSMutableDictionary *attributes=[incoming mutableCopy];
                attributes[NSFontAttributeName]=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];return attributes;
            };
            b.configuration=c;
        }
    }
    for(UIButton *b in @[self.studioGridButton,self.studioSnapButton,self.studioSafeButton,self.studioScopeButton])[self.studioLayoutTools addArrangedSubview:b];
    [self.studioLayoutTools addArrangedSubview:[self hudTool:@"dragon.hud.safe" icon:@"rectangle.dashed" action:@selector(actionMenuSafeArea)]];
    UIStackView *tools=[[UIStackView alloc] initWithArrangedSubviews:@[self.studioFilter,self.hudAdd,self.studioZoomButton,self.studioExpandButton]];
    tools.axis=UILayoutConstraintAxisHorizontal; tools.spacing=8; tools.alignment=UIStackViewAlignmentCenter;
    tools.translatesAutoresizingMaskIntoConstraints=NO;
    [self.studioFilter setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [self.studioActions.contentView addSubview:tools];
    [NSLayoutConstraint activateConstraints:@[
        [tools.leadingAnchor constraintEqualToAnchor:self.studioActions.contentView.leadingAnchor constant:4],
        [tools.trailingAnchor constraintEqualToAnchor:self.studioActions.contentView.trailingAnchor constant:-4],
        [tools.topAnchor constraintEqualToAnchor:self.studioActions.contentView.topAnchor],
        [tools.bottomAnchor constraintEqualToAnchor:self.studioActions.contentView.bottomAnchor]
    ]];
    [self.view addSubview:self.studioActions];
}
- (void)buildStudioTabs {
    self.studioTabChrome=DragonStudioGlass(13);
    self.studioTabs=[[UISegmentedControl alloc] initWithItems:@[localize(@"dragon.studio.tab_layout",nil),localize(@"dragon.studio.tab_profiles",nil),localize(@"dragon.studio.tab_visual",nil),localize(@"dragon.studio.tab_controls",nil)]];
    self.studioTabs.selectedSegmentIndex=0;self.studioTabs.selectedSegmentTintColor=DragonGlassRed();
    [self.studioTabs setTitleTextAttributes:@{NSForegroundColorAttributeName:UIColor.whiteColor,NSFontAttributeName:[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]} forState:UIControlStateSelected];
    [self.studioTabs setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor colorWithWhite:.82 alpha:1],NSFontAttributeName:[UIFont systemFontOfSize:13 weight:UIFontWeightMedium]} forState:UIControlStateNormal];
    self.studioTabs.translatesAutoresizingMaskIntoConstraints=NO;
    [self.studioTabs addTarget:self action:@selector(studioTabChanged:) forControlEvents:UIControlEventValueChanged];
    [self.studioTabChrome.contentView addSubview:self.studioTabs];[self.view addSubview:self.studioTabChrome];
    [NSLayoutConstraint activateConstraints:@[
        [self.studioTabs.leadingAnchor constraintEqualToAnchor:self.studioTabChrome.contentView.leadingAnchor constant:4],
        [self.studioTabs.trailingAnchor constraintEqualToAnchor:self.studioTabChrome.contentView.trailingAnchor constant:-4],
        [self.studioTabs.topAnchor constraintEqualToAnchor:self.studioTabChrome.contentView.topAnchor constant:3],
        [self.studioTabs.bottomAnchor constraintEqualToAnchor:self.studioTabChrome.contentView.bottomAnchor constant:-3]]];
}
- (void)studioSetPage:(NSInteger)page {
    if(page<0||page>3)return;
    if(self.studioPage!=page){self.studioPage=page;[self.studioInspectorScroll setContentOffset:CGPointZero animated:NO];}
    self.studioTabs.selectedSegmentIndex=page;
}
- (void)studioOpenProfiles:(UIButton *)source {
    if(DragonSmartEnabled(self.ctrlView.layoutDictionary))[self studioManageModes:source];
    else [self studioSmartActions:source];
}
- (void)studioTabChanged:(UISegmentedControl *)sender {
    if(self.previewMode||!self.navigationBar.hidden)return;
    [self studioSetPage:sender.selectedSegmentIndex];self.studioExpanded=NO;self.hudInspectorOpen=YES;
    if(self.studioPage==1&&DragonSmartEnabled(self.ctrlView.layoutDictionary)){
        for(ControlButton *button in self.ctrlView.dragonControlButtons)if([button.properties[@"dragonModeSelector"] boolValue]){
            if(![self studioContextVisible:button]){self.studioVisibility=0;self.studioFilter.selectedSegmentIndex=0;}
            self.resizeView.target=button;break;
        }
    }
    [self layoutStudioWorkspace];[self refreshHUDToolbar];
}
- (void)layoutStudioWorkspace {
    CGRect bounds=self.view.bounds;
    CGRect safe=UIEdgeInsetsInsetRect(bounds,self.view.safeAreaInsets);
    BOOL editing=self.navigationBar.hidden;
    BOOL landscape=safe.size.width>=560&&safe.size.width>safe.size.height&&safe.size.height>=230;
    self.studioWide=editing&&!self.previewMode&&landscape&&!self.studioExpanded;
    self.studioSidebar.hidden=YES;
    self.studioActions.hidden=!editing||self.previewMode;
    self.studioTabChrome.hidden=!editing||self.previewMode;
    self.studioFilter.hidden=NO;
    CGRect viewport=bounds;
    self.studioScale=1;
    if(editing){
        CGFloat top=CGRectGetMinY(safe)+(self.previewMode?58:94),bottom=CGRectGetMaxY(safe)-(self.previewMode?6:54);
        self.studioTabChrome.frame=CGRectMake(CGRectGetMinX(safe)+6,CGRectGetMinY(safe)+56,MAX(1,safe.size.width-12),32);
        self.studioActions.frame=CGRectMake(CGRectGetMinX(safe)+6,CGRectGetMaxY(safe)-48,MAX(1,safe.size.width-12),44);
        if(self.studioWide){
            CGFloat panelW=DragonStudioInspectorWidth(safe.size.width,self.studioPage==1);
            self.studioInspectorFrame=CGRectMake(CGRectGetMaxX(safe)-panelW-6,top,panelW,MAX(1,bottom-top));
            if(!isInGame)viewport=CGRectMake(CGRectGetMinX(safe)+5,top,MAX(1,CGRectGetMinX(self.studioInspectorFrame)-CGRectGetMinX(safe)-13),MAX(1,bottom-top));
        }else if(!isInGame) {
            // Expanded mode keeps the entire device aspect ratio and exposes every edge.
            viewport=CGRectMake(4,top,MAX(1,bounds.size.width-8),MAX(1,bottom-top));
        }
    }
    self.studioViewportFrame=viewport;
    if(!CGRectEqualToRect(self.studioViewport.frame,viewport))self.studioViewport.frame=viewport;
    CGRect logicalBounds=CGRectMake(0,0,bounds.size.width,bounds.size.height);
    if(!CGRectEqualToRect(self.hudCanvas.bounds,logicalBounds))self.hudCanvas.bounds=logicalBounds;
    CGFloat fit=editing?MIN(1,MIN(viewport.size.width/MAX(1,bounds.size.width),viewport.size.height/MAX(1,bounds.size.height))):1;
    // In-game default matches the live world; zoom is explicitly a positioning aid.
    CGFloat zoom=editing?MAX(1,self.studioZoom):1;
    self.studioScale=fit*zoom;
    CGFloat maxX=MAX(0,(bounds.size.width*self.studioScale-viewport.size.width)/2);
    CGFloat maxY=MAX(0,(bounds.size.height*self.studioScale-viewport.size.height)/2);
    self.studioPan=CGPointMake(MAX(-maxX,MIN(maxX,self.studioPan.x)),MAX(-maxY,MIN(maxY,self.studioPan.y)));
    CGPoint center=CGPointMake(CGRectGetMidX(self.studioViewport.bounds)+(editing?self.studioPan.x:0),CGRectGetMidY(self.studioViewport.bounds)+(editing?self.studioPan.y:0));
    if(!CGPointEqualToPoint(self.hudCanvas.center,center))self.hudCanvas.center=center;
    CGAffineTransform transform=CGAffineTransformMakeScale(self.studioScale,self.studioScale);
    if(!CGAffineTransformEqualToTransform(self.hudCanvas.transform,transform))self.hudCanvas.transform=transform;
    self.hudCanvas.layer.cornerRadius=editing&&!isInGame?10/self.studioScale:0;
    self.hudCanvas.clipsToBounds=YES;
    if(!CGRectEqualToRect(self.hudScene.frame,self.hudCanvas.bounds))self.hudScene.frame=self.hudCanvas.bounds;
    if(editing){
        CGRect logical=[self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue]?bounds:getSafeArea(self.view.frame);
        if(!CGRectEqualToRect(self.ctrlView.frame,logical))self.ctrlView.frame=logical;
    }
    [self updateHUDGrid];
}
- (void)studioExpandAction {
    self.studioExpanded=!self.studioExpanded;
    self.hudInspectorOpen=NO;self.studioZoom=1;self.studioPan=CGPointZero;
    [self layoutStudioWorkspace];[self refreshHUDToolbar];
}
- (void)studioToggleSnap {
    self.ctrlView.dragonSnapMode=self.ctrlView.dragonSnapMode==1?2:1;
    [self refreshHUDToolbar];
}
- (void)studioToggleSafe {
    self.studioSafeVisible=!self.studioSafeVisible;[self refreshHUDToolbar];
}
- (void)studioZoomAction {
    if(!self.navigationBar.hidden)return;
    self.studioZoom=self.studioZoom>=1.75?1:self.studioZoom+.25;
    self.studioPan=CGPointZero;[self layoutStudioWorkspace];[self refreshHUDToolbar];
}
// Viewport gestures only transform the preview; never resize or save logical HUD data.
- (void)studioRefreshViewportGeometry {
    [self layoutStudioWorkspace];
    [self hudUpdateSelectionGeometry:[self hudSelectedButton] editing:self.previewMode==0&&self.navigationBar.hidden];
    [self hudSetTitle:[NSString stringWithFormat:@"%.0f%%",self.studioZoom*100] forButton:self.studioZoomButton];
}
- (BOOL)studioPinchActive {
    UIGestureRecognizerState state=self.studioViewportPinch.state;
    return state==UIGestureRecognizerStateBegan||state==UIGestureRecognizerStateChanged;
}
- (void)studioPinchPreview:(UIPinchGestureRecognizer *)sender {
    if(!self.navigationBar.hidden||self.previewMode||self.studioDragging||self.smartZoneIndex>=0)return;
    if(sender.numberOfTouches!=2)return;
    CGPoint current=[sender locationInView:self.studioViewport];
    if(sender.state==UIGestureRecognizerStateBegan){
        self.studioPinchPrevious=current;sender.scale=1;
        [self.studioViewportPan setTranslation:CGPointZero inView:self.studioViewport];
        return;
    }
    if(sender.state!=UIGestureRecognizerStateChanged)return;
    CGFloat oldZoom=self.studioZoom;
    CGFloat zoom=DragonStudioZoom(oldZoom,sender.scale);
    CGFloat ratio=zoom/oldZoom;
    CGPoint center=self.hudCanvas.center;
    CGPoint anchor=CGPointMake(DragonStudioZoomCenter(center.x,self.studioPinchPrevious.x,current.x,ratio),
                               DragonStudioZoomCenter(center.y,self.studioPinchPrevious.y,current.y,ratio));
    self.studioZoom=zoom;
    self.studioPan=CGPointMake(anchor.x-CGRectGetMidX(self.studioViewport.bounds),anchor.y-CGRectGetMidY(self.studioViewport.bounds));
    self.studioPinchPrevious=current;sender.scale=1;
    [self.studioViewportPan setTranslation:CGPointZero inView:self.studioViewport];
    [self studioRefreshViewportGeometry];
}
- (void)studioPanPreview:(UIPanGestureRecognizer *)sender {
    CGPoint delta=[sender translationInView:self.studioViewport];
    [sender setTranslation:CGPointZero inView:self.studioViewport];
    if(!self.navigationBar.hidden||self.previewMode||self.studioZoom<=1||self.studioDragging||self.smartZoneIndex>=0||[self studioPinchActive])return;
    if(sender.state!=UIGestureRecognizerStateBegan&&sender.state!=UIGestureRecognizerStateChanged)return;
    self.studioPan=CGPointMake(self.studioPan.x+delta.x,self.studioPan.y+delta.y);
    [self studioRefreshViewportGeometry];
}
- (void)studioToggleScope {
    if(self.previewMode||self.studioModePreview||!self.navigationBar.hidden)return;
    BOOL full=[self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue];
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(full?@"dragon.refined.scope_safe":@"dragon.refined.scope_full",nil) message:localize(@"dragon.refined.scope_confirm",nil) preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.apply",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        CGRect old=self.ctrlView.frame;
        CGRect target=full?getSafeArea(self.view.frame):self.view.bounds;
        if(CGRectIsEmpty(target))return;
        NSArray *buttons=self.ctrlView.dragonControlButtons;
        NSMutableArray *frames=[NSMutableArray new];
        for(ControlButton *b in buttons)[frames addObject:[NSValue valueWithCGRect:CGRectOffset(b.frame,old.origin.x-target.origin.x,old.origin.y-target.origin.y)]];
        self.ctrlView.layoutDictionary[@"dragonFullScreen"]=@(!full);
        [self clearHUDSelection];[self.undoManager removeAllActions];
        self.ctrlView.frame=target;
        for(NSUInteger i=0;i<buttons.count;i++){
            ControlButton *b=buttons[i];
            if([b isKindOfClass:ControlSubButton.class]&&![[((ControlSubButton *)b).parentDrawer.drawerData objectForKey:@"orientation"] isEqual:@"FREE"])continue;
            CGRect f=[frames[i] CGRectValue];
            CGFloat x=DragonStudioDragAxis(f.origin.x,target.size.width,f.size.width,0);
            CGFloat y=DragonStudioDragAxis(f.origin.y,target.size.height,f.size.height,0);
            b.properties[@"dynamicX"]=[b generateDynamicX:x];b.properties[@"dynamicY"]=[b generateDynamicY:y];
            [b update];
        }
        // Rebase protected rectangles into the newly selected logical coordinate space.
        for(NSMutableDictionary *z in DragonSmartConfig(self.ctrlView.layoutDictionary)[@"zones"]){
            if(![z isKindOfClass:NSMutableDictionary.class])continue;
            CGRect absolute=CGRectMake(old.origin.x+[z[@"x"] doubleValue]*old.size.width,old.origin.y+[z[@"y"] doubleValue]*old.size.height,[z[@"w"] doubleValue]*old.size.width,[z[@"h"] doubleValue]*old.size.height);
            CGRect intersection=CGRectIntersection(absolute,target);
            if(CGRectIsNull(intersection)||CGRectIsEmpty(intersection))continue;
            z[@"x"]=@((intersection.origin.x-target.origin.x)/target.size.width);z[@"y"]=@((intersection.origin.y-target.origin.y)/target.size.height);
            z[@"w"]=@(intersection.size.width/target.size.width);z[@"h"]=@(intersection.size.height/target.size.height);
        }
        [self layoutStudioWorkspace];[self refreshHUDToolbar];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (BOOL)studioContextVisible:(ControlButton *)button {
    NSInteger mode=self.previewMode ?: self.studioVisibility;
    if(self.studioModePreview&&DragonSmartEnabled(self.ctrlView.layoutDictionary)){
        unsigned bit=self.studioModePreview,scope=DragonSmartModeScope(self.ctrlView.layoutDictionary,bit);
        unsigned context=mode?(unsigned)mode:scope;
        NSDictionary *parent=[button isKindOfClass:ControlSubButton.class]?((ControlSubButton *)button).parentDrawer.properties:nil;
        // Keep the quick selector reachable while editing, even if it is game-only.
        if(!self.previewMode&&[button.properties[@"dragonModeSelector"] boolValue])return YES;
        if(!(scope&context))return NO;
        return DragonSmartContextVisible(button.properties,parent,self.ctrlView.layoutDictionary,bit,context);
    }
    if(!mode)return YES;
    NSString *key=mode==1?@"displayInGame":@"displayInMenu";
    if([button isKindOfClass:ControlSubButton.class]){
        ControlDrawer *parent=((ControlSubButton *)button).parentDrawer;
        return [parent.properties[key] boolValue] && [button.properties[key] ?: parent.properties[key] boolValue];
    }
    return [button.properties[key] boolValue];
}
- (BOOL)studioModePreviewAllows:(ControlButton *)button {
    if(!self.studioModePreview||!DragonSmartEnabled(self.ctrlView.layoutDictionary))return YES;
    return DragonSmartPropertyVisible(button.properties,self.studioModePreview);
}
- (BOOL)studioButtonVisible:(ControlButton *)button {
    if(![self studioModePreviewAllows:button])return NO;
    if([button isKindOfClass:ControlSubButton.class]){
        ControlDrawer *parent=((ControlSubButton *)button).parentDrawer;
        return DragonStudioDrawerChildVisible(parent!=nil && [self studioContextVisible:parent] && [self studioModePreviewAllows:parent],parent==self.studioActiveDrawer,[self studioContextVisible:button]);
    }
    return [self studioContextVisible:button];
}
- (void)studioOpenDrawer:(ControlDrawer *)drawer {
    // Session-only editor state, not serialized. Keep a single authoritative active drawer even after undo.
    self.studioActiveDrawer=drawer;
    for(ControlButton *button in self.ctrlView.dragonControlButtons)if([button isKindOfClass:ControlDrawer.class])
        ((ControlDrawer *)button).areButtonsVisible=(button==drawer);
}
- (void)studioToggleSelectedDrawer {
    ControlButton *button=[self hudSelectedButton];
    if(![button isKindOfClass:ControlDrawer.class]||self.previewMode)return;
    ControlDrawer *drawer=(ControlDrawer *)button;
    [self studioOpenDrawer:self.studioActiveDrawer==drawer?nil:drawer];
    [self refreshHUDToolbar];
}
- (void)studioFilterChanged:(UISegmentedControl *)sender {
    self.studioVisibility=sender.selectedSegmentIndex;
    [self clearHUDSelection];
}
- (void)studioGridAction { if (!self.previewMode) { self.studioGridVisible=!self.studioGridVisible; [self refreshHUDToolbar]; } }
- (void)studioListControls:(UIButton *)sender {
    if(self.previewMode)return;
    NSMutableArray<ControlButton *> *buttons=[NSMutableArray new];NSMutableArray *names=[NSMutableArray new],*categories=[NSMutableArray new];
    for(ControlButton *button in self.ctrlView.dragonControlButtons){
        if(![self studioContextVisible:button])continue;
        NSString *name=button.properties[@"name"]?:localize(@"dragon.hud.joystick",nil);
        if([button isKindOfClass:ControlSubButton.class])name=[NSString stringWithFormat:@"%@ › %@",((ControlSubButton *)button).parentDrawer.properties[@"name"]?:localize(@"dragon.studio.drawer",nil),name];
        [buttons addObject:button];[names addObject:name];[categories addObject:@([self studioControlPickerCategory:button])];
    }
    DragonHUDModePicker *picker=[[DragonHUDModePicker alloc] initWithStyle:UITableViewStyleInsetGrouped];
    picker.title=localize(@"dragon.studio.library",nil);picker.names=names;picker.controlCategories=categories;picker.picked=[NSMutableIndexSet new];picker.locked=[NSIndexSet indexSet];
    __weak typeof(self) weakSelf=self;
    picker.onChoose=^(NSUInteger index){
        CustomControlsViewController *owner=weakSelf;if(!owner||index>=buttons.count)return;
        ControlButton *button=buttons[index];if(button.superview!=owner.ctrlView)return;
        if([button isKindOfClass:ControlSubButton.class])[owner studioOpenDrawer:((ControlSubButton *)button).parentDrawer];
        else if([button isKindOfClass:ControlDrawer.class])[owner studioOpenDrawer:(ControlDrawer *)button];
        owner.resizeView.target=button;owner.resizeView.hidden=NO;owner.hudInspectorOpen=YES;
        [owner studioSetPage:(DragonSmartEnabled(owner.ctrlView.layoutDictionary)&&[button.properties[@"dragonModeSelector"] boolValue])?1:3];
        owner.studioExpanded=NO;[owner layoutStudioWorkspace];[owner refreshHUDToolbar];
    };
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];nav.modalPresentationStyle=UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}
- (void)studioMapKeys {
    ControlButton *button=[self hudSelectedButton];
    if (!button || self.previewMode) return;
    if ([button isKindOfClass:ControlJoystick.class] || [button isKindOfClass:ControlDrawer.class]) {
        [self actionMenuBtnEdit]; return;
    }
    DragonHUDKeyPicker *picker=[[DragonHUDKeyPicker alloc] initWithStyle:UITableViewStylePlain];
    picker.keys=[NSMutableArray new];
    NSArray *codes=button.properties[@"keycodes"];
    for (NSInteger i=0;i<4;i++) [picker.keys addObject:i<codes.count && [codes[i] isKindOfClass:NSNumber.class]?codes[i]:@0];
    __weak CustomControlsViewController *weakSelf=self;
    picker.onApply=^(NSArray<NSNumber *> *keys){
        CustomControlsViewController *owner=weakSelf;
        if (!owner || button.superview!=owner.ctrlView) return;
        NSMutableDictionary *before=DragonHUDCopy(button.properties), *after=DragonHUDCopy(button.properties);
        if (!before || !after) return;
        after[@"keycodes"]=[keys mutableCopy];
        if (![before isEqual:after]) [owner doUpdateButton:button from:before to:after];
        [owner refreshHUDToolbar];
    };
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];
    nav.modalPresentationStyle=UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}
- (void)studioAppearanceActions:(UIButton *)sender {
    ControlButton *button=[self hudSelectedButton];
    if (!button || self.previewMode) return;
    UIAlertController *sheet=[self hudSheet:@"dragon.hud.appearance" source:sender];
    if (![button isKindOfClass:ControlJoystick.class]) {
        for (NSArray *item in @[@[@"dragon.smart.glass",@"glass"],@[@"dragon.smart.light",@"light"],@[@"dragon.smart.solid",@"solid"],@[@"dragon.smart.classic",@""]]) {
            [sheet addAction:[UIAlertAction actionWithTitle:localize(item[0],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
                NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
                if ([item[1] length]) after[@"dragonGlass"]=item[1]; else [after removeObjectForKey:@"dragonGlass"];
                [self doUpdateButton:button from:before to:after]; [self refreshHUDToolbar];
            }]];
        }
    }
    for (NSArray *entry in @[@[@"dragon.hud.round",@100],@[@"dragon.hud.square",@0],@[@"dragon.hud.rounded",@32]]) {
        if ([button isKindOfClass:ControlJoystick.class]) break;
        [sheet addAction:[UIAlertAction actionWithTitle:localize(entry[0],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
            NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
            after[@"cornerRadius"]=entry[1];
            [self doUpdateButton:button from:before to:after]; [self refreshHUDToolbar];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.border",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
        BOOL enabled=[after[@"strokeWidth"] floatValue]>0;
        after[@"strokeWidth"]=enabled?@0:@1;
        if (!enabled && ![after[@"strokeColor"] unsignedIntValue]) after[@"strokeColor"]=@(0xFFDEC29D);
        [self doUpdateButton:button from:before to:after]; [self refreshHUDToolbar];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.mapping_advanced",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){[self actionMenuBtnEdit];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (NSMutableDictionary *)studioSmartConfig {
    id config=self.ctrlView.layoutDictionary[@"dragonSmartHUD"];
    if (![config isKindOfClass:NSMutableDictionary.class]) {
        config=[@{@"enabled":@NO,@"autoClose":@YES,@"zones":[NSMutableArray new]} mutableCopy];
        self.ctrlView.layoutDictionary[@"dragonSmartHUD"]=config;
    }
    if (![config[@"zones"] isKindOfClass:NSMutableArray.class]) config[@"zones"]=[NSMutableArray new];
    return config;
}
- (NSArray *)studioDefaultZones:(BOOL)dbc {
    NSMutableArray *zones=[NSMutableArray arrayWithObject:[@{@"name":@"Hotbar",@"x":@.34,@"y":@.87,@"w":@.32,@"h":@.13} mutableCopy]];
    if (dbc) [zones addObjectsFromArray:@[
        [@{@"name":@"DBC status",@"x":@0,@"y":@0,@"w":@.30,@"h":@.15} mutableCopy],
        [@{@"name":@"Minimapa",@"x":@.85,@"y":@0,@"w":@.15,@"h":@.29} mutableCopy],
        [@{@"name":@"DBC Ki",@"x":@.97,@"y":@.30,@"w":@.03,@"h":@.47} mutableCopy]
    ]];
    return zones;
}
- (void)studioDrawZones {
    if (!self.smartZonesLayer) return;
    BOOL visible=self.smartShowZones && self.navigationBar.hidden;
    self.smartZonesLayer.hidden=!visible;
    self.smartZoneTouch.hidden=!visible;
    if(!visible)return;
    if(!CGRectEqualToRect(self.smartZoneTouch.frame,self.ctrlView.frame))self.smartZoneTouch.frame=self.ctrlView.frame;
    if(!CGRectEqualToRect(self.smartZonesLayer.frame,self.ctrlView.frame))self.smartZonesLayer.frame=self.ctrlView.frame;
    if(self.hudCanvas.subviews.lastObject!=self.smartZoneTouch)[self.hudCanvas bringSubviewToFront:self.smartZoneTouch];
    UIBezierPath *path=[UIBezierPath bezierPath];
    CGSize size=self.ctrlView.bounds.size;
    for (NSDictionary *z in DragonSmartConfig(self.ctrlView.layoutDictionary)[@"zones"]) {
        if (![z isKindOfClass:NSDictionary.class]) continue;
        CGRect frame=CGRectMake([z[@"x"] doubleValue]*size.width,[z[@"y"] doubleValue]*size.height,[z[@"w"] doubleValue]*size.width,[z[@"h"] doubleValue]*size.height);
        [path appendPath:[UIBezierPath bezierPathWithRoundedRect:frame cornerRadius:5]];
    }
    self.smartZonesLayer.path=path.CGPath;
}
- (void)studioZonePan:(UIPanGestureRecognizer *)sender {
    if(!self.smartShowZones)return;
    NSMutableArray *zones=[self studioSmartConfig][@"zones"];
    CGSize size=self.smartZoneTouch.bounds.size;
    if(size.width<=0||size.height<=0)return;
    CGPoint point=[sender locationInView:self.smartZoneTouch];
    if(sender.state==UIGestureRecognizerStateBegan){
        self.smartZoneIndex=-1;
        for(NSInteger i=(NSInteger)zones.count-1;i>=0;i--){
            NSDictionary *z=zones[i];
            CGRect r=CGRectMake([z[@"x"] doubleValue]*size.width,[z[@"y"] doubleValue]*size.height,[z[@"w"] doubleValue]*size.width,[z[@"h"] doubleValue]*size.height);
            if(CGRectContainsPoint(CGRectInset(r,-8,-8),point)){
                self.smartZoneIndex=i;self.smartZoneStart=r;self.smartZonePanStart=point;
                self.smartZoneResize=fabs(point.x-CGRectGetMaxX(r))<=18&&fabs(point.y-CGRectGetMaxY(r))<=18;
                break;
            }
        }
    }else if(sender.state==UIGestureRecognizerStateChanged && self.smartZoneIndex>=0 && self.smartZoneIndex<zones.count){
        CGRect r=self.smartZoneStart;
        CGFloat dx=point.x-self.smartZonePanStart.x,dy=point.y-self.smartZonePanStart.y;
        if(self.smartZoneResize){
            r.size.width=MAX(8,MIN(size.width-r.origin.x,r.size.width+dx));
            r.size.height=MAX(8,MIN(size.height-r.origin.y,r.size.height+dy));
        }else{
            r.origin.x=MAX(0,MIN(size.width-r.size.width,r.origin.x+dx));
            r.origin.y=MAX(0,MIN(size.height-r.size.height,r.origin.y+dy));
        }
        NSMutableDictionary *z=zones[self.smartZoneIndex];
        z[@"x"]=@(r.origin.x/size.width);z[@"y"]=@(r.origin.y/size.height);
        z[@"w"]=@(r.size.width/size.width);z[@"h"]=@(r.size.height/size.height);
        [self studioDrawZones];
    }else if(sender.state==UIGestureRecognizerStateEnded||sender.state==UIGestureRecognizerStateCancelled)self.smartZoneIndex=-1;
}
- (void)studioZoneEdit:(NSInteger)index source:(UIView *)source {
    NSMutableArray *zones=[self studioSmartConfig][@"zones"];
    NSDictionary *z=index>=0&&index<zones.count?zones[index]:@{@"name":@"",@"x":@.35,@"y":@.1,@"w":@.15,@"h":@.15};
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(@"dragon.smart.zones",nil) message:localize(@"dragon.smart.zone_hint",nil) preferredStyle:UIAlertControllerStyleAlert];
    NSArray *keys=@[@"name",@"x",@"y",@"w",@"h"];
    NSArray *labels=@[@"dragon.smart.zone_name",@"dragon.smart.zone_x",@"dragon.smart.zone_y",@"dragon.smart.zone_w",@"dragon.smart.zone_h"];
    for (NSUInteger i=0;i<keys.count;i++) [alert addTextFieldWithConfigurationHandler:^(UITextField *field){
        field.placeholder=localize(labels[i],nil);
        field.text=i?[NSString stringWithFormat:@"%.0f",[z[keys[i]] doubleValue]*100]:z[@"name"];
        if (i) field.keyboardType=UIKeyboardTypeDecimalPad;
        field.accessibilityLabel=localize(labels[i],nil);
    }];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.apply",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        NSString *name=[alert.textFields[0].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        double v[4]; for(int i=0;i<4;i++) {
            NSString *raw=[alert.textFields[i+1].text stringByReplacingOccurrencesOfString:@"," withString:@"."];
            NSScanner *scanner=[NSScanner scannerWithString:raw]; double value=0;
            if(![scanner scanDouble:&value]||!scanner.isAtEnd||!isfinite(value)) { showDialog(localize(@"Error",nil),localize(@"dragon.smart.zone_invalid",nil));return; }
            v[i]=value/100.0;
        }
        if(!name.length||v[0]<0||v[1]<0||v[2]<.01||v[3]<.01||v[0]+v[2]>1.000001||v[1]+v[3]>1.000001) {showDialog(localize(@"Error",nil),localize(@"dragon.smart.zone_invalid",nil));return;}
        NSMutableDictionary *newZone=[@{@"name":name,@"x":@(v[0]),@"y":@(v[1]),@"w":@(v[2]),@"h":@(v[3])} mutableCopy];
        if(index>=0&&index<zones.count) zones[index]=newZone; else [zones addObject:newZone];
        self.smartShowZones=YES; [self studioDrawZones];
    }]];
    if(index>=0&&index<zones.count) [alert addAction:[UIAlertAction actionWithTitle:localize(@"Remove",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){[zones removeObjectAtIndex:index];[self studioDrawZones];}]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)studioZoneActions:(UIView *)source {
    NSMutableArray *zones=[self studioSmartConfig][@"zones"];
    UIAlertController *sheet=[self hudSheet:@"dragon.smart.zones" source:source];
    self.smartShowZones=YES; [self studioDrawZones];
    for(NSUInteger i=0;i<zones.count;i++) {
        NSDictionary *z=zones[i]; if (![z isKindOfClass:NSDictionary.class]) continue;
        [sheet addAction:[UIAlertAction actionWithTitle:z[@"name"] ?: @"Area" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioZoneEdit:i source:source];}]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.zone_drag",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){self.smartShowZones=YES;[self clearHUDSelection];[self studioDrawZones];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.zone_add",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioZoneEdit:-1 source:source];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.zone_hide",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){self.smartShowZones=NO;[self studioDrawZones];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)studioSetCustomModes:(NSArray *)modes {
    NSMutableDictionary *config=[self studioSmartConfig];
    NSArray *previous=DragonSmartModes(self.ctrlView.layoutDictionary);
    if([previous isEqual:modes])return;
    [[self.undoManager prepareWithInvocationTarget:self] studioSetCustomModes:previous];
    config[@"universalModes"]=[modes mutableCopy];
    self.studioUniversalSignature=nil;
}
- (void)studioChangeMembership:(ControlButton *)button mask:(unsigned)mask pinned:(BOOL)pinned {
    if(!button||button.superview!=self.ctrlView||[button.properties[@"dragonModeSelector"] boolValue])return;
    NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
    after[@"dragonModes"]=@(mask);after[@"dragonPinned"]=@(pinned);
    if(![before isEqual:after])[self doUpdateButton:button from:before to:after];
}
- (void)studioEnsureDrawerMembership:(ControlButton *)button mask:(unsigned)mask {
    if(![button isKindOfClass:ControlSubButton.class])return;
    ControlDrawer *parent=((ControlSubButton *)button).parentDrawer;
    if(parent&&!DragonSmartPinned(parent.properties))
        [self studioChangeMembership:parent mask:DragonSmartMask(parent.properties)|mask pinned:NO];
}
- (void)studioPresentModePicker:(NSString *)title names:(NSArray *)names picked:(NSMutableIndexSet *)picked locked:(NSIndexSet *)locked apply:(void (^)(NSIndexSet *))apply {
    DragonHUDModePicker *picker=[[DragonHUDModePicker alloc] initWithStyle:UITableViewStyleInsetGrouped];
    picker.title=title;picker.names=names;picker.picked=picked;picker.locked=locked;picker.onApply=apply;
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];
    nav.modalPresentationStyle=UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}
- (void)studioSmartButtonActions:(UIView *)source {
    ControlButton *button=[self hudSelectedButton];
    if(!button||[button isKindOfClass:ControlJoystick.class])return;
    if([button.properties[@"dragonModeSelector"] boolValue]){[self studioManageModes:source];return;}
    NSArray *rows=DragonSmartModes(self.ctrlView.layoutDictionary);
    NSMutableArray *names=[NSMutableArray arrayWithObject:localize(@"dragon.smart.pin",nil)];
    NSMutableIndexSet *picked=[NSMutableIndexSet new];
    if(DragonSmartPinned(button.properties))[picked addIndex:0];
    unsigned mask=DragonSmartMask(button.properties);
    for(NSUInteger i=0;i<rows.count;i++){
        [names addObject:rows[i][@"name"]];
        if(mask&[rows[i][@"id"] unsignedIntValue])[picked addIndex:i+1];
    }
    __weak typeof(self) weakSelf=self;
    [self studioPresentModePicker:localize(@"dragon.smart.edit_membership",nil) names:names picked:picked locked:[NSIndexSet indexSet] apply:^(NSIndexSet *selection){
        CustomControlsViewController *owner=weakSelf;
        if(!owner||button.superview!=owner.ctrlView)return;
        unsigned updated=0;
        for(NSUInteger i=0;i<rows.count;i++)if([selection containsIndex:i+1])updated|=[rows[i][@"id"] unsignedIntValue];
        [owner.undoManager beginUndoGrouping];
        [owner studioChangeMembership:button mask:updated pinned:[selection containsIndex:0]];
        unsigned parentMask=updated;
        if([selection containsIndex:0])for(NSDictionary *row in rows)parentMask|=[row[@"id"] unsignedIntValue];
        [owner studioEnsureDrawerMembership:button mask:parentMask];
        [owner.undoManager endUndoGrouping];[owner refreshHUDToolbar];
    }];
}
- (NSDictionary *)studioModeRow:(unsigned)bit {
    for(NSDictionary *row in DragonSmartModes(self.ctrlView.layoutDictionary))if([row[@"id"] unsignedIntValue]==bit)return row;
    return nil;
}
- (unsigned)studioControlPickerCategory:(ControlButton *)button {
    BOOL pinned=DragonSmartPinned(button.properties);
    BOOL essential=[button isKindOfClass:ControlJoystick.class];
    if(![button isKindOfClass:ControlDrawer.class]&&![button isKindOfClass:ControlSubButton.class]){
        const int keys[]={GLFW_KEY_W,GLFW_KEY_A,GLFW_KEY_S,GLFW_KEY_D,GLFW_KEY_SPACE,GLFW_KEY_E,GLFW_KEY_ESCAPE,GLFW_KEY_LEFT_SHIFT,GLFW_KEY_RIGHT_SHIFT,GLFW_KEY_LEFT_CONTROL,GLFW_KEY_RIGHT_CONTROL,SPECIALBTN_MOUSEPRI,SPECIALBTN_MOUSESEC};
        for(NSUInteger i=0;i<sizeof(keys)/sizeof(keys[0]);i++)if(DragonSmartSingleKey(button.properties,keys[i])){essential=YES;break;}
    }
    return DragonSmartPickerCategory(pinned,essential);
}
- (void)studioEditModeControls:(NSDictionary *)row {
    NSArray *rows=DragonSmartModes(self.ctrlView.layoutDictionary);
    unsigned used=0;for(NSDictionary *entry in rows)used|=[entry[@"id"] unsignedIntValue];
    unsigned bit=row?[row[@"id"] unsignedIntValue]:DragonSmartNextUniversalMode(used);
    if(!DragonSmartModeIDValid(bit)){showDialog(localize(@"dragon.smart.title",nil),localize(@"dragon.smart.universal_limit",nil));return;}
    NSMutableArray<ControlButton *> *buttons=[NSMutableArray new];
    NSMutableArray *names=[NSMutableArray new],*categories=[NSMutableArray new];NSMutableIndexSet *picked=[NSMutableIndexSet new],*locked=[NSMutableIndexSet new];
    for(ControlButton *button in self.ctrlView.dragonControlButtons){
        NSUInteger index=buttons.count;
        NSString *name=button.properties[@"name"]?:localize(@"dragon.hud.joystick",nil);
        if([button isKindOfClass:ControlSubButton.class])name=[NSString stringWithFormat:@"%@ › %@",((ControlSubButton *)button).parentDrawer.properties[@"name"]?:@"",name];
        [buttons addObject:button];[names addObject:name];[categories addObject:@([self studioControlPickerCategory:button])];
        if(DragonSmartPinned(button.properties)||(row&&DragonSmartPropertyVisible(button.properties,bit))||(!row&&[button isKindOfClass:ControlJoystick.class]))[picked addIndex:index];
        if(DragonSmartPinned(button.properties))[locked addIndex:index];
    }
    DragonHUDModePicker *picker=[[DragonHUDModePicker alloc] initWithStyle:UITableViewStyleInsetGrouped];
    picker.title=localize(row?@"dragon.smart.edit_mode_controls":@"dragon.smart.new_mode",nil);
    picker.names=names;picker.picked=picked;picker.locked=locked;picker.controlCategories=categories;
    picker.modeName=row[@"name"]?:@"";picker.modeIcon=row[@"icon"]?:@"sparkles";picker.modeScope=row?DragonSmartModeScope(self.ctrlView.layoutDictionary,bit):1;
    __weak typeof(self) weakSelf=self;
    __weak DragonHUDModePicker *weakPicker=picker;
    picker.onModeApply=^BOOL(NSString *raw,NSString *icon,NSIndexSet *selection,unsigned scope){
        CustomControlsViewController *owner=weakSelf;if(!owner)return NO;
        NSString *name=[raw stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        BOOL valid=name.length&&name.length<=40;
        for(NSDictionary *entry in rows)if([entry[@"id"] unsignedIntValue]!=bit&&[entry[@"name"] caseInsensitiveCompare:name]==NSOrderedSame)valid=NO;
        if(!valid){
            UIAlertController *error=[UIAlertController alertControllerWithTitle:localize(@"dragon.smart.title",nil) message:localize(@"dragon.smart.mode_invalid",nil) preferredStyle:UIAlertControllerStyleAlert];
            [error addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [weakPicker presentViewController:error animated:YES completion:nil];return NO;
        }
        NSMutableArray *updatedRows=[rows mutableCopy];
        NSDictionary *newRow=@{@"id":@(bit),@"name":name,@"icon":icon,@"enabled":row[@"enabled"]?:@YES,@"scope":@(DragonSmartScope(scope))};
        NSUInteger index=row?[rows indexOfObject:row]:NSNotFound;
        if(index!=NSNotFound)updatedRows[index]=newRow;else [updatedRows addObject:newRow];
        [owner.undoManager beginUndoGrouping];[owner studioSetCustomModes:updatedRows];
        for(NSUInteger i=0;i<buttons.count;i++){
            ControlButton *button=buttons[i];if([locked containsIndex:i])continue;
            unsigned mask=DragonSmartMask(button.properties);
            unsigned updated=[selection containsIndex:i]?(mask|bit):(mask&~bit);
            if(updated!=mask)[owner studioChangeMembership:button mask:updated pinned:NO];
        }
        for(NSUInteger i=0;i<buttons.count;i++)if([selection containsIndex:i])[owner studioEnsureDrawerMembership:buttons[i] mask:bit];
        [owner.undoManager endUndoGrouping];[owner studioSelectProfilePreview:bit];return YES;
    };
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];nav.modalPresentationStyle=UIModalPresentationFullScreen;
    [self presentViewController:nav animated:YES completion:nil];
}
- (void)studioDeleteMode:(NSDictionary *)row {
    unsigned bit=[row[@"id"] unsignedIntValue];if(!DragonSmartModeIDValid(bit))return;
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(@"dragon.smart.delete_mode",nil) message:row[@"name"] preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"Remove",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){
        NSMutableArray *rows=[DragonSmartModes(self.ctrlView.layoutDictionary) mutableCopy];
        [rows removeObject:row];
        [self.undoManager beginUndoGrouping];
        for(ControlButton *button in self.ctrlView.dragonControlButtons){
            unsigned mask=DragonSmartMask(button.properties);
            if([button.properties[@"dragonModeSelector"] boolValue])continue;
            NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
            if(mask&bit)after[@"dragonModes"]=@(mask&~bit);
            for(NSString *key in @[@"dragonModePositions",@"dragonModeContexts"]){
                if([after[key] isKindOfClass:NSMutableDictionary.class])[after[key] removeObjectForKey:DragonSmartModeKey(bit)];
            }
            if(![before isEqual:after])[self doUpdateButton:button from:before to:after];
        }
        [self studioSetCustomModes:rows];
        [self.undoManager endUndoGrouping];self.studioModePreview=0;[self refreshHUDToolbar];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)studioModeToggle:(UIButton *)sender {
    NSDictionary *row=[self studioModeRow:(unsigned)sender.tag];if(!row)return;
    NSMutableArray *rows=[DragonSmartModes(self.ctrlView.layoutDictionary) mutableCopy];
    NSMutableDictionary *changed=[row mutableCopy];changed[@"enabled"]=@(![row[@"enabled"] boolValue]);
    rows[[rows indexOfObject:row]]=changed;
    [self studioSetCustomModes:rows];[self refreshHUDToolbar];
}
- (void)studioSelectProfilePreview:(unsigned)bit {
    self.studioModePreview=bit;
    unsigned scope=DragonSmartModeScope(self.ctrlView.layoutDictionary,bit);
    self.studioVisibility=bit?(scope==2?2:scope==1?1:0):0;
    self.studioFilter.selectedSegmentIndex=self.studioVisibility;
    [self refreshHUDToolbar];
}
- (void)studioPreviewModeButton:(UIButton *)sender {
    unsigned bit=(unsigned)sender.tag;[self studioSelectProfilePreview:self.studioModePreview==bit?0:bit];
}
- (void)studioProfileContextActions:(UIButton *)source {
    ControlButton *button=[self hudSelectedButton];unsigned bit=self.studioModePreview;
    if(!button||!bit||[button.properties[@"dragonModeSelector"] boolValue])return;
    unsigned scope=DragonSmartModeScope(self.ctrlView.layoutDictionary,bit);
    UIAlertController *sheet=[self hudSheet:@"dragon.smart.control_context" source:source];
    NSArray *labels=@[@"dragon.smart.inherit_context",@"dragon.smart.in_game",@"dragon.smart.in_menu",@"dragon.smart.both_contexts"];
    for(unsigned i=0;i<=3;i++){
        if(i&&((i&scope)!=i))continue;
        [sheet addAction:[UIAlertAction actionWithTitle:localize(labels[i],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
            NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
            NSMutableDictionary *flags=[after[@"dragonModeContexts"] isKindOfClass:NSDictionary.class]?[after[@"dragonModeContexts"] mutableCopy]:[NSMutableDictionary new];
            if(i)flags[DragonSmartModeKey(bit)]=@(i);else [flags removeObjectForKey:DragonSmartModeKey(bit)];
            after[@"dragonModeContexts"]=flags;[self doUpdateButton:button from:before to:after];[self refreshHUDToolbar];
        }]];
    }
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)studioResetProfilePosition:(UIButton *)source {
    ControlButton *button=[self hudSelectedButton];unsigned bit=self.studioModePreview;
    if(!button||!bit)return;
    NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
    if(![after[@"dragonModePositions"] isKindOfClass:NSMutableDictionary.class])return;
    [after[@"dragonModePositions"] removeObjectForKey:DragonSmartModeKey(bit)];
    if(![before isEqual:after])[self doUpdateButton:button from:before to:after];
    [self refreshHUDToolbar];
}
- (void)studioSaveProfilePosition:(ControlButton *)button {
    unsigned bit=self.studioModePreview;
    if(!bit||![button dragonCanUseModePosition])return;
    NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
    NSMutableDictionary *positions=[after[@"dragonModePositions"] isKindOfClass:NSDictionary.class]?[after[@"dragonModePositions"] mutableCopy]:[NSMutableDictionary new];
    CGRect frame=button.frame;CGSize bounds=self.ctrlView.bounds.size;
    positions[DragonSmartModeKey(bit)]=@{@"x":@(MAX(0,MIN(1,frame.origin.x/MAX(1,bounds.width-frame.size.width)))),@"y":@(MAX(0,MIN(1,frame.origin.y/MAX(1,bounds.height-frame.size.height))))};
    after[@"dragonModePositions"]=positions;
    if(![before isEqual:after])[self doUpdateButton:button from:before to:after];
}
- (void)studioEditModeButton:(UIButton *)sender {
    NSDictionary *row=[self studioModeRow:(unsigned)sender.tag];if(row)[self studioEditModeControls:row];
}
- (void)studioNewModeButton:(UIButton *)sender {[self studioEditModeControls:nil];}
- (void)studioMoveMode:(NSDictionary *)row delta:(NSInteger)delta {
    NSMutableArray *rows=[DragonSmartModes(self.ctrlView.layoutDictionary) mutableCopy];
    NSInteger index=[rows indexOfObject:row],next=index+delta;
    if(index==NSNotFound||next<0||next>=rows.count)return;
    [rows exchangeObjectAtIndex:index withObjectAtIndex:next];[self studioSetCustomModes:rows];[self refreshHUDToolbar];
}
- (void)studioModeMore:(UIButton *)sender {
    NSDictionary *row=[self studioModeRow:(unsigned)sender.tag];if(!row)return;
    UIAlertController *sheet=[self hudSheet:@"dragon.smart.manage_modes" source:sender];sheet.message=row[@"name"];
    NSArray *rows=DragonSmartModes(self.ctrlView.layoutDictionary);NSUInteger index=[rows indexOfObject:row];
    if(index>0&&index!=NSNotFound)[sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.move_up",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioMoveMode:row delta:-1];}]];
    if(index!=NSNotFound&&index+1<rows.count)[sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.move_down",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioMoveMode:row delta:1];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.delete_mode",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){[self studioDeleteMode:row];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)studioSetTemplate:(NSString *)name {
    NSMutableDictionary *config=[self studioSmartConfig];NSString *old=config[@"baseTemplate"]?:@"";
    if([old isEqual:name])return;
    [[self.undoManager prepareWithInvocationTarget:self] studioSetTemplate:old];
    if(name.length)config[@"baseTemplate"]=name;else [config removeObjectForKey:@"baseTemplate"];
    self.studioUniversalSignature=nil;
}
- (void)studioAddTemplate:(NSString *)name {
    NSDictionary *templates=@{
        @"universal":@[@[@"explore",@"location"],@[@"combat",@"bolt.shield"],@[@"build",@"cube"],@[@"mine",@"hammer"],@[@"flight",@"bird"]],
        @"vanilla":@[@[@"survival",@"leaf"],@[@"combat",@"bolt.shield"],@[@"build",@"cube"],@[@"mine",@"hammer"],@[@"creative",@"star"]],
        @"modpack":@[@[@"explore",@"location"],@[@"combat",@"bolt.shield"],@[@"machines",@"gearshape"],@[@"magic",@"sparkles"],@[@"tools",@"hammer"]],
        @"dbc":@[@[@"explore",@"location"],@[@"combat",@"bolt.shield"],@[@"flight",@"bird"],@[@"forms",@"flame"],@[@"ki",@"bolt"]]
    };
    NSMutableArray *rows=[DragonSmartModes(self.ctrlView.layoutDictionary) mutableCopy];unsigned used=0,newBits=0;
    for(NSDictionary *row in rows)used|=[row[@"id"] unsignedIntValue];
    for(NSArray *spec in templates[name]){
        NSString *label=localize([@"dragon.smart.template_" stringByAppendingString:spec[0]],nil);
        BOOL exists=NO;for(NSDictionary *row in rows)if([row[@"name"] caseInsensitiveCompare:label]==NSOrderedSame)exists=YES;
        if(exists)continue;
        unsigned bit=DragonSmartNextUniversalMode(used);if(!bit)break;
        used|=bit;newBits|=bit;
        [rows addObject:@{@"id":@(bit),@"name":label,@"icon":spec[1],@"enabled":@YES}];
    }
    [self.undoManager beginUndoGrouping];[self studioSetTemplate:name];[self studioSetCustomModes:rows];
    // Template suggestions start with existing controls, not fabricated keybindings or mod detection.
    if(newBits)for(ControlButton *button in self.ctrlView.dragonControlButtons)
        if(!DragonSmartPinned(button.properties))[self studioChangeMembership:button mask:DragonSmartMask(button.properties)|newBits pinned:NO];
    [self.undoManager endUndoGrouping];self.studioModePreview=0;[self refreshHUDToolbar];
}
- (void)studioTemplates:(UIButton *)source {
    UIAlertController *sheet=[self hudSheet:@"dragon.smart.templates" source:source];sheet.message=localize(@"dragon.smart.template_hint",nil);
    for(NSString *name in @[@"universal",@"vanilla",@"modpack",@"dbc"]){
        [sheet addAction:[UIAlertAction actionWithTitle:localize([@"dragon.smart.base_" stringByAppendingString:name],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioAddTemplate:name];}]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.blank_mode",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioEditModeControls:nil];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)studioSelectorContext:(UIButton *)sender {
    ControlButton *button=[self hudSelectedButton];if(![button.properties[@"dragonModeSelector"] boolValue])return;
    NSString *key=sender.tag==1?@"displayInGame":@"displayInMenu";
    NSString *other=sender.tag==1?@"displayInMenu":@"displayInGame";
    NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
    after[key]=@(![before[key] boolValue]);if(![after[key] boolValue]&&![after[other] boolValue])after[other]=@YES;
    self.studioVisibility=0;self.studioFilter.selectedSegmentIndex=0;
    [self doUpdateButton:button from:before to:after];[self refreshHUDToolbar];
}
- (void)studioRefreshUniversalPanel:(ControlButton *)button {
    BOOL selected=DragonSmartEnabled(self.ctrlView.layoutDictionary)&&[button.properties[@"dragonModeSelector"] boolValue];
    self.studioUniversalPanel.hidden=!selected;if(!selected)return;
    NSArray *rows=DragonSmartModes(self.ctrlView.layoutDictionary);
    NSString *base=DragonSmartConfig(self.ctrlView.layoutDictionary)[@"baseTemplate"];
    if(![@[@"universal",@"vanilla",@"modpack",@"dbc"] containsObject:base?:@""])base=@"universal";
    NSString *signature=[NSString stringWithFormat:@"%@/%@/%u/%@/%@",base,rows,self.studioModePreview,button.properties[@"displayInGame"],button.properties[@"displayInMenu"]];
    if([signature isEqual:self.studioUniversalSignature])return;
    self.studioUniversalSignature=signature;
    for(UIView *v in self.studioUniversalPanel.arrangedSubviews.copy){[self.studioUniversalPanel removeArrangedSubview:v];[v removeFromSuperview];}
    UILabel *title=[self hudInspectorLabel:localize(@"dragon.smart.universal_title",nil)];title.textColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];title.numberOfLines=2;
    [self.studioUniversalPanel addArrangedSubview:title];
    UIButton *templates=[self hudTool:@"dragon.smart.templates" icon:@"square.grid.2x2" action:@selector(studioTemplates:)];
    [self hudSetTitle:[NSString stringWithFormat:@"%@ · %@",localize(@"dragon.smart.templates",nil),localize([@"dragon.smart.base_" stringByAppendingString:base],nil)] forButton:templates];[self.studioUniversalPanel addArrangedSubview:templates];
    UIButton *all=[self hudTool:@"dragon.smart.all_controls" icon:@"eye" action:@selector(studioPreviewModeButton:)];all.tag=0;
    [self studioSetToggle:all active:self.studioModePreview==0];[self.studioUniversalPanel addArrangedSubview:all];
    for(NSDictionary *row in rows){
        unsigned bit=[row[@"id"] unsignedIntValue];
        UIButton *toggle=[self hudIconTool:@"dragon.smart.enable_mode" icon:[row[@"enabled"] boolValue]?@"checkmark.square.fill":@"square" action:@selector(studioModeToggle:)];
        UIButton *name=[self hudTool:@"dragon.smart.modes" icon:row[@"icon"] action:@selector(studioPreviewModeButton:)];[self hudSetTitle:row[@"name"] forButton:name];
        UIButton *edit=[self hudIconTool:@"Edit" icon:@"pencil" action:@selector(studioEditModeButton:)];
        UIButton *more=[self hudIconTool:@"dragon.hud.more" icon:@"ellipsis" action:@selector(studioModeMore:)];
        for(UIButton *b in @[toggle,name,edit,more])b.tag=bit;
        name.accessibilityLabel=row[@"name"];name.titleLabel.numberOfLines=2;name.titleLabel.lineBreakMode=NSLineBreakByTruncatingTail;
        if(@available(iOS 15.0,*)){
            UIButtonConfiguration *configuration=name.configuration;
            configuration.contentInsets=NSDirectionalEdgeInsetsMake(4,4,4,4);configuration.imagePadding=3;
            name.configuration=configuration;
        }else name.contentEdgeInsets=UIEdgeInsetsMake(4,4,4,4);
        [self studioSetToggle:name active:self.studioModePreview==bit];
        UIStackView *line=[[UIStackView alloc] initWithArrangedSubviews:@[toggle,name,edit,more]];line.axis=UILayoutConstraintAxisHorizontal;line.spacing=4;line.distribution=UIStackViewDistributionFill;
        [name setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
        unsigned scope=DragonSmartModeScope(self.ctrlView.layoutDictionary,bit);
        name.accessibilityHint=localize(scope==2?@"dragon.smart.in_menu":scope==3?@"dragon.smart.both_contexts":@"dragon.smart.in_game",nil);
        if(scope==2)[self hudSetTitle:[row[@"name"] stringByAppendingString:@" · M"] forButton:name];
        else if(scope==3)[self hudSetTitle:[row[@"name"] stringByAppendingString:@" · J/M"] forButton:name];
        [self.studioUniversalPanel addArrangedSubview:line];
    }
    [self.studioUniversalPanel addArrangedSubview:[self hudTool:@"dragon.smart.new_mode" icon:@"plus" action:@selector(studioNewModeButton:)]];
    UILabel *context=[self hudInspectorLabel:localize(@"dragon.smart.selector_context",nil)];context.numberOfLines=2;[self.studioUniversalPanel addArrangedSubview:context];
    UIButton *game=[self hudTool:@"dragon.smart.in_game" icon:@"gamecontroller" action:@selector(studioSelectorContext:)];game.tag=1;
    UIButton *menu=[self hudTool:@"dragon.smart.in_menu" icon:@"list.bullet" action:@selector(studioSelectorContext:)];menu.tag=2;
    [self studioSetToggle:game active:[button.properties[@"displayInGame"] boolValue]];[self studioSetToggle:menu active:[button.properties[@"displayInMenu"] boolValue]];
    [self.studioUniversalPanel addArrangedSubview:game];[self.studioUniversalPanel addArrangedSubview:menu];
    UILabel *hint=[self hudInspectorLabel:localize(@"dragon.smart.manual_hint",nil)];hint.numberOfLines=0;hint.font=[UIFont systemFontOfSize:11];[self.studioUniversalPanel addArrangedSubview:hint];
}
- (void)studioManageModes:(UIView *)source {
    if(self.previewMode||!DragonSmartEnabled(self.ctrlView.layoutDictionary))return;
    for(ControlButton *button in self.ctrlView.dragonControlButtons)if([button.properties[@"dragonModeSelector"] boolValue]){
        self.studioVisibility=0;self.studioFilter.selectedSegmentIndex=0;
        self.resizeView.target=button;self.hudInspectorOpen=YES;[self studioSetPage:1];self.studioExpanded=NO;[self layoutStudioWorkspace];[self refreshHUDToolbar];return;
    }
    showDialog(localize(@"dragon.smart.title",nil),localize(@"dragon.smart.selector_missing",nil));
}
- (void)studioModeInspector:(UIButton *)source {[self studioSmartButtonActions:source];}
- (void)studioSmartStyle:(NSString *)style {
    for(ControlButton *button in self.ctrlView.dragonControlButtons) {
        if(![button isKindOfClass:ControlButton.class]||[button isKindOfClass:ControlJoystick.class])continue;
        NSMutableDictionary *before=DragonHUDCopy(button.properties),*after=DragonHUDCopy(button.properties);
        if(style.length)after[@"dragonGlass"]=style;else [after removeObjectForKey:@"dragonGlass"];
        if(![before isEqual:after])[self doUpdateButton:button from:before to:after];
    }
    [self refreshHUDToolbar];
}
- (void)studioSmartActions:(UIView *)source {
    UIAlertController *sheet=[self hudSheet:@"dragon.smart.title" source:source];
    sheet.message=localize(@"dragon.smart.help",nil);
    if(!DragonSmartEnabled(self.ctrlView.layoutDictionary)){
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.enable_universal",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioEnableUniversal];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.create_dbc",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartBuild:YES];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.create_generic",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartBuild:NO];}]];
    }
    if(DragonSmartEnabled(self.ctrlView.layoutDictionary)) {
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.organize",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartBuild:[DragonSmartConfig(self.ctrlView.layoutDictionary)[@"dbc"] boolValue]];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.zones",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioZoneActions:source];}]];
        if([self hudSelectedButton]) [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.group",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartGroupActions:source];}]];
        NSString *autoKey=[DragonSmartConfig(self.ctrlView.layoutDictionary)[@"autoClose"] boolValue]?@"dragon.smart.auto_off":@"dragon.smart.auto_on";
        [sheet addAction:[UIAlertAction actionWithTitle:localize(autoKey,nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){NSMutableDictionary *config=[self studioSmartConfig];config[@"autoClose"]=@(![config[@"autoClose"] boolValue]);}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.manage_modes",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioManageModes:source];}]];
        if([self hudSelectedButton]) [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.modes",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartButtonActions:source];}]];
    }
    for(NSArray *row in @[@[@"dragon.smart.glass_all",@"glass"],@[@"dragon.smart.light",@"light"],@[@"dragon.smart.solid",@"solid"],@[@"dragon.smart.classic",@""]]) {
        [sheet addAction:[UIAlertAction actionWithTitle:localize(row[0],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartStyle:row[1]];}]];
    }
    [self presentViewController:sheet animated:YES completion:nil];
}
- (BOOL)studioSmartPlace:(NSMutableDictionary *)props preferred:(CGPoint)point obstacles:(NSMutableArray<NSValue *> *)obstacles size:(CGSize)size {
    NSUInteger count=obstacles.count;
    DragonSmartRect *blocked=count?calloc(count,sizeof(DragonSmartRect)):NULL;
    if(count&&!blocked)return NO;
    for(NSUInteger i=0;i<count;i++){CGRect v=obstacles[i].CGRectValue;blocked[i]=(DragonSmartRect){v.origin.x,v.origin.y,v.size.width,v.size.height};}
    double w=[props[@"width"] doubleValue],h=[props[@"height"] doubleValue];
    DragonSmartRect out;
    BOOL ok=DragonSmartPlace((DragonSmartRect){point.x*size.width-w/2,point.y*size.height-h/2,w,h},size.width,size.height,blocked,count,&out);
    free(blocked);
    if(!ok)return NO;
    props[@"dynamicX"]=[NSString stringWithFormat:@"%.8f * ${screen_width}",out.x/size.width];
    props[@"dynamicY"]=[NSString stringWithFormat:@"%.8f * ${screen_height}",out.y/size.height];
    [obstacles addObject:[NSValue valueWithCGRect:CGRectMake(out.x,out.y,out.w,out.h)]];
    return YES;
}
- (void)studioEnableUniversal {
    if(self.previewMode||!self.navigationBar.hidden||DragonSmartEnabled(self.ctrlView.layoutDictionary))return;
    NSMutableDictionary *layout=DragonHUDCopy(self.ctrlView.layoutDictionary);if(!layout)return;
    NSMutableArray *controls=layout[@"mControlDataList"];if(!controls)return;
    NSMutableDictionary *config=[@{@"enabled":@YES,@"dbc":@NO,@"autoClose":@YES,@"zones":[NSMutableArray new],@"universalModes":[NSMutableArray new]} mutableCopy];
    layout[@"dragonSmartHUD"]=config;
    NSMutableDictionary *selector=nil;
    for(NSMutableDictionary *props in controls)if([props[@"dragonModeSelector"] boolValue]){selector=props;break;}
    if(!selector){
        selector=createButton(localize(@"dragon.smart.modes",nil),(int[]){0,0,0,0},@"0",@"0",76,32);
        selector[@"displayInGame"]=@YES;selector[@"displayInMenu"]=@NO;selector[@"dragonModeSelector"]=@YES;selector[@"dragonPinned"]=@YES;selector[@"dragonSymbol"]=@"square.stack";
        NSMutableArray *obstacles=[NSMutableArray new];
        for(ControlButton *button in self.ctrlView.dragonControlButtons)if(![button isKindOfClass:ControlSubButton.class])[obstacles addObject:[NSValue valueWithCGRect:button.frame]];
        if(![self studioSmartPlace:selector preferred:CGPointMake(.15,.50) obstacles:obstacles size:self.ctrlView.bounds.size]){
            showDialog(localize(@"dragon.smart.title",nil),localize(@"dragon.smart.selector_no_space",nil));return;
        }
        [controls addObject:selector];
    }
    [self clearHUDSelection];[self.undoManager removeAllActions];[self.ctrlView removeAllButtons];[self.ctrlView loadControlLayout:layout];[self studioOpenDrawer:nil];
    for(ControlButton *button in self.ctrlView.dragonControlButtons)[self attachHUDGestures:button];
    NSString *base=self.currentFileName.length?self.currentFileName:@"HUD";
    NSString *name=[base stringByAppendingString:@" Smart"];NSUInteger suffix=2;
    while([NSFileManager.defaultManager fileExistsAtPath:DragonHUDPath(name)])name=[NSString stringWithFormat:@"%@ Smart %lu",base,(unsigned long)suffix++];
    self.currentFileName=name;self.hudLoadedExisting=NO;self.studioModePreview=0;self.studioUniversalSignature=nil;self.smartShowZones=NO;
    [self studioManageModes:self.studioModeEdit];[self refreshHUDToolbar];
}
- (void)studioSmartBuild:(BOOL)dbc {
    [self studioSmartBuild:dbc layoutOverride:nil];
}
- (void)studioSmartBuild:(BOOL)dbc layoutOverride:(NSMutableDictionary *)override {
    if(self.previewMode||!self.navigationBar.hidden)return;
    BOOL already=DragonSmartEnabled(self.ctrlView.layoutDictionary);
    NSMutableDictionary *layout=override?:DragonHUDCopy(self.ctrlView.layoutDictionary); if(!layout)return;
    NSMutableDictionary *config=already?[layout[@"dragonSmartHUD"] mutableCopy]:[NSMutableDictionary new];
    config[@"enabled"]=@YES;config[@"dbc"]=@(dbc);
    if(!config[@"autoClose"])config[@"autoClose"]=@YES;
    if(![config[@"zones"] isKindOfClass:NSArray.class])config[@"zones"]=[[self studioDefaultZones:dbc] mutableCopy];
    layout[@"dragonSmartHUD"]=config;
    NSMutableArray *controls=layout[@"mControlDataList"],*drawers=layout[@"mDrawerDataList"];
    if(!controls||!drawers)return;
    // Preserve command dictionaries and existing groups; move only known DBC shortcuts or exact vanilla keys.
    if(!already) {
        for(NSMutableDictionary *drawer in drawers) {
            NSMutableArray *children=drawer[@"buttonProperties"];
            for(NSMutableDictionary *child in children.copy) {
                NSString *name=DragonSmartName(child);
                BOOL fixed=DragonSmartSingleKey(child,GLFW_KEY_F3)||DragonSmartSingleKey(child,GLFW_KEY_F5);
                BOOL primary=dbc&&[@[@"ALVO",@"VOO ON/OFF",@"TURBO"] containsObject:name];
                if(!fixed&&!primary)continue;
                if(!child[@"displayInGame"])child[@"displayInGame"]=drawer[@"properties"][@"displayInGame"]?:@YES;
                if(!child[@"displayInMenu"])child[@"displayInMenu"]=drawer[@"properties"][@"displayInMenu"]?:@NO;
                [controls addObject:child];[children removeObjectIdenticalTo:child];
            }
        }
        NSMutableArray *secondary=[NSMutableArray new];
        for(NSMutableDictionary *child in controls.copy) {
            NSString *name=DragonSmartName(child);
            if(dbc&&[@[@"RAY",@"XRAY",@"DROP",@"TECLADO",@"RUNTIME"] containsObject:name] &&
               ![child[@"isToggle"] boolValue]&&![child[@"isSwipeable"] boolValue]) {
                [secondary addObject:child];[controls removeObjectIdenticalTo:child];
            }
        }
        if(secondary.count){
            NSMutableDictionary *utility=nil;
            for(NSMutableDictionary *candidate in drawers)if([DragonSmartName(candidate[@"properties"]) isEqual:@"MENU +"]){utility=candidate;break;}
            if(utility){
                NSMutableDictionary *parent=utility[@"properties"];
                for(NSMutableDictionary *child in utility[@"buttonProperties"]){
                    if(!child[@"displayInGame"])child[@"displayInGame"]=parent[@"displayInGame"]?:@YES;
                    if(!child[@"displayInMenu"])child[@"displayInMenu"]=parent[@"displayInMenu"]?:@NO;
                }
                for(NSDictionary *child in secondary)if([child[@"displayInMenu"] boolValue])parent[@"displayInMenu"]=@YES;
                [utility[@"buttonProperties"] addObjectsFromArray:secondary];
                parent[@"name"]=localize(@"dragon.smart.utilities",nil);parent[@"dragonSymbol"]=@"ellipsis";
            }else{
                NSMutableDictionary *parent=createButton(localize(@"dragon.smart.utilities",nil),(int[]){0,0,0,0},@"0",@"0",72,32);
                parent[@"displayInMenu"]=@NO;parent[@"dragonSymbol"]=@"ellipsis";
                for(NSDictionary *child in secondary)if([child[@"displayInMenu"] boolValue])parent[@"displayInMenu"]=@YES;
                [drawers addObject:[@{@"properties":parent,@"orientation":@"FREE",@"buttonProperties":secondary} mutableCopy]];
            }
        }
        for(NSNumber *key in @[@(GLFW_KEY_F3),@(GLFW_KEY_F5),@(GLFW_KEY_ESCAPE),@(GLFW_KEY_E)]) {
            BOOL exists=NO;
            for(NSDictionary *props in controls)if(DragonSmartSingleKey(props,key.intValue)){exists=YES;break;}
            if(!exists) {
                NSString *name=key.intValue==GLFW_KEY_F3?@"F3":key.intValue==GLFW_KEY_F5?@"F5":key.intValue==GLFW_KEY_ESCAPE?@"Pause":@"Inventário";
                NSMutableDictionary *props=createButton(name,(int[]){key.intValue,0,0,0},@"0",@"0",34,34);
                props[@"displayInMenu"]=@(key.intValue==GLFW_KEY_ESCAPE||key.intValue==GLFW_KEY_E);
                [controls addObject:props];
            }
        }
        NSMutableDictionary *mode=createButton(localize(@"dragon.smart.modes",nil),(int[]){0,0,0,0},@"0",@"0",76,32);
        mode[@"displayInMenu"]=@NO;mode[@"dragonModeSelector"]=@YES;mode[@"dragonPinned"]=@YES;mode[@"dragonSymbol"]=@"square.stack";
        [controls addObject:mode];
    }
    CGSize size=self.ctrlView.bounds.size;
    NSMutableArray<NSValue *> *zones=[NSMutableArray new],*game=[NSMutableArray new],*menus=[NSMutableArray new];
    for(NSDictionary *z in config[@"zones"]) {
        if(![z isKindOfClass:NSDictionary.class])continue;
        CGRect rect=CGRectMake([z[@"x"] doubleValue]*size.width,[z[@"y"] doubleValue]*size.height,[z[@"w"] doubleValue]*size.width,[z[@"h"] doubleValue]*size.height);
        if(!CGRectIsEmpty(rect)&&!CGRectIsInfinite(rect))[zones addObject:[NSValue valueWithCGRect:rect]];
    }
    [game addObjectsFromArray:zones];[menus addObjectsFromArray:zones];
    for(ControlButton *b in self.ctrlView.dragonControlButtons)if([b isKindOfClass:ControlJoystick.class]){
        [game addObject:[NSValue valueWithCGRect:b.frame]];[menus addObject:[NSValue valueWithCGRect:b.frame]];
    }
    // Fixed keys and high-frequency actions claim space before secondary actions.
    NSMutableArray *roots=[NSMutableArray arrayWithArray:controls];
    for(NSMutableDictionary *drawer in drawers)[roots addObject:drawer[@"properties"]];
    NSMutableArray *ordered=[NSMutableArray new];
    for(NSMutableDictionary *props in roots) {
        BOOL fixed=DragonSmartSingleKey(props,GLFW_KEY_F3)||DragonSmartSingleKey(props,GLFW_KEY_F5)||DragonSmartSingleKey(props,GLFW_KEY_ESCAPE)||DragonSmartSingleKey(props,GLFW_KEY_E);
        if(fixed||[props[@"dragonModeSelector"] boolValue]) [ordered addObject:props];
    }
    for(NSMutableDictionary *props in roots)if([ordered indexOfObjectIdenticalTo:props]==NSNotFound)[ordered addObject:props];
    NSUInteger groupIndex=0,fixedIndex=0;
    for(NSMutableDictionary *props in ordered) {
        if(![props isKindOfClass:NSMutableDictionary.class])return;
        NSString *name=DragonSmartName(props);
        BOOL isDrawer=NO;for(NSDictionary *drawer in drawers)if(drawer[@"properties"]==props){isDrawer=YES;break;}
        BOOL fixed=DragonSmartSingleKey(props,GLFW_KEY_F3)||DragonSmartSingleKey(props,GLFW_KEY_F5)||DragonSmartSingleKey(props,GLFW_KEY_ESCAPE)||DragonSmartSingleKey(props,GLFW_KEY_E);
        BOOL mode=[props[@"dragonModeSelector"] boolValue];
        BOOL gameplay=[props[@"displayInGame"] boolValue],menu=[props[@"displayInMenu"] boolValue];
        if(fixed&&!already){props[@"dragonPinned"]=@YES;props[@"dragonModes"]=@7;props[@"displayInGame"]=@YES;gameplay=YES;}
        if(!props[@"dragonGlass"])props[@"dragonGlass"]=@"glass";
        NSString *symbol=DragonSmartSymbol(props);if(symbol&&!props[@"dragonSymbol"])props[@"dragonSymbol"]=symbol;
        CGPoint preferred=CGPointMake(.50,.45);
        for(ControlButton *b in self.ctrlView.dragonControlButtons) if([b.properties[@"name"] isEqual:props[@"name"]]){
            preferred=CGPointMake(CGRectGetMidX(b.frame)/size.width,CGRectGetMidY(b.frame)/size.height);break;
        }
        if(!already) {
            if(fixed){props[@"width"]=@36;props[@"height"]=@36;props[@"cornerRadius"]=@100;preferred=CGPointMake(.43+fixedIndex++*.085,.065);}
            else if(mode){preferred=CGPointMake(.13,.62);props[@"cornerRadius"]=@100;}
            else if(isDrawer){props[@"width"]=@70;props[@"height"]=@34;props[@"cornerRadius"]=@100;preferred=CGPointMake(.14,.22+groupIndex++*.115);}
            else if(dbc&&gameplay){
                NSArray *spec=nil;
                if([name isEqual:@"ATACAR"])spec=@[@.89,@.66,@58];
                else if([name isEqual:@"KI ATAQUE"])spec=@[@.77,@.64,@52];
                else if([name isEqual:@"KI +"])spec=@[@.89,@.45,@43];
                else if([name isEqual:@"ALVO"])spec=@[@.77,@.45,@43];
                else if([name isEqual:@"VOO ON/OFF"])spec=@[@.94,@.34,@38];
                else if([name isEqual:@"PULAR / SUBIR"])spec=@[@.91,@.88,@49];
                else if([name isEqual:@"DESCER"])spec=@[@.81,@.88,@46];
                else if([name isEqual:@"USAR"])spec=@[@.70,@.88,@46];
                else if([name isEqual:@"AGACHAR"])spec=@[@.20,@.88,@38];
                else if([name isEqual:@"TURBO"])spec=@[@.20,@.74,@38];
                if(spec){preferred=CGPointMake([spec[0] doubleValue],[spec[1] doubleValue]);props[@"width"]=props[@"height"]=spec[2];props[@"cornerRadius"]=@100;}
                if([name isEqual:@"TURBO"])props[@"dragonModes"]=@4;
                if([name isEqual:@"DESCER"])props[@"dragonModes"]=@5;
            }
        }
        if(!gameplay&&!menu)continue;
        NSMutableArray *blocked=[NSMutableArray new];if(gameplay)[blocked addObjectsFromArray:game];if(menu)[blocked addObjectsFromArray:menus];
        if(![self studioSmartPlace:props preferred:preferred obstacles:blocked size:size]){
            showDialog(localize(@"dragon.smart.title",nil),[NSString stringWithFormat:localize(@"dragon.smart.no_space",nil),props[@"name"]?:@"?"]);return;
        }
        NSValue *last=blocked.lastObject;if(gameplay)[game addObject:last];if(menu)[menus addObject:last];
    }
    // Each drawer's contents may share space with other drawers, never with the persistent HUD.
    for(NSMutableDictionary *drawer in drawers) {
        NSMutableDictionary *parent=drawer[@"properties"];
        drawer[@"orientation"]=@"FREE";
        NSMutableArray *blocked=[game mutableCopy];
        if([parent[@"displayInMenu"] boolValue])[blocked addObjectsFromArray:menus];
        NSUInteger childIndex=0;
        for(NSMutableDictionary *child in drawer[@"buttonProperties"]) {
            if(!child[@"displayInGame"])child[@"displayInGame"]=parent[@"displayInGame"]?:@YES;
            if(!child[@"displayInMenu"])child[@"displayInMenu"]=parent[@"displayInMenu"]?:@NO;
            if(!child[@"dragonGlass"])child[@"dragonGlass"]=@"glass";
            NSString *symbol=DragonSmartSymbol(child);if(symbol&&!child[@"dragonSymbol"])child[@"dragonSymbol"]=symbol;
            if(!already){child[@"width"]=@(MAX(38,MIN(65,[child[@"width"] doubleValue])));child[@"height"]=@(MAX(30,MIN(42,[child[@"height"] doubleValue])));child[@"cornerRadius"]=@100;}
            CGPoint point=CGPointMake(.32+(childIndex%4)*.12,.31+(childIndex/4)*.12);childIndex++;
            if(![self studioSmartPlace:child preferred:point obstacles:blocked size:size]){
                showDialog(localize(@"dragon.smart.title",nil),[NSString stringWithFormat:localize(@"dragon.smart.no_space",nil),child[@"name"]?:@"?"]);return;
            }
        }
    }
    [self clearHUDSelection];[self.undoManager removeAllActions];
    [self.ctrlView removeAllButtons];[self.ctrlView loadControlLayout:layout];
    [self studioOpenDrawer:nil];
    for(ControlButton *button in self.ctrlView.dragonControlButtons)[self attachHUDGestures:button];
    if(!already){
        NSString *baseName=self.currentFileName.length?self.currentFileName:@"HUD";
        NSString *name=[baseName stringByAppendingString:@" Smart"];
        NSUInteger suffix=2;
        while([NSFileManager.defaultManager fileExistsAtPath:DragonHUDPath(name)])name=[NSString stringWithFormat:@"%@ Smart %lu",baseName,(unsigned long)suffix++];
        self.currentFileName=name;self.hudLoadedExisting=NO;
    }
    self.smartShowZones=NO;self.studioVisibility=0;self.studioFilter.selectedSegmentIndex=0;self.studioModePreview=0;self.studioUniversalSignature=nil;
    [self refreshHUDToolbar];
    showDialog(localize(@"dragon.smart.title",nil),localize(@"dragon.smart.ready",nil));
}


- (void)studioSmartMoveSelected:(NSInteger)destination name:(NSString *)name {
    ControlButton *button=[self hudSelectedButton];
    if(!button)return;
    NSMutableDictionary *source=self.ctrlView.layoutDictionary,*layout=DragonHUDCopy(source);
    NSMutableArray *roots=layout[@"mControlDataList"],*drawers=layout[@"mDrawerDataList"];
    NSMutableDictionary *moving=nil;
    if([button isKindOfClass:ControlSubButton.class]){
        ControlDrawer *parent=((ControlSubButton *)button).parentDrawer;
        NSUInteger di=[source[@"mDrawerDataList"] indexOfObjectIdenticalTo:parent.drawerData];
        NSUInteger ci=[parent.drawerData[@"buttonProperties"] indexOfObjectIdenticalTo:button.properties];
        if(di>=drawers.count||ci>=[drawers[di][@"buttonProperties"] count])return;
        NSMutableArray *children=drawers[di][@"buttonProperties"];
        moving=children[ci];[children removeObjectAtIndex:ci];
        if(!moving[@"displayInGame"])moving[@"displayInGame"]=parent.properties[@"displayInGame"]?:@YES;
        if(!moving[@"displayInMenu"])moving[@"displayInMenu"]=parent.properties[@"displayInMenu"]?:@NO;
    }else{
        NSUInteger i=[source[@"mControlDataList"] indexOfObjectIdenticalTo:button.properties];
        if(i>=roots.count)return;
        moving=roots[i];[roots removeObjectAtIndex:i];
    }
    if(destination==-1)[roots addObject:moving];
    else {
        NSMutableDictionary *target=nil;
        if(destination==-2){
            NSMutableDictionary *parent=createButton(name.length?name:localize(@"dragon.smart.utilities",nil),(int[]){0,0,0,0},@"0",@"0",70,34);
            parent[@"displayInGame"]=@NO;parent[@"displayInMenu"]=@NO;
            parent[@"dragonGlass"]=@"glass";parent[@"cornerRadius"]=@100;parent[@"dragonSymbol"]=@"ellipsis";
            target=[@{@"properties":parent,@"orientation":@"FREE",@"buttonProperties":[NSMutableArray new]} mutableCopy];
            [drawers addObject:target];
        }else if(destination>=0&&destination<drawers.count)target=drawers[destination];
        if(!target)return;
        NSMutableDictionary *parent=target[@"properties"];
        for(NSMutableDictionary *child in target[@"buttonProperties"]){
            if(!child[@"displayInGame"])child[@"displayInGame"]=parent[@"displayInGame"]?:@YES;
            if(!child[@"displayInMenu"])child[@"displayInMenu"]=parent[@"displayInMenu"]?:@NO;
        }
        if([moving[@"displayInGame"] boolValue])parent[@"displayInGame"]=@YES;
        if([moving[@"displayInMenu"] boolValue])parent[@"displayInMenu"]=@YES;
        [target[@"buttonProperties"] addObject:moving];
    }
    [self studioSmartBuild:[DragonSmartConfig(source)[@"dbc"] boolValue] layoutOverride:layout];
}
- (void)studioSmartGroupActions:(UIView *)source {
    ControlButton *button=[self hudSelectedButton];
    if(!button||[button isKindOfClass:ControlDrawer.class]||[button isKindOfClass:ControlJoystick.class]||
       [button.properties[@"dragonPinned"] boolValue]||[button.properties[@"dragonModeSelector"] boolValue]||
       [button.properties[@"isToggle"] boolValue]||[button.properties[@"isSwipeable"] boolValue]||
       DragonSmartSingleKey(button.properties,SPECIALBTN_VIRTUALMOUSE)||DragonSmartSingleKey(button.properties,SPECIALBTN_TOGGLECTRL)){
        showDialog(localize(@"dragon.smart.title",nil),localize(@"dragon.smart.group_unavailable",nil));return;
    }
    UIAlertController *sheet=[self hudSheet:@"dragon.smart.group" source:source];
    if([button isKindOfClass:ControlSubButton.class])
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.ungroup",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartMoveSelected:-1 name:nil];}]];
    NSArray *drawers=self.ctrlView.layoutDictionary[@"mDrawerDataList"];
    for(NSUInteger i=0;i<drawers.count;i++){
        NSDictionary *drawer=drawers[i];
        if([button isKindOfClass:ControlSubButton.class]&&((ControlSubButton *)button).parentDrawer.drawerData==drawer)continue;
        [sheet addAction:[UIAlertAction actionWithTitle:drawer[@"properties"][@"name"]?:@"Grupo" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartMoveSelected:i name:nil];}]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.new_group",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        UIAlertController *alert=[UIAlertController alertControllerWithTitle:localize(@"dragon.smart.new_group",nil) message:nil preferredStyle:UIAlertControllerStyleAlert];
        [alert addTextFieldWithConfigurationHandler:^(UITextField *field){field.placeholder=localize(@"dragon.smart.zone_name",nil);}];
        [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.apply",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartMoveSelected:-2 name:alert.textFields.firstObject.text];}]];
        [self presentViewController:alert animated:YES completion:nil];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)studioConfirmRemove:(UIButton *)sender {
    if (![self hudSelectedButton]) return;
    UIAlertController *sheet=[self hudSheet:@"Remove" source:sender];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"Remove",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){[self actionMenuBtnDelete];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudInspectorAction {
    if(self.studioWide||self.studioExpanded) { [self studioExpandAction];return; }
    self.hudInspectorOpen=!self.hudInspectorOpen;
    [self refreshHUDToolbar];
}
- (void)hudRefreshInspector:(ControlButton *)button editing:(BOOL)editing {
    if(!editing)self.hudInspectorOpen=NO;
    BOOL wide=self.studioWide&&editing;
    self.hudInspector.hidden=!editing||!(wide||self.hudInspectorOpen);
    self.studioInspectorStack.hidden=!editing;self.studioEmpty.hidden=YES;
    self.studioSelectedHeading.hidden=!button;
    self.studioLayoutPage.hidden=self.studioPage!=0;self.studioProfilesPage.hidden=self.studioPage!=1;
    self.studioVisualPage.hidden=self.studioPage!=2;self.studioControlsPage.hidden=self.studioPage!=3;
    self.studioLayoutSelection.hidden=!button;self.studioVisualSelection.hidden=!button;self.studioControlsSelection.hidden=!button;
    self.studioVisualEmpty.hidden=button!=nil;self.studioControlsEmpty.hidden=button!=nil;
    BOOL selector=DragonSmartEnabled(self.ctrlView.layoutDictionary)&&[button.properties[@"dragonModeSelector"] boolValue];
    self.studioProfilesEmpty.hidden=selector;self.studioUniversalPanel.hidden=!selector;
    if(self.studioPage==1&&selector&&editing)[self studioRefreshUniversalPanel:button];
    NSArray *titles=@[@"dragon.studio.tab_layout",@"dragon.studio.tab_profiles",@"dragon.studio.tab_visual",@"dragon.studio.tab_controls"];
    self.studioInspectorHeading.text=localize(titles[self.studioPage],nil);self.studioInspectorHeading.textColor=UIColor.whiteColor;
    if(wide)self.hudInspector.frame=self.studioInspectorFrame;
    else if(editing&&self.hudInspectorOpen){
        CGRect safe=UIEdgeInsetsInsetRect(self.view.bounds,self.view.safeAreaInsets);
        CGFloat width=MIN(300,MAX(1,CGRectGetWidth(safe)-16)),height=MAX(90,MIN(310,CGRectGetHeight(safe)-148));
        CGRect frame=button?[self.ctrlView convertRect:button.frame toView:self.view]:CGRectZero;
        CGFloat x=button&&CGRectGetMidX(frame)>CGRectGetMidX(safe)?CGRectGetMinX(safe)+8:CGRectGetMaxX(safe)-width-8;
        self.hudInspector.frame=CGRectMake(x,CGRectGetMinY(safe)+94,width,height);
    }
    if(!button||!editing||self.hudInspector.hidden)return;
    self.hudInspectorName.text=button.properties[@"name"] ?: localize(@"dragon.hud.joystick",nil);
    BOOL drawer=[button isKindOfClass:ControlDrawer.class],child=[button isKindOfClass:ControlSubButton.class];
    self.studioDrawerOwner.hidden=!child;
    if(child)self.studioDrawerOwner.text=[NSString stringWithFormat:@"%@: %@",localize(@"dragon.studio.drawer",nil),((ControlSubButton *)button).parentDrawer.properties[@"name"]?:@""];
    self.studioDrawerToggle.hidden=!drawer;
    self.studioModeEdit.hidden=!DragonSmartEnabled(self.ctrlView.layoutDictionary)||[button isKindOfClass:ControlJoystick.class]||[button.properties[@"dragonModeSelector"] boolValue];
    if(!self.studioModeEdit.hidden)[self hudSetTitle:localize(@"dragon.smart.edit_membership",nil) forButton:self.studioModeEdit];
    BOOL profile=self.studioModePreview&&DragonSmartEnabled(self.ctrlView.layoutDictionary)&&![button.properties[@"dragonModeSelector"] boolValue];
    self.studioProfileContext.hidden=!profile;
    self.studioProfileReset.hidden=!profile||![button dragonCanUseModePosition];
    if(profile){
        NSDictionary *parent=child?((ControlSubButton *)button).parentDrawer.properties:nil;
        unsigned context=DragonSmartControlContext(button.properties,parent,self.ctrlView.layoutDictionary,self.studioModePreview);
        NSString *label=context==1?@"dragon.smart.in_game":context==2?@"dragon.smart.in_menu":context==3?@"dragon.smart.both_contexts":@"dragon.smart.context_hidden";
        [self hudSetTitle:[NSString stringWithFormat:@"%@ · %@",localize(@"dragon.smart.control_context",nil),localize(label,nil)] forButton:self.studioProfileContext];
    }
    if(drawer)[self hudSetTitle:localize(self.studioActiveDrawer==button?@"dragon.studio.drawer_close":@"dragon.studio.drawer_open",nil) forButton:self.studioDrawerToggle];
    CGFloat w=[button.properties[@"width"] floatValue],h=[button.properties[@"height"] floatValue];
    BOOL sizeEditable=![button isKindOfClass:ControlDrawer.class] && ![button isKindOfClass:ControlSubButton.class];
    self.hudSizeSlider.enabled=sizeEditable;
    CGFloat maxWidth=MAX(16,MIN(self.ctrlView.bounds.size.width,self.ctrlView.bounds.size.height)*.85);
    self.hudSizeSlider.maximumValue=MAX(maxWidth,w);
    if(self.hudQuickSlider!=self.hudSizeSlider)self.hudSizeSlider.value=w;
    if(self.hudQuickSlider!=self.hudOpacitySlider)self.hudOpacitySlider.value=[button.properties[@"opacity"] floatValue]*100;
    self.hudSizeLabel.text=[NSString stringWithFormat:@"%@ · %.0f × %.0f",localize(@"custom_controls.button_edit.size",nil),w,h];
    self.hudOpacityLabel.text=[NSString stringWithFormat:@"%@ · %.0f%%",localize(@"dragon.hud.opacity",nil),self.hudOpacitySlider.value];
    [self studioUpdatePositionLabel:button];
}
- (void)hudQuickPropertyBegin:(UISlider *)sender {
    if(self.hudQuickSlider==sender&&self.hudQuickBefore)return;
    if(self.hudQuickSlider)[self hudQuickPropertyEnd:self.hudQuickSlider];
    ControlButton *button=[self hudSelectedButton];
    if(!button||self.previewMode)return;
    self.hudQuickBefore=DragonHUDCopy(button.properties);
    self.hudQuickTarget=button;
    self.hudQuickSlider=sender;
}
- (void)hudQuickPropertyChanged:(UISlider *)sender {
    if(self.hudQuickSlider!=sender||!self.hudQuickBefore)[self hudQuickPropertyBegin:sender];
    ControlButton *button=self.hudQuickTarget;
    NSDictionary *before=self.hudQuickBefore;
    if(!button||button.superview!=self.ctrlView||!before)return;
    if(sender==self.hudOpacitySlider){
        CGFloat opacity=MAX(0,MIN(1,sender.value/100.0));
        button.properties[@"opacity"]=@(opacity);
        button.alpha=MAX(.1,opacity);
        self.hudOpacityLabel.text=[NSString stringWithFormat:@"%@ · %.0f%%",localize(@"dragon.hud.opacity",nil),opacity*100];
    }else if(![button isKindOfClass:ControlDrawer.class]&&![button isKindOfClass:ControlSubButton.class]){
        CGFloat newW=round(sender.value);
        CGFloat newH=DragonStudioAspectHeight([before[@"width"] doubleValue],[before[@"height"] doubleValue],newW,self.ctrlView.bounds.size.height,[button isKindOfClass:ControlJoystick.class]);
        if([button.properties[@"width"] doubleValue]!=newW||[button.properties[@"height"] doubleValue]!=newH){
            button.properties[@"width"]=@(newW);button.properties[@"height"]=@(newH);
            [button update];
        }
        self.hudSizeLabel.text=[NSString stringWithFormat:@"%@ · %.0f × %.0f",localize(@"custom_controls.button_edit.size",nil),newW,newH];
    }
    [self hudUpdateSelectionGeometry:button editing:YES];
    if(!sender.isTracking)[self hudQuickPropertyEnd:sender];
}
- (void)hudQuickPropertyEnd:(UISlider *)sender {
    if(sender!=self.hudQuickSlider)return;
    ControlButton *button=self.hudQuickTarget;
    NSMutableDictionary *before=self.hudQuickBefore;
    self.hudQuickSlider=nil;self.hudQuickTarget=nil;self.hudQuickBefore=nil;
    if(button.superview==self.ctrlView&&before){
        NSMutableDictionary *after=DragonHUDCopy(button.properties);
        if(after&&![before isEqual:after])[self doUpdateButton:button from:before to:after];
    }
    [self refreshHUDToolbar];
}
- (ControlButton *)hudSelectedButton {
    ControlButton *button = self.resizeView.target;
    return [button isKindOfClass:ControlButton.class] && button.superview == self.ctrlView ? button : nil;
}
- (void)refreshHUDToolbar {
    if(self.studioModePreview&&![self studioModeRow:self.studioModePreview])self.studioModePreview=0;
    [self.ctrlView dragonApplyGeometryMode:self.studioModePreview];
    ControlButton *button = [self hudSelectedButton];
    BOOL editing = self.previewMode == 0 && self.navigationBar.hidden;
    for (ControlButton *candidate in self.ctrlView.dragonControlButtons) {
        if ([candidate isKindOfClass:ControlButton.class]) candidate.hidden=![self studioButtonVisible:candidate];
    }
    if (button && button.hidden) {
        self.resizeView.target=nil; self.resizeView.hidden=YES; button=nil;
    }
    BOOL universalWide=editing&&self.studioPage==1;
    if(self.studioUniversalWide!=universalWide){
        self.studioUniversalWide=universalWide;
        if(self.studioWide)[self layoutStudioWorkspace];
    }
    self.studioLayoutName.text=self.currentFileName ?: @"Dragon HUD";
    self.studioEdit.enabled=self.studioDuplicate.enabled=self.studioRemove.enabled=self.studioAppearance.enabled=editing && button!=nil;
    self.studioFilter.enabled=editing;
    self.studioScopeButton.enabled=editing&&!self.studioModePreview;self.studioSnapButton.enabled=editing;
    self.studioGridButton.enabled=editing;
    self.hudUndo.enabled = editing && self.undoManager.canUndo;
    self.hudUndo.hidden=!editing;
    self.hudRedo.enabled = editing && self.undoManager.canRedo;
    self.hudAdd.enabled=editing;
    self.hudSelection.hidden=!editing;
    self.hudSelection.enabled=editing;
    self.hudRedo.hidden=!editing;
    [self hudSetTitle:localize(@[@"dragon.studio.test",@"dragon.hud.preview_game",@"dragon.hud.preview_menu"][self.previewMode],nil) forButton:self.hudPreview];
    // Icon-only toolbar; keep the localized accessibility label.
    self.hudTitle.text=self.previewMode?localize(@[@"dragon.hud.preview_edit",@"dragon.hud.preview_game",@"dragon.hud.preview_menu"][self.previewMode],nil):(self.studioModePreview?[NSString stringWithFormat:@"HUD · %@",DragonSmartLayoutModeTitle(self.ctrlView.layoutDictionary,self.studioModePreview)]:@"Dragon HUD Studio");
    [self hudUpdateSelectionGeometry:button editing:editing];
    self.hudGrid.hidden = !editing || !self.studioGridVisible;
    self.studioScreenOutline.hidden=!editing;
    self.studioSafeOutline.hidden=!editing||!self.studioSafeVisible;
    [self studioSetToggle:self.studioGridButton active:self.studioGridVisible];
    [self studioSetToggle:self.studioSnapButton active:self.ctrlView.dragonSnapMode==1];
    [self studioSetToggle:self.studioSafeButton active:self.studioSafeVisible];
    [self studioSetToggle:self.studioExpandButton active:self.studioExpanded];
    [self hudSetTitle:localize([self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue]?@"dragon.refined.scope_full":@"dragon.refined.scope_safe",nil) forButton:self.studioScopeButton];
    [self hudSetTitle:[NSString stringWithFormat:@"%.0f%%",self.studioZoom*100] forButton:self.studioZoomButton];
    self.hudHint.hidden=YES;
    [self hudRefreshInspector:button editing:editing];
    [self studioDrawZones];
}
- (void)studioUpdatePositionLabel:(ControlButton *)button {
    if(!button)return;
    CGSize size=self.ctrlView.bounds.size;
    self.studioPosition.text=[NSString stringWithFormat:@"X %.1f%%   ·   Y %.1f%%",100*button.frame.origin.x/MAX(1,size.width-button.frame.size.width),100*button.frame.origin.y/MAX(1,size.height-button.frame.size.height)];
}
- (void)hudUpdateSelectionGeometry:(ControlButton *)button editing:(BOOL)editing {
    if(editing&&button)[self studioUpdatePositionLabel:button];
    self.hudOutline.hidden = !editing || !button;
    if (editing && button) {
        CGRect frame = [self.ctrlView convertRect:button.frame toView:self.view];
        self.hudOutline.frame = CGRectInset(frame,-2,-2);
        CGFloat handleSize=self.studioWide?20:30;
        self.resizeView.frame=CGRectMake(CGRectGetMaxX(frame)-handleSize/2,CGRectGetMaxY(frame)-handleSize/2,handleSize,handleSize);
        self.resizeView.layer.cornerRadius=handleSize/2;
        BOOL visible=CGRectIntersectsRect(frame,self.studioViewportFrame);
        self.hudOutline.hidden=!visible;
        self.resizeView.hidden=self.studioModePreview||!visible||!CGRectContainsPoint(self.studioViewportFrame,self.resizeView.center);
    }
}
- (void)studioSetToggle:(UIButton *)button active:(BOOL)active {
    if(!button)return;
    if(button.selected!=active)button.selected=active;
    if(@available(iOS 15.0,*)){
        UIColor *target=active?[DragonGlassRed() colorWithAlphaComponent:.82]:UIColor.clearColor;
        UIColor *fill=active?target:[UIColor colorWithWhite:1 alpha:.085];
        UIButtonConfiguration *c=button.configuration;
        if(![c.baseBackgroundColor isEqual:target]||![c.background.backgroundColor isEqual:fill]){
            c.baseBackgroundColor=target;c.background.backgroundColor=fill;button.configuration=c;
        }
    }
}
- (void)updateHUDGrid {
    CGRect bounds=self.hudCanvas.bounds;
    CGRect safe=getSafeArea(self.view.frame);
    if(CGRectEqualToRect(safe,self.view.bounds))safe=UIEdgeInsetsInsetRect(self.view.bounds,self.view.safeAreaInsets);
    if(self.hudGrid.path&&CGRectEqualToRect(bounds,self.studioLastGridBounds)&&
       CGRectEqualToRect(self.ctrlView.frame,self.studioLastGridControl)&&CGRectEqualToRect(safe,self.studioLastGridSafe))return;
    self.studioLastGridBounds=bounds;self.studioLastGridControl=self.ctrlView.frame;self.studioLastGridSafe=safe;
    self.hudGrid.frame=bounds;
    self.studioScreenOutline.frame=bounds;
    self.studioScreenOutline.path=[UIBezierPath bezierPathWithRect:CGRectInset(bounds,1,1)].CGPath;
    self.studioSafeOutline.frame=bounds;
    self.studioSafeOutline.path=[UIBezierPath bezierPathWithRoundedRect:safe cornerRadius:6].CGPath;
    UIBezierPath *path = [UIBezierPath bezierPath];
    CGFloat w=self.hudCanvas.bounds.size.width,h=self.hudCanvas.bounds.size.height;
    for (CGFloat x=fmod(CGRectGetMinX(self.ctrlView.frame),16);x<w;x+=16) { [path moveToPoint:CGPointMake(x,0)]; [path addLineToPoint:CGPointMake(x,h)]; }
    for (CGFloat y=fmod(CGRectGetMinY(self.ctrlView.frame),16);y<h;y+=16) { [path moveToPoint:CGPointMake(0,y)]; [path addLineToPoint:CGPointMake(w,y)]; }
    self.hudGrid.path = path.CGPath;
}
- (void)clearHUDSelection {
    [[UIMenuController sharedMenuController] hideMenu];
    self.resizeView.target = nil;
    self.resizeView.hidden = YES;
    self.hudInspectorOpen=NO;
    self.currentGesture = nil;
    [self refreshHUDToolbar];
}
- (void)hudUndoAction {
    [self clearHUDSelection];
    if (self.undoManager.canUndo) [self.undoManager undo];
    [self refreshHUDToolbar];
}
- (void)hudRedoAction {
    [self clearHUDSelection];
    if (self.undoManager.canRedo) [self.undoManager redo];
    [self refreshHUDToolbar];
}
- (UIAlertController *)hudSheet:(NSString *)key source:(UIView *)source {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:localize(key,nil) message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    sheet.popoverPresentationController.sourceView = source;
    sheet.popoverPresentationController.sourceRect = source.bounds;
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    return sheet;
}
- (void)hudApplyAction {
    // Apply the currently loaded layout directly; keep naming/collision flow
    // for newly created layouts and explicit copies.
    NSString *name=DragonHUDName(self.currentFileName);
    if (!self.hudLoadedExisting || !name || ![NSFileManager.defaultManager fileExistsAtPath:DragonHUDPath(name)]) {
        [self actionMenuSaveWithExit:YES]; return;
    }
    NSError *error=nil;
    NSData *data=[NSJSONSerialization dataWithJSONObject:self.ctrlView.layoutDictionary options:NSJSONWritingPrettyPrinted error:&error];
    if (!data || ![data writeToFile:DragonHUDPath(name) options:NSDataWritingAtomic error:&error]) {
        showDialog(localize(@"custom_controls.control_menu.save.error.write",nil),error.localizedDescription ?: @"JSON"); return;
    }
    self.savedLayout=DragonHUDCopy(self.ctrlView.layoutDictionary);
    if (self.setDefaultCtrl) self.setDefaultCtrl([name stringByAppendingPathExtension:@"json"]);
    [self dismissViewControllerAnimated:!isInGame completion:nil];
}
- (void)hudMoreActions:(UIButton *)sender {
    UIAlertController *sheet=[self hudSheet:@"dragon.hud.more" source:sender];
    if (self.previewMode==0) {
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.controls",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioListControls:sender];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.layouts",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudLayoutActions:sender];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.export",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudExport:sender];}]];
        if([self hudSelectedButton])[sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.appearance",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioAppearanceActions:sender];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.smart.title",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioSmartActions:sender];}]];
        if (self.undoManager.canUndo) [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.undo",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudUndoAction];}]];
        if (self.undoManager.canRedo) [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.redo",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudRedoAction];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@[@"dragon.hud.snap_auto",@"dragon.hud.snap_grid",@"dragon.hud.snap_free"][self.ctrlView.dragonSnapMode],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudSnapAction:self.hudSnap];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.safe",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuSafeArea];}]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@[@"dragon.hud.preview_game",@"dragon.hud.preview_menu",@"dragon.hud.preview_edit"][self.previewMode],nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudPreviewAction:self.hudPreview];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudAddActions:(UIButton *)sender {
    if (self.previewMode) return;
    // New controls should remain visible regardless of the previous edit filter.
    self.studioVisibility=0;
    self.studioFilter.selectedSegmentIndex=0;
    [self refreshHUDToolbar];
    UIAlertController *sheet = [self hudSheet:@"dragon.hud.add" source:sender];
    self.selectedPoint = CGRectMake(CGRectGetMidX(self.ctrlView.bounds),CGRectGetMidY(self.ctrlView.bounds),1,1);
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.category_basic",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudPresetCategory:0 source:sender];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.category_movement",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudPresetCategory:1 source:sender];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.category_combat",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudPresetCategory:2 source:sender];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Dragon Block C" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudPresetCategory:3 source:sender];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.add_button",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuAddButton];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.add_drawer",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuAddDrawer];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.add_joystick",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuAddJoystick];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudPresetCategory:(NSInteger)category source:(UIView *)source {
    NSArray *groups=@[
        @[@[@"inventory",@(GLFW_KEY_E),@"bag.fill"],@[@"drop",@(GLFW_KEY_Q),@"arrow.down"],@[@"pause",@(GLFW_KEY_ESCAPE),@"pause.fill"],@[@"keyboard",@(SPECIALBTN_KEYBOARD),@"keyboard"]],
        @[@[@"jump",@(GLFW_KEY_SPACE),@"arrow.up"],@[@"sneak",@(GLFW_KEY_LEFT_SHIFT),@"arrow.down"],@[@"sprint",@(GLFW_KEY_LEFT_CONTROL),@"figure.run"]],
        @[@[@"attack",@(SPECIALBTN_MOUSEPRI),@"scope"],@[@"use",@(SPECIALBTN_MOUSESEC),@"hand.tap"]],
        @[@[@"ki",@0,@"bolt.fill"],@[@"transform",@0,@"flame.fill"],@[@"fly",@0,@"arrow.up"],@[@"skill",@0,@"sparkles"]]
    ];
    if (category<0 || category>=groups.count) return;
    UIAlertController *sheet=[self hudSheet:@"dragon.hud.add" source:source];
    if (category==3) sheet.message=localize(@"dragon.hud.mod_hint",nil);
    for (NSArray *entry in groups[category]) {
        NSString *name=localize([@"dragon.hud.preset." stringByAppendingString:entry[0]],nil);
        [sheet addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
            NSMutableDictionary *props=[@{@"name":name,@"keycodes":[@[entry[1],@0,@0,@0] mutableCopy],
                @"dynamicX":@"0",@"dynamicY":@"0",@"width":@50,@"height":@50,@"opacity":@.82,
                @"cornerRadius":@100,@"bgColor":@(0x55000000),@"strokeColor":@(0xFFDEC29D),@"strokeWidth":@1,
                @"displayInGame":@YES,@"displayInMenu":@NO,@"dragonSymbol":entry[2]} mutableCopy];
            ControlButton *button=[ControlButton buttonWithProperties:props];
            [self doAddButton:button atIndex:@([self.ctrlView.layoutDictionary[@"mControlDataList"] count])];
            [button snapAndAlignX:MAX(0,CGRectGetMidX(self.ctrlView.bounds)-25) Y:MAX(0,CGRectGetMidY(self.ctrlView.bounds)-25)];
            [button update];
            [self attachHUDGestures:button];
            self.resizeView.target=button;
            self.resizeView.hidden=NO;
            self.hudInspectorOpen=YES;
            [self refreshHUDToolbar];
            if (category==3) [self actionMenuBtnEdit];
        }]];
    }
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudSelectedActions:(UIButton *)sender {
    ControlButton *button = [self hudSelectedButton];
    if (!button || self.previewMode) return;
    UIAlertController *sheet = [self hudSheet:@"dragon.hud.selection" source:sender];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"Edit",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuBtnEdit];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.duplicate",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuBtnCopy];}]];
    if ([button isKindOfClass:ControlDrawer.class]) {
        [sheet addAction:[UIAlertAction actionWithTitle:localize(self.studioActiveDrawer==button?@"dragon.studio.drawer_close":@"dragon.studio.drawer_open",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self studioToggleSelectedDrawer];}]];
        [sheet addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.button_menu.add_subbutton",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuAddSubButton];}]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"Remove",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){[self actionMenuBtnDelete];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudSnapAction:(UIButton *)sender {
    if (self.previewMode) return;
    self.ctrlView.dragonSnapMode = self.ctrlView.dragonSnapMode==1?2:1;
    [self hudSetTitle:localize(@[@"dragon.hud.snap_auto",@"dragon.hud.snap_grid",@"dragon.hud.snap_free"][self.ctrlView.dragonSnapMode],nil) forButton:sender];
    [self updateHUDGrid];
    [self refreshHUDToolbar];
}
- (void)hudPreviewAction:(UIButton *)sender {
    self.previewMode = (self.previewMode+1)%3;
    [self layoutStudioWorkspace];
    [self clearHUDSelection];
    self.ctrlView.userInteractionEnabled = self.previewMode == 0;
    NSString *key = self.previewMode == 1 ? @"displayInGame" : @"displayInMenu";
    for (ControlButton *button in self.ctrlView.dragonControlButtons) {
        BOOL visible = self.previewMode == 0 || [button.properties[key] boolValue];
        if (self.previewMode && [button isKindOfClass:ControlSubButton.class])
            visible = visible && [((ControlSubButton *)button).parentDrawer.properties[key] boolValue];
        button.hidden = !visible;
    }
    [self hudSetTitle:localize(@[@"dragon.hud.preview_edit",@"dragon.hud.preview_game",@"dragon.hud.preview_menu"][self.previewMode],nil) forButton:sender];
    [self refreshHUDToolbar];
}
- (BOOL)hudHasChanges { return ![self.savedLayout isEqual:self.ctrlView.layoutDictionary]; }
- (void)hudConfirmDiscard:(void (^)(void))block {
    if (![self hudHasChanges]) { block(); return; }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:localize(@"dragon.hud.unsaved",nil)
        message:localize(@"custom_controls.control_menu.exit.warn",nil) preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.discard_changes",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){block();}]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)hudLayoutActions:(UIButton *)sender {
    UIAlertController *sheet = [self hudSheet:@"dragon.hud.layouts" source:sender];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.load",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self actionMenuLoad];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.save_copy",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudSaveWithExit:NO copy:YES];}]];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.export",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){[self hudExport:sender];}]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudExport:(UIView *)source {
    NSError *error = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:self.ctrlView.layoutDictionary options:NSJSONWritingPrettyPrinted error:&error];
    NSString *name = DragonHUDName(self.currentFileName) ?: @"Dragon HUD";
    NSURL *folder = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:&error];
    NSURL *file = [folder URLByAppendingPathComponent:[name stringByAppendingPathExtension:@"json"]];
    if (!data || ![data writeToURL:file options:NSDataWritingAtomic error:&error]) {
        showDialog(localize(@"Error",nil),error.localizedDescription ?: @"JSON"); return;
    }
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[file] applicationActivities:nil];
    share.popoverPresentationController.sourceView = source;
    share.popoverPresentationController.sourceRect = source.bounds;
    share.completionWithItemsHandler = ^(UIActivityType type, BOOL completed, NSArray *items, NSError *err){
        [NSFileManager.defaultManager removeItemAtURL:folder error:nil];
    };
    [self presentViewController:share animated:YES completion:nil];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)sender shouldReceiveTouch:(UITouch *)touch {
    if(sender.view==self.ctrlView && ([sender isKindOfClass:UIPanGestureRecognizer.class]||[sender isKindOfClass:UIPinchGestureRecognizer.class]))return !self.navigationBar.hidden;
    return sender.view != self.view || !CGRectContainsPoint(self.resizeView.frame, [sender locationInView:self.view]);
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)sender {
    if(sender==self.studioViewportPinch||sender==self.studioViewportPan)
        return self.navigationBar.hidden&&!self.previewMode&&!self.studioDragging&&self.smartZoneIndex<0;
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)sender shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return (sender==self.studioViewportPinch&&otherGestureRecognizer==self.studioViewportPan)||
           (sender==self.studioViewportPan&&otherGestureRecognizer==self.studioViewportPinch);
}
- (void)panControlArea:(UIPanGestureRecognizer *)sender {
    if (self.navigationBar.hidden) return;
    static CGPoint previous;
    if (sender.state == UIGestureRecognizerStateBegan) {
        [self setButtonMenuVisibleForView:nil];
        self.resizeView.hidden = self.ctrlView.layer.borderWidth == 0;
        self.resizeView.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner;
        previous = [sender locationInView:self.view];
        return;
    } else if (self.navigationBar.hidden) {
        return;
    }

    CGPoint current = [sender locationInView:self.view];

    CGRect rect = self.ctrlView.frame;
    rect.origin.x = clamp(rect.origin.x + current.x - previous.x, 0, self.view.frame.size.width - rect.size.width);
    rect.origin.y = clamp(rect.origin.y + current.y - previous.y, 0, self.view.frame.size.height - rect.size.height);
    self.ctrlView.frame = rect;

    self.resizeView.frame = CGRectMake(CGRectGetMaxX(self.ctrlView.frame) - self.resizeView.frame.size.width, CGRectGetMaxY(self.ctrlView.frame) - self.resizeView.frame.size.height, self.resizeView.frame.size.width, self.resizeView.frame.size.height);

    previous = current;
}

- (void)pinchControlArea:(UIPinchGestureRecognizer *)sender {
    if (sender.numberOfTouches < 2 || self.navigationBar.hidden) {
        return;
    }

    static CGPoint previous;
    CGPoint current = [sender locationInView:self.view];
    if (sender.state == UIGestureRecognizerStateBegan) {
        previous = current;
        return;
    }

    self.ctrlView.frame = CGRectMake(
        clamp(self.ctrlView.frame.origin.x + current.x - previous.x, 0, self.view.frame.size.width - self.ctrlView.frame.size.width),
        clamp(self.ctrlView.frame.origin.y + current.y - previous.y, 0, self.view.frame.size.height - self.ctrlView.frame.size.height),
        clamp(self.ctrlView.frame.size.width * sender.scale, self.view.frame.size.width / 2, self.view.frame.size.width),
        clamp(self.ctrlView.frame.size.height * sender.scale, self.view.frame.size.height / 2, self.view.frame.size.height)
    );
    self.resizeView.frame = CGRectMake(CGRectGetMaxX(self.ctrlView.frame), CGRectGetMaxY(self.ctrlView.frame), self.resizeView.frame.size.width, self.resizeView.frame.size.height);

    previous = current;

    sender.scale = 1.0;
}

- (BOOL)loadControlFile:(NSString *)file {
    NSString *name = DragonHUDName(file);
    if (!name) return NO;
    NSData *data = [NSData dataWithContentsOfFile:DragonHUDPath(name)];
    id parsed = data ? [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil] : nil;
    if (![parsed isKindOfClass:NSMutableDictionary.class] || [parsed[@"version"] intValue] < 0 || [parsed[@"version"] intValue] > 8) {
        showDialog(localize(@"Error",nil),localize(@"dragon.hud.invalid",nil)); return NO;
    }
    for (NSString *key in @[@"mControlDataList",@"mDrawerDataList",@"mJoystickDataList"]) {
        if (parsed[key] && ![parsed[key] isKindOfClass:NSMutableArray.class]) {
            showDialog(localize(@"Error",nil),localize(@"dragon.hud.invalid",nil)); return NO;
        }
    }
    @try { if (!convertLayoutIfNecessary(parsed)) return NO; }
    @catch (NSException *e) { showDialog(localize(@"Error",nil),localize(@"dragon.hud.invalid",nil)); return NO; }
    if ([parsed[@"scaledAt"] floatValue] <= 0) parsed[@"scaledAt"] = @100;
    for (NSString *key in @[@"mControlDataList",@"mDrawerDataList",@"mJoystickDataList"])
        if (!parsed[key]) parsed[key] = [NSMutableArray new];
    [self clearHUDSelection];
    [self.undoManager removeAllActions];
    [self.ctrlView removeAllButtons];
    self.ctrlView.frame=[parsed[@"dragonFullScreen"] boolValue]?self.view.bounds:getSafeArea(self.view.frame);
    [self.ctrlView loadControlLayout:parsed];
    [self studioOpenDrawer:nil];
    for (ControlButton *button in self.ctrlView.dragonControlButtons) [self attachHUDGestures:button];
    self.currentFileName = name;
    self.hudLoadedExisting=YES;
    self.smartShowZones=NO;self.studioModePreview=0;self.studioUniversalSignature=nil;
    self.savedLayout = DragonHUDCopy(self.ctrlView.layoutDictionary);
    [self refreshHUDToolbar];
    return YES;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutStudioWorkspace];
    CGRect safe=UIEdgeInsetsInsetRect(self.view.bounds,self.view.safeAreaInsets);
    self.hudHint.frame=CGRectMake(CGRectGetMinX(safe)+8,CGRectGetMaxY(safe)-31,MAX(0,CGRectGetWidth(safe)-16),25);

    // ControlLayout.setFrame updates positions when logical dimensions change.
    // A menu or slider relayout must not recompute every control and drawer.
    if(self.hudQuickSlider){
        [self hudUpdateSelectionGeometry:self.hudQuickTarget editing:YES];
        return;
    }
    [self refreshHUDToolbar];
}

- (void)changeSafeAreaSelection:(UISegmentedControl *)sender {
    switch (sender.selectedSegmentIndex) {
        case 0:
            self.ctrlView.frame = self.view.frame;
            break;
        case 1:
            self.ctrlView.frame = UIEdgeInsetsInsetRect(self.view.frame, getDefaultSafeArea());
            break;
        case 2:
            self.ctrlView.frame = getSafeArea(self.view.frame);
            break;
    }
    self.ctrlView.userInteractionEnabled = sender.selectedSegmentIndex == 2;
    self.resizeView.hidden = sender.selectedSegmentIndex != 2;
}

- (void)loadSafeAreaSelectionFor:(UISegmentedControl *)control {
    if (CGRectEqualToRect(self.ctrlView.frame, UIScreen.mainScreen.bounds)) {
        control.selectedSegmentIndex = 0;
    } else {
        control.selectedSegmentIndex = !CGRectEqualToRect(self.ctrlView.frame, UIEdgeInsetsInsetRect(self.view.frame, getDefaultSafeArea())) + 1;
    }
}

- (void)showControlPopover:(UIGestureRecognizer *)sender {
    if (self.previewMode || !self.navigationBar.hidden) return;
    if (sender.state!=UIGestureRecognizerStateBegan && sender.state!=UIGestureRecognizerStateEnded) return;
    if ([sender isKindOfClass:UILongPressGestureRecognizer.class] && sender.state!=UIGestureRecognizerStateBegan) return;
    self.currentGesture=sender;
    UIView *target=sender.view;
    if (target==self.ctrlView) {
        CGPoint point=[sender locationInView:self.ctrlView];
        UIView *hit=[self.ctrlView hitTest:point withEvent:nil];
        while (hit && hit!=self.ctrlView && ![hit isKindOfClass:ControlButton.class]) hit=hit.superview;
        target=hit;
        self.selectedPoint=CGRectMake(point.x,point.y,1,1);
    }
    [[UIMenuController sharedMenuController] hideMenu];
    if ([target isKindOfClass:ControlButton.class]) {
        if([target isKindOfClass:ControlDrawer.class]&&[sender isKindOfClass:UITapGestureRecognizer.class]&&sender.view==target){
            ControlDrawer *drawer=(ControlDrawer *)target;
            [self studioOpenDrawer:self.studioActiveDrawer==drawer?nil:drawer];
        }
        self.resizeView.target=(ControlButton *)target;
        if(DragonSmartEnabled(self.ctrlView.layoutDictionary)&&[((ControlButton *)target).properties[@"dragonModeSelector"] boolValue]){
            [self studioSetPage:1];self.hudInspectorOpen=YES;
        }else if(self.studioPage==1)[self studioSetPage:0];
        self.resizeView.hidden=NO;
        self.selectedPoint=target.bounds;
    } else {
        self.resizeView.target=nil;
        self.resizeView.hidden=YES;
    }
    [self refreshHUDToolbar];
}

- (void)actionMenuExit {
    if ([self hudHasChanges]) {
        [self actionMenuSaveWithExit:YES];
        return;
    }
    [self dismissViewControllerAnimated:!isInGame completion:nil];
}

- (void)actionMenuSaveWithExit:(BOOL)exit { [self hudSaveWithExit:exit copy:NO]; }
- (void)hudSaveWithExit:(BOOL)exit copy:(BOOL)copy {
    UIAlertController *controller = [UIAlertController alertControllerWithTitle:localize(copy ? @"dragon.hud.save_copy" : @"dragon.hud.save",nil)
        message:exit ? localize(@"custom_controls.control_menu.exit.warn",nil) : nil preferredStyle:UIAlertControllerStyleAlert];
    [controller addTextFieldWithConfigurationHandler:^(UITextField *field){
        field.text = copy ? [self.currentFileName stringByAppendingString:@" copy"] : self.currentFileName;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [controller addAction:[UIAlertAction actionWithTitle:localize(@"OK",nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        NSString *name = DragonHUDName(controller.textFields.firstObject.text);
        if (!name) { showDialog(localize(@"Error",nil),localize(@"dragon.hud.invalid_name",nil)); return; }
        NSString *path = DragonHUDPath(name);
        if ([NSFileManager.defaultManager fileExistsAtPath:path] &&
            (copy || ![name isEqualToString:self.currentFileName])) {
            showDialog(localize(@"Error",nil),localize(@"dragon.hud.name_exists",nil)); return;
        }
        NSError *error = nil;
        NSData *data = [NSJSONSerialization dataWithJSONObject:self.ctrlView.layoutDictionary options:NSJSONWritingPrettyPrinted error:&error];
        if (!data || ![data writeToFile:path options:NSDataWritingAtomic error:&error]) {
            showDialog(localize(@"custom_controls.control_menu.save.error.write",nil),error.localizedDescription ?: @"JSON"); return;
        }
        self.currentFileName = name;
        self.hudLoadedExisting=YES;
        self.savedLayout = DragonHUDCopy(self.ctrlView.layoutDictionary);
        if (self.setDefaultCtrl) self.setDefaultCtrl([name stringByAppendingPathExtension:@"json"]);
        [self refreshHUDToolbar];
        if (exit) [self dismissViewControllerAnimated:!isInGame completion:nil];
    }]];
    if (exit) [controller addAction:[UIAlertAction actionWithTitle:localize(@"custom_controls.control_menu.discard_changes",nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){
        [self dismissViewControllerAnimated:!isInGame completion:nil];
    }]];
    [controller addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:controller animated:YES completion:nil];
}

- (void)actionMenuSave {
    [self actionMenuSaveWithExit:NO];
}

- (void)actionOpenFilePicker:(void (^)(NSString *name))handler {
    FileListViewController *vc = [[FileListViewController alloc] init];
    vc.listPath = [NSString stringWithFormat:@"%s/controlmap", getenv("AME_HOME")];
    vc.whenItemSelected = handler;
    vc.dragonReadOnly = YES;
    vc.modalPresentationStyle = UIModalPresentationPopover;
    vc.preferredContentSize = CGSizeMake(350, 250);

    UIPopoverPresentationController *popoverController = [vc popoverPresentationController];
    popoverController.sourceView = self.view;
    popoverController.sourceRect = self.selectedPoint;
    popoverController.permittedArrowDirections = UIPopoverArrowDirectionAny;
    popoverController.delegate = self;
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)actionMenuLoad {
    [self hudConfirmDiscard:^{
        while (self.previewMode) [self hudPreviewAction:self.hudPreview];
        [self actionOpenFilePicker:^void(NSString* name) {
            NSString *file = [name stringByAppendingPathExtension:@"json"];
            if ([self loadControlFile:file] && self.setDefaultCtrl) self.setDefaultCtrl(file);
        }];
    }];
}

- (void)actionMenuSafeArea {
    if (self.previewMode) return;
    [self clearHUDSelection];
    // Set _UIBarBackground alpha to 0.8
    self.navigationBar.subviews[0].alpha = 0.8;

    BOOL isCustom = ((UISegmentedControl *)self.navigationBar.items[0].titleView).selectedSegmentIndex == 2;

    self.navigationBar.hidden = !self.navigationBar.hidden;
    self.studioZoom=1;self.studioPan=CGPointZero;
    [self layoutStudioWorkspace];
    self.hudChrome.hidden = !self.navigationBar.hidden;
    self.hudToolbar.hidden = !self.navigationBar.hidden;
    self.hudInspectorOpen=NO;
    self.hudInspector.hidden=YES;
    if (!self.navigationBar.hidden) [self.view bringSubviewToFront:self.navigationBar];
    self.ctrlView.layer.borderWidth = self.navigationBar.hidden ? 0 : 2;
    self.ctrlView.userInteractionEnabled = self.navigationBar.hidden || isCustom;
    self.resizeView.frame = CGRectMake(CGRectGetMaxX(self.ctrlView.frame), CGRectGetMaxY(self.ctrlView.frame), self.resizeView.frame.size.width, self.resizeView.frame.size.height);
    self.resizeView.hidden = self.navigationBar.hidden || !isCustom;
    self.resizeView.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner;
    self.resizeView.target = nil;
    [self.view setNeedsLayout];
}

- (void)actionMenuSafeAreaCancel {
    self.ctrlView.frame = [self.ctrlView.layoutDictionary[@"dragonFullScreen"] boolValue]?self.view.bounds:getSafeArea(self.view.frame);
    [self actionMenuSafeArea];
}

- (void)actionMenuSafeAreaDone {
    setSafeArea(self.view.frame.size, self.ctrlView.frame);
    [self.ctrlView.layoutDictionary removeObjectForKey:@"dragonFullScreen"];
    [self actionMenuSafeArea];
}

- (void)actionMenuAddButtonWithDrawer:(ControlDrawer *)drawer {
    NSMutableDictionary *dict = [[NSMutableDictionary alloc] init];
    dict[@"name"] = @"New";
    dict[@"keycodes"] = @[@0, @0, @0, @0].mutableCopy;
    dict[@"dynamicX"] = @"0";
    dict[@"dynamicY"] = @"0";
    dict[@"width"] = @(50.0);
    dict[@"height"] = @(50.0);
    dict[@"opacity"] = @(1);
    dict[@"cornerRadius"] = @(0);
    dict[@"bgColor"] = @(0x4d000000);
    if(self.studioModePreview)dict[@"dragonModes"]=@(self.studioModePreview);
    ControlButton *button;
    if (drawer == nil) {
        dict[@"displayInGame"] = dict[@"displayInMenu"] = @YES;
        button = [ControlButton buttonWithProperties:dict];
        [self doAddButton:button atIndex:@([self.ctrlView.layoutDictionary[@"mControlDataList"] count])];
        [button snapAndAlignX:self.selectedPoint.origin.x-25.0 Y:self.selectedPoint.origin.y-25.0];
        [button update];
    } else {
        button = [ControlSubButton buttonWithProperties:dict];
        ((ControlSubButton *)button).parentDrawer = drawer;
        [self doAddButton:button atIndex:@(drawer.buttons.count)];
        [button snapAndAlignX:self.selectedPoint.origin.x-25.0 Y:self.selectedPoint.origin.y-25.0];
        [button update];
        [drawer syncButtons];
    }

    [button addGestureRecognizer:[[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(showControlPopover:)]];
    [button addGestureRecognizer:[[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onTouch:)]];
}

- (void)actionMenuAddButton {
    [self actionMenuAddButtonWithDrawer:nil];
}

- (void)actionMenuAddDrawer {
    NSMutableDictionary *properties = [[NSMutableDictionary alloc] init];
    properties[@"name"] = @"New";
    properties[@"dynamicX"] = @"0";
    properties[@"dynamicY"] = @"0";
    properties[@"width"] = @(50.0);
    properties[@"height"] = @(50.0);
    properties[@"opacity"] = @(1);
    properties[@"cornerRadius"] = @(0);
    properties[@"bgColor"] = @(0x4d000000);
    properties[@"displayInGame"] = properties[@"displayInMenu"] = @YES;
    if(self.studioModePreview)properties[@"dragonModes"]=@(self.studioModePreview);
    NSMutableDictionary *data = [[NSMutableDictionary alloc] init];
    data[@"orientation"] = @"FREE";
    data[@"properties"] = properties;
    data[@"buttonProperties"] = [[NSMutableArray alloc] init];
    ControlDrawer *button = [ControlDrawer buttonWithData:data];
    [self doAddButton:button atIndex:@([self.ctrlView.layoutDictionary[@"mDrawerDataList"] count])];
    [button snapAndAlignX:self.selectedPoint.origin.x-25.0 Y:self.selectedPoint.origin.y-25.0];
    [button update];

    [button addGestureRecognizer:[[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(showControlPopover:)]];
    [button addGestureRecognizer:[[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onTouch:)]];
}

- (void)actionMenuAddSubButton {
    ControlDrawer *drawer = (ControlDrawer *)[self hudSelectedButton];
    if (![drawer isKindOfClass:ControlDrawer.class]) return;
    self.selectedPoint = CGRectMake(CGRectGetMidX(drawer.frame),CGRectGetMidY(drawer.frame),1,1);
    [self studioOpenDrawer:drawer];
    [self actionMenuAddButtonWithDrawer:drawer];
    [self refreshHUDToolbar];
}

- (void)actionMenuAddJoystick {
    NSMutableDictionary *dict = [[NSMutableDictionary alloc] init];
    dict[@"dynamicX"] = @"0";
    dict[@"dynamicY"] = @"0";
    dict[@"width"] = @(100.0);
    dict[@"height"] = @(100.0);
    dict[@"opacity"] = @(1);
    dict[@"bgColor"] = @(0x4d000000);
    dict[@"strokeColor"] = @(0xffffffff);
    dict[@"displayInGame"] = dict[@"displayInMenu"] = @YES;
    dict[@"forwardLock"] = @NO;
    if(self.studioModePreview)dict[@"dragonModes"]=@(self.studioModePreview);
    ControlJoystick *button = [ControlJoystick buttonWithProperties:dict];
    [self doAddButton:button atIndex:@([self.ctrlView.layoutDictionary[@"mJoystickDataList"] count])];
    [button snapAndAlignX:self.selectedPoint.origin.x-25.0 Y:self.selectedPoint.origin.y-25.0];
    [button update];
    [button addGestureRecognizer:[[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(showControlPopover:)]];
    [button addGestureRecognizer:[[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onTouch:)]];
}

- (void)actionMenuBtnCopy {
    ControlButton *original = [self hudSelectedButton];
    if (!original) return;
    ControlButton *copy;
    NSUInteger index;
    if ([original isKindOfClass:ControlDrawer.class]) {
        NSMutableDictionary *data = DragonHUDCopy(((ControlDrawer *)original).drawerData);
        ControlDrawer *drawer = [ControlDrawer buttonWithData:data];
        drawer.areButtonsVisible = YES;
        for (NSMutableDictionary *props in data[@"buttonProperties"]) {
            ControlSubButton *child = [ControlSubButton buttonWithProperties:props];
            [drawer addButton:child];
            [self attachHUDGestures:child];
        }
        copy = drawer;
        index = [self.ctrlView.layoutDictionary[@"mDrawerDataList"] count];
    } else if ([original isKindOfClass:ControlSubButton.class]) {
        ControlSubButton *sub = [ControlSubButton buttonWithProperties:DragonHUDCopy(original.properties)];
        sub.parentDrawer = ((ControlSubButton *)original).parentDrawer;
        if (!sub.parentDrawer) return;
        copy = sub; index = sub.parentDrawer.buttons.count;
    } else if ([original isKindOfClass:ControlJoystick.class]) {
        copy = [ControlJoystick buttonWithProperties:DragonHUDCopy(original.properties)];
        index = [self.ctrlView.layoutDictionary[@"mJoystickDataList"] count];
    } else {
        copy = [ControlButton buttonWithProperties:DragonHUDCopy(original.properties)];
        index = [self.ctrlView.layoutDictionary[@"mControlDataList"] count];
    }
    [self doAddButton:copy atIndex:@(index)];
    if([copy isKindOfClass:ControlDrawer.class])[self studioOpenDrawer:(ControlDrawer *)copy];
    [self attachHUDGestures:copy];
    CGFloat x = MAX(0,MIN(self.ctrlView.bounds.size.width-copy.frame.size.width,original.frame.origin.x+16));
    CGFloat y = MAX(0,MIN(self.ctrlView.bounds.size.height-copy.frame.size.height,original.frame.origin.y+16));
    if (![copy isKindOfClass:ControlSubButton.class] ||
        [((ControlSubButton *)copy).parentDrawer.drawerData[@"orientation"] isEqualToString:@"FREE"]) [copy snapAndAlignX:x Y:y];
    [copy update];
    self.resizeView.target = copy;
    self.resizeView.hidden = NO;
    [self refreshHUDToolbar];
}
- (void)actionMenuBtnDelete {
    ControlButton *button = [self hudSelectedButton];
    if (!button) return;
    [self clearHUDSelection];
    [self doRemoveButton:button];
    [self refreshHUDToolbar];
}

- (void)actionMenuBtnEdit {
    CCMenuViewController *vc = [[CCMenuViewController alloc] init];
    vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
    vc.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    vc.preferredContentSize = self.view.frame.size;
    vc.targetButton = [self hudSelectedButton];
    if (!vc.targetButton) return;
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)setButtonMenuVisibleForView:(UIView *)view {
    self.resizeView.layer.maskedCorners = kCALayerMaxXMaxYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner;
    self.resizeView.target = [view isKindOfClass:ControlButton.class] ? (ControlButton *)view : nil;
    UIMenuController *menuController = [UIMenuController sharedMenuController];
    if (view) {
        [menuController showMenuFromView:view rect:self.selectedPoint];
    } else {
        [menuController hideMenu];
    }
    
    if (view) {
        CGPoint origin = [self.ctrlView convertPoint:view.frame.origin toView:self.view];
        self.resizeView.frame = CGRectMake(origin.x + view.frame.size.width, origin.y + view.frame.size.height, self.resizeView.frame.size.width, self.resizeView.frame.size.height);
    }
}

- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return UIRectEdgeAll;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return getPrefBool(@"debug.debug_hide_home_indicator");
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

- (void)onTouchAreaHandleView:(UIPanGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateChanged) return;
    CGPoint translation = [sender translationInView:sender.view];

    // Perform safe area resize
    CGRect targetFrame = self.ctrlView.frame;
    targetFrame.size.width += translation.x;
    targetFrame.size.height += translation.y;
    self.ctrlView.frame = targetFrame;

    // Keep track of handle view location
    targetFrame = self.resizeView.frame;
    targetFrame.origin.x = CGRectGetMaxX(self.ctrlView.frame) - targetFrame.size.width;
    targetFrame.origin.y = CGRectGetMaxY(self.ctrlView.frame) - targetFrame.size.height;
    self.resizeView.frame = targetFrame;

    [sender setTranslation:CGPointZero inView:sender.view];
}

- (void)onTouchButtonHandleView:(UIPanGestureRecognizer *)sender {
    static CGRect origButtonRect;

    CGPoint translation = [sender translationInView:self.ctrlView];
    CGFloat width, height;

    switch (sender.state) {
        case UIGestureRecognizerStateBegan: {
            // Save old button frame
            origButtonRect = self.resizeView.target.frame;
        } break;
        case UIGestureRecognizerStateChanged: {
            // Perform button resize
            width = MAX(16, MIN(self.ctrlView.bounds.size.width,[self.resizeView.target.properties[@"width"] floatValue]+translation.x));
            height = MAX(16, MIN(self.ctrlView.bounds.size.height,[self.resizeView.target.properties[@"height"] floatValue]+translation.y));
            if ([self.resizeView.target isKindOfClass:ControlJoystick.class]) width=height=MIN(width,height);
            self.resizeView.target.properties[@"width"] = @(width);
            self.resizeView.target.properties[@"height"] = @(height);
            [self.resizeView.target update];
            [sender setTranslation:CGPointZero inView:self.ctrlView];
            [self refreshHUDToolbar];
        } break;
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateEnded: {
            if (self.resizeView.target && !CGRectEqualToRect(origButtonRect,self.resizeView.target.frame))
                [self doMoveOrResizeButton:self.resizeView.target from:origButtonRect to:self.resizeView.target.frame];
            [self refreshHUDToolbar];
        } break;
        default: break;
    }
}

- (void)onTouch:(UIPanGestureRecognizer *)sender {
    static CGRect origButtonRect;

    if ([sender.view isKindOfClass:ControlHandleView.class]) {
        if (self.resizeView.target == nil) {
            [self onTouchAreaHandleView:sender];
        } else if ([self.resizeView.target isKindOfClass:ControlButton.class]) {
            [self onTouchButtonHandleView:sender];
        }
        return;
    }

    if (self.previewMode || !self.navigationBar.hidden) return;
    if(self.studioDragGesture && self.studioDragGesture!=sender)return;
    CGPoint translation = [sender translationInView:self.ctrlView];

    ControlButton *button = (ControlButton *)sender.view;
    if(self.studioModePreview&&![button dragonCanUseModePosition])return;
    if ([button isKindOfClass:ControlSubButton.class] &&
        ![((ControlSubButton *)button).parentDrawer.drawerData[@"orientation"] isEqualToString:@"FREE"]) return;

    switch (sender.state) {
        case UIGestureRecognizerStateBegan: {
            origButtonRect = button.frame;
            self.studioMoveStart=button.frame;
            self.studioDragGesture=sender;
            self.studioDragging=YES;
            [self setButtonMenuVisibleForView:nil];
            self.resizeView.hidden = NO;
            self.resizeView.target = button;
            [self refreshHUDToolbar];
        } break;
        case UIGestureRecognizerStateChanged: {
            //button.center = CGPointMake(button.center.x + translation.x, button.center.y + translation.y);
            if(!self.studioDragging||self.studioDragGesture!=sender)return;
            if(self.studioModePreview){
                CGRect frame=button.frame;BOOL snap=self.ctrlView.dragonSnapMode==1;
                frame.origin=CGPointMake(DragonStudioDragAxis(self.studioMoveStart.origin.x+translation.x,self.ctrlView.bounds.size.width,frame.size.width,snap),DragonStudioDragAxis(self.studioMoveStart.origin.y+translation.y,self.ctrlView.bounds.size.height,frame.size.height,snap));button.frame=frame;
            }else [button snapAndAlignX:clamp(self.studioMoveStart.origin.x+translation.x, 0, MAX(0,self.ctrlView.bounds.size.width-button.frame.size.width)) Y:clamp(self.studioMoveStart.origin.y+translation.y, 0, MAX(0,self.ctrlView.bounds.size.height-button.frame.size.height))];
        } break;
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateEnded: {
            if(self.studioDragGesture!=sender)return;
            if(self.studioDragging&&!CGRectEqualToRect(origButtonRect,button.frame)){
                if(self.studioModePreview)[self studioSaveProfilePosition:button];
                else [self doMoveOrResizeButton:button from:origButtonRect to:button.frame];
            }
            self.studioDragging=NO;
            self.studioDragGesture=nil;
        } break;
        default: break;
    }
    [self refreshHUDToolbar];
}

#pragma mark - UIPopoverPresentationControllerDelegate
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller traitCollection:(UITraitCollection *)traitCollection {
    return UIModalPresentationNone;
}

@end

#define TAG_SLIDER_STROKEWIDTH 10

#define VISIBILITY_ALWAYS 0
#define VISIBILITY_IN_GAME 1
#define VISIBILITY_IN_MENU 2

#pragma mark - CCMenuViewController

CGFloat currentY;

@interface CCMenuViewController () <UIPickerViewDataSource, UIPickerViewDelegate> {
}

@property(nonatomic) NSMutableArray *keyCodeMap, *keyValueMap;
@property(nonatomic) NSArray *arrOrientation, *arrVisibility;
@property(nonatomic) NSMutableDictionary* oldProperties;
@property(nonatomic) NSString *oldOrientation;
@property(nonatomic) NSArray *oldDrawerChildren;
@property(nonatomic) UIButton *hudSymbol;
@property(nonatomic) DBNumberedSlider *hudFont;

@property UITextField *activeField;
@property(nonatomic) UIScrollView* scrollView;
@property(nonatomic) UITextField *editName, *editSizeWidth, *editSizeHeight;
@property(nonatomic) UITextView* editMapping;
@property(nonatomic) UIPickerView* pickerMapping;
@property(nonatomic) UISegmentedControl *ctrlOrientation, *ctrlVisibility;
@property(nonatomic) UISwitch *switchFwdLock, *switchToggleable, *switchMousePass, *switchSwipeable;
@property(nonatomic) UIColorWell *colorWellBackground, *colorWellStroke;
@property(nonatomic) DBNumberedSlider *sliderStrokeWidth, *sliderCornerRadius, *sliderOpacity;

@end

@implementation CCMenuViewController

- (UILabel*)addLabel:(NSString *)name {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0.0, currentY, 0.0, 0.0)];
    label.text = name;
    label.font=[UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    label.textColor=[UIColor colorWithRed:.94 green:.78 blue:.61 alpha:1];
    label.numberOfLines = 0;
    [label sizeToFit];
    [self.scrollView addSubview:label];
    return label;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.keyCodeMap = [[NSMutableArray alloc] init];
    self.keyValueMap = [[NSMutableArray alloc] init];
    initKeycodeTable(self.keyCodeMap, self.keyValueMap);

    self.oldProperties = DragonHUDCopy(self.targetButton.properties);
    if ([self.targetButton isKindOfClass:ControlDrawer.class]) {
        ControlDrawer *drawer = (ControlDrawer *)self.targetButton;
        self.oldOrientation = drawer.drawerData[@"orientation"];
        NSMutableArray *children = [NSMutableArray new];
        for (ControlButton *child in drawer.buttons) [children addObject:DragonHUDCopy(child.properties)];
        self.oldDrawerChildren = children;
    }
    currentY = 6.0;

    CGFloat shortest = MIN(self.view.frame.size.width, self.view.frame.size.height);
    CGFloat tempW=MIN(self.view.bounds.size.width-24,MAX(300,shortest*1.30));
    CGFloat tempH=MAX(150,self.view.bounds.size.height*.84);

    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.tintColor=DragonGlassRed();
    UIVisualEffectView *blurView=DragonMaterialPanel();
    blurView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleBottomMargin;
    blurView.frame = CGRectMake(
        (self.view.bounds.size.width-tempW)/2,
        (self.view.bounds.size.height-tempH)/2,
        tempW,tempH);
    blurView.layer.cornerRadius = 20.0;
    blurView.clipsToBounds = YES;
    [self.view addSubview:blurView];

    UIBarButtonItem *btnFlexibleSpace = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:self action:nil];

    UIToolbar *popoverToolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0.0, 0.0,   blurView.frame.size.width, 44.0)];
    UIPanGestureRecognizer *dragVCGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragViewController:)];
    dragVCGesture.minimumNumberOfTouches = 1;
    dragVCGesture.maximumNumberOfTouches = 1;
    [popoverToolbar addGestureRecognizer:dragVCGesture];
    
    UIBarButtonItem *popoverCancelButton = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(actionEditCancel)];
    UIBarButtonItem *popoverDoneButton = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(actionEditFinish)];
    UIBarButtonItem *heading=[[UIBarButtonItem alloc] initWithTitle:localize(@"dragon.hud.properties",nil) style:UIBarButtonItemStylePlain target:nil action:nil];
    heading.enabled=NO;
    UIBarButtonItem *secondSpace=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    popoverToolbar.items=@[popoverCancelButton,btnFlexibleSpace,heading,secondSpace,popoverDoneButton]; 
    [blurView.contentView addSubview:popoverToolbar];

    self.scrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(5.0, popoverToolbar.frame.size.height, blurView.frame.size.width - 10.0, blurView.frame.size.height - popoverToolbar.frame.size.height)];
    self.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [blurView.contentView addSubview:self.scrollView];

    UIToolbar *editPickToolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0.0, 0.0, blurView.frame.size.width, 44.0)];
 
    UIBarButtonItem *editDoneButton = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(closeTextField)];
    editPickToolbar.items = @[btnFlexibleSpace, editDoneButton];

    CGFloat width = blurView.frame.size.width - 10.0;
    CGFloat height = blurView.frame.size.height - 10.0;


    // Property: Name
    if (![self.targetButton isKindOfClass:ControlJoystick.class]) {
        UILabel *labelName = [self addLabel:localize(@"custom_controls.button_edit.name", nil)];
        self.editName = [[UITextField alloc] initWithFrame:CGRectMake(labelName.frame.size.width + 5.0, currentY, width - labelName.frame.size.width - 5.0, labelName.frame.size.height)];
        [self.editName addTarget:self action:@selector(textFieldEditingChanged) forControlEvents:UIControlEventEditingChanged];
        [self.editName addTarget:self.editName action:@selector(resignFirstResponder) forControlEvents:UIControlEventEditingDidEndOnExit];
        self.editName.placeholder = localize(@"custom_controls.button_edit.name", nil);
        self.editName.returnKeyType = UIReturnKeyDone;
        self.editName.text = self.targetButton.properties[@"name"];
        [self.scrollView addSubview:self.editName];
        currentY += labelName.frame.size.height + 15.0;
    }

    if (![self.targetButton isKindOfClass:ControlSubButton.class] ||
    [((ControlSubButton *)self.targetButton).parentDrawer.drawerData[@"orientation"] isEqualToString:@"FREE"]) {
        // Property: Size
        UILabel *labelSize = [self addLabel:localize(@"custom_controls.button_edit.size", nil)];
        // width / 2.0 + (labelSize.frame.size.width + 4.0) / 2.0
        CGFloat editSizeWidthValue = (width - labelSize.frame.size.width) / 2 - labelSize.frame.size.height / 2;
        UILabel *labelSizeX = [[UILabel alloc] initWithFrame:CGRectMake(labelSize.frame.size.width + editSizeWidthValue, labelSize.frame.origin.y, labelSize.frame.size.height, labelSize.frame.size.height)];
        labelSizeX.text = @"x";
        [self.scrollView addSubview:labelSizeX];
        self.editSizeWidth = [[UITextField alloc] initWithFrame:CGRectMake(labelSize.frame.size.width, labelSize.frame.origin.y, editSizeWidthValue, labelSize.frame.size.height)];
        [self.editSizeWidth addTarget:self action:@selector(textFieldEditingChanged) forControlEvents:UIControlEventEditingChanged];
        [self.editSizeWidth addTarget:self.editSizeWidth action:@selector(resignFirstResponder) forControlEvents:UIControlEventEditingDidEndOnExit];
        self.editSizeWidth.keyboardType = UIKeyboardTypeDecimalPad;
        self.editSizeWidth.placeholder = @"width";
        self.editSizeWidth.returnKeyType = UIReturnKeyDone;
        self.editSizeWidth.text = [self.targetButton.properties[@"width"] stringValue];
        self.editSizeWidth.textAlignment = NSTextAlignmentCenter;
        [self.scrollView addSubview:self.editSizeWidth];
        self.editSizeHeight = [[UITextField alloc] initWithFrame:CGRectMake(labelSizeX.frame.origin.x + labelSizeX.frame.size.width, labelSize.frame.origin.y, editSizeWidthValue, labelSize.frame.size.height)];
        [self.editSizeHeight addTarget:self action:@selector(textFieldEditingChanged) forControlEvents:UIControlEventEditingChanged];
        [self.editSizeHeight addTarget:self.editSizeHeight action:@selector(resignFirstResponder) forControlEvents:UIControlEventEditingDidEndOnExit];
        self.editSizeHeight.keyboardType = UIKeyboardTypeDecimalPad;
        self.editSizeHeight.placeholder = @"height";
        self.editSizeHeight.returnKeyType = UIReturnKeyDone;
        self.editSizeHeight.text = [self.targetButton.properties[@"height"] stringValue];
        self.editSizeHeight.textAlignment = NSTextAlignmentCenter;
        [self.scrollView addSubview:self.editSizeHeight];
        currentY += labelSize.frame.size.height + 15.0;
    }


    if ([self.targetButton isKindOfClass:ControlDrawer.class]) {
        // Property: Orientation
        self.arrOrientation = @[@"DOWN", @"LEFT", @"UP", @"RIGHT", @"FREE"];
        UILabel *labelOrientation = [self addLabel:localize(@"custom_controls.button_edit.orientation", nil)];
        self.ctrlOrientation = [[UISegmentedControl alloc] initWithItems:self.arrOrientation];
        [self.ctrlOrientation addTarget:self action:@selector(orientationValueChanged:) forControlEvents:UIControlEventValueChanged];
        self.ctrlOrientation.frame = CGRectMake(labelOrientation.frame.size.width + 5.0, currentY - 5.0, width - labelOrientation.frame.size.width - 5.0, 30.0);
        self.ctrlOrientation.selectedSegmentIndex = [self.arrOrientation indexOfObject:
            ((ControlDrawer *)self.targetButton).drawerData[@"orientation"]];
        [self.scrollView addSubview:self.ctrlOrientation];
        currentY += labelOrientation.frame.size.height + 15.0;
    } else if ([self.targetButton isKindOfClass:ControlJoystick.class]) {
        // Property: Forward lock
        UILabel *labelFwdLock = [self addLabel:localize(@"custom_controls.button_edit.forward_lock", nil)];
        self.switchFwdLock = [[UISwitch alloc] initWithFrame:CGRectMake(width - 62.0, currentY - 5.0, 50.0, 30)];
        [self.switchFwdLock setOn:[self.targetButton.properties[@"forwardLock"] boolValue] animated:NO];
        [self.scrollView addSubview:self.switchFwdLock];
        currentY += labelFwdLock.frame.size.height + 15.0;
    } else {
        // Property: Mapping
        UILabel *labelMapping = [self addLabel:localize(@"custom_controls.button_edit.mapping", nil)];

        self.editMapping = [[UITextView alloc] initWithFrame:CGRectMake(0,0,1,1)];
        self.editMapping.text = @"\n\n\n";
        [self.editMapping sizeToFit];
        self.editMapping.scrollEnabled = NO;
        self.editMapping.frame = CGRectMake(labelMapping.frame.size.width + 5.0, labelMapping.frame.origin.y, width - labelMapping.frame.size.width - 5.0, self.editMapping.frame.size.height);

        self.pickerMapping = [[UIPickerView alloc] init];
        self.pickerMapping.delegate = self;
        self.pickerMapping.dataSource = self;
        NSArray *codes = self.targetButton.properties[@"keycodes"];
        // Preserve unknown legacy/mod key mappings instead of silently clearing them.
        for (NSNumber *key in codes) if ([key isKindOfClass:NSNumber.class] && ![self.keyValueMap containsObject:key]) {
            [self.keyValueMap addObject:key];
            [self.keyCodeMap addObject:[NSString stringWithFormat:@"Key %@",key]];
        }
        [self.pickerMapping reloadAllComponents];
        for (int i=0;i<4;i++) {
            NSUInteger row = [self.keyValueMap indexOfObject:i < codes.count ? codes[i] : @0];
            [self.pickerMapping selectRow:row == NSNotFound ? [self.keyValueMap indexOfObject:@0] : row inComponent:i animated:NO];
        }
        [self pickerView:self.pickerMapping didSelectRow:0 inComponent:0];

        self.editMapping.inputAccessoryView = editPickToolbar;
        self.editMapping.inputView = self.pickerMapping;
        [self.scrollView addSubview:self.editMapping];
        currentY += self.editMapping.frame.size.height + 15.0;
    }


    if (![self.targetButton isKindOfClass:ControlJoystick.class]) {
        // Property: Toggleable
        UILabel *labelToggleable = [self addLabel:localize(@"custom_controls.button_edit.toggleable", nil)];
        self.switchToggleable = [[UISwitch alloc] initWithFrame:CGRectMake(width - 62.0, currentY - 5.0, 50.0, 30)];
        [self.switchToggleable setOn:[self.targetButton.properties[@"isToggle"] boolValue] animated:NO];
        [self.scrollView addSubview:self.switchToggleable];
        currentY += labelToggleable.frame.size.height + 15.0;


        // Property: Mouse pass
        UILabel *labelMousePass = [self addLabel:localize(@"custom_controls.button_edit.mouse_pass", nil)];
        self.switchMousePass = [[UISwitch alloc] initWithFrame:CGRectMake(width - 62.0, currentY - 5.0, 50.0, 30)];
        [self.switchMousePass setOn:[self.targetButton.properties[@"passThruEnabled"] boolValue]];
        [self.scrollView addSubview:self.switchMousePass];
        currentY += labelMousePass.frame.size.height + 15.0;


        // Property: Swipeable
        UILabel *labelSwipeable = [self addLabel:localize(@"custom_controls.button_edit.swipeable", nil)];
        self.switchSwipeable = [[UISwitch alloc] initWithFrame:CGRectMake(width - 62.0, currentY - 5.0, 50.0, 30)];
        [self.switchSwipeable setOn:[self.targetButton.properties[@"isSwipeable"] boolValue]];
        [self.scrollView addSubview:self.switchSwipeable];
        currentY += labelSwipeable.frame.size.height + 15.0;
    }


    // Property: Background color
    UILabel *labelBGColor = [self addLabel:localize(@"custom_controls.button_edit.bg_color", nil)];
    self.colorWellBackground = [[UIColorWell alloc] initWithFrame:CGRectMake(width - 42.0, currentY - 5.0, 30.0, 30.0)];
    [self.colorWellBackground addTarget:self action:@selector(colorWellChanged) forControlEvents:UIControlEventValueChanged];
    self.colorWellBackground.selectedColor = convertARGB2UIColor([self.targetButton.properties[@"bgColor"] intValue]);
    [self.scrollView addSubview:self.colorWellBackground];
    currentY += labelBGColor.frame.size.height + 15.0;

    // Property: Stroke width
    UILabel *labelStrokeWidth = [self addLabel:localize(@"custom_controls.button_edit.stroke_width", nil)];
    self.sliderStrokeWidth = [[DBNumberedSlider alloc] initWithFrame:CGRectMake(labelStrokeWidth.frame.size.width + 5.0, currentY - 5.0, width - labelStrokeWidth.frame.size.width - 5.0, 30.0)];
    self.sliderStrokeWidth.continuous = YES;
    self.sliderStrokeWidth.maximumValue = MAX([self.targetButton.properties[@"width"] intValue], [self.targetButton.properties[@"height"] intValue]) / 2;
    self.sliderStrokeWidth.tag = TAG_SLIDER_STROKEWIDTH;
    self.sliderStrokeWidth.value = [self.targetButton.properties[@"strokeWidth"] intValue];
    [self.sliderStrokeWidth addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
    [self.scrollView addSubview:self.sliderStrokeWidth];
    currentY += labelStrokeWidth.frame.size.height + 15.0;


    // Property: Stroke color
    UILabel *labelStrokeColor = [self addLabel:localize(@"custom_controls.button_edit.stroke_color", nil)];
    self.colorWellStroke = [[UIColorWell alloc] initWithFrame:CGRectMake(width - 42.0, currentY - 5.0, 30.0, 30.0)];
    [self.colorWellStroke addTarget:self action:@selector(colorWellChanged) forControlEvents:UIControlEventValueChanged];
    self.colorWellStroke.selectedColor = convertARGB2UIColor([self.targetButton.properties[@"strokeColor"] intValue]);
    [self.scrollView addSubview:self.colorWellStroke];
    currentY += labelStrokeColor.frame.size.height + 15.0;


    // Property: Corner radius
    if (![self.targetButton isKindOfClass:ControlJoystick.class]) {
        UILabel *labelCornerRadius = [self addLabel:localize(@"custom_controls.button_edit.corner_radius", nil)];
        self.sliderCornerRadius = [[DBNumberedSlider alloc] initWithFrame:CGRectMake(labelCornerRadius.frame.size.width + 5.0, currentY - 5.0, width - labelCornerRadius.frame.size.width - 5.0, 30.0)];
        self.sliderCornerRadius.continuous = YES;
        self.sliderCornerRadius.maximumValue = 100;
        self.sliderCornerRadius.value = [self.targetButton.properties[@"cornerRadius"] intValue];
        [self.sliderCornerRadius addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
        [self.scrollView addSubview:self.sliderCornerRadius];
        currentY += labelCornerRadius.frame.size.height + 15.0;
    }


    // Property: Button Opacity
    UILabel *labelOpacity = [self addLabel:localize(@"custom_controls.button_edit.opacity", nil)];
    self.sliderOpacity = [[DBNumberedSlider alloc] initWithFrame:CGRectMake(labelOpacity.frame.size.width + 5.0, currentY - 5.0, width - labelOpacity.frame.size.width - 5.0, 30.0)];
    self.sliderOpacity.continuous = YES;
    self.sliderOpacity.minimumValue = 1;
    self.sliderOpacity.maximumValue = 100;
    self.sliderOpacity.value = [self.targetButton.properties[@"opacity"] floatValue] * 100.0;
    [self.sliderOpacity addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
    [self.scrollView addSubview:self.sliderOpacity];
    currentY += labelOpacity.frame.size.height + 15.0;


    if (![self.targetButton isKindOfClass:ControlJoystick.class]) {
        UILabel *label = [self addLabel:localize(@"dragon.hud.icon",nil)];
        self.hudSymbol = [UIButton buttonWithType:UIButtonTypeSystem];
        self.hudSymbol.frame = CGRectMake(label.frame.size.width+8,currentY-4,MAX(60,width-label.frame.size.width-12),34);
        [self refreshHUDSymbol];
        [self.hudSymbol addTarget:self action:@selector(chooseHUDSymbol:) forControlEvents:UIControlEventPrimaryActionTriggered];
        [self.scrollView addSubview:self.hudSymbol];
        currentY += 42;
        UILabel *fontLabel = [self addLabel:localize(@"dragon.hud.font",nil)];
        self.hudFont = [[DBNumberedSlider alloc] initWithFrame:CGRectMake(fontLabel.frame.size.width+5,currentY-5,MAX(60,width-fontLabel.frame.size.width-5),30)];
        self.hudFont.minimumValue = 0;
        self.hudFont.maximumValue = 32;
        self.hudFont.value = [self.targetButton.properties[@"dragonFontSize"] floatValue];
        [self.hudFont addTarget:self action:@selector(hudFontChanged:) forControlEvents:UIControlEventValueChanged];
        [self.scrollView addSubview:self.hudFont];
        currentY += 40;
    }

    // Property: Visibility
    self.arrVisibility = @[localize(@"Always", nil), localize(@"In game", nil), localize(@"In menu", nil)];
    UILabel *labelVisibility = [self addLabel:localize(@"custom_controls.button_edit.visibility", nil)];
    self.ctrlVisibility = [[UISegmentedControl alloc] initWithItems:self.arrVisibility];
    [self.ctrlVisibility addTarget:self action:@selector(visibilityValueChanged:) forControlEvents:UIControlEventValueChanged];
    self.ctrlVisibility.frame = CGRectMake(labelVisibility.frame.size.width + 5.0, currentY - 5.0, width - labelVisibility.frame.size.width - 5.0, 30.0);
    BOOL displayInGame = [self.targetButton.properties[@"displayInGame"] boolValue];
    BOOL displayInMenu = [self.targetButton.properties[@"displayInMenu"] boolValue];
    if (displayInGame && displayInMenu) {
        self.ctrlVisibility.selectedSegmentIndex = VISIBILITY_ALWAYS;
    } else if (displayInGame) {
        self.ctrlVisibility.selectedSegmentIndex = VISIBILITY_IN_GAME;
    } else if (displayInMenu) {
        self.ctrlVisibility.selectedSegmentIndex = VISIBILITY_IN_MENU;
    } // else the segment is not chosen
    [self.scrollView addSubview:self.ctrlVisibility];
    currentY += labelVisibility.frame.size.height + 15.0;

    self.scrollView.contentSize = CGSizeMake(self.scrollView.contentSize.width, currentY);
}

#pragma mark - Gesture callback
- (void)dragViewController:(UIPanGestureRecognizer *)sender {
    static CGPoint lastPoint;
    CGPoint point = [sender translationInView:self.view];
    if (sender.state != UIGestureRecognizerStateBegan) {
        CGRect rect = self.view.subviews[0].frame;
        rect.origin.x = clamp(rect.origin.x - lastPoint.x + point.x, -self.view.frame.size.width/2, self.view.frame.size.width - sender.view.frame.size.width/2);
        rect.origin.y = clamp(rect.origin.y - lastPoint.y + point.y, 0, self.view.frame.size.height - sender.view.frame.size.height);
        self.view.subviews[0].frame = rect;
    }
    lastPoint = point;
}

#pragma mark - Color picker functions

- (void)refreshHUDSymbol {
    NSString *symbol = self.targetButton.properties[@"dragonSymbol"];
    [self.hudSymbol setTitle:symbol.length ? symbol : localize(@"dragon.hud.text_only",nil) forState:UIControlStateNormal];
    [self.hudSymbol setImage:symbol.length ? [UIImage systemImageNamed:symbol] : nil forState:UIControlStateNormal];
}
- (void)chooseHUDSymbol:(UIButton *)sender {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:localize(@"dragon.hud.icon",nil) message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSString *symbol in @[@"",@"arrow.up",@"arrow.down",@"arrow.left",@"arrow.right",@"scope",@"hand.tap",@"bolt.fill",@"flame.fill",@"shield.fill",@"bag.fill",@"figure.run",@"eye",@"keyboard",@"pause.fill"]) {
        [sheet addAction:[UIAlertAction actionWithTitle:symbol.length ? symbol : localize(@"dragon.hud.text_only",nil)
            style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
                self.targetButton.properties[@"dragonSymbol"] = symbol;
                [self.targetButton update]; [self refreshHUDSymbol];
            }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"dragon.hud.cancel",nil) style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView=sender; sheet.popoverPresentationController.sourceRect=sender.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)hudFontChanged:(DBNumberedSlider *)sender {
    self.targetButton.properties[@"dragonFontSize"] = @((NSInteger)sender.value);
    [self.targetButton update];
}
- (void)colorWellChanged {
    self.targetButton.properties[@"bgColor"] = @(convertUIColor2ARGB(self.colorWellBackground.selectedColor));
    self.targetButton.properties[@"strokeColor"] = @(convertUIColor2ARGB(self.colorWellStroke.selectedColor));
    [self.targetButton update];
}

 - (void)textFieldEditingChanged {
    if (self.editName) self.targetButton.properties[@"name"] = self.editName.text ?: @"";
    CGFloat w = self.editSizeWidth.text.floatValue, h = self.editSizeHeight.text.floatValue;
    if (self.editSizeWidth && w >= 16 && w <= 1000) self.targetButton.properties[@"width"] = @(w);
    if (self.editSizeHeight && h >= 16 && h <= 1000) self.targetButton.properties[@"height"] = @(h);
    if ([self.targetButton isKindOfClass:ControlJoystick.class]) self.targetButton.properties[@"height"] = self.targetButton.properties[@"width"];
    [self.targetButton update];
}

#pragma mark - Control editor
- (void)actionEditCancel {
    [self.targetButton.properties setDictionary:DragonHUDCopy(self.oldProperties)];
    if (self.oldOrientation) {
        ControlDrawer *drawer = (ControlDrawer *)self.targetButton;
        drawer.drawerData[@"orientation"] = self.oldOrientation;
        for (NSUInteger i=0;i<MIN(drawer.buttons.count,self.oldDrawerChildren.count);i++)
            [((ControlButton *)drawer.buttons[i]).properties setDictionary:DragonHUDCopy(self.oldDrawerChildren[i])];
    }
    [self.targetButton update];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)actionEditFinish {
    if (self.switchFwdLock) {
        self.targetButton.properties[@"forwardLock"] = @(self.switchFwdLock.isOn);
    }
    if (self.switchToggleable) self.targetButton.properties[@"isToggle"]=@(self.switchToggleable.isOn);
    if (self.switchMousePass) self.targetButton.properties[@"passThruEnabled"]=@(self.switchMousePass.isOn);
    if (self.switchSwipeable) self.targetButton.properties[@"isSwipeable"]=@(self.switchSwipeable.isOn);

    NSMutableDictionary *newProperties = DragonHUDCopy(self.targetButton.properties);
    CustomControlsViewController *editor = (CustomControlsViewController *)self.presentingViewController;
    if (self.oldOrientation) {
        ControlDrawer *drawer = (ControlDrawer *)self.targetButton;
        NSDictionary *before = @{@"properties":self.oldProperties, @"orientation":self.oldOrientation, @"children":self.oldDrawerChildren ?: @[]};
        NSMutableArray *children = [NSMutableArray new];
        for (ControlButton *child in drawer.buttons) [children addObject:DragonHUDCopy(child.properties)];
        NSDictionary *after = @{@"properties":newProperties, @"orientation":drawer.drawerData[@"orientation"], @"children":children};
        if (![before isEqual:after]) [editor doUpdateDrawerState:drawer from:before to:after];
    } else if (![self.oldProperties isEqual:newProperties]) {
        [editor doUpdateButton:self.targetButton from:self.oldProperties to:newProperties];
    }
    self.oldProperties = nil;
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)orientationValueChanged:(UISegmentedControl *)sender {
    ((ControlDrawer *)self.targetButton).drawerData[@"orientation"] =
        self.arrOrientation[sender.selectedSegmentIndex];
    [(ControlDrawer *)self.targetButton syncButtons];
}

- (void)sliderValueChanged:(DBNumberedSlider *)sender {
    if (sender.tag == TAG_SLIDER_STROKEWIDTH) {
        self.colorWellStroke.enabled = sender.value != 0;
        self.targetButton.properties[@"strokeWidth"] = @((NSInteger) self.sliderStrokeWidth.value);
    } else {
        [sender setValue:(NSInteger)sender.value animated:NO];
        self.targetButton.properties[@"cornerRadius"] = @((NSInteger) self.sliderCornerRadius.value);
        self.targetButton.properties[@"opacity"] = @(self.sliderOpacity.value / 100.0);
    }
    [self.targetButton update];
}

- (void)visibilityValueChanged:(UISegmentedControl *)sender {
    self.targetButton.properties[@"displayInGame"] = [NSNumber numberWithBool:sender.selectedSegmentIndex != VISIBILITY_IN_MENU];
    self.targetButton.properties[@"displayInMenu"] = [NSNumber numberWithBool:sender.selectedSegmentIndex != VISIBILITY_IN_GAME];
}

#pragma mark - UIPickerView stuff
- (UIView *)pickerView:(UIPickerView *)pickerView viewForRow:(NSInteger)row forComponent:(NSInteger)component reusingView:(UIView *)view
{
    UILabel *label = (UILabel *)view;
    if (label == nil) {
        label = [UILabel new];
        label.adjustsFontSizeToFitWidth = YES;
        label.minimumScaleFactor = 0.5;
        label.textAlignment = NSTextAlignmentCenter;
    }
    label.text = [self pickerView:pickerView titleForRow:row forComponent:component];

    return label;
}

- (void)pickerView:(UIPickerView *)pickerView didSelectRow:(NSInteger)row inComponent:(NSInteger)component {
    self.editMapping.text = [NSString stringWithFormat:@"1: %@\n2: %@\n3: %@\n4: %@",
        self.keyCodeMap[[pickerView selectedRowInComponent:0]],
        self.keyCodeMap[[pickerView selectedRowInComponent:1]],
        self.keyCodeMap[[pickerView selectedRowInComponent:2]],
        self.keyCodeMap[[pickerView selectedRowInComponent:3]]
    ];

    NSMutableArray *keys = [NSMutableArray arrayWithCapacity:4];
    for (int i=0;i<4;i++) [keys addObject:self.keyValueMap[[self.pickerMapping selectedRowInComponent:i]]];
    self.targetButton.properties[@"keycodes"] = keys;
}

- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)thePickerView {
    return 4;
}

- (NSInteger)pickerView:(UIPickerView *)pickerView numberOfRowsInComponent:(NSInteger)component {
    return self.keyCodeMap.count;
}

- (NSString *)pickerView:(UIPickerView *)pickerView titleForRow:(NSInteger)row forComponent:(NSInteger)component {
    return self.keyCodeMap[row];
}

- (void)closeTextField {
    [self.editMapping endEditing:YES];
}

@end
