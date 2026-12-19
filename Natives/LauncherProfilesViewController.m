#import <QuartzCore/QuartzCore.h>
#import "LauncherMenuViewController.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherNewsViewController.h"
#import "LauncherNavigationController.h"
#import "LauncherPreferences.h"
#import "LauncherPrefGameDirViewController.h"
#import "LauncherPrefManageJREViewController.h"
#import "LauncherPrefContCfgViewController.h"
#import "LauncherProfileEditorViewController.h"
#import "LauncherProfilesViewController.h"
#import "DragonGlassStyle.h"
#import "DragonLobby.h"
#import "DragonValley.h"
#import "DragonLivingWorld.h"
#import "SceneDelegate.h"
#import "external/UnzipKit/UnzipKit.h"
#import <GameController/GameController.h>
#import "input/DragonNavigationMode.h"
#import "input/DragonModBindings.h"
#import "customcontrols/CustomControlsUtils.h"
#import "glfw_keycodes.h"
//#import "NSFileManager+NRFileManager.h"
#import "PLProfiles.h"
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
#import "UIKit+AFNetworking.h"
#pragma clang diagnostic pop
#import "UIKit+hook.h"
#import "installer/FabricInstallViewController.h"
#import "installer/ForgeInstallViewController.h"
#import "installer/ModpackInstallViewController.h"
#import "ios_uikit_bridge.h"
#import "utils.h"

// Display only: never rewrite the saved version identifier.
static NSString *DragonDisplayVersion(NSString *version) {
    if (!version.length) return @"";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"^([0-9]+(?:\\.[0-9]+)+)-Forge([0-9.]+)(?:-[0-9.]+)?$" options:NSRegularExpressionCaseInsensitive error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:version options:0 range:NSMakeRange(0, version.length)];
    if (!match) return version;
    return [NSString stringWithFormat:@"Minecraft %@  •  Forge %@", [version substringWithRange:[match rangeAtIndex:1]], [version substringWithRange:[match rangeAtIndex:2]]];
}

typedef NS_ENUM(NSUInteger, LauncherProfilesTableSection) {
    kInstances,
    kProfiles
};

@interface LauncherProfilesViewController () //<UIContextMenuInteractionDelegate>

@property(nonatomic) UIBarButtonItem *createButtonItem;
@end

@implementation LauncherProfilesViewController

- (id)init {
    self = [super init];
    self.title = localize(@"Profiles", nil);
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    return self;
}

- (NSString *)imageName {
    return @"MenuProfiles";
}

- (void)viewDidLoad
{
    [super viewDidLoad];

    UIMenu *createMenu = [UIMenu menuWithTitle:localize(@"profile.title.create", nil) image:nil identifier:nil
    options:UIMenuOptionsDisplayInline
    children:@[
        [UIAction
            actionWithTitle:@"Vanilla" image:nil
            identifier:@"vanilla" handler:^(UIAction *action) {
                [self actionEditProfile:@{
                    @"name": @"",
                    @"lastVersionId": @"latest-release"}];
            }],
#if 0 // TODO
        [UIAction
            actionWithTitle:@"OptiFine" image:nil
            identifier:@"optifine" handler:createHandler],
#endif
        [UIAction
            actionWithTitle:@"Fabric/Quilt" image:nil
            identifier:@"fabric_or_quilt" handler:^(UIAction *action) {
                [self actionCreateFabricProfile];
            }],
        [UIAction
            actionWithTitle:@"Forge" image:nil
            identifier:@"forge" handler:^(UIAction *action) {
                [self actionCreateForgeProfile];
            }],
        [UIAction
            actionWithTitle:@"Modpack" image:nil
            identifier:@"modpack" handler:^(UIAction *action) {
                [self actionCreateModpackProfile];
            }]
    ]];
    self.createButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd menu:createMenu];
    if(@available(iOS 19.0, *)) {
        self.createButtonItem.sharesBackground = NO;
    }

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    DragonStyleTable(self.tableView, @"DragonBackdrop");
    self.tableView.rowHeight=UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight=70;
    self.tableView.tintColor=[UIColor colorWithRed:.89 green:.76 blue:.62 alpha:1];
    self.createButtonItem.accessibilityLabel=localize(@"profile.title.create",nil);
    if (@available(iOS 15.0, *)) self.tableView.sectionHeaderTopPadding = 12;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];

    // Put navigation buttons back in place
    self.navigationItem.rightBarButtonItems = @[[sidebarViewController drawAccountButton], self.createButtonItem];

    // Pickup changes made in the profile editor and switching instance
    [PLProfiles updateCurrent];
    [self.tableView reloadData];
    [self.navigationController performSelector:@selector(reloadProfileList)];
}

- (void)actionTogglePrefIsolation:(UISwitch *)sender {
    if (!sender.isOn) {
        setPrefBool(@"internal.isolated", NO);
    }
    toggleIsolatedPref(sender.isOn);
}

- (void)actionCreateFabricProfile {
    FabricInstallViewController *vc = [FabricInstallViewController new];
    [self presentNavigatedViewController:vc];
}

- (void)actionCreateForgeProfile {
    ForgeInstallViewController *vc = [ForgeInstallViewController new];
    [self presentNavigatedViewController:vc];
}

- (void)actionCreateModpackProfile {
    ModpackInstallViewController *vc = [ModpackInstallViewController new];
    [self presentNavigatedViewController:vc];
}

- (void)actionEditProfile:(NSDictionary *)profile {
    LauncherProfileEditorViewController *vc = [LauncherProfileEditorViewController new];
    vc.profile = profile.mutableCopy;
    [self presentNavigatedViewController:vc];
}

- (void)presentNavigatedViewController:(UIViewController *)vc {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    //nav.navigationBar.prefersLargeTitles = YES;
    [self presentViewController:nav animated:YES completion:nil];
}

#pragma mark Table view

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case 0: return localize(@"profile.section.instance", nil);
        case 1: return localize(@"profile.section.profiles", nil);
    }
    return nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case 0: return 2;
        case 1: return [PLProfiles.current.profiles count];
    }
    return 0;
}

- (void)setupInstanceCell:(UITableViewCell *) cell atRow:(NSInteger)row {
    cell.userInteractionEnabled = !getenv("DEMO_LOCK");
    if (row == 0) {
        cell.imageView.image = [UIImage systemImageNamed:@"folder"];
        cell.textLabel.text = localize(@"preference.title.game_directory", nil);
        cell.detailTextLabel.text = getenv("DEMO_LOCK") ? @".demo" : getPrefObject(@"general.game_directory");
    } else {
        NSString *imageName;
        if (@available(iOS 15.0, *)) {
            imageName = @"folder.badge.gearshape";
        } else {
            imageName = @"folder.badge.gear";
        }
        cell.imageView.image = [UIImage systemImageNamed:imageName];
        cell.textLabel.text = localize(@"profile.title.separate_preference", nil);
        cell.detailTextLabel.text = localize(@"dragon.isolation.short", nil);
        UISwitch *view = [UISwitch new];
        view.onTintColor = [UIColor colorWithRed:217/255.0 green:22/255.0 blue:32/255.0 alpha:1];
        [view setOn:getPrefBool(@"internal.isolated") animated:NO];
        [view addTarget:self action:@selector(actionTogglePrefIsolation:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = view;
    }
}

- (void)setupProfileCell:(UITableViewCell *) cell atRow:(NSInteger)row {
    NSMutableDictionary *profile = PLProfiles.current.profiles.allValues[row];

    cell.textLabel.text = profile[@"name"];
    cell.detailTextLabel.text = DragonDisplayVersion(profile[@"lastVersionId"]);
    cell.imageView.layer.magnificationFilter = kCAFilterLinear;

    UIImage *fallbackImage = [[UIImage imageNamed:@"DefaultProfile"] _imageWithSize:CGSizeMake(40, 40)];
    [cell.imageView setImageWithURL:[NSURL URLWithString:profile[@"icon"]] placeholderImage:fallbackImage];
}

- (UITableViewCell *)tableView:(nonnull UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    NSString *cellID = indexPath.section == kInstances ? @"InstanceCell" : @"ProfileCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellID];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellID];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.detailTextLabel.numberOfLines = 0;
        cell.detailTextLabel.lineBreakMode = NSLineBreakByWordWrapping;
        if (indexPath.section == kProfiles) {
            cell.imageView.frame = CGRectMake(0, 0, 40, 40);
            cell.imageView.isSizeFixed = YES;
        }
    } else {
        cell.imageView.image = nil;
        cell.userInteractionEnabled = YES;
        cell.accessoryView = nil;
    }

    if (indexPath.section == kInstances) {
        [self setupInstanceCell:cell atRow:indexPath.row];
    } else {
        [self setupProfileCell:cell atRow:indexPath.row];
    }

    cell.backgroundColor = DragonGlassCard();
    cell.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(13,15,13,15);
    cell.textLabel.numberOfLines=0;
    cell.imageView.tintColor=self.tableView.tintColor;
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    cell.detailTextLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.detailTextLabel.adjustsFontForContentSizeCategory = YES;
    cell.accessoryType = cell.accessoryView?UITableViewCellAccessoryNone:UITableViewCellAccessoryDisclosureIndicator;
    cell.detailTextLabel.textColor=UIColor.secondaryLabelColor;
    if (indexPath.section == kProfiles) {
        BOOL selected = [PLProfiles.current.selectedProfileName isEqualToString:PLProfiles.current.profiles.allValues[indexPath.row][@"name"]];
        if (selected) {
            cell.backgroundColor = DragonGlassSelected();
            cell.detailTextLabel.textColor=self.tableView.tintColor;
            cell.accessoryType = UITableViewCellAccessoryCheckmark;
            cell.accessibilityTraits |= UIAccessibilityTraitSelected;
        } else {
            cell.accessibilityTraits &= ~UIAccessibilityTraitSelected;
        }
    }
    cell.textLabel.enabled = cell.detailTextLabel.enabled = cell.userInteractionEnabled;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:NO];

    if (indexPath.section == kInstances) {
        if (indexPath.row == 0) {
            [self.navigationController pushViewController:[LauncherPrefGameDirViewController new] animated:YES];
        }
        return;
    }

    [self actionEditProfile:PLProfiles.current.profiles.allValues[indexPath.row]];
}

#pragma mark Context Menu configuration

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath
{
    if (editingStyle != UITableViewCellEditingStyleDelete) return;

    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:indexPath];
    NSString *title = localize(@"preference.title.confirm", nil);
    // reusing the delete runtime message
    NSString *message = [NSString stringWithFormat:localize(@"preference.title.confirm.delete_runtime", nil), cell.textLabel.text];
    UIAlertController *confirmAlert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleActionSheet];
    confirmAlert.popoverPresentationController.sourceView = cell;
    confirmAlert.popoverPresentationController.sourceRect = cell.bounds;
    UIAlertAction *ok = [UIAlertAction actionWithTitle:localize(@"OK", nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        [PLProfiles.current.profiles removeObjectForKey:cell.textLabel.text];
        if ([PLProfiles.current.selectedProfileName isEqualToString:cell.textLabel.text]) {
            // The one being deleted is the selected one, switch to the random one now
            PLProfiles.current.selectedProfileName = PLProfiles.current.profiles.allKeys[0];
            [self.navigationController performSelector:@selector(reloadProfileList)];
        } else {
            [PLProfiles.current save];
        }
        [tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
    }];
    UIAlertAction *cancel = [UIAlertAction actionWithTitle:localize(@"Cancel", nil) style:UIAlertActionStyleCancel handler:nil];
    [confirmAlert addAction:cancel];
    [confirmAlert addAction:ok];
    [self presentViewController:confirmAlert animated:YES completion:nil];
}

- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath
{
    if (indexPath.section == kInstances || PLProfiles.current.profiles.count==1) {
        return UITableViewCellEditingStyleNone;
    }
    return UITableViewCellEditingStyleDelete;
}

@end


#pragma mark - Dragon Launcher home dashboard

