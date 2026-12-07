#import "LauncherMenuViewController.h"
#import "LauncherNavigationController.h"
#import "LauncherPreferences.h"
#import "LauncherPrefGameDirViewController.h"
#import "LauncherPrefManageJREViewController.h"
#import "LauncherProfileEditorViewController.h"
#import "LauncherProfilesViewController.h"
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
    self.tableView.backgroundColor = [UIColor colorWithWhite:20/255.0 alpha:1];
    // The branded dashboard is now a separate home screen.
}

- (void)setupDragonHeader {
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 108)];
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    UIImageView *logo = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    logo.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [logo.widthAnchor constraintEqualToConstant:64],
        [logo.heightAnchor constraintEqualToConstant:64]
    ]];

    UILabel *brand = [UILabel new];
    brand.text = @"Dragon Launcher";
    brand.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    brand.adjustsFontForContentSizeCategory = YES;
    brand.textColor = [UIColor colorWithRed:228/255.0 green:194/255.0 blue:159/255.0 alpha:1];
    brand.adjustsFontSizeToFitWidth = YES;
    brand.minimumScaleFactor = 0.7;
    brand.accessibilityTraits = UIAccessibilityTraitHeader;

    UILabel *subtitle = [UILabel new];
    NSString *version = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"0.2.1";
    subtitle.text = [NSString stringWithFormat:@"Minecraft Java  •  v%@ Alpha", version];
    subtitle.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    subtitle.textColor = UIColor.secondaryLabelColor;
    subtitle.adjustsFontForContentSizeCategory = YES;
    subtitle.adjustsFontSizeToFitWidth = YES;
    subtitle.minimumScaleFactor = 0.7;
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[brand, subtitle]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 4;
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[logo, labels]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 14;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:24],
        [row.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-24],
        [row.centerYAnchor constraintEqualToAnchor:header.centerYAnchor]
    ]];
    self.tableView.tableHeaderView = header;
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
        [view setOn:getPrefBool(@"internal.isolated") animated:NO];
        [view addTarget:self action:@selector(actionTogglePrefIsolation:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = view;
    }
}

- (void)setupProfileCell:(UITableViewCell *) cell atRow:(NSInteger)row {
    NSMutableDictionary *profile = PLProfiles.current.profiles.allValues[row];

    cell.textLabel.text = profile[@"name"];
    cell.detailTextLabel.text = profile[@"lastVersionId"];
    cell.imageView.layer.magnificationFilter = kCAFilterNearest;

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

    cell.backgroundColor = [UIColor colorWithWhite:34/255.0 alpha:1];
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
    return [UIColor colorWithWhite:34/255.0 alpha:1];
}

@interface DragonHomeViewController ()
@property(nonatomic, strong) UILabel *profileName;
@property(nonatomic, strong) UILabel *profileVersion;
@property(nonatomic, strong) UILabel *ramLabel;
@property(nonatomic, strong) UILabel *javaLabel;
@property(nonatomic, strong) UILabel *jitLabel;
@property(nonatomic, strong) UIButton *playButton;
@property(nonatomic, strong) UIButton *profileButton;
@end

@implementation DragonHomeViewController

- (instancetype)init {
    if ((self = [super init])) self.title = localize(@"dragon.home", nil);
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

- (UIStackView *)panel:(NSArray<UIView *> *)views {
    UIStackView *stack = [self column:views spacing:12];
    stack.layoutMargins = UIEdgeInsetsMake(16, 16, 16, 16);
    stack.layoutMarginsRelativeArrangement = YES;
    stack.backgroundColor = DragonPanel();
    stack.layer.cornerRadius = 20;
    return stack;
}

- (UIButton *)action:(NSString *)title icon:(NSString *)icon selector:(SEL)selector {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
        config.title = title;
        config.image = [UIImage systemImageNamed:icon];
        config.imagePlacement = NSDirectionalRectEdgeTop;
        config.imagePadding = 8;
        config.contentInsets = NSDirectionalEdgeInsetsMake(12, 6, 12, 6);
        config.baseForegroundColor = DragonGold();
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
    button.backgroundColor = DragonPanel();
    button.layer.cornerRadius = 14;
    [button addTarget:self action:selector forControlEvents:UIControlEventPrimaryActionTriggered];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:68].active = YES;
    return button;
}

