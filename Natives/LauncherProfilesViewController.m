#import <QuartzCore/QuartzCore.h>
#import "LauncherMenuViewController.h"
#import "LauncherNavigationController.h"
#import "LauncherPreferences.h"
#import "LauncherPrefGameDirViewController.h"
#import "LauncherPrefManageJREViewController.h"
#import "LauncherPrefContCfgViewController.h"
#import "LauncherProfileEditorViewController.h"
#import "LauncherProfilesViewController.h"
#import "DragonGlassStyle.h"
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
    DragonStyleTable(self.tableView, @"DragonProfileBackdrop");
    if (@available(iOS 15.0, *)) self.tableView.sectionHeaderTopPadding = 12;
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
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    cell.detailTextLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.detailTextLabel.adjustsFontForContentSizeCategory = YES;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    if (indexPath.section == kProfiles) {
        BOOL selected = [PLProfiles.current.selectedProfileName isEqualToString:PLProfiles.current.profiles.allValues[indexPath.row][@"name"]];
        if (selected) {
            cell.backgroundColor = DragonGlassSelected();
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

@interface DragonHomeViewController () <UIScrollViewDelegate>
@property(nonatomic, weak) UIStackView *dragonHomeBody;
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
    UILabel *subtitle = [self label:localize(@"dragon.landscape_subtitle", nil) style:UIFontTextStyleFootnote color:UIColor.whiteColor];
    UIStackView *caption = [self column:@[title, subtitle] spacing:3];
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
    NSLayoutConstraint *compactHeight = [container.heightAnchor constraintEqualToConstant:164];
    compactHeight.priority = 999;
    compactHeight.active = YES;
    [NSLayoutConstraint activateConstraints:@[
        [container.heightAnchor constraintGreaterThanOrEqualToConstant:152],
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
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.landscapeScroll.bounds.size.width;
    if (width > 0 && fabs(width - self.landscapeWidth) > 0.5) {
        self.landscapeWidth = width;
        [self.landscapeScroll setContentOffset:CGPointMake(width * self.landscapePages.currentPage, 0) animated:NO];
    }
}
- (void)openNews {
    [sidebarViewController openDragonPage:3];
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
    NSString *version = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"0.2.2";
    UILabel *subtitle = [self label:[NSString stringWithFormat:@"Minecraft Java  •  v%@ Alpha", version] style:UIFontTextStyleFootnote color:UIColor.secondaryLabelColor];
    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[logo, [self column:@[brand, subtitle] spacing:4]]];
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
    UIImageView *profileIcon = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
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
    UIStackView *body = [self column:@[header, landscape, hero, self.gameConfigDetails] spacing:13];
    self.dragonHomeBody = body;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonRevealHome:) name:@"DragonHomeReveal" object:nil];
    body.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:body];
    [self.view addSubview:scroll];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [body.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:18],
        [body.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-18],
        [body.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:12],
        [body.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-16],
        [body.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-36]
    ]];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dragonDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
}