static UIColor *DragonGold(void) {
    return [UIColor colorWithRed:228/255.0 green:194/255.0 blue:159/255.0 alpha:1];
}
static UIColor *DragonRed(void) {
    return [UIColor colorWithRed:217/255.0 green:22/255.0 blue:32/255.0 alpha:1];
}
static UIColor *DragonPanel(void) {
    return DragonGlassCard();
}

// Read only the standard skin from a previously installed vanilla client.
// User-imported skins always win. No download or writes inside the game directory.
static UIImage *DragonClientSkin(NSString *gameDir) {
    for(NSString *version in @[@"1.7.10",@"1.20.1"]){
        NSString *jar=[gameDir stringByAppendingPathComponent:
            [NSString stringWithFormat:@"versions/%@/%@.jar",version,version]];
        NSDictionary *attrs=[NSFileManager.defaultManager attributesOfItemAtPath:jar error:nil];
        if(![attrs.fileType isEqualToString:NSFileTypeRegular] || attrs.fileSize>128*1024*1024)continue;
        NSError *error=nil;
        UZKArchive *archive=[[UZKArchive alloc] initWithPath:jar error:&error];
        for(UZKFileInfo *entry in [archive listFileInfo:&error]){
            if(![entry.filename isEqualToString:@"assets/minecraft/textures/entity/steve.png"] &&
               ![entry.filename isEqualToString:@"assets/minecraft/textures/entity/player/wide/steve.png"])continue;
            if(entry.uncompressedSize<33 || entry.uncompressedSize>262144)continue;
            NSData *data=[archive extractData:entry error:&error];
            const unsigned char *bytes=data.bytes;
            if(data.length!=entry.uncompressedSize || memcmp(bytes,"\211PNG\r\n\032\n\0\0\0\015IHDR\0\0\0\100\0\0\0",23)
                || (bytes[23]!=32 && bytes[23]!=64))continue;
            UIImage *image=[UIImage imageWithData:data];
            if(image.CGImage && !image.images.count && CGImageGetWidth(image.CGImage)==64 &&
               CGImageGetHeight(image.CGImage)==bytes[23])return image;
        }
    }
    return nil;
}

// An app-owned modal keeps the native gamepad scope isolated from the lobby.
#import "DragonCatalog.h"

@interface DragonLobbyChoices : UIViewController
@property(nonatomic,strong) NSArray<NSData *> *skins;
@property(nonatomic,copy) NSArray<NSString *> *rows;
@property(nonatomic,copy) void (^choice)(NSInteger);
@property(nonatomic,strong) UIView *card;
@property(nonatomic,strong) UILabel *heading;
@property(nonatomic,strong) UIScrollView *list;
@property(nonatomic,strong) UIButton *cancel;
@end
@implementation DragonLobbyChoices
- (BOOL)dragonGamepadForceSelection { return YES; }
- (void)choose:(UIButton *)button {
    if(self.isBeingDismissed || !self.view.userInteractionEnabled)return;
    self.view.userInteractionEnabled=NO;
    void (^action)(NSInteger)=self.choice;
    NSInteger index=button.tag;
    [self dismissViewControllerAnimated:!UIAccessibilityIsReduceMotionEnabled() completion:^{
        if(index>=0 && action)action(index);
    }];
}
- (UIButton *)row:(NSString *)name index:(NSInteger)index {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    b.tag=index;
    if(index>=2 && index-2<self.skins.count && self.skins.count){
        UIImage *png=[UIImage imageWithData:self.skins[index-2]];
        CGImageRef face=CGImageCreateWithImageInRect(png.CGImage,CGRectMake(8,8,8,8));
        if(face){
            UIImageView *thumbnail=[[UIImageView alloc] initWithFrame:CGRectMake(8,6,32,32)];
            thumbnail.layer.magnificationFilter=kCAFilterNearest;
            thumbnail.image=[UIImage imageWithCGImage:face];[b addSubview:thumbnail];CGImageRelease(face);
        }
    }
    [b setTitle:name forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    b.titleLabel.lineBreakMode=NSLineBreakByTruncatingMiddle;
    b.tintColor=UIColor.whiteColor;
    b.backgroundColor=index<0?DragonRed():[UIColor colorWithWhite:1 alpha:.09];
    b.layer.cornerRadius=11;
    [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventPrimaryActionTriggered];
    return b;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.accessibilityIdentifier=@"dragon.lobby.choices";
    self.view.backgroundColor=[UIColor colorWithWhite:0 alpha:.48];
    self.card=[UIView new];self.card.backgroundColor=[UIColor colorWithRed:.08 green:.055 blue:.075 alpha:.98];
    self.card.layer.cornerRadius=19;self.card.layer.borderWidth=1;
    self.card.layer.borderColor=[UIColor colorWithWhite:1 alpha:.24].CGColor;
    [self.view addSubview:self.card];
    self.heading=[UILabel new];self.heading.text=self.title;self.heading.textColor=UIColor.whiteColor;
    self.heading.textAlignment=NSTextAlignmentCenter;self.heading.font=[UIFont boldSystemFontOfSize:16];
    self.heading.adjustsFontSizeToFitWidth=YES;
    [self.card addSubview:self.heading];
    self.list=[UIScrollView new];[self.card addSubview:self.list];
    self.list.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    for(NSInteger i=0;i<self.rows.count;i++)[self.list addSubview:[self row:self.rows[i] index:i]];
    self.cancel=[self row:@"Voltar   ·   B" index:-1];[self.card addSubview:self.cancel];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect r=self.view.safeAreaLayoutGuide.layoutFrame;
    CGFloat w=MIN(322,r.size.width-20), h=MIN(100+48*self.rows.count,r.size.height-12);
    self.card.frame=CGRectMake(CGRectGetMidX(r)-w/2,CGRectGetMidY(r)-h/2,w,h);
    self.heading.frame=CGRectMake(12,0,w-24,40);
    self.list.frame=CGRectMake(8,40,w-16,h-100);
    self.list.contentSize=CGSizeMake(w-16,48*self.rows.count);
    for(UIView *b in self.list.subviews)if([b isKindOfClass:UIButton.class])
        b.frame=CGRectMake(4,2+b.tag*48,w-24,44);
    self.cancel.frame=CGRectMake(12,h-54,w-24,44);
}
@end

@interface DragonHomeViewController () <UIScrollViewDelegate, UIDocumentPickerDelegate>
@property(nonatomic,copy) NSString *displayedSkinKey,*importSkinKey,*skinDirectory;
@property(nonatomic) NSUInteger skinGeneration;
@property(nonatomic,strong) UIButton *skinButton,*packButton;
@property(nonatomic) BOOL lobbyVisible;
@property(nonatomic, weak) UIStackView *dragonHomeBody;
@property(nonatomic,strong) UIView *lobby;
@property(nonatomic,strong) UIScrollView *classicScroll;
@property(nonatomic,strong) DragonLobbyAvatar *figure;
@property(nonatomic,strong) DragonValley *scenery;
@property(nonatomic,strong) DragonLivingWorld *livingWorld;
@property(nonatomic) BOOL livingWorldUnavailable;
@property(nonatomic,strong) UIImageView *ground,*nightGrass;
@property(nonatomic,strong) UIImageView *mark;
@property(nonatomic,copy) NSString *displayedNick;
@property(nonatomic,strong) CAGradientLayer *shade;
@property(nonatomic,strong) UIView *routeBar,*launchCard;
@property(nonatomic,strong) UILabel *wordmark,*versionLine;
@property(nonatomic,strong) UIButton *accountShortcut,*gestureButton,*sceneButton,*pick,*start;
@property(nonatomic,strong) NSArray<UIButton *> *shortcuts;
@property(nonatomic) NSInteger sceneIndex;

@property(nonatomic, strong) NSLayoutConstraint *bannerHeight;
@property(nonatomic, strong) UIScrollView *landscapeScroll;
@property(nonatomic, strong) UIPageControl *landscapePages;
@property(nonatomic) CGFloat landscapeWidth;
@property(nonatomic, strong) UIButton *modpacksButton;
@property(nonatomic, strong) UIButton *detailsToggle;
@property(nonatomic, strong) UIView *modpacksDetails;
@property(nonatomic, strong) UIView *gameConfigDetails;
@property(nonatomic) BOOL detailsExpanded;
@property(nonatomic, strong) UIBarButtonItem *newsItem;
@property(nonatomic, strong) UILabel *profileName;
@property(nonatomic, strong) UILabel *profileVersion;
@property(nonatomic, strong) UILabel *installStatus;
@property(nonatomic, strong) UILabel *ramLabel;
@property(nonatomic, strong) UILabel *javaLabel;
@property(nonatomic, strong) UILabel *jitLabel;
@property(nonatomic, strong) UIButton *playButton;
@property(nonatomic, strong) UIButton *profileButton;
@end

@implementation DragonHomeViewController

- (instancetype)init {
    if ((self = [super init])) {
        self.title = localize(@"dragon.home", nil);
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    }
    return self;
}

- (NSString *)imageName { return @"house"; }

- (LauncherNavigationController *)dragonNav {
    return (LauncherNavigationController *)self.navigationController;
}

- (UILabel *)label:(NSString *)text style:(UIFontTextStyle)style color:(UIColor *)color {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = [UIFont preferredFontForTextStyle:style];
    label.adjustsFontForContentSizeCategory = YES;
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (UIStackView *)column:(NSArray<UIView *> *)views spacing:(CGFloat)spacing {
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:views];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = spacing;
    return stack;
}

- (UIView *)panel:(NSArray<UIView *> *)views {
    UIStackView *stack = [self column:views spacing:7];
    stack.layoutMargins = UIEdgeInsetsMake(16, 14, 16, 14);
    stack.layoutMarginsRelativeArrangement = YES;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    UIVisualEffectView *panel = DragonMaterialPanel();
    [panel.contentView addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:panel.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:panel.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:panel.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:panel.bottomAnchor]
    ]];
    return panel;
}

// A wrapper can be hidden as a stack arranged subview without forcing its
// contents (buttons, labels, margins) to zero height at required priority.
- (UIView *)collapsibleDetails:(UIView *)content {
    UIView *wrapper = [UIView new];
    wrapper.clipsToBounds = YES;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [wrapper addSubview:content];
    NSLayoutConstraint *bottom = [content.bottomAnchor constraintEqualToAnchor:wrapper.bottomAnchor];
    bottom.priority = 999;
    [NSLayoutConstraint activateConstraints:@[
        [content.topAnchor constraintEqualToAnchor:wrapper.topAnchor],
        [content.leadingAnchor constraintEqualToAnchor:wrapper.leadingAnchor],
        [content.trailingAnchor constraintEqualToAnchor:wrapper.trailingAnchor],
        bottom
    ]];
    return wrapper;
}

- (void)updateDetailsToggle {
    NSString *symbol = self.detailsExpanded ? @"chevron.up" : @"chevron.down";
    UIImage *image = [UIImage systemImageNamed:symbol
        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold]];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = self.detailsToggle.configuration;
        config.image = image;
        self.detailsToggle.configuration = config;
    } else {
        [self.detailsToggle setImage:image forState:UIControlStateNormal];
    }
    self.detailsToggle.accessibilityLabel = localize(self.detailsExpanded ?
        @"dragon.details_hide" : @"dragon.details_show", nil);
}

- (void)toggleHomeDetails:(UIButton *)sender {
    [self.view layoutIfNeeded];
    self.detailsExpanded = !self.detailsExpanded;
    [self updateDetailsToggle];
    void (^changes)(void) = ^{
        self.modpacksDetails.hidden = !self.detailsExpanded;
        self.gameConfigDetails.hidden = !self.detailsExpanded;
        self.modpacksDetails.accessibilityElementsHidden = !self.detailsExpanded;
        self.gameConfigDetails.accessibilityElementsHidden = !self.detailsExpanded;
        [self.view layoutIfNeeded];
    };
    if (UIAccessibilityIsReduceMotionEnabled()) {
        [UIView performWithoutAnimation:changes];
    } else {
        [UIView animateWithDuration:0.32 delay:0
            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction |
                UIViewAnimationOptionCurveEaseInOut
            animations:changes completion:nil];
    }
}