- (UIStackView *)pair:(UIView *)first second:(UIView *)second {
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[first, second]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.distribution = UIStackViewDistributionFillEqually;
    row.spacing = 10;
    return row;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:20/255.0 alpha:1];

    UIImageView *logo = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    [logo.widthAnchor constraintEqualToConstant:66].active = YES;
    [logo.heightAnchor constraintEqualToConstant:66].active = YES;
    UILabel *brand = [self label:@"Dragon Launcher" style:UIFontTextStyleTitle2 color:DragonGold()];
    NSString *version = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"0.2.2";
    UILabel *subtitle = [self label:[NSString stringWithFormat:@"Minecraft Java  •  v%@ Alpha", version] style:UIFontTextStyleFootnote color:UIColor.secondaryLabelColor];
    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[logo, [self column:@[brand, subtitle] spacing:4]]];
    header.axis = UILayoutConstraintAxisHorizontal;
    header.alignment = UIStackViewAlignmentCenter;
    header.spacing = 12;

    self.profileName = [self label:@"" style:UIFontTextStyleTitle1 color:UIColor.labelColor];
    self.profileVersion = [self label:@"" style:UIFontTextStyleSubheadline color:UIColor.secondaryLabelColor];
    self.profileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *selectConfig = [UIButtonConfiguration tintedButtonConfiguration];
        selectConfig.title = localize(@"dragon.change_profile", nil);
        selectConfig.image = [UIImage systemImageNamed:@"chevron.down"];
        selectConfig.imagePadding = 8;
        selectConfig.baseForegroundColor = DragonGold();
        self.profileButton.configuration = selectConfig;
    } else {
        [self.profileButton setTitle:localize(@"dragon.change_profile", nil) forState:UIControlStateNormal];
        self.profileButton.tintColor = DragonGold();
    }
    [self.profileButton addTarget:self action:@selector(chooseProfile:) forControlEvents:UIControlEventPrimaryActionTriggered];

    self.playButton = [UIButton buttonWithType:UIButtonTypeSystem];
    if (@available(iOS 15.0, *)) {
        UIButtonConfiguration *playConfig = [UIButtonConfiguration filledButtonConfiguration];
        playConfig.title = localize(@"Play", nil);
        playConfig.image = [UIImage systemImageNamed:@"play.fill"];
        playConfig.imagePadding = 9;
        playConfig.baseBackgroundColor = DragonRed();
        playConfig.baseForegroundColor = UIColor.whiteColor;
        playConfig.cornerStyle = UIButtonConfigurationCornerStyleLarge;
        self.playButton.configuration = playConfig;
    } else {
        [self.playButton setTitle:localize(@"Play", nil) forState:UIControlStateNormal];
        [self.playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
        self.playButton.tintColor = UIColor.whiteColor;
        self.playButton.backgroundColor = DragonRed();
        self.playButton.layer.cornerRadius = 14;
    }
    [self.playButton.heightAnchor constraintGreaterThanOrEqualToConstant:54].active = YES;
    [self.playButton addTarget:self action:@selector(play:) forControlEvents:UIControlEventPrimaryActionTriggered];
    UIStackView *hero = [self panel:@[
        [self label:localize(@"dragon.selected_profile", nil) style:UIFontTextStyleCaption1 color:DragonGold()],
        self.profileName, self.profileVersion, self.profileButton, self.playButton
    ]];

    UIStackView *quick = [self column:@[
        [self pair:[self action:localize(@"dragon.instances", nil) icon:@"square.stack" selector:@selector(openProfiles)] second:[self action:localize(@"dragon.modpacks", nil) icon:@"shippingbox" selector:@selector(openModpacks)]],
        [self pair:[self action:localize(@"dragon.controls", nil) icon:@"gamecontroller" selector:@selector(openControls)] second:[self action:localize(@"dragon.performance", nil) icon:@"gauge" selector:@selector(openSettings)]]
    ] spacing:10];

    self.ramLabel = [self label:@"" style:UIFontTextStyleSubheadline color:UIColor.labelColor];
    self.javaLabel = [self label:@"" style:UIFontTextStyleSubheadline color:UIColor.labelColor];
    self.jitLabel = [self label:@"" style:UIFontTextStyleFootnote color:UIColor.secondaryLabelColor];
    UIStackView *stats = [self panel:@[
        [self label:localize(@"dragon.game_config", nil) style:UIFontTextStyleCaption1 color:DragonGold()],
        [self pair:self.ramLabel second:self.javaLabel],
        [self label:localize(@"dragon.fps_target", nil) style:UIFontTextStyleSubheadline color:UIColor.labelColor],
        self.jitLabel
    ]];

    UIStackView *body = [self column:@[header, hero, quick, stats] spacing:18];
    body.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:body];
    [self.view addSubview:scroll];

    UIStackView *bottom = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self action:localize(@"dragon.home", nil) icon:@"house.fill" selector:@selector(scrollHome)],
        [self action:localize(@"Profiles", nil) icon:@"square.stack" selector:@selector(openProfiles)],
        [self action:localize(@"dragon.controls", nil) icon:@"gamecontroller" selector:@selector(openControls)],
        [self action:localize(@"Settings", nil) icon:@"gearshape" selector:@selector(openSettings)]
    ]];
    bottom.axis = UILayoutConstraintAxisHorizontal;
    bottom.distribution = UIStackViewDistributionFillEqually;
    bottom.spacing = 4;
    bottom.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:bottom];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:bottom.topAnchor constant:-8],
        [body.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:18],
        [body.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-18],
        [body.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:12],
        [body.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-16],
        [body.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-36],
        [bottom.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:12],
        [bottom.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-12],
        [bottom.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-6]
    ]];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
}