- (void)dragonDidBecomeActive:(NSNotification *)notification { [self refreshDashboard]; }
// Animate presentation only. Layout, input geometry and model values remain intact.
- (void)dragonRevealHome:(NSNotification *)note {
    if (!self.isViewLoaded || !self.view.window || self.view.window != note.object ||
        self.presentedViewController || UIAccessibilityIsReduceMotionEnabled()) return;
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
    UIBarButtonItem *account = [sidebarViewController drawAccountButton];
    self.navigationItem.rightBarButtonItems = account ? @[account, self.newsItem] : @[self.newsItem];
    [self refreshDashboard];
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
    [nav dragonUpdateChrome];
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
- (void)openControls { [sidebarViewController openDragonPage:4]; }
- (void)openModpacks {
    if (![self.dragonNav dragonCanSelectProfile]) return;
    ModpackInstallViewController *vc = [ModpackInstallViewController new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [self presentViewController:nav animated:YES completion:nil];
}

@end


#pragma mark - Dragon controls center (existing editors only)
@interface DragonControlsViewController ()
@property(nonatomic) NSInteger selectedMode;
@property(nonatomic, strong) NSArray<UIButton *> *modeButtons;
@property(nonatomic, strong) UIImageView *previewSymbol;
@property(nonatomic,strong) UIImageView *controlHero;
@property(nonatomic,strong) UIStackView *gamepadInfo;
@property(nonatomic,strong) UILabel *gamepadStatus;
@property(nonatomic,strong) UILabel *gamepadProfile;
@property(nonatomic,strong) NSArray *mappingSummary;
@property(nonatomic, strong) UIStackView *touchPreview;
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
    NSArray *titles = @[@"HUD", localize(@"dragon.gamepad", nil)];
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
        button.layer.cornerRadius = 9;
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
    mode.layer.cornerRadius = 12;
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
    UIImageView *mark=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];mark.contentMode=UIViewContentModeScaleAspectFit;[mark.widthAnchor constraintEqualToConstant:36].active=YES;[mark.heightAnchor constraintEqualToConstant:36].active=YES;
    UILabel *headline=[UILabel new];headline.text=@"Xbox Wireless\nController";headline.font=[UIFont systemFontOfSize:20 weight:UIFontWeightBold];headline.textColor=UIColor.whiteColor;headline.numberOfLines=2;headline.adjustsFontSizeToFitWidth=YES;headline.minimumScaleFactor=.65;
    self.gamepadStatus=[UILabel new];self.gamepadStatus.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    self.gamepadProfile=[UILabel new];self.gamepadProfile.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];self.gamepadProfile.textColor=DragonGold();self.gamepadProfile.numberOfLines=2;
    UILabel *hint=[UILabel new];hint.text=@"LB/RB · RS ↕";hint.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];hint.textColor=DragonGold();
    self.gamepadInfo=[[UIStackView alloc] initWithArrangedSubviews:@[mark,headline,self.gamepadStatus,self.gamepadProfile,hint]];self.gamepadInfo.axis=UILayoutConstraintAxisVertical;self.gamepadInfo.alignment=UIStackViewAlignmentLeading;self.gamepadInfo.spacing=4;self.gamepadInfo.translatesAutoresizingMaskIntoConstraints=NO;[preview addSubview:self.gamepadInfo];
    [NSLayoutConstraint activateConstraints:@[[self.gamepadInfo.leadingAnchor constraintEqualToAnchor:preview.leadingAnchor constant:14],[self.gamepadInfo.centerYAnchor constraintEqualToAnchor:preview.centerYAnchor],[self.gamepadInfo.widthAnchor constraintLessThanOrEqualToAnchor:preview.widthAnchor multiplier:.48]]];
    UIImageView *stick = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"circle.circle"]];
    UIImageView *jump = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"arrow.up.circle"]];
    UIImageView *attack = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"scope"]];
    for (UIImageView *control in @[stick, jump, attack]) {
        control.tintColor = DragonGold();
        control.contentMode = UIViewContentModeScaleAspectFit;
    }
    UIView *space = [UIView new];
    [stick.widthAnchor constraintEqualToConstant:64].active = YES;
    [jump.widthAnchor constraintEqualToConstant:34].active = YES;
    [attack.widthAnchor constraintEqualToConstant:34].active = YES;
    [jump.heightAnchor constraintEqualToConstant:34].active = YES;
    [attack.heightAnchor constraintEqualToConstant:34].active = YES;
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[jump, attack]];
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
    BOOL connected=NO;for(GCController *c in GCController.controllers)if(c.extendedGamepad){connected=YES;break;}
    self.gamepadStatus.text=localize(connected?@"dragon.gamepad.connected":@"dragon.gamepad.disconnected",nil);self.gamepadStatus.textColor=connected?UIColor.systemGreenColor:UIColor.lightGrayColor;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.rightBarButtonItem = [sidebarViewController drawAccountButton];
    [self updateControlMode];[self refreshGamepadSummary];[self.tableView reloadData];
}
- (void)refreshGamepadSummary {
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
    self.touchPreview.hidden = self.selectedMode != 0;
    self.previewSymbol.hidden = self.selectedMode == 0;
    self.gamepadInfo.hidden=self.selectedMode==0;
    self.controlHero.image=[UIImage imageNamed:self.selectedMode?@"DragonGamepadHero":@"DragonControlLandscape"];
    self.controlHero.contentMode=UIViewContentModeScaleAspectFill;
    self.controlHero.layer.borderWidth=self.selectedMode?.8:0;self.controlHero.layer.borderColor=[DragonRed() colorWithAlphaComponent:.65].CGColor;
    UIView *header=self.tableView.tableHeaderView;CGRect frame=header.frame;CGFloat height=self.selectedMode?248:200;if(frame.size.height!=height){frame.size.height=height;header.frame=frame;self.tableView.tableHeaderView=header;}
}
- (void)dragonModeChanged:(UISegmentedControl *)sender{DragonSetNavigationSelection(sender.selectedSegmentIndex==1);[self.tableView reloadData];}
- (void)dragonMonitorChanged:(UISwitch *)sender{setPrefBool(@"control.dragon_gamepad_monitor",sender.on);}
- (void)floatingSwitchChanged:(UISwitch *)sender {
    setPrefBool(@"control.dragon_floating_joystick", sender.on);
}
- (void)modeChanged:(UIButton *)sender {
    self.selectedMode = sender.tag;
    [self updateControlMode];[self refreshGamepadSummary];
    [self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return self.selectedMode?2:1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return section?self.mappingSummary.count:(self.selectedMode?5:3); }
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section?localize(@"dragon.gamepad.mapping_summary",nil):(self.selectedMode == 0 ? localize(@"dragon.touch", nil) : localize(@"dragon.gamepad", nil));
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return self.selectedMode==0?localize(@"dragon.touch_next",nil):nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if(indexPath.section){NSArray *entry=self.mappingSummary[indexPath.row];UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.textLabel.text=entry[0];cell.textLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightBold];cell.textLabel.textColor=DragonGold();cell.detailTextLabel.text=entry[1];cell.detailTextLabel.numberOfLines=2;cell.backgroundColor=DragonPanel();cell.selectionStyle=UITableViewCellSelectionStyleNone;return cell;}
    if(self.selectedMode&&indexPath.row==3){UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.textLabel.text=localize(@"dragon.gamepad.navigation_mode",nil);cell.detailTextLabel.text=DragonNavigationIsSelection()?localize(@"dragon.gamepad.select_short",nil):@"Mouse";cell.imageView.image=[UIImage systemImageNamed:@"cursorarrow"];cell.imageView.tintColor=DragonGold();cell.backgroundColor=DragonPanel();cell.accessoryView=DragonNavigationSegment(self,@selector(dragonModeChanged:));return cell;}
    if (self.selectedMode == 1 && indexPath.row == 2) {
        UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.textLabel.text=@"Dragon Input";cell.detailTextLabel.text=localize(@"preference.detail.dragon_gamepad_monitor",nil);cell.detailTextLabel.numberOfLines=0;cell.backgroundColor=DragonPanel();cell.selectionStyle=UITableViewCellSelectionStyleNone;
        UISwitch *toggle=[UISwitch new];toggle.on=getPrefBool(@"control.dragon_gamepad_monitor");toggle.onTintColor=DragonRed();[toggle addTarget:self action:@selector(dragonMonitorChanged:) forControlEvents:UIControlEventValueChanged];cell.accessoryView=toggle;return cell;
    }
    if (self.selectedMode == 0 && indexPath.row == 2) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
        cell.textLabel.text = localize(@"preference.title.dragon_floating_joystick", nil);
        cell.textLabel.numberOfLines = 0;
        cell.detailTextLabel.text = localize(@"dragon.floating_short", nil);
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
    NSString *key = indexPath.row == 0 ? (gamepad ? @"dragon.gamepad.studio_open" : @"dragon.touch_edit") : gamepad&&indexPath.row==1?@"dragon.gamepad.dbc_preset":@"dragon.control_settings";
    cell.textLabel.text = localize(key, nil);
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.text = indexPath.row == 0 ? [PLProfiles resolveKeyForCurrentProfile:gamepad?@"defaultGamepadCtrl":@"defaultTouchCtrl"] : nil;
    cell.detailTextLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    cell.imageView.image = [UIImage systemImageNamed:indexPath.row == 0 ? (gamepad ? @"gamecontroller" : @"hand.tap") : @"gearshape"];
    cell.imageView.tintColor = DragonGold();
    cell.backgroundColor = DragonPanel();
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if(indexPath.section||indexPath.row==2)return;
    if(self.selectedMode&&indexPath.row==3){DragonSetNavigationSelection(!DragonNavigationIsSelection());[self.tableView reloadData];return;}
    if ((!self.selectedMode&&indexPath.row==1)||(self.selectedMode&&indexPath.row==4)) {
        [sidebarViewController openDragonPage:2];
        return;
    }
    if (self.selectedMode == 0) {
        [(LauncherNavigationController *)self.navigationController enterCustomControls];
    } else {
        LauncherPrefContCfgViewController *editor = [LauncherPrefContCfgViewController new];
        editor.dragonOfferPresetOnAppear=indexPath.row==1;
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:editor];
        nav.modalPresentationStyle=UIModalPresentationFullScreen;
        nav.modalInPresentation = YES;
        nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        [self presentViewController:nav animated:YES completion:nil];
    }
}
@end