- (UIButton *)action:(NSString *)title icon:(NSString *)icon selector:(SEL)selector {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = [UIButtonConfiguration tintedButtonConfiguration];
        if (@available(iOS 26.0, tvOS 26.0, *)) config = [UIButtonConfiguration glassButtonConfiguration];
        config.title = title;
        config.image = [UIImage systemImageNamed:icon];
        config.imagePlacement = NSDirectionalRectEdgeLeading;
        config.imagePadding = 5;
        config.contentInsets = NSDirectionalEdgeInsetsMake(7, 5, 7, 5);
        config.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightMedium];
        config.titleTextAttributesTransformer = ^NSDictionary<NSAttributedStringKey,id> *(NSDictionary<NSAttributedStringKey,id> *incoming) {
            NSMutableDictionary *attrs = incoming.mutableCopy;
            attrs[NSFontAttributeName] = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
            return attrs;
        };
        config.baseForegroundColor = DragonGold();
        config.baseBackgroundColor = [UIColor colorWithRed:0.31 green:0.19 blue:0.21 alpha:1];
        config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        button.configuration = config;
    } else {
        [button setTitle:title forState:UIControlStateNormal];
        [button setImage:[UIImage systemImageNamed:icon] forState:UIControlStateNormal];
        button.tintColor = DragonGold();
        button.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1];
    }
    button.titleLabel.numberOfLines = 2;
    button.titleLabel.textAlignment = NSTextAlignmentCenter;
    button.accessibilityLabel = title;
    if (@available(iOS 15.0, *)) button.backgroundColor = UIColor.clearColor;
    else button.backgroundColor = DragonPanel();
    button.layer.cornerRadius = 14;
    [button addTarget:self action:selector forControlEvents:UIControlEventPrimaryActionTriggered];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:48].active = YES;
    return button;
}

- (UIStackView *)pair:(UIView *)first second:(UIView *)second {
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[first, second]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.distribution = UIStackViewDistributionFillEqually;
    row.spacing = 10;
    return row;
}