- (void)dragonDidBecomeActive:(NSNotification *)notification { [self refreshDashboard]; }
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.leftBarButtonItem = self.splitViewController.displayModeButtonItem;
    self.navigationItem.leftItemsSupplementBackButton = YES;
    self.navigationItem.rightBarButtonItem = [sidebarViewController drawAccountButton];
    [self refreshDashboard];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.navigationController setToolbarHidden:NO animated:NO];
}

- (void)refreshDashboard {
    if (!self.isViewLoaded) return;
    LauncherNavigationController *nav = self.dragonNav;
    NSDictionary *profile = PLProfiles.current.selectedProfile;
    self.profileName.text = profile[@"name"] ?: localize(@"dragon.no_profile", nil);
    self.profileVersion.text = profile[@"lastVersionId"] ?: @"";
    self.ramLabel.text = getPrefBool(@"java.auto_ram") ? localize(@"dragon.ram_auto", nil) :
        [NSString stringWithFormat:localize(@"dragon.ram_value", nil), (long)getPrefInt(@"java.allocated_memory")];
    NSString *java = [PLProfiles resolveKeyForCurrentProfile:@"javaVersion"];
    self.javaLabel.text = java.integerValue > 0 ? [NSString stringWithFormat:@"Java %@", java] : localize(@"dragon.java_auto", nil);
    BOOL jit = isJITEnabled(false);
    self.jitLabel.text = localize(jit ? @"dragon.jit_ready" : @"dragon.jit.on_play", nil);
    self.jitLabel.textColor = jit ? UIColor.systemGreenColor : UIColor.secondaryLabelColor;
    self.profileButton.enabled = [nav dragonCanSelectProfile];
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
    if (nav.topViewController == self) {
        BOOL hide = ![nav dragonHasDownload];
        if (nav.toolbarHidden != hide) [nav setToolbarHidden:hide animated:NO];
    }
}

- (void)play:(UIButton *)sender {
    if ([self.dragonNav dragonCanPlay]) [self.dragonNav performInstallOrShowDetails:sender];
}

- (void)chooseProfile:(UIButton *)sender {
    if (![self.dragonNav dragonCanSelectProfile]) return;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:localize(@"dragon.change_profile", nil) message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSString *key in [PLProfiles.current.profiles.allKeys sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)]) {
        NSString *name = PLProfiles.current.profiles[key][@"name"] ?: key;
        [sheet addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            [self.dragonNav dragonSelectProfile:key];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"Cancel", nil) style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = sender;
    sheet.popoverPresentationController.sourceRect = sender.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)scrollHome {
    for (UIView *view in self.view.subviews) {
        if ([view isKindOfClass:UIScrollView.class]) {
            UIScrollView *scroll = (UIScrollView *)view;
            [scroll setContentOffset:CGPointMake(0, -scroll.adjustedContentInset.top) animated:YES];
        }
    }
}
- (void)openProfiles { [sidebarViewController openDragonPage:1]; }
- (void)openSettings { [sidebarViewController openDragonPage:2]; }
- (void)openControls { [self.dragonNav enterCustomControls]; }
- (void)openModpacks {
    if (![self.dragonNav dragonCanSelectProfile]) return;
    ModpackInstallViewController *vc = [ModpackInstallViewController new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [self presentViewController:nav animated:YES completion:nil];
}

@end