- (UIView *)landscapeCarousel {
    NSArray<NSString *> *assets = @[@"DragonHomeSunset", @"DragonHomeForest", @"DragonHomeNight"];
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.pagingEnabled = YES;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.directionalLockEnabled = YES;
    scroll.alwaysBounceVertical = NO;
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.delegate = self;
    self.landscapeScroll = scroll;
    UIStackView *pages = [UIStackView new];
    pages.axis = UILayoutConstraintAxisHorizontal;
    pages.spacing = 0;
    pages.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:pages];
    [NSLayoutConstraint activateConstraints:@[
        [pages.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [pages.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [pages.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [pages.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [pages.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor]
    ]];
    for (NSString *asset in assets) {
        UIImageView *image = [[UIImageView alloc] initWithImage:[UIImage imageNamed:asset]];
        image.backgroundColor = DragonPanel();
        image.contentMode = UIViewContentModeScaleAspectFill;
        image.clipsToBounds = YES;
        image.isAccessibilityElement = NO;
        // The artwork is high resolution; its intrinsic size must not expand the carousel.
        [image setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
        [image setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
        [image setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
        [pages addArrangedSubview:image];
        [image.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor].active = YES;
    }
    UIView *container = [UIView new];
    container.backgroundColor = DragonPanel();
    container.layer.cornerRadius = 22;
    container.layer.cornerCurve = kCACornerCurveContinuous;
    container.clipsToBounds = YES;
    [container addSubview:scroll];

    UIView *shade = [UIView new];
    shade.translatesAutoresizingMaskIntoConstraints = NO;
    shade.backgroundColor = [UIColor colorWithWhite:0 alpha:0.43];
    shade.userInteractionEnabled = NO;
    [container addSubview:shade];
    UILabel *title = [self label:@"Minecraft Java" style:UIFontTextStyleTitle2 color:UIColor.whiteColor];
    UIStackView *caption = [self column:@[title] spacing:0];
    caption.translatesAutoresizingMaskIntoConstraints = NO;
    caption.userInteractionEnabled = NO;
    [shade addSubview:caption];
    UIPageControl *dots = [UIPageControl new];
    dots.translatesAutoresizingMaskIntoConstraints = NO;
    dots.numberOfPages = assets.count;
    dots.currentPageIndicatorTintColor = UIColor.whiteColor;
    dots.pageIndicatorTintColor = [UIColor colorWithWhite:1 alpha:0.40];
    dots.accessibilityLabel = localize(@"dragon.landscape_pages", nil);
    [dots addTarget:self action:@selector(landscapePageChanged:) forControlEvents:UIControlEventValueChanged];
    self.landscapePages = dots;
    [container addSubview:dots];
    // Prefer a compact banner but allow it to grow for accessibility text sizes.
    NSLayoutConstraint *compactHeight = [container.heightAnchor constraintEqualToConstant:180];
    self.bannerHeight = compactHeight;
    compactHeight.priority = 999;
    compactHeight.active = YES;
    [NSLayoutConstraint activateConstraints:@[
        [container.heightAnchor constraintGreaterThanOrEqualToConstant:104],
        [scroll.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:container.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
        [shade.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
        [shade.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
        [shade.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
        [caption.leadingAnchor constraintEqualToAnchor:shade.leadingAnchor constant:15],
        [caption.trailingAnchor constraintEqualToAnchor:shade.trailingAnchor constant:-15],
        [caption.topAnchor constraintEqualToAnchor:shade.topAnchor constant:10],
        [caption.bottomAnchor constraintEqualToAnchor:dots.topAnchor constant:-2],
        [dots.centerXAnchor constraintEqualToAnchor:container.centerXAnchor],
        [dots.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-2],
        [dots.heightAnchor constraintEqualToConstant:30],
        [shade.topAnchor constraintGreaterThanOrEqualToAnchor:container.topAnchor]
    ]];
    return container;
}

- (void)landscapePageChanged:(UIPageControl *)sender {
    CGFloat width = self.landscapeScroll.bounds.size.width;
    [self.landscapeScroll setContentOffset:CGPointMake(width * sender.currentPage, 0)
        animated:!UIAccessibilityIsReduceMotionEnabled()];
}
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView != self.landscapeScroll || scrollView.bounds.size.width <= 0) return;
    NSInteger page = (NSInteger)round(scrollView.contentOffset.x / scrollView.bounds.size.width);
    self.landscapePages.currentPage = MAX(0, MIN(self.landscapePages.numberOfPages - 1, page));
}
- (UIButton *)lobbyButton:(NSString *)name icon:(NSString *)icon action:(SEL)action {
    UIButton *btn=[UIButton buttonWithType:UIButtonTypeSystem];
    btn.accessibilityLabel=name;
    btn.backgroundColor=[UIColor colorWithRed:.055 green:.045 blue:.075 alpha:.86];
    btn.layer.cornerRadius=13;btn.layer.borderWidth=1;
    btn.layer.borderColor=[UIColor colorWithWhite:1 alpha:.17].CGColor;
    btn.tintColor=UIColor.whiteColor;
    [btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    btn.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    if(icon){
        // A small visible tile inside the full 44-point hit target.
        UIView *tile=[[UIView alloc] initWithFrame:CGRectMake(6,6,32,32)];
        tile.userInteractionEnabled=NO;
        tile.backgroundColor=btn.backgroundColor;
        tile.layer.cornerRadius=10;
        tile.layer.borderColor=btn.layer.borderColor;tile.layer.borderWidth=1;
        btn.layer.borderWidth=0;btn.backgroundColor=UIColor.clearColor;
        if(action!=@selector(openControls) && action!=@selector(openProfiles) && action!=@selector(openModpacks)){
            [btn insertSubview:tile atIndex:0];
        }else{
            btn.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            btn.titleLabel.adjustsFontSizeToFitWidth=YES;btn.titleLabel.minimumScaleFactor=.8;
            btn.titleLabel.lineBreakMode=NSLineBreakByClipping;
            [btn setTitleColor:[UIColor colorWithRed:1 green:.54 blue:.51 alpha:1] forState:UIControlStateHighlighted];
        }
        UIImageSymbolConfiguration *style=[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold];
        [btn setImage:[UIImage systemImageNamed:icon withConfiguration:style] forState:UIControlStateNormal];
    }
    else [btn setTitle:name forState:UIControlStateNormal];
    [btn addTarget:self action:action forControlEvents:UIControlEventPrimaryActionTriggered];
    [self.lobby addSubview:btn];
    return btn;
}
- (UIView *)lobbyPanel {
    UIView *panel=[UIView new];
    panel.userInteractionEnabled=NO;
    panel.backgroundColor=[UIColor colorWithRed:.055 green:.045 blue:.075 alpha:.87];
    panel.layer.cornerRadius=18;
    panel.layer.cornerCurve=kCACornerCurveContinuous;
    panel.layer.borderWidth=1;
    panel.layer.borderColor=[UIColor colorWithWhite:1 alpha:.21].CGColor;
    [self.lobby addSubview:panel];
    return panel;
}
- (void)makeLobby {
    self.lobby=[[UIView alloc] initWithFrame:self.view.bounds];
    self.lobby.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    self.lobby.backgroundColor=[UIColor colorWithRed:.18 green:.15 blue:.37 alpha:1];
    [self.view addSubview:self.lobby];
    self.lobby.clipsToBounds=YES;
    NSInteger saved=[NSUserDefaults.standardUserDefaults integerForKey:@"dragon.home.scene"];
    self.sceneIndex=(saved>=0 && saved<3)?saved:0;
    for(NSString *name in @[UIApplicationWillResignActiveNotification,UIApplicationDidEnterBackgroundNotification,
        UIApplicationDidBecomeActiveNotification,UISceneDidActivateNotification,UISceneWillDeactivateNotification,
        UIWindowDidBecomeKeyNotification,@"DragonIntroVisibilityChanged",
        NSProcessInfoPowerStateDidChangeNotification,NSProcessInfoThermalStateDidChangeNotification,
        UIAccessibilityReduceMotionStatusDidChangeNotification]){
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(skyChanged:) name:name object:nil];
    }
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(accountChanged:) name:@"DragonLobbyAccountChanged" object:nil];
    self.scenery=[[DragonValley alloc] initWithFrame:self.lobby.bounds];
    self.scenery.contentMode=UIViewContentModeScaleAspectFill;self.scenery.clipsToBounds=YES;
    [self.lobby addSubview:self.scenery];
    self.ground=[UIImageView new];self.ground.layer.magnificationFilter=kCAFilterNearest;
    [self.lobby addSubview:self.ground];
    self.nightGrass=[[UIImageView alloc] initWithFrame:self.ground.bounds];
    self.nightGrass.layer.magnificationFilter=kCAFilterNearest;
    self.nightGrass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    self.nightGrass.hidden=YES;
    [self.ground addSubview:self.nightGrass];
    [self updateScenery];
    self.shade=[CAGradientLayer layer];
    self.shade.colors=@[(id)[UIColor colorWithWhite:0 alpha:.17].CGColor,(id)[UIColor colorWithWhite:0 alpha:0].CGColor,(id)[UIColor colorWithRed:.05 green:.01 blue:.03 alpha:.18].CGColor];
    [self.scenery.layer addSublayer:self.shade];
    self.mark=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    self.mark.contentMode=UIViewContentModeScaleAspectFit;[self.lobby addSubview:self.mark];
    self.wordmark=[self label:@"DRAGON LAUNCHER" style:UIFontTextStyleHeadline color:UIColor.whiteColor];
    self.wordmark.font=[UIFont systemFontOfSize:17 weight:UIFontWeightBlack];
    self.wordmark.adjustsFontSizeToFitWidth=YES;self.wordmark.numberOfLines=1;
    [self.lobby addSubview:self.wordmark];
    self.routeBar=[self lobbyPanel];
    self.launchCard=[self lobbyPanel];
    self.packButton=[self lobbyButton:@"Mods" icon:@"shippingbox" action:@selector(openModpacks)];
    self.shortcuts=@[self.packButton,[self lobbyButton:@"Notícias" icon:@"bell.fill" action:@selector(openNews)],
        [self lobbyButton:@"Perfis" icon:@"person.crop.rectangle" action:@selector(openProfiles)],
        [self lobbyButton:@"Controles" icon:@"gamecontroller.fill" action:@selector(openControls)],
        [self lobbyButton:@"Ajustes" icon:@"gearshape.fill" action:@selector(openSettings)]];
    self.figure=[[DragonLobbyAvatar alloc] initWithFrame:CGRectZero];[self.lobby addSubview:self.figure];
    self.figure.userInteractionEnabled=YES;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(virtualPointer:) name:@"DragonHomePointer" object:nil];
    UIPanGestureRecognizer *drag=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(lookWithPointer:)];
    drag.maximumNumberOfTouches=1;
    [self.figure addGestureRecognizer:drag];
    [self.figure addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapAvatar:)]];
    if(@available(iOS 13.0,*)){
        UIHoverGestureRecognizer *hover=[[UIHoverGestureRecognizer alloc] initWithTarget:self action:@selector(lookWithPointer:)];
        hover.cancelsTouchesInView=NO;
        [self.lobby addGestureRecognizer:hover];
    }
    self.skinButton=[self lobbyButton:@"Skin do personagem" icon:@"person.crop.square" action:@selector(skinOptions:)];
    self.gestureButton=[self lobbyButton:@"Emotes" icon:@"face.smiling" action:@selector(showGestures:)];
    self.sceneButton=[self lobbyButton:@"Fundo e paisagem" icon:@"photo" action:@selector(openLivingWorldOptions)];
    self.accountShortcut=[self lobbyButton:@"Conta" icon:nil action:@selector(lobbyAccount:)];
    self.accountShortcut.layer.cornerRadius=0;
    self.accountShortcut.layer.borderWidth=0;
    self.accountShortcut.imageView.contentMode=UIViewContentModeScaleAspectFit;
    self.accountShortcut.imageView.layer.magnificationFilter=kCAFilterNearest;
    self.accountShortcut.titleLabel.lineBreakMode=NSLineBreakByTruncatingTail;
    self.pick=[self lobbyButton:@"Perfil" icon:nil action:@selector(chooseProfile:)];
    self.pick.backgroundColor=UIColor.clearColor;
    self.pick.layer.borderWidth=0;
    self.pick.titleLabel.lineBreakMode=NSLineBreakByTruncatingTail;
    self.start=[self lobbyButton:@"Jogar" icon:nil action:@selector(play:)];
    self.start.backgroundColor=DragonRed();
    self.start.titleLabel.font=[UIFont systemFontOfSize:19 weight:UIFontWeightHeavy];
    [self.start setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    self.versionLine=[self label:@"" style:UIFontTextStyleFootnote color:UIColor.whiteColor];
    self.versionLine.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.versionLine.textColor=[UIColor colorWithWhite:1 alpha:.78];
    self.versionLine.lineBreakMode=NSLineBreakByTruncatingMiddle;
    self.versionLine.textAlignment=NSTextAlignmentCenter;self.versionLine.numberOfLines=1;
    [self.lobby addSubview:self.versionLine];
}
- (void)tapAvatar:(UITapGestureRecognizer *)tap {
    if(!self.presentedViewController)[self showGestures:self.gestureButton];
}
- (void)virtualPointer:(NSNotification *)note {
    if(!self.lobbyVisible || !self.figure.moving || self.figure.window!=note.object)return;
    NSValue *point=note.userInfo[@"point"];
    [self.figure lookAt:[self.figure convertPoint:point.CGPointValue fromView:self.figure.window] tracking:point!=nil];
}
- (void)lookWithPointer:(UIGestureRecognizer *)input {
    BOOL tracking=input.state==UIGestureRecognizerStateBegan || input.state==UIGestureRecognizerStateChanged;
    [self.figure lookAt:[input locationInView:self.figure] tracking:tracking];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    self.lobbyVisible=YES;
    [self updatePan];
    dispatch_async(dispatch_get_main_queue(),^{ [self updatePan]; });
}
- (void)skyChanged:(NSNotification *)note {
    if(!NSThread.isMainThread){
        dispatch_async(dispatch_get_main_queue(),^{ [self skyChanged:note]; });
        return;
    }
    if([note.name isEqualToString:@"DragonIntroVisibilityChanged"] && note.object!=self.lobby.window)return;
    if([note.name isEqualToString:UIApplicationWillResignActiveNotification] ||
       [note.name isEqualToString:UIApplicationDidEnterBackgroundNotification] ||
       ([note.name isEqualToString:UISceneWillDeactivateNotification] && note.object==self.lobby.window.windowScene)){
        if([note.name isEqualToString:UIApplicationDidEnterBackgroundNotification])
            self.livingWorld.pendingRise=YES;
        [self.livingWorld setAnimating:NO settle:NO];
        self.figure.moving=NO;[self.scenery wind:NO];
        [self.scenery.layer removeAnimationForKey:@"dragon.pan"];
        return;
    }
    [self updatePan];
}
- (void)updatePan {
    if(!self.scenery)return;
    NSProcessInfo *device=NSProcessInfo.processInfo;
    CGFloat distance=floor(self.lobby.bounds.size.width*.056);
    BOOL active=self.lobbyVisible && self.lobby.window && !self.lobby.hidden && distance>0 &&
        (self.lobby.window.windowScene ? self.lobby.window.windowScene.activationState==UISceneActivationStateForegroundActive :
         UIApplication.sharedApplication.applicationState==UIApplicationStateActive) &&
        !UIAccessibilityIsReduceMotionEnabled() && device.thermalState<NSProcessInfoThermalStateCritical &&
        ![self.dragonNav dragonHasDownload];
    SceneDelegate *scene=(SceneDelegate *)self.lobby.window.windowScene.delegate;
    BOOL covered=[scene isKindOfClass:SceneDelegate.class] && scene.dragonIntroCoversHome;
    // Keep the Core Animation rig alive when only the GPU needs a rest.
    self.figure.moving=active && !covered;
    BOOL hot=device.thermalState>=NSProcessInfoThermalStateSerious;
    [self updateLivingWorld:active && !covered && !hot];
    active=active && !covered && !hot;
    [self.scenery wind:active];
    if(self.figure.moving && hot && !device.lowPowerModeEnabled)[self.scenery gentleWind];
    if(self.scenery.landscapePresentation!=0){
        [self.scenery.layer removeAnimationForKey:@"dragon.pan"];
        return;
    }
    CABasicAnimation *old=(CABasicAnimation *)[self.scenery.layer animationForKey:@"dragon.pan"];
    if(active && old && [old.toValue doubleValue]==distance)return;
    [self.scenery.layer removeAnimationForKey:@"dragon.pan"];
    if(!active)return;
    // Half a cycle to each edge, returning through the center without a jump.
    CABasicAnimation *pan=[CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    pan.fromValue=@(-distance);pan.toValue=@(distance);
    pan.duration=22;pan.autoreverses=YES;pan.repeatCount=HUGE_VALF;pan.timeOffset=11;
    pan.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.scenery.layer addAnimation:pan forKey:@"dragon.pan"];
}
- (NSString *)skinKey {
    NSString *account=getPrefObject(@"internal.selected_account");
    return [@"dragon.home.skin." stringByAppendingString:account.length?account:@"-guest-"];
}
- (void)reloadSkin {
    NSString *key=[self skinKey];
    const char *game=getenv("GAME_DIR");
    NSString *dir=game?[NSString stringWithUTF8String:game]:@"";
    if([self.displayedSkinKey isEqualToString:key] && [self.skinDirectory isEqualToString:dir])return;
    self.skinDirectory=dir;
    NSUInteger ticket=++self.skinGeneration;
    self.displayedSkinKey=key;
    NSData *data=[NSUserDefaults.standardUserDefaults dataForKey:key];
    [self.figure applySkin:data?[UIImage imageWithData:data]:nil];
    if(data || !dir.length)return;
    __weak DragonHomeViewController *owner=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
        UIImage *classic=DragonClientSkin(dir);
        if(!classic)return;
        dispatch_async(dispatch_get_main_queue(),^{
            DragonHomeViewController *home=owner;
            if(home.skinGeneration==ticket && [[home skinKey] isEqualToString:key])
                [home.figure applySkin:classic];
        });
    });
}
- (NSArray<NSData *> *)skinHistory {
    NSUserDefaults *prefs=NSUserDefaults.standardUserDefaults;
    NSString *key=[self skinKey];
    NSMutableArray *history=[[prefs arrayForKey:[@"gallery." stringByAppendingString:key]] mutableCopy]?:[NSMutableArray array];
    NSData *current=[prefs dataForKey:key];
    if(current && ![history containsObject:current])[history insertObject:current atIndex:0];
    return history;
}
- (void)presentChoices:(NSString *)title rows:(NSArray<NSString *> *)rows choice:(void (^)(NSInteger))choice {
    if(self.presentedViewController)return;
    DragonLobbyChoices *panel=[DragonLobbyChoices new];
    panel.modalPresentationStyle=UIModalPresentationOverFullScreen;
    panel.modalTransitionStyle=UIModalTransitionStyleCrossDissolve;
    if([title hasPrefix:@"Skins locais"])panel.skins=[self skinHistory];
    panel.title=title;panel.rows=rows;panel.choice=choice;
    [self presentViewController:panel animated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];
}
- (void)skinOptions:(UIButton *)sender {
    NSString *account=[self skinKey];
    NSArray *saved=[self skinHistory];
    NSData *current=[NSUserDefaults.standardUserDefaults dataForKey:account];
    NSMutableArray *names=[@[@"Importar PNG  64×64 ou 64×32",@"Restaurar skin clássica"] mutableCopy];
    for(NSUInteger n=0;n<saved.count;n++)
        [names addObject:[NSString stringWithFormat:@"Skin %lu%@",(unsigned long)n+1,[current isEqual:saved[n]]?@"   ✓":@""]];
    [self presentChoices:@"Skins locais  ·  Prévia desta conta" rows:names choice:^(NSInteger i){
        if(![account isEqualToString:[self skinKey]])return;
        if(i==0){
            UIDocumentPickerViewController *picker=[[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.png"] inMode:UIDocumentPickerModeImport];
            self.importSkinKey=[self skinKey];
            picker.delegate=self;
            [self presentViewController:picker animated:YES completion:nil];
        }else{
            [NSUserDefaults.standardUserDefaults setObject:saved forKey:[@"gallery." stringByAppendingString:account]];
            if(i==1)[NSUserDefaults.standardUserDefaults removeObjectForKey:[self skinKey]];
            else if(i>=2 && i-2<saved.count)[NSUserDefaults.standardUserDefaults setObject:saved[i-2] forKey:account];
            self.displayedSkinKey=nil;[self reloadSkin];
        }
    }];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url=urls.firstObject;
    if(!url.isFileURL || ![self.importSkinKey isEqualToString:[self skinKey]])return;
    NSNumber *length=nil;
    [url getResourceValue:&length forKey:NSURLFileSizeKey error:nil];
    NSData *data=length && length.unsignedLongLongValue<=262144?[NSData dataWithContentsOfURL:url]:nil;
    const unsigned char *bytes=data.bytes;
    UIImage *skin=nil;
    if(data.length>=33 && !memcmp(bytes,"\211PNG\r\n\032\n\0\0\0\015IHDR\0\0\0\100\0\0\0",23)
       && (bytes[23]==64||bytes[23]==32))skin=[UIImage imageWithData:data];
    if(skin.CGImage && !skin.images.count && CGImageGetWidth(skin.CGImage)==64 &&
       CGImageGetHeight(skin.CGImage)==bytes[23]){
        NSData *png=UIImagePNGRepresentation(skin);
        if(png){
            NSMutableArray *history=[[self skinHistory] mutableCopy];
            [history removeObject:png];[history insertObject:png atIndex:0];
            while(history.count>8)[history removeLastObject];
            [NSUserDefaults.standardUserDefaults setObject:history forKey:[@"gallery." stringByAppendingString:self.importSkinKey]];
            [NSUserDefaults.standardUserDefaults setObject:png forKey:self.importSkinKey];
            self.displayedSkinKey=nil;[self reloadSkin];return;
        }
    }
    UIAlertController *error=[UIAlertController alertControllerWithTitle:@"Skin inválida" message:@"Escolha um PNG de 64×64 ou 64×32, até 256 KB." preferredStyle:UIAlertControllerStyleAlert];
    [error addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:error animated:YES completion:nil];
}
- (void)updateNick {
    NSString *name=getPrefObject(@"internal.selected_account")?:@"";
    if([name hasPrefix:@"Demo."])name=[name substringFromIndex:5];
    if([self.displayedNick isEqualToString:name])return;
    self.displayedNick=name;
    NSString *label=name.length?name:@"Selecionar conta";
    UIImage *plate=DragonNamePlate(name);
    self.accountShortcut.backgroundColor=plate?UIColor.clearColor:[UIColor colorWithWhite:0 alpha:.55];
    self.accountShortcut.accessibilityLabel=label;
    [self.accountShortcut setTitle:plate?nil:label forState:UIControlStateNormal];
    [self.accountShortcut setImage:plate forState:UIControlStateNormal];
}
- (void)accountChanged:(NSNotification *)note {
    [self updateNick];
    [self reloadSkin];
}
- (void)lobbyAccount:(UIButton *)sender {
    sender.accessibilityIdentifier=@"dragon.lobby.account";
    [sidebarViewController selectAccount:sender];
}
- (void)updateLivingWorld:(BOOL)active {
    NSInteger mode=DLWPref(DLWModeKey,DLWDynamic,DLWClassic);
    BOOL wantsWorld=mode==DLWDynamic || mode==DLWStatic;
    NSProcessInfo *device=NSProcessInfo.processInfo;
    BOOL visible=self.lobbyVisible && self.lobby.window && !self.lobby.hidden &&
        self.lobby.bounds.size.width>0 && self.lobby.bounds.size.height>0 &&
        (self.lobby.window.windowScene?self.lobby.window.windowScene.activationState==UISceneActivationStateForegroundActive:
         UIApplication.sharedApplication.applicationState==UIApplicationStateActive);
    if(wantsWorld && visible && !self.livingWorld && !self.livingWorldUnavailable && ![self.dragonNav dragonHasDownload]){
        DragonLivingWorld *world=[[DragonLivingWorld alloc] initWithFrame:self.lobby.bounds];
        if(world.available){
            world.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
            [self.lobby insertSubview:world belowSubview:self.scenery];self.livingWorld=world;
            self.nightGrass.image=DLGrass(1);
            __weak DragonLivingWorld *target=world;
            __weak DragonValley *valley=self.scenery;
            self.scenery.worldTap=^(CGPoint point){
                [target tapSky:[valley convertPoint:point toView:target]];
            };
            [world attachGrass:self.nightGrass];
        }else self.livingWorldUnavailable=YES;
    }
    BOOL useWorld=wantsWorld && self.livingWorld!=nil;
    self.livingWorld.hidden=!useWorld;
    [self.scenery showLandscapePresentation:mode==DLWOff?2:useWorld?1:0];
    self.ground.hidden=mode==DLWOff;
    self.nightGrass.hidden=!useWorld;
    self.scenery.stillFoliage=useWorld && mode==DLWStatic;
    self.ground.image=useWorld?DLGrass(0):DLGrass(self.sceneIndex);
    if(!useWorld){
        [self.livingWorld setAnimating:NO settle:NO];
        // Selecting Off or Classic releases Metal resources rather than leaving a hidden renderer.
        if(!wantsWorld){[self.livingWorld removeFromSuperview];self.livingWorld=nil;}
        return;
    }
    if(!visible){[self.livingWorld setAnimating:NO settle:NO];return;}
    NSInteger quality=DLWPref(DLWQualityKey,DLWBalanced,DLWHigh);
    if(device.lowPowerModeEnabled || device.thermalState>=NSProcessInfoThermalStateSerious)quality=DLWEco;
    else if(device.thermalState==NSProcessInfoThermalStateFair)quality=MIN(quality,DLWBalanced);
    [self.livingWorld configureQuality:quality environment:DLWPref(DLWEnvironmentKey,DLWDusk,DLWAuto)];
    BOOL settle=mode==DLWStatic || UIAccessibilityIsReduceMotionEnabled() ||
        device.thermalState>=NSProcessInfoThermalStateSerious;
    [self.livingWorld setAnimating:active && mode==DLWDynamic settle:settle];
}
- (void)openLivingWorldOptions {
    NSMutableArray<NSString *> *menu=[@[@"Fundo",@"Qualidade",@"Ambiente",@"Alternar paisagem clássica"] mutableCopy];
    if(DLWPref(DLWModeKey,DLWDynamic,DLWClassic)==DLWDynamic && self.livingWorld &&
       !UIAccessibilityIsReduceMotionEnabled())[menu addObject:@"Rever montagem do vale"];
    [self presentChoices:@"Dragon Living World" rows:menu
        choice:^(NSInteger group){
        if(group==4){
            [self updatePan];[self.livingWorld revealTerrain];
            if(NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious)
                [self presentChoices:@"A montagem começa quando o iPhone esfriar" rows:@[] choice:nil];
            return;
        }
        if(group==3){
            [NSUserDefaults.standardUserDefaults setInteger:DLWClassic forKey:DLWModeKey];
            [self cycleScenery];[self updatePan];return;
        }
        NSArray<NSArray<NSString *> *> *options=@[
            @[@"Dinâmico",@"Estático",@"Desativado",@"Clássico"],
            @[@"Econômica",@"Equilibrada",@"Alta"],
            @[@"Dia",@"Pôr do sol",@"Noite",@"Automático"]];
        NSArray<NSString *> *keys=@[DLWModeKey,DLWQualityKey,DLWEnvironmentKey];
        NSArray<NSString *> *titles=@[@"Fundo",@"Qualidade",@"Ambiente"];
        NSInteger defaults[]={DLWDynamic,DLWBalanced,DLWDusk};
        if(group<0 || group>=3)return;
        NSInteger selected=DLWPref(keys[group],defaults[group],options[group].count-1);
        NSMutableArray *rows=[options[group] mutableCopy];
        rows[selected]=[NSString stringWithFormat:@"%@  ✓",rows[selected]];
        // The choices controller dismisses before invoking its callback.
        [self presentChoices:titles[group] rows:rows choice:^(NSInteger value){
            [NSUserDefaults.standardUserDefaults setInteger:value forKey:keys[group]];
            [self updatePan];
            if(group==0 && value==DLWDynamic)[self.livingWorld revealTerrain];
        }];
    }];
}
- (void)updateScenery {
    self.ground.image=DLGrass(self.sceneIndex);
    [self.scenery scene:@[@"DragonHomeSunset",@"DragonHomeNight",@"DragonHomeForest"][self.sceneIndex]];
}
- (void)cycleScenery {
    self.sceneIndex=(self.sceneIndex+1)%3;
    [NSUserDefaults.standardUserDefaults setInteger:self.sceneIndex forKey:@"dragon.home.scene"];
    [self updateScenery];
}
- (void)showGestures:(UIButton *)sender {
    if(UIAccessibilityIsReduceMotionEnabled()){
        [self presentChoices:@"Reduzir Movimento ativo no iOS" rows:@[] choice:nil];
        return;
    }
    NSArray *names=@[@"Acenar",@"Comemorar",@"Dançar",@"Olhar ao redor",@"Pular",@"Chamar cachorro"];
    [self presentChoices:@"Emotes" rows:names choice:^(NSInteger i){
        if(i==5){[self updatePan];[self.figure callCompanion];return;}
        [self.figure performEmote:i];
    }];
}
- (void)layoutLobby {
    if(!self.lobby)return;
    CGRect r=CGRectInset(self.view.safeAreaLayoutGuide.layoutFrame,10,6);
    CGFloat w=r.size.width,h=r.size.height,x=r.origin.x,y=r.origin.y,b=CGRectGetMaxY(r),right=CGRectGetMaxX(r);
    BOOL compact=w<480||h<210;
    self.lobby.hidden=compact;
    self.classicScroll.hidden=!self.lobby.hidden;
    if(self.lobby.hidden){[self updatePan];return;}
    self.scenery.frame=CGRectInset(self.lobby.bounds,-ceil(self.lobby.bounds.size.width*.06),0);
    [self updatePan];
    [CATransaction begin];[CATransaction setDisableActions:YES];self.shade.frame=self.scenery.bounds;[CATransaction commit];
    self.mark.frame=CGRectMake(x,y,44,44);
    BOOL labels=w>=640;
    CGFloat slot=labels?104:50;slot=labels?90:slot;
    CGFloat left=x+floor((w-3*slot)/2);
    CGFloat titleWidth=left-x-55;
    self.wordmark.hidden=titleWidth<123;
    self.wordmark.frame=CGRectMake(x+47,y,MIN(176,titleWidth),44);
    self.routeBar.frame=CGRectMake(left,y+5,slot*3,34);
    NSArray<UIButton *> *routes=@[self.packButton,self.shortcuts[2],self.shortcuts[3]];
    for(NSInteger i=0;i<3;i++){
        UIButton *btn=routes[i];
        NSString *title=labels?[@"  " stringByAppendingString:btn.accessibilityLabel]:nil;
        if(![btn.currentTitle isEqualToString:title] && (title || btn.currentTitle))
            [btn setTitle:title forState:UIControlStateNormal];
        btn.frame=CGRectMake(left+slot*i,y,slot,44);
    }
    self.shortcuts[1].frame=CGRectMake(right-88,y+2,44,44);
    self.shortcuts[4].frame=CGRectMake(right-44,y+2,44,44);
    CGFloat pw=MIN(216,floor(w*.29));
    self.launchCard.frame=CGRectMake(right-pw,b-118,pw,118);
    self.pick.frame=CGRectMake(right-pw+4,b-118,pw-8,44);
    self.start.frame=CGRectMake(right-pw+6,b-54,pw-12,48);
    self.versionLine.frame=CGRectMake(right-pw+8,b-80,pw-16,20);
    self.sceneButton.frame=CGRectMake(x,b-44,44,44);
    self.gestureButton.frame=CGRectMake(x+44,b-44,44,44);
    self.skinButton.frame=CGRectMake(x+88,b-44,44,44);
    CGFloat tagWidth=MIN(186,w*.30);
    CGFloat actorHeight=floor(MIN((h-94)*.85,(w*.5-134)*346./241.));
    CGFloat crown=b-floor(h*.048)-actorHeight;
    CGFloat floorY=crown+actorHeight*.96;
    self.ground.frame=CGRectMake(0,floorY-h*.125,self.lobby.bounds.size.width,self.lobby.bounds.size.height-floorY+h*.125);
    self.nightGrass.frame=self.ground.bounds;
    self.accountShortcut.frame=CGRectMake(x+(w-tagWidth)/2,crown-43,tagWidth,44);
    self.figure.frame=CGRectMake(x+w*.33,crown,w*.34,actorHeight);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutLobby];
    CGRect safe = self.view.safeAreaLayoutGuide.layoutFrame;
    BOOL wide = safe.size.width >= 660 && safe.size.width > safe.size.height &&
        !UIContentSizeCategoryIsAccessibilityCategory(self.traitCollection.preferredContentSizeCategory);
    UILayoutConstraintAxis axis = wide ? UILayoutConstraintAxisHorizontal : UILayoutConstraintAxisVertical;
    if (self.dragonHomeBody.axis != axis) {
        self.dragonHomeBody.axis = axis;
        self.dragonHomeBody.alignment = wide ? UIStackViewAlignmentTop : UIStackViewAlignmentFill;
        self.dragonHomeBody.distribution = wide ? UIStackViewDistributionFillEqually : UIStackViewDistributionFill;
        self.bannerHeight.constant = wide ? 158 : 180;
    }
    CGFloat width = self.landscapeScroll.bounds.size.width;
    if (width > 0 && fabs(width - self.landscapeWidth) > 0.5) {
        self.landscapeWidth = width;
        [self.landscapeScroll setContentOffset:CGPointMake(width * self.landscapePages.currentPage, 0) animated:NO];
    }
}
- (void)openDragonPage:(NSInteger)page {
    UINavigationController *nav=self.navigationController;
    if(!nav || nav.topViewController!=self || self.presentedViewController)return;
    NSArray *columns=self.splitViewController.viewControllers;
    if(columns.count>1 && columns[1]==nav && [columns.firstObject isKindOfClass:UINavigationController.class]){
        UINavigationController *primary=columns.firstObject;
        LauncherMenuViewController *menu=(id)primary.viewControllers.firstObject;
        if([menu isKindOfClass:LauncherMenuViewController.class] && menu.splitViewController==self.splitViewController){
            [menu openDragonPage:page];
            if(nav.topViewController!=self)return;
        }
    }
    // A collapsed or detached primary cannot switch the visible stack.
    UIViewController *destination;
    switch(page){
        case 1: destination=[LauncherProfilesViewController new]; break;
        case 2: destination=[LauncherPreferencesViewController new]; break;
        case 3: destination=[LauncherNewsViewController new]; break;
        case 4: destination=[DragonControlsViewController new]; break;
        default: return;
    }
    self.navigationItem.backButtonTitle=@"Início";
    [nav pushViewController:destination animated:!UIAccessibilityIsReduceMotionEnabled()];
}
- (void)openNews {
    [self openDragonPage:3];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.065 green:0.035 blue:0.04 alpha:1];
    UIImageView *backdrop = DragonBackdrop(@"DragonBackdrop");
    backdrop.frame = self.view.bounds;
    [self.view addSubview:backdrop];

    UIImageView *logo = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    [logo.widthAnchor constraintEqualToConstant:44].active = YES;
    [logo.heightAnchor constraintEqualToConstant:44].active = YES;
    UILabel *brand = [self label:@"Dragon Launcher" style:UIFontTextStyleTitle2 color:UIColor.labelColor];
    brand.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle1];
    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[logo,brand]];
    header.axis = UILayoutConstraintAxisHorizontal;
    header.alignment = UIStackViewAlignmentCenter;
    header.spacing = 12;

    UIView *landscape = [self landscapeCarousel];
    self.profileName = [self label:@"" style:UIFontTextStyleTitle2 color:UIColor.labelColor];
    self.profileVersion = [self label:@"" style:UIFontTextStyleFootnote color:UIColor.secondaryLabelColor];
    self.installStatus = [self label:@"" style:UIFontTextStyleCaption1 color:UIColor.secondaryLabelColor];
    self.profileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *selectConfig = [UIButtonConfiguration tintedButtonConfiguration];
        if (@available(iOS 26.0, tvOS 26.0, *)) selectConfig = [UIButtonConfiguration glassButtonConfiguration];
        selectConfig.title = localize(@"dragon.change_profile", nil);
        selectConfig.image = [UIImage systemImageNamed:@"arrow.left.arrow.right"];
        selectConfig.imagePadding = 8;
        selectConfig.baseForegroundColor = DragonGold();
        selectConfig.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        self.profileButton.configuration = selectConfig;
    } else {
        [self.profileButton setTitle:localize(@"dragon.change_profile", nil) forState:UIControlStateNormal];
        self.profileButton.tintColor = DragonGold();
    }
    [self.profileButton addTarget:self action:@selector(chooseProfile:) forControlEvents:UIControlEventPrimaryActionTriggered];

    self.playButton = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *playConfig = [UIButtonConfiguration filledButtonConfiguration];
        if (@available(iOS 26.0, tvOS 26.0, *)) playConfig = [UIButtonConfiguration prominentGlassButtonConfiguration];
        playConfig.title = localize(@"Play", nil);
        playConfig.image = [UIImage systemImageNamed:@"play.fill"];
        playConfig.imagePadding = 9;
        playConfig.baseBackgroundColor = DragonRed();
        playConfig.baseForegroundColor = UIColor.whiteColor;
        playConfig.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        self.playButton.configuration = playConfig;
    } else {
        [self.playButton setTitle:localize(@"Play", nil) forState:UIControlStateNormal];
        [self.playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
        self.playButton.tintColor = UIColor.whiteColor;
        self.playButton.backgroundColor = DragonRed();
        self.playButton.layer.cornerRadius = 14;
    }
    [self.playButton.heightAnchor constraintGreaterThanOrEqualToConstant:58].active = YES;
    [self.profileButton.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [self.playButton addTarget:self action:@selector(play:) forControlEvents:UIControlEventPrimaryActionTriggered];
    UIImageView *profileIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"cube"]];
    profileIcon.tintColor = DragonGold();
    profileIcon.contentMode = UIViewContentModeScaleAspectFit;
    [profileIcon.widthAnchor constraintEqualToConstant:48].active = YES;
    [profileIcon.heightAnchor constraintEqualToConstant:48].active = YES;
    UIStackView *profileText = [self column:@[
        [self label:localize(@"dragon.selected_profile", nil) style:UIFontTextStyleCaption1 color:DragonGold()],
        self.profileName, self.profileVersion, self.installStatus
    ] spacing:4];
    self.detailsToggle = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = [UIButtonConfiguration tintedButtonConfiguration];
        if (@available(iOS 26.0, tvOS 26.0, *)) config = [UIButtonConfiguration glassButtonConfiguration];
        config.baseForegroundColor = DragonGold();
        config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        config.contentInsets = NSDirectionalEdgeInsetsMake(0, 0, 0, 0);
        self.detailsToggle.configuration = config;
    } else {
        self.detailsToggle.tintColor = DragonGold();
        self.detailsToggle.backgroundColor = DragonPanel();
        self.detailsToggle.layer.cornerRadius = 22;
    }
    [self.detailsToggle.widthAnchor constraintEqualToConstant:44].active = YES;
    [self.detailsToggle.heightAnchor constraintEqualToConstant:44].active = YES;
    [self.detailsToggle setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [self.detailsToggle addTarget:self action:@selector(toggleHomeDetails:) forControlEvents:UIControlEventPrimaryActionTriggered];
    [self updateDetailsToggle];
    UIStackView *profileRow = [[UIStackView alloc] initWithArrangedSubviews:@[profileIcon, profileText, self.detailsToggle]];
    profileRow.axis = UILayoutConstraintAxisHorizontal;
    profileRow.alignment = UIStackViewAlignmentCenter;
    profileRow.spacing = 10;
    [profileIcon setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

    UIView *separator = [UIView new];
    separator.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    [separator.heightAnchor constraintEqualToConstant:0.5].active = YES;
    self.modpacksButton = [self action:localize(@"dragon.modpacks", nil) icon:@"shippingbox" selector:@selector(openModpacks)];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = self.modpacksButton.configuration;
        config.subtitle = localize(@"dragon.modpacks_subtitle", nil);
        config.titleAlignment = UIButtonConfigurationTitleAlignmentLeading;
        config.contentInsets = NSDirectionalEdgeInsetsMake(9, 12, 9, 12);
        config.imagePadding = 12;
        self.modpacksButton.configuration = config;
    }
    self.modpacksButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    self.modpacksButton.accessibilityHint = localize(@"dragon.modpacks_subtitle", nil);
    self.modpacksDetails = [self collapsibleDetails:[self column:@[separator, self.modpacksButton] spacing:7]];
    UIView *hero = [self panel:@[
        profileRow, self.playButton, self.profileButton, self.modpacksDetails
    ]];

    self.ramLabel = [self label:@"" style:UIFontTextStyleSubheadline color:UIColor.labelColor];
    self.javaLabel = [self label:@"" style:UIFontTextStyleSubheadline color:UIColor.labelColor];
    self.jitLabel = [self label:@"" style:UIFontTextStyleFootnote color:UIColor.secondaryLabelColor];
    UIView *stats = [self panel:@[
        [self label:localize(@"dragon.game_config", nil) style:UIFontTextStyleCaption1 color:DragonGold()],
        [self pair:self.ramLabel second:self.javaLabel],
        [self pair:[self label:localize(@"dragon.fps_target", nil) style:UIFontTextStyleFootnote color:UIColor.labelColor] second:self.jitLabel]
    ]];

    self.gameConfigDetails = [self collapsibleDetails:stats];
    // Start compact; both optional sections follow the same disclosure button.
    // The state is kept in this home controller when switching launcher tabs.
    self.modpacksDetails.hidden = !self.detailsExpanded;
    self.gameConfigDetails.hidden = !self.detailsExpanded;
    self.modpacksDetails.accessibilityElementsHidden = !self.detailsExpanded;
    self.gameConfigDetails.accessibilityElementsHidden = !self.detailsExpanded;
    UIStackView *identity = [self column:@[header, landscape] spacing:10];
    UIStackView *body = [self column:@[identity, hero] spacing:13];
    // Keep details below both columns regardless of orientation.
    UIStackView *outer = [self column:@[body, self.gameConfigDetails] spacing:12];
    outer.translatesAutoresizingMaskIntoConstraints = NO;
    self.dragonHomeBody = body;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonRevealHome:) name:@"DragonHomeReveal" object:nil];
    body.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:outer];
    [self.view addSubview:scroll];
    self.classicScroll=scroll;
    if(UIDevice.currentDevice.userInterfaceIdiom==UIUserInterfaceIdiomPhone)[self makeLobby];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [outer.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:18],
        [outer.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-18],
        [outer.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:12],
        [outer.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-16],
        [outer.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-36]
    ]];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
}

- (void)dragonDidBecomeActive:(NSNotification *)notification { [self refreshDashboard]; }
// Animate presentation only. Layout, input geometry and model values remain intact.
- (void)dragonRevealHome:(NSNotification *)note {
    if (!self.isViewLoaded || !self.view.window || self.view.window != note.object ||
        self.presentedViewController || UIAccessibilityIsReduceMotionEnabled()) return;
    if(self.lobby&&!self.lobby.hidden){
        [self updatePan];
        [self.livingWorld revealTerrain];
        [self.figure performEmote:0];
        return;
    }
    NSUInteger index = 0;
    for (UIView *part in self.dragonHomeBody.arrangedSubviews) {
        if (part.hidden || part.alpha <= 0) continue;
        CABasicAnimation *rise = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
        rise.fromValue = @(12 + 4 * index);
        rise.toValue = @0;
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue = @0;
        fade.toValue = @(part.layer.opacity);
        rise.duration = 0.44;
        fade.duration = 0.32;
        CAAnimationGroup *entrance = [CAAnimationGroup animation];
        entrance.animations = @[rise, fade];
        entrance.duration = rise.duration;
        entrance.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.18 :0.78 :0.24 :1.0];
        entrance.beginTime = [part.layer convertTime:CACurrentMediaTime() fromLayer:nil] + 0.045 + 0.055 * index++;
        entrance.fillMode = kCAFillModeBackwards;
        [part.layer addAnimation:entrance forKey:@"dragon.home.reveal"];
    }
}

- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (@available(iOS 26.0, *)) {
        self.navigationItem.leftBarButtonItem = nil;
        self.navigationItem.leftItemsSupplementBackButton = NO;
    } else {
        self.navigationItem.leftBarButtonItem = self.splitViewController.displayModeButtonItem;
        self.navigationItem.leftItemsSupplementBackButton = YES;
    }
    if (!self.newsItem) {
        self.newsItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"bell"]
            style:UIBarButtonItemStylePlain target:self action:@selector(openNews)];
        self.newsItem.accessibilityLabel = localize(@"dragon.news_button", nil);
    }
    if(self.lobby){
        self.lobbyVisible=YES;
        [self.navigationController setNavigationBarHidden:YES animated:NO];
        [self.view setNeedsLayout];
    }
    UIBarButtonItem *account = [sidebarViewController drawAccountButton];
    self.navigationItem.rightBarButtonItems = account ? @[account, self.newsItem] : @[self.newsItem];
    [self refreshDashboard];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if(self.lobby){
        self.lobbyVisible=NO;[self updatePan];
        [self.navigationController setNavigationBarHidden:NO animated:NO];

    }
}
- (void)refreshDashboard {
    if (!self.isViewLoaded) return;
    LauncherNavigationController *nav = self.dragonNav;
    NSDictionary *profile = PLProfiles.current.selectedProfile;
    self.profileName.text = profile[@"name"] ?: localize(@"dragon.no_profile", nil);
    self.profileVersion.text = DragonDisplayVersion(profile[@"lastVersionId"]);
    self.installStatus.hidden = (profile == nil);
    BOOL installed = [nav dragonIsProfileInstalled];
    self.installStatus.text = localize(installed ? @"dragon.installed" : @"dragon.download_if_needed", nil);
    self.installStatus.textColor = installed ? UIColor.systemGreenColor : UIColor.secondaryLabelColor;
    self.ramLabel.text = getPrefBool(@"java.auto_ram") ? localize(@"dragon.ram_auto", nil) :
        [NSString stringWithFormat:localize(@"dragon.ram_value", nil), (long)getPrefInt(@"java.allocated_memory")];
    NSString *java = [PLProfiles resolveKeyForCurrentProfile:@"javaVersion"];
    self.javaLabel.text = java.integerValue > 0 ? [NSString stringWithFormat:@"Java %@", java] : localize(@"dragon.java_auto", nil);
    BOOL jit = isJITEnabled(false);
    self.jitLabel.text = localize(jit ? @"dragon.jit_ready" : @"dragon.jit.on_play", nil);
    self.jitLabel.textColor = jit ? UIColor.systemGreenColor : UIColor.secondaryLabelColor;
    self.profileButton.enabled = [nav dragonCanSelectProfile];
    self.modpacksButton.enabled = [nav dragonCanSelectProfile];
    self.playButton.enabled = [nav dragonCanPlay] && (profile != nil || [nav dragonHasDownload]);
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = self.playButton.configuration;
        if (![config.title isEqualToString:[nav dragonPlayTitle]]) {
            config.title = [nav dragonPlayTitle];
            self.playButton.configuration = config;
        }
    } else {
        [self.playButton setTitle:[nav dragonPlayTitle] forState:UIControlStateNormal];
    }
    if(self.lobby){
        [self updateNick];
        [self.pick setTitle:[NSString stringWithFormat:@"  %@  ▾",self.profileName.text] forState:UIControlStateNormal];
        self.pick.enabled=self.profileButton.enabled;
        self.versionLine.text=self.profileVersion.text;
        self.packButton.enabled=self.modpacksButton.enabled;
        [self reloadSkin];
        [self updatePan];
        self.start.enabled=self.playButton.enabled;
        [self.start setTitle:[NSString stringWithFormat:@"  %@",[nav dragonPlayTitle]] forState:UIControlStateNormal];
        self.start.alpha=self.start.enabled?1:.58;
    }
    [nav dragonUpdateChrome];
}

- (void)play:(UIButton *)sender {
    if ([self.dragonNav dragonCanPlay]) [self.dragonNav performInstallOrShowDetails:sender];
}

- (void)chooseProfile:(UIButton *)sender {
    if (![self.dragonNav dragonCanSelectProfile]) return;
    if(!PLProfiles.current.profiles.count){[self openProfiles];return;}
    NSArray *keys=[PLProfiles.current.profiles.allKeys sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    NSMutableArray *names=[NSMutableArray array];
    for(NSString *key in keys)[names addObject:PLProfiles.current.profiles[key][@"name"] ?: key];
    [self presentChoices:localize(@"dragon.change_profile",nil) rows:names choice:^(NSInteger i){
        NSString *key=keys[i];
        if(PLProfiles.current.profiles[key] && [self.dragonNav dragonCanSelectProfile])[self.dragonNav dragonSelectProfile:key];
    }];
}

- (void)scrollHome {
    for (UIView *view in self.view.subviews) {
        if ([view isKindOfClass:UIScrollView.class]) {
            UIScrollView *scroll = (UIScrollView *)view;
            [scroll setContentOffset:CGPointMake(0, -scroll.adjustedContentInset.top) animated:YES];
        }
    }
}
- (void)openProfiles { [self openDragonPage:1]; }
- (void)openSettings { [self openDragonPage:2]; }
- (void)openControls { [self openDragonPage:4]; }
- (void)openModpacks {
    if (![self.dragonNav dragonCanSelectProfile]) return;
    DragonCatalog *catalog=[DragonCatalog new];
    catalog.modalPresentationStyle=UIModalPresentationFullScreen;
    [self presentViewController:catalog animated:YES completion:nil];
}

@end


#pragma mark - Dragon controls center (existing editors only)
@interface DragonControlsViewController ()
@property(nonatomic) NSInteger selectedMode;
@property(nonatomic, strong) NSArray<UIButton *> *modeButtons;
@property(nonatomic, strong) UIImageView *previewSymbol;
@property(nonatomic,strong) UIImageView *controlHero;
@property(nonatomic,strong) UIStackView *gamepadInfo;
@property(nonatomic,strong) UILabel *gamepadStatus,*gamepadName;
@property(nonatomic,strong) UILabel *gamepadProfile;
@property(nonatomic,strong) NSArray *mappingSummary;
@property(nonatomic, strong) UIStackView *touchPreview;
@property(nonatomic, weak) UIImageView *touchCross;
@end

@implementation DragonControlsViewController
- (instancetype)init {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) {
        self.title = localize(@"dragon.controls", nil);
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    }
    return self;
}
- (NSString *)imageName { return @"gamecontroller"; }
- (void)viewDidLoad {
    [super viewDidLoad];
    DragonStyleTable(self.tableView, @"DragonBackdrop");
    self.selectedMode = 0;
    NSMutableArray<UIButton *> *buttons = [NSMutableArray new];
    NSArray *titles = @[localize(@"dragon.touch",nil), localize(@"dragon.gamepad", nil)];
    NSArray *icons = @[@"hand.tap", @"gamecontroller"];
    for (NSInteger index = 0; index < titles.count; index++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.tag = index;
        [button setTitle:titles[index] forState:UIControlStateNormal];
        [button setImage:[UIImage systemImageNamed:icons[index]] forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
        button.titleLabel.adjustsFontSizeToFitWidth = YES;
        button.titleLabel.minimumScaleFactor = 0.7;
        button.imageEdgeInsets = UIEdgeInsetsMake(0, -6, 0, 0);
        button.layer.cornerRadius = 19;
        [button addTarget:self action:@selector(modeChanged:) forControlEvents:UIControlEventPrimaryActionTriggered];
        [buttons addObject:button];
    }
    self.modeButtons = buttons.copy;
    UIStackView *mode = [[UIStackView alloc] initWithArrangedSubviews:buttons];
    mode.axis = UILayoutConstraintAxisHorizontal;
    mode.distribution = UIStackViewDistributionFillEqually;
    mode.spacing = 4;
    mode.layoutMargins = UIEdgeInsetsMake(3, 3, 3, 3);
    mode.layoutMarginsRelativeArrangement = YES;
    mode.backgroundColor = DragonPanel();
    mode.layer.borderWidth = 0.5;
    mode.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.17].CGColor;
    mode.layer.cornerRadius = 22;
    mode.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 200)];
    UIImageView *preview = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DragonControlLandscape"]];
    preview.contentMode = UIViewContentModeScaleAspectFill;
    preview.clipsToBounds = YES;
    preview.layer.cornerRadius = 14;
    preview.translatesAutoresizingMaskIntoConstraints = NO;
    UIImage *xbox=[UIImage imageNamed:@"DragonXboxPhoto"];
    UIImageView *symbol = [[UIImageView alloc] initWithImage:xbox?:[UIImage systemImageNamed:@"gamecontroller"]];
    if(!xbox)symbol.tintColor = DragonGold();
    symbol.layer.cornerRadius=10;symbol.clipsToBounds=YES;
    symbol.contentMode = UIViewContentModeScaleAspectFit;
    symbol.translatesAutoresizingMaskIntoConstraints = NO;
    self.previewSymbol = symbol;
    [header addSubview:mode];
    [header addSubview:preview];
    [preview addSubview:symbol];
    self.controlHero=preview;
    self.gamepadName=[UILabel new];
    self.gamepadName.font=[UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    self.gamepadName.textColor=UIColor.whiteColor;
    self.gamepadName.numberOfLines=2;
    self.gamepadName.adjustsFontSizeToFitWidth=YES;
    self.gamepadName.minimumScaleFactor=.72;
    self.gamepadStatus=[UILabel new];self.gamepadStatus.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    self.gamepadProfile=[UILabel new];self.gamepadProfile.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];self.gamepadProfile.textColor=DragonGold();self.gamepadProfile.numberOfLines=2;
    self.gamepadInfo=[[UIStackView alloc] initWithArrangedSubviews:@[self.gamepadName,self.gamepadStatus,self.gamepadProfile]];self.gamepadInfo.axis=UILayoutConstraintAxisVertical;self.gamepadInfo.alignment=UIStackViewAlignmentLeading;self.gamepadInfo.spacing=4;self.gamepadInfo.translatesAutoresizingMaskIntoConstraints=NO;[preview addSubview:self.gamepadInfo];
    [NSLayoutConstraint activateConstraints:@[[self.gamepadInfo.leadingAnchor constraintEqualToAnchor:preview.leadingAnchor constant:14],[self.gamepadInfo.centerYAnchor constraintEqualToAnchor:preview.centerYAnchor],[self.gamepadInfo.widthAnchor constraintLessThanOrEqualToAnchor:preview.widthAnchor multiplier:.41]]];
    // Illustrate the HUD without reading or overwriting the user's layout.
    UIView *(^disc)(NSString *,CGFloat)=^UIView *(NSString *name,CGFloat diameter){
        UIVisualEffectView *glass=DragonGlassBar();
        glass.layer.cornerRadius=diameter/2;
        glass.clipsToBounds=YES;
        glass.layer.borderWidth=1;
        glass.layer.borderColor=[UIColor colorWithWhite:1 alpha:.44].CGColor;
        UIImageView *glyph=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name]];
        glyph.tintColor=UIColor.whiteColor;
        glyph.contentMode=UIViewContentModeScaleAspectFit;
        glyph.translatesAutoresizingMaskIntoConstraints=NO;
        [glass.contentView addSubview:glyph];
        [NSLayoutConstraint activateConstraints:@[
            [glass.widthAnchor constraintEqualToConstant:diameter],
            [glass.heightAnchor constraintEqualToConstant:diameter],
            [glyph.centerXAnchor constraintEqualToAnchor:glass.contentView.centerXAnchor],
            [glyph.centerYAnchor constraintEqualToAnchor:glass.contentView.centerYAnchor],
            [glyph.widthAnchor constraintEqualToConstant:diameter*.53],
            [glyph.heightAnchor constraintEqualToConstant:diameter*.53]
        ]];
        return glass;
    };
    UIView *stick=disc(@"circle.fill",66);
    UIView *space=[UIView new];
    UIImageView *cross=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"plus"]];
    cross.tintColor=UIColor.whiteColor;cross.translatesAutoresizingMaskIntoConstraints=NO;
    [preview addSubview:cross];
    [cross.centerXAnchor constraintEqualToAnchor:preview.centerXAnchor].active=YES;
    [cross.centerYAnchor constraintEqualToAnchor:preview.centerYAnchor].active=YES;
    self.touchCross=cross;
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[disc(@"arrow.up",38),disc(@"scope",38)]];
    actions.axis = UILayoutConstraintAxisVertical;
    actions.spacing = 6;
    UIStackView *touch = [[UIStackView alloc] initWithArrangedSubviews:@[stick, space, actions]];
    touch.alignment = UIStackViewAlignmentCenter;
    touch.spacing = 8;
    touch.translatesAutoresizingMaskIntoConstraints = NO;
    touch.accessibilityElementsHidden = YES;
    self.touchPreview = touch;
    [preview addSubview:touch];
    [NSLayoutConstraint activateConstraints:@[
        [mode.topAnchor constraintEqualToAnchor:header.topAnchor constant:8],
        [mode.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:20],
        [mode.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-20],
        [mode.heightAnchor constraintEqualToConstant:44],
        [preview.topAnchor constraintEqualToAnchor:mode.bottomAnchor constant:10],
        [preview.leadingAnchor constraintEqualToAnchor:mode.leadingAnchor],
        [preview.trailingAnchor constraintEqualToAnchor:mode.trailingAnchor],
        [touch.leadingAnchor constraintEqualToAnchor:preview.leadingAnchor constant:20],
        [touch.trailingAnchor constraintEqualToAnchor:preview.trailingAnchor constant:-20],
        [touch.centerYAnchor constraintEqualToAnchor:preview.centerYAnchor],
        [preview.bottomAnchor constraintEqualToAnchor:header.bottomAnchor constant:-8],
        [symbol.trailingAnchor constraintEqualToAnchor:preview.trailingAnchor constant:-8],
        [symbol.centerYAnchor constraintEqualToAnchor:preview.centerYAnchor],
        [symbol.widthAnchor constraintEqualToAnchor:preview.widthAnchor multiplier:.52],
        [symbol.heightAnchor constraintEqualToAnchor:preview.heightAnchor multiplier:.94]
    ]];
    self.tableView.tableHeaderView = header;
    [self updateControlMode];[self refreshGamepadStatus];
    NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
    [nc addObserver:self selector:@selector(dragonControllerChanged:) name:GCControllerDidConnectNotification object:nil];
    [nc addObserver:self selector:@selector(dragonControllerChanged:) name:GCControllerDidDisconnectNotification object:nil];
    [nc addObserver:self selector:@selector(dragonControllerChanged:) name:UIApplicationDidBecomeActiveNotification object:nil];
}
- (void)dealloc{[NSNotificationCenter.defaultCenter removeObserver:self];}
- (void)dragonControllerChanged:(NSNotification *)notification{
    (void)notification;__weak typeof(self) owner=self;dispatch_async(dispatch_get_main_queue(),^{[owner refreshGamepadStatus];});
}
- (void)refreshGamepadStatus{
    GCController *pad=nil;
    for(GCController *c in GCController.controllers)if(c.extendedGamepad){pad=c;break;}
    BOOL connected=pad!=nil;
    self.gamepadName.text=pad.vendorName.length?pad.vendorName:localize(@"dragon.gamepad",nil);
    self.gamepadStatus.text=localize(connected?@"dragon.gamepad.connected":@"dragon.gamepad.disconnected",nil);self.gamepadStatus.textColor=connected?UIColor.systemGreenColor:UIColor.lightGrayColor;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.rightBarButtonItem = [sidebarViewController drawAccountButton];
    [self updateControlMode];[self refreshGamepadSummary];[self.tableView reloadData];
}
- (void)refreshGamepadSummary {
    if(!self.selectedMode)return;
    [self refreshGamepadStatus];
    self.gamepadProfile.text=[NSString stringWithFormat:@"%@: %@",localize(@"dragon.gamepad.profile",nil),PLProfiles.current.selectedProfileName?:@"Default"];
    NSString *file=[PLProfiles resolveKeyForCurrentProfile:@"defaultGamepadCtrl"]?:@"default.json";NSString *folder=[NSString stringWithFormat:@"%s/controlmap/gamepads",getenv("AME_HOME")];
    id root=parseJSONFromFile([folder stringByAppendingPathComponent:file.lastPathComponent]);if(![root isKindOfClass:NSDictionary.class]||![root[@"mGameMappingList"] isKindOfClass:NSArray.class])root=parseJSONFromFile([folder stringByAppendingPathComponent:@"default.json"]);
    NSMutableDictionary *byButton=[NSMutableDictionary new];if([root isKindOfClass:NSDictionary.class]&&[root[@"mGameMappingList"] isKindOfClass:NSArray.class])for(id row in root[@"mGameMappingList"])if([row isKindOfClass:NSDictionary.class]&&[row[@"gamepad_button"] isKindOfClass:NSNumber.class]&&[row[@"keycode"] isKindOfClass:NSNumber.class])byButton[row[@"gamepad_button"]]=row[@"keycode"];
    NSArray *catalog=DragonReadModBindings();NSMutableArray *names=[NSMutableArray new],*values=[NSMutableArray new];initKeycodeTable(names,values);NSMutableDictionary *labels=[NSMutableDictionary new];for(NSUInteger i=0;i<MIN(names.count,values.count);i++)labels[values[i]]=names[i];labels[@0]=localize(@"dragon.gamepad.unassigned",nil);labels[@(SPECIALBTN_MOUSEPRI)]=localize(@"dragon.gamepad.left_click",nil);labels[@(SPECIALBTN_MOUSESEC)]=localize(@"dragon.gamepad.right_click",nil);
    NSMutableArray *rows=[NSMutableArray new];for(NSArray *b in @[@[@"Y",@(GLFW_GAMEPAD_BUTTON_Y)],@[@"X",@(GLFW_GAMEPAD_BUTTON_X)],@[@"RT",@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER)],@[@"LT",@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER)],@[@"View",@(GLFW_GAMEPAD_BUTTON_BACK)]]){NSNumber *key=byButton[b[1]]?:@0;NSMutableArray *matches=[NSMutableArray new];if(key.intValue)for(NSDictionary *action in catalog)if([action[@"code"] isEqual:key])[matches addObject:DragonBindingDisplayName(action[@"name"])];NSString *label=matches.count?[matches componentsJoinedByString:@" / "]:(labels[key]?:key.stringValue);[rows addObject:@[b[0],label]];}self.mappingSummary=rows;
}
- (void)updateControlMode {
    for (UIButton *button in self.modeButtons) {
        BOOL selected = button.tag == self.selectedMode;
        button.backgroundColor = selected ? [DragonRed() colorWithAlphaComponent:0.88] : UIColor.clearColor;
        button.tintColor = selected ? UIColor.whiteColor : DragonGold();
        [button setTitleColor:button.tintColor forState:UIControlStateNormal];
        button.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
    }
    self.touchCross.hidden=self.selectedMode!=0;
    self.touchPreview.hidden = self.selectedMode != 0;
    self.previewSymbol.hidden = self.selectedMode == 0;
    self.gamepadInfo.hidden=self.selectedMode==0;
    self.controlHero.image=[UIImage imageNamed:self.selectedMode?@"DragonGamepadHero":@"DragonControlLandscape"];
    self.controlHero.contentMode=UIViewContentModeScaleAspectFill;
    self.controlHero.layer.borderWidth=self.selectedMode?.8:.7;self.controlHero.layer.borderColor=[DragonRed() colorWithAlphaComponent:.65].CGColor;
    UIView *header=self.tableView.tableHeaderView;CGRect frame=header.frame;CGFloat height=self.selectedMode?212:200;if(frame.size.height!=height){frame.size.height=height;header.frame=frame;self.tableView.tableHeaderView=header;}
}
- (void)dragonModeChanged:(UISegmentedControl *)sender{DragonSetNavigationSelection(sender.selectedSegmentIndex==1);[self.tableView reloadData];}
- (void)dragonMonitorChanged:(UISwitch *)sender{setPrefBool(@"control.dragon_gamepad_monitor",sender.on);}
- (void)floatingSwitchChanged:(UISwitch *)sender {
    setPrefBool(@"control.dragon_floating_joystick", sender.on);
}
- (void)modeChanged:(UIButton *)sender {
    if(self.selectedMode==sender.tag)return;
    self.selectedMode = sender.tag;
    [self.tableView setContentOffset:CGPointMake(0,-self.tableView.adjustedContentInset.top) animated:NO];
    [self updateControlMode];[self refreshGamepadSummary];
    [self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return self.selectedMode?2:1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return section?self.mappingSummary.count:(self.selectedMode?3:2); }
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section?localize(@"dragon.gamepad.mapping_summary",nil):nil;
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if(indexPath.section){NSArray *entry=self.mappingSummary[indexPath.row];UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.textLabel.text=entry[0];cell.textLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightBold];cell.textLabel.textColor=DragonGold();cell.detailTextLabel.text=entry[1];cell.detailTextLabel.numberOfLines=2;cell.backgroundColor=DragonPanel();cell.selectionStyle=UITableViewCellSelectionStyleNone;return cell;}
    if(self.selectedMode&&indexPath.row==2){UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.textLabel.text=localize(@"dragon.gamepad.navigation_mode",nil);cell.detailTextLabel.text=nil;cell.imageView.image=[UIImage systemImageNamed:@"cursorarrow"];cell.imageView.tintColor=DragonGold();cell.backgroundColor=DragonPanel();cell.accessoryView=DragonNavigationSegment(self,@selector(dragonModeChanged:));return cell;}
    if (self.selectedMode == 1 && indexPath.row == 1) {
        UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.textLabel.text=@"Dragon Input";cell.imageView.image=[UIImage systemImageNamed:@"gamecontroller.fill"];cell.imageView.tintColor=DragonGold();cell.detailTextLabel.numberOfLines=0;cell.backgroundColor=DragonPanel();cell.selectionStyle=UITableViewCellSelectionStyleNone;
        UISwitch *toggle=[UISwitch new];toggle.on=getPrefBool(@"control.dragon_gamepad_monitor");toggle.onTintColor=DragonRed();[toggle addTarget:self action:@selector(dragonMonitorChanged:) forControlEvents:UIControlEventValueChanged];cell.accessoryView=toggle;return cell;
    }
    if (self.selectedMode == 0 && indexPath.row == 1) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
        cell.textLabel.text = localize(@"preference.title.dragon_floating_joystick", nil);
        cell.textLabel.numberOfLines = 0;
        cell.detailTextLabel.text = nil;
        cell.detailTextLabel.numberOfLines = 0;
        cell.imageView.image = [UIImage systemImageNamed:@"circle.circle"];
        cell.imageView.tintColor = DragonGold();
        cell.backgroundColor = DragonPanel();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UISwitch *toggle = [UISwitch new];
        toggle.on = getPrefBool(@"control.dragon_floating_joystick");
        toggle.onTintColor = DragonRed();
        toggle.accessibilityLabel = cell.textLabel.text;
        [toggle addTarget:self action:@selector(floatingSwitchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        return cell;
    }
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"dragonControl"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"dragonControl"];
    BOOL gamepad = self.selectedMode == 1;
    cell.textLabel.text = localize(gamepad?@"dragon.gamepad.studio_open":@"dragon.touch_edit",nil);
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.text=nil;
    cell.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(15,16,15,16);
    cell.imageView.image = [UIImage systemImageNamed:gamepad?@"gamecontroller":@"hand.tap"];
    cell.imageView.tintColor = DragonGold();
    cell.backgroundColor = DragonPanel();
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if(indexPath.section||indexPath.row==1)return;
    if(self.selectedMode&&indexPath.row==2){DragonSetNavigationSelection(!DragonNavigationIsSelection());[self.tableView reloadData];return;}
    if (self.selectedMode == 0) {
        [(LauncherNavigationController *)self.navigationController enterCustomControls];
    } else {
        LauncherPrefContCfgViewController *editor = [LauncherPrefContCfgViewController new];
        editor.dragonOfferPresetOnAppear=NO; // Preset remains available in Studio.
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:editor];
        nav.modalPresentationStyle=UIModalPresentationFullScreen;
        nav.modalInPresentation = YES;
        nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        [self presentViewController:nav animated:YES completion:nil];
    }
}
@end
