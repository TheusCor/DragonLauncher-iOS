#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "authenticator/BaseAuthenticator.h"
#import "AFNetworking.h"
#import "ALTServerConnection.h"
#import "CustomControlsViewController.h"
#import "DownloadProgressViewController.h"
#import "JavaGUIViewController.h"
#import "LauncherMenuViewController.h"
#import "LauncherNavigationController.h"
#import "input/DragonTabNavigation.h"
#import "LauncherPreferences.h"
#import "LauncherProfilesViewController.h"
#import "DragonGlassStyle.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherNewsViewController.h"
#import "MinecraftResourceDownloadTask.h"
#import "MinecraftResourceUtils.h"
#import "PickTextField.h"
#import "PLPickerView.h"
#import "PLProfiles.h"
#import "UIKit+AFNetworking.h"
#import "UIKit+hook.h"
#import "ios_uikit_bridge.h"
#import "utils.h"

#import <objc/runtime.h>
#include <sys/time.h>

#define AUTORESIZE_MASKS UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin

static void *ProgressObserverContext = &ProgressObserverContext;

@interface LauncherNavigationController () <UIDocumentPickerDelegate, UIPickerViewDataSource, PLPickerViewDelegate, UIPopoverPresentationControllerDelegate> {
}

@property(nonatomic) MinecraftResourceDownloadTask* task;
@property(nonatomic) UINavigationController* progressVC;
@property(nonatomic) NSArray* globalToolbarItems;
@property(nonatomic) PLPickerView* versionPickerView;
@property(nonatomic) PickTextField* versionTextField;
@property(nonatomic) UIButton* buttonInstall;
@property(nonatomic) UIBarButtonItem* buttonInstallItem;
@property(nonatomic) int profileSelectedAt;
@property(nonatomic, strong) UIStackView *dragonTabStrip;
@property(nonatomic, strong) UIVisualEffectView *dragonTabGlass;
@property(nonatomic,strong) UIView *dragonControlsTabBackdrop;
@property(nonatomic, strong) UIVisualEffectView *dragonSelectionGlass;
@property(nonatomic) NSInteger dragonSelectionIndex;
@property(nonatomic) CGRect dragonSelectionTarget;
@property(nonatomic) BOOL dragonDraggingSelection;
@property(nonatomic, strong) NSArray<UIButton *> *dragonTabs;
@property(nonatomic, weak) UIViewController *dragonInsetOwner;
@property(nonatomic) UIEdgeInsets dragonOriginalInsets;
@property(nonatomic) BOOL dragonUpdatingChrome;
@property(nonatomic,strong) UIBarButtonItem *dragonBackItem;
@property(nonatomic,strong) UIView *dragonLoading;
@property(nonatomic,weak) UIProgressView *dragonLoadingProgress;

@end

@implementation LauncherNavigationController

- (void)viewDidLoad
{
    [super viewDidLoad];

    if ([self respondsToSelector:@selector(setNeedsUpdateOfScreenEdgesDeferringSystemGestures)]) {
        [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
    }
    self.navigationBar.prefersLargeTitles = YES;
    UIToolbar *targetToolbar = self.toolbar;
    UIColor *dragonRed = [UIColor colorWithRed:217/255.0 green:22/255.0 blue:32/255.0 alpha:1];
    BOOL hasLiquidGlass = _UISolariumEnabled && _UISolariumEnabled();
    
    if(hasLiquidGlass) {
        self.versionTextField = [[PickTextField alloc] initWithFrame:CGRectMake(0, 0, MIN(self.view.frame.size.width,self.view.frame.size.height)*0.8 - 40, 36)];
        self.progressViewMain = [[UIProgressView alloc] initWithFrame:CGRectMake(20, -5, self.versionTextField.frame.size.width-40, 0)];
    } else {
        self.versionTextField = [[PickTextField alloc] initWithFrame:CGRectMake(4, 4, self.toolbar.frame.size.width * 0.8 - 8, self.toolbar.frame.size.height - 8)];
        self.progressViewMain = [[UIProgressView alloc] initWithFrame:CGRectMake(0, 0, targetToolbar.frame.size.width, 0)];
    }
    [self.versionTextField addTarget:self.versionTextField action:@selector(resignFirstResponder) forControlEvents:UIControlEventEditingDidEndOnExit];
    self.versionTextField.autoresizingMask = AUTORESIZE_MASKS;
    self.versionTextField.placeholder = localize(@"dragon.version.placeholder", nil);
    self.versionTextField.leftView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
    self.versionTextField.rightView = [[UIImageView alloc] initWithImage:[[UIImage imageNamed:@"SpinnerArrow"] _imageWithSize:CGSizeMake(30, 30)]];
    self.versionTextField.rightView.frame = CGRectMake(0, 0, self.versionTextField.frame.size.height * 0.9, self.versionTextField.frame.size.height * 0.9);
    self.versionTextField.leftViewMode = UITextFieldViewModeAlways;
    self.versionTextField.rightViewMode = UITextFieldViewModeAlways;
    self.versionTextField.textAlignment = NSTextAlignmentCenter;

    self.versionPickerView = [[PLPickerView alloc] init];
    self.versionPickerView.delegate = self;
    self.versionPickerView.dataSource = self;

    [self reloadProfileList];

    self.versionTextField.inputView = self.versionPickerView;
    [self.versionTextField setupDoneButtonWithTarget:self action:@selector(versionClosePicker)];

    UIView *textFieldContainer = nil;
    if(hasLiquidGlass) {
        textFieldContainer = [[UIView alloc] initWithFrame:self.versionTextField.frame];
        [textFieldContainer addSubview:self.progressViewMain];
        self.buttonInstallItem = [[UIBarButtonItem alloc] initWithTitle:localize(@"Play", nil)
                                                                  style:UIBarButtonItemStylePlain
                                                                 target:self
                                                                 action:@selector(performInstallOrShowDetails:)];
        self.buttonInstallItem.enabled = NO;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.buttonInstallItem.buttonGlassView.backgroundColor = [dragonRed colorWithAlphaComponent:0.65];
        });
        [textFieldContainer addSubview:self.versionTextField];
        UIBarButtonItem *textFieldItem = [[UIBarButtonItem alloc] initWithCustomView:textFieldContainer];
        self.globalToolbarItems = @[
            textFieldItem,
            self.buttonInstallItem,
        ];
    } else {
        self.buttonInstall = [UIButton buttonWithType:UIButtonTypeSystem];
        setButtonPointerInteraction(self.buttonInstall);
        [self.buttonInstall setTitle:localize(@"Play", nil) forState:UIControlStateNormal];
        self.buttonInstall.autoresizingMask = AUTORESIZE_MASKS;
        self.buttonInstall.backgroundColor = dragonRed;
        self.buttonInstall.layer.cornerRadius = 9;
        self.buttonInstall.frame = CGRectMake(self.toolbar.frame.size.width * 0.8, 4, self.toolbar.frame.size.width * 0.2, self.toolbar.frame.size.height - 8);
        self.buttonInstall.tintColor = UIColor.whiteColor;
        self.buttonInstall.enabled = NO;
        [self.buttonInstall addTarget:self action:@selector(performInstallOrShowDetails:) forControlEvents:UIControlEventPrimaryActionTriggered];
        [targetToolbar addSubview:self.progressViewMain];
        [targetToolbar addSubview:self.versionTextField];
        [targetToolbar addSubview:self.buttonInstall];
    }
    
    self.progressViewMain.progressTintColor = dragonRed;
    self.progressViewMain.autoresizingMask = AUTORESIZE_MASKS;
    self.progressViewMain.hidden = YES;
    self.progressText = [[UILabel alloc] initWithFrame:self.versionTextField.frame];
    self.progressText.adjustsFontSizeToFitWidth = YES;
    self.progressText.autoresizingMask = AUTORESIZE_MASKS;
    self.progressText.font = [self.progressText.font fontWithSize:16];
    self.progressText.textAlignment = NSTextAlignmentCenter;
    self.progressText.userInteractionEnabled = NO;
    
    if(hasLiquidGlass) {
        [textFieldContainer addSubview:self.progressText];
    } else {
        [targetToolbar addSubview:self.progressText];
    }

    [self setupDragonNavigation];
    [self fetchRemoteVersionList];
    [NSNotificationCenter.defaultCenter addObserver:self
        selector:@selector(receiveNotification:) 
        name:@"InstallModpack"
        object:nil];

    if ([BaseAuthenticator.current isKindOfClass:MicrosoftAuthenticator.class]) {
        // Perform token refreshment on startup
        [self setInteractionEnabled:NO forDownloading:NO];
        id callback = ^(id status, BOOL success) {
            status = [status description];
            self.progressText.text = status;
            if (status == nil) {
                [self setInteractionEnabled:YES forDownloading:NO];
            } else if (!success) {
                showDialog(localize(@"Error", nil), status);
            }
        };
        [BaseAuthenticator.current refreshTokenWithCallback:callback];
    }
}

- (void)setViewControllers:(NSArray<UIViewController *> *)viewControllers animated:(BOOL)animated {
    [super setViewControllers:viewControllers animated:animated];
    if (!viewControllers.firstObject.toolbarItems && self.globalToolbarItems) {
        viewControllers.firstObject.toolbarItems = self.globalToolbarItems;
    }
    [self dragonUpdateChrome];
}

- (BOOL)isVersionInstalled:(NSString *)versionId {
    NSString *localPath = [NSString stringWithFormat:@"%s/versions/%@", getenv("GAME_DIR"), versionId];
    BOOL isDirectory = NO;
    return [NSFileManager.defaultManager fileExistsAtPath:localPath isDirectory:&isDirectory] && isDirectory;
}

- (void)fetchLocalVersionList {
    if (!localVersionList) {
        localVersionList = [NSMutableArray new];
    }
    [localVersionList removeAllObjects];

    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSString *versionPath = [NSString stringWithFormat:@"%s/versions/", getenv("GAME_DIR")];
    NSArray *list = [fileManager contentsOfDirectoryAtPath:versionPath error:Nil];
    for (NSString *versionId in list) {
        if (![self isVersionInstalled:versionId]) continue;
        [localVersionList addObject:@{
            @"id": versionId,
            @"type": @"custom"
        }];
    }
}

- (void)fetchRemoteVersionList {
    [(id)(self.buttonInstall ?: self.buttonInstallItem) setEnabled:NO];
    remoteVersionList = @[
        @{@"id": @"latest-release", @"type": @"release"},
        @{@"id": @"latest-snapshot", @"type": @"snapshot"}
    ].mutableCopy;

    AFHTTPSessionManager *manager = [AFHTTPSessionManager manager];
    [manager GET:@"https://piston-meta.mojang.com/mc/game/version_manifest_v2.json" parameters:nil headers:nil progress:^(NSProgress * _Nonnull progress) {
        self.progressViewMain.progress = progress.fractionCompleted;
    } success:^(NSURLSessionTask *task, NSDictionary *responseObject) {
        [remoteVersionList addObjectsFromArray:responseObject[@"versions"]];
        NSDebugLog(@"[VersionList] Got %d versions", remoteVersionList.count);
        setPrefObject(@"internal.latest_version", responseObject[@"latest"]);
        [(id)(self.buttonInstall ?: self.buttonInstallItem) setEnabled:YES];
        [self dragonRefreshHome];
    } failure:^(NSURLSessionTask *operation, NSError *error) {
        NSDebugLog(@"[VersionList] Warning: Unable to fetch version list: %@", error.localizedDescription);
        [(id)(self.buttonInstall ?: self.buttonInstallItem) setEnabled:YES];
        [self dragonRefreshHome];
    }];
}

// Invoked by: startup, instance change event
- (void)setupDragonNavigation {
    if (realUIIdiom == UIUserInterfaceIdiomTV) return;
    NSArray *titles = @[localize(@"dragon.home", nil), localize(@"Profiles", nil),
        localize(@"dragon.controls", nil), localize(@"dragon.settings_short", nil)];
    NSArray *icons = @[@"house.fill", @"square.stack", @"gamecontroller", @"gearshape"];
    NSMutableArray *buttons = [NSMutableArray new];
    for (NSInteger i = 0; i < titles.count; i++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.tag = i;
        button.accessibilityLabel = titles[i];
        if (@available(iOS 15.0, *)) {
            UIButtonConfiguration *cfg = [UIButtonConfiguration plainButtonConfiguration];
            cfg.title = titles[i];
            cfg.image = [UIImage systemImageNamed:icons[i]];
            cfg.imagePlacement = NSDirectionalRectEdgeTop;
            cfg.imagePadding = 3;
            cfg.contentInsets = NSDirectionalEdgeInsetsMake(3, 1, 3, 1);
            cfg.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightMedium];
            cfg.titleTextAttributesTransformer = ^NSDictionary<NSAttributedStringKey,id> *(NSDictionary<NSAttributedStringKey,id> *incoming) {
                NSMutableDictionary *attributes = incoming.mutableCopy;
                attributes[NSFontAttributeName] = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
                return attributes;
            };
            button.configuration = cfg;
        } else {
            [button setTitle:titles[i] forState:UIControlStateNormal];
            [button setImage:[UIImage systemImageNamed:icons[i]] forState:UIControlStateNormal];
            button.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption2];
        }
        button.titleLabel.numberOfLines = 1;
        button.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        button.titleLabel.adjustsFontSizeToFitWidth = YES;
        button.titleLabel.minimumScaleFactor = 0.7;
        [button addTarget:self action:@selector(dragonTabTapped:) forControlEvents:UIControlEventPrimaryActionTriggered];
        [buttons addObject:button];
    }
    self.dragonTabs = buttons.copy;
    UIStackView *strip = [[UIStackView alloc] initWithArrangedSubviews:buttons];
    strip.axis = UILayoutConstraintAxisHorizontal;
    strip.distribution = UIStackViewDistributionFillEqually;
    strip.spacing = 4;
    strip.layoutMargins = UIEdgeInsetsMake(3, 7, 3, 7);
    strip.layoutMarginsRelativeArrangement = YES;
    strip.backgroundColor = UIColor.clearColor;
    strip.translatesAutoresizingMaskIntoConstraints = NO;
    UIVisualEffectView *glass = DragonGlassBar();
    glass.hidden = YES;
    self.dragonTabGlass = glass;
    self.dragonTabStrip = strip;
    self.dragonSelectionIndex = NSNotFound;
    self.dragonSelectionGlass = DragonGlassSelection();
    self.dragonSelectionGlass.hidden = YES;
    [glass.contentView addSubview:self.dragonSelectionGlass];
    [glass.contentView addSubview:strip];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragonDragTabs:)];
    pan.maximumNumberOfTouches = 1;
    [glass addGestureRecognizer:pan];
    [NSLayoutConstraint activateConstraints:@[
        [strip.leadingAnchor constraintEqualToAnchor:glass.contentView.leadingAnchor],
        [strip.trailingAnchor constraintEqualToAnchor:glass.contentView.trailingAnchor],
        [strip.topAnchor constraintEqualToAnchor:glass.contentView.topAnchor],
        [strip.bottomAnchor constraintEqualToAnchor:glass.contentView.bottomAnchor]
    ]];
    [self.view addSubview:glass];
    [self dragonUpdateChrome];
}

- (void)dragonTabTapped:(UIButton *)sender {
    [self dragonNavigateToTab:sender.tag];
}

- (NSInteger)dragonCurrentRootTab {
    UIViewController *root=self.viewControllers.firstObject;
    if([root isKindOfClass:DragonHomeViewController.class])return DragonTabHome;
    if([root isKindOfClass:LauncherProfilesViewController.class])return DragonTabProfiles;
    if([root isKindOfClass:DragonControlsViewController.class])return DragonTabControls;
    if([root isKindOfClass:LauncherPreferencesViewController.class])return DragonTabSettings;
    return -1;
}
- (BOOL)dragonGamepadStepTab:(NSInteger)direction {
    if(self.dragonLoading)return NO;
    // The sidebar deliberately preserves each tab's navigation stack.
    // Match touch tab switching even when a settings/detail screen is open.
    // The actual root, not the animated highlight, is the source of truth.
    if(!self.isViewLoaded||!self.view.window||!self.dragonTabGlass||(self.dragonTabGlass.hidden && UIDevice.currentDevice.userInterfaceIdiom!=UIUserInterfaceIdiomPhone)||
        self.dragonDraggingSelection||self.presentedViewController||self.topViewController.presentedViewController)return NO;
    NSInteger next=DragonTabStep((int)[self dragonCurrentRootTab],(int)direction);
    if(next<0||next>=self.dragonTabs.count)return NO;
    [self dragonNavigateToTab:next];
    return [self dragonCurrentRootTab]==next;
}
- (void)dragonNavigateToTab:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.dragonTabs.count ||
        self.presentedViewController || self.topViewController.presentedViewController) {
        [self dragonUpdateChrome];
        return;
    }
    [self.view endEditing:YES];
    NSInteger page = DragonTabSidebarPage((int)index);
    if(page<0)return;
    LauncherMenuViewController *sidebar = sidebarViewController;
    [sidebar loadViewIfNeeded];
    [sidebar openDragonPage:page];
    [self dragonUpdateChrome];
}

- (CGRect)dragonSelectionFrameForTab:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.dragonTabs.count) return CGRectZero;
    UIButton *button = self.dragonTabs[index];
    CGRect frame = [button convertRect:button.bounds toView:self.dragonTabGlass.contentView];
    if (CGRectIsEmpty(frame)) return CGRectZero;
    return CGRectInset(frame, 0.5, 0.5);
}

- (void)dragonMoveSelection:(NSInteger)index animated:(BOOL)animated {
    UIVisualEffectView *bubble = self.dragonSelectionGlass;
    if (!bubble || self.dragonDraggingSelection) return;
    CGRect target = [self dragonSelectionFrameForTab:index];
    if (CGRectIsEmpty(target)) {
        bubble.hidden = YES;
        self.dragonSelectionIndex = NSNotFound;
        self.dragonSelectionTarget = CGRectZero;
        return;
    }
    BOOL hadSelection = !bubble.hidden && self.dragonSelectionIndex != NSNotFound;
    BOOL changed = self.dragonSelectionIndex != index;
    if (hadSelection && !changed && CGRectEqualToRect(target, self.dragonSelectionTarget)) return;
    bubble.hidden = NO;
    self.dragonSelectionIndex = index;
    self.dragonSelectionTarget = target;
    CGPoint center = CGPointMake(CGRectGetMidX(target), CGRectGetMidY(target));
    CGRect bounds = CGRectMake(0, 0, target.size.width, target.size.height);
    if (!hadSelection || !animated || UIAccessibilityIsReduceMotionEnabled()) {
        [bubble.layer removeAllAnimations];
        bubble.transform = CGAffineTransformIdentity;
        bubble.bounds = bounds;
        bubble.center = center;
        return;
    }
    // Use one moving glass element, not four independently colored backgrounds.
    // Begin from the current presentation position for rapid consecutive taps.
    // A small initial stretch is released by the spring when changing tabs.
    if (changed && CGAffineTransformIsIdentity(bubble.transform) &&
        bubble.layer.animationKeys.count == 0) {
        bubble.transform = CGAffineTransformMakeScale(1.13, 0.94);
    }
    [UIView animateWithDuration:0.46 delay:0 usingSpringWithDamping:0.66 initialSpringVelocity:0
        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
        animations:^{
            bubble.bounds = bounds;
            bubble.center = center;
            bubble.transform = CGAffineTransformIdentity;
        } completion:nil];
}

- (void)dragonDragTabs:(UIPanGestureRecognizer *)pan {
    UIVisualEffectView *bubble = self.dragonSelectionGlass;
    if (!bubble || bubble.hidden || self.dragonTabGlass.hidden ||
        UIAccessibilityIsReduceMotionEnabled() || self.dragonTabs.count == 0) return;
    UIView *content = self.dragonTabGlass.contentView;
    CGPoint point = [pan locationInView:content];
    if (pan.state == UIGestureRecognizerStateBegan) {
        CALayer *presentation = (CALayer *)bubble.layer.presentationLayer;
        CGPoint visibleCenter = presentation ? presentation.position : bubble.center;
        [bubble.layer removeAllAnimations];
        bubble.center = visibleCenter;
        self.dragonDraggingSelection = YES;
    }
    if (!self.dragonDraggingSelection) return;
    if (pan.state == UIGestureRecognizerStateBegan || pan.state == UIGestureRecognizerStateChanged) {
        CGRect first = [self dragonSelectionFrameForTab:0];
        CGRect last = [self dragonSelectionFrameForTab:self.dragonTabs.count-1];
        CGFloat x = MAX(CGRectGetMidX(first), MIN(CGRectGetMidX(last), point.x));
        CGFloat stretch = MIN(0.21, 0.035 + fabs([pan velocityInView:content].x) / 3600.0);
        bubble.center = CGPointMake(x, CGRectGetMidY(first));
        bubble.transform = CGAffineTransformMakeScale(1 + stretch, 1 - stretch * 0.5);
        return;
    }
    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled ||
        pan.state == UIGestureRecognizerStateFailed) {
        NSInteger target = self.dragonSelectionIndex;
        if (pan.state == UIGestureRecognizerStateEnded) {
            CGFloat distance = CGFLOAT_MAX;
            for (UIButton *button in self.dragonTabs) {
                CGRect frame = [self dragonSelectionFrameForTab:button.tag];
                CGFloat d = fabs(CGRectGetMidX(frame) - bubble.center.x);
                if (d < distance) { distance = d; target = button.tag; }
            }
        }
        self.dragonDraggingSelection = NO;
        self.dragonSelectionTarget = CGRectZero;
        if (pan.state == UIGestureRecognizerStateEnded) [self dragonNavigateToTab:target];
        // The actual navigation root remains the source of truth, also on cancellation.
        [self dragonUpdateChrome];
    }
}

- (BOOL)dragonIsLandingPage:(UIViewController *)page {
    return [page isKindOfClass:LauncherProfilesViewController.class] ||
           [page isKindOfClass:DragonControlsViewController.class] ||
           [page isKindOfClass:LauncherPreferencesViewController.class] ||
           [page isKindOfClass:LauncherNewsViewController.class];
}
- (BOOL)dragonBackToLobby {
    if(self.dragonLoading || self.presentedViewController || ![self dragonIsLandingPage:self.topViewController])return NO;
    if([self.viewControllers.firstObject isKindOfClass:DragonHomeViewController.class]){
        [self popToRootViewControllerAnimated:!UIAccessibilityIsReduceMotionEnabled()];
        return YES;
    }
    if(self.viewControllers.count!=1)return NO;
    [self dragonNavigateToTab:DragonTabHome];
    return [self.topViewController isKindOfClass:DragonHomeViewController.class];
}
- (void)dragonBackTapped {
    [self.view endEditing:YES];
    [self dragonBackToLobby];
}
- (void)dragonRestorePhoneNavigation {
    if(UIDevice.currentDevice.userInterfaceIdiom!=UIUserInterfaceIdiomPhone)return;
    UIViewController *page=self.topViewController;
    if(!page || [page isKindOfClass:DragonHomeViewController.class])return;
    // During a root swap the outgoing Home may already have lost its parent.
    if(self.navigationBarHidden)[self setNavigationBarHidden:NO animated:NO];
    if(![self dragonIsLandingPage:page] ||
       (self.viewControllers.count>1 && ![self.viewControllers.firstObject isKindOfClass:DragonHomeViewController.class]))return;
    if(!self.dragonBackItem){
        UIButton *back=[UIButton buttonWithType:UIButtonTypeSystem];
        back.frame=CGRectMake(0,0,44,44);
        back.accessibilityLabel=@"Voltar ao Início";
        back.tintColor=UIColor.whiteColor;
        [back setImage:[UIImage systemImageNamed:@"chevron.left.circle.fill"] forState:UIControlStateNormal];
        [back addTarget:self action:@selector(dragonBackTapped) forControlEvents:UIControlEventPrimaryActionTriggered];
        self.dragonBackItem=[[UIBarButtonItem alloc] initWithCustomView:back];
    }
    if(page.navigationItem.leftBarButtonItem!=self.dragonBackItem){
        page.navigationItem.leftItemsSupplementBackButton=NO;
        page.navigationItem.leftBarButtonItem=self.dragonBackItem;
    }
}
- (void)dragonUpdateChrome {
    if (!self.dragonTabStrip || self.dragonUpdatingChrome || !self.isViewLoaded) return;
    self.dragonUpdatingChrome = YES;
    [self dragonRestorePhoneNavigation];
    UIViewController *root = self.viewControllers.firstObject;
    UIViewController *top = self.topViewController;
    BOOL show = top && ([root isKindOfClass:DragonHomeViewController.class] ||
        [root isKindOfClass:LauncherProfilesViewController.class] ||
        [root isKindOfClass:LauncherPreferencesViewController.class] ||
        [root isKindOfClass:LauncherNewsViewController.class] ||
        [root isKindOfClass:DragonControlsViewController.class]);
    BOOL childToolbar = top != root && top.toolbarItems.count > 0;
    BOOL showToolbar = [self dragonHasDownload] || childToolbar;
    if (show && self.toolbarHidden == showToolbar) {
        [self setToolbarHidden:!showToolbar animated:NO];
    }
    // Keep the routes and shoulder navigation, remove only the phone tab bar.
    if(UIDevice.currentDevice.userInterfaceIdiom==UIUserInterfaceIdiomPhone)show=NO;
    if (self.dragonInsetOwner != top || !show) {
        if (self.dragonInsetOwner) self.dragonInsetOwner.additionalSafeAreaInsets = self.dragonOriginalInsets;
        self.dragonInsetOwner = nil;
    }
    self.dragonTabGlass.hidden = !show;
    self.dragonControlsTabBackdrop.hidden=YES;
    if (!show) {
        self.dragonDraggingSelection = NO;
        self.dragonSelectionGlass.hidden = YES;
        self.dragonSelectionIndex = NSNotFound;
        self.dragonSelectionTarget = CGRectZero;
    }
    if (show) {
        CGFloat height = 58;
        CGFloat bottom = CGRectGetMaxY(self.view.bounds) - self.view.safeAreaInsets.bottom;
        if (showToolbar && !self.toolbar.hidden && self.toolbar.superview) {
            CGRect toolbarRect = [self.toolbar convertRect:self.toolbar.bounds toView:self.view];
            if (CGRectGetMinY(toolbarRect) > CGRectGetMinY(self.view.bounds)) bottom = MIN(bottom, CGRectGetMinY(toolbarRect));
        }
        CGFloat left = self.view.safeAreaInsets.left + 10;
        CGFloat right = self.view.safeAreaInsets.right + 10;
        CGRect frame = CGRectMake(left, bottom-height-5, MAX(0, CGRectGetWidth(self.view.bounds)-left-right), height);
        BOOL sizeChanged = !CGSizeEqualToSize(frame.size, self.dragonTabGlass.frame.size);
        if (!CGRectEqualToRect(frame, self.dragonTabGlass.frame)) self.dragonTabGlass.frame = frame;
        [self.dragonTabGlass layoutIfNeeded];
        if (self.dragonInsetOwner != top) {
            self.dragonOriginalInsets = top.additionalSafeAreaInsets;
            self.dragonInsetOwner = top;
        }
        UIEdgeInsets safe = self.dragonOriginalInsets;
        safe.bottom += height + 10;
        if (!UIEdgeInsetsEqualToEdgeInsets(top.additionalSafeAreaInsets, safe)) top.additionalSafeAreaInsets = safe;
        NSInteger selected = [self dragonCurrentRootTab];
        UIColor *gold = [UIColor colorWithRed:228/255.0 green:194/255.0 blue:159/255.0 alpha:1];
        UIColor *red = UIColor.whiteColor;
        for (UIButton *button in self.dragonTabs) {
            BOOL active = button.tag == selected;
            UIColor *color = active ? red : gold;
            if (![button.backgroundColor isEqual:UIColor.clearColor]) button.backgroundColor = UIColor.clearColor;
            if (@available(iOS 15.0, *)) {
                UIButtonConfiguration *cfg = button.configuration;
                if (![cfg.baseForegroundColor isEqual:color]) {
                    cfg.baseForegroundColor = color;
                    button.configuration = cfg;
                }
            } else {
                button.tintColor = color;
            }
            UIAccessibilityTraits traits = UIAccessibilityTraitButton | (active ? UIAccessibilityTraitSelected : 0);
            if (button.accessibilityTraits != traits) button.accessibilityTraits = traits;
        }
        [self dragonMoveSelection:selected animated:!sizeChanged && self.view.window != nil];
        // Visual backing on Controls only; no changes to tab routing or gestures.
        if([root isKindOfClass:DragonControlsViewController.class]&&top==root){
            if(!self.dragonControlsTabBackdrop){
                UIView *backdrop=[UIView new];backdrop.userInteractionEnabled=NO;backdrop.accessibilityElementsHidden=YES;
                backdrop.backgroundColor=[UIColor colorWithRed:.075 green:.040 blue:.055 alpha:1];self.dragonControlsTabBackdrop=backdrop;
                [self.view insertSubview:backdrop belowSubview:self.dragonTabGlass];
            }
            self.dragonControlsTabBackdrop.frame=CGRectMake(0,CGRectGetMinY(frame)-3,CGRectGetWidth(self.view.bounds),MAX(0,bottom-CGRectGetMinY(frame)+3));
            self.dragonControlsTabBackdrop.hidden=NO;[self.view insertSubview:self.dragonControlsTabBackdrop belowSubview:self.dragonTabGlass];
        }
        [self.view bringSubviewToFront:self.dragonTabGlass];
    }
    self.dragonUpdatingChrome = NO;
}

- (BOOL)dragonIsProfileInstalled {
    NSString *version = PLProfiles.current.selectedProfile[@"lastVersionId"];
    if (version.length == 0) return NO;
    if ([version isEqualToString:@"latest-release"] || [version isEqualToString:@"latest-snapshot"]) {
        NSDictionary *latest = getPrefObject(@"internal.latest_version");
        version = latest[[version isEqualToString:@"latest-release"] ? @"release" : @"snapshot"];
    }
    return version.length > 0 && [self isVersionInstalled:version];
}

- (BOOL)dragonCanSelectProfile { return self.versionTextField.enabled; }
- (BOOL)dragonCanPlay {
    return self.buttonInstall ? self.buttonInstall.enabled : self.buttonInstallItem.enabled;
}
- (BOOL)dragonHasDownload { return !self.progressViewMain.hidden && !self.versionTextField.enabled; }
- (NSString *)dragonPlayTitle {
    return (self.buttonInstall ? [self.buttonInstall titleForState:UIControlStateNormal] : self.buttonInstallItem.title) ?: localize(@"Play", nil);
}
- (void)dragonSelectProfile:(NSString *)name {
    if (![self dragonCanSelectProfile] || !PLProfiles.current.profiles[name]) return;
    NSInteger row = [PLProfiles.current.profiles.allKeys indexOfObject:name];
    if (row == NSNotFound) return;
    [self.versionPickerView selectRow:row inComponent:0 animated:NO];
    [self pickerView:self.versionPickerView didSelectRow:row inComponent:0];
}
- (void)dragonRefreshHome {
    UIViewController *vc = self.topViewController;
    if ([vc isKindOfClass:DragonHomeViewController.class] && vc.isViewLoaded) {
        [(DragonHomeViewController *)vc refreshDashboard];
    }
    [self dragonUpdateChrome];
}

- (void)reloadProfileList {
    // Reload local version list
    [self fetchLocalVersionList];
    // Reload launcher_profiles.json
    [PLProfiles updateCurrent];
    [self.versionPickerView reloadAllComponents];
    // Reload selected profile info
    self.profileSelectedAt = [PLProfiles.current.profiles.allKeys indexOfObject:PLProfiles.current.selectedProfileName];
    if (self.profileSelectedAt == -1) {
        // This instance has no profiles?
        return;
    }
    [self.versionPickerView selectRow:self.profileSelectedAt inComponent:0 animated:NO];
    [self pickerView:self.versionPickerView didSelectRow:self.profileSelectedAt inComponent:0];
}

#pragma mark - Options
- (void)enterCustomControls {
    CustomControlsViewController *vc = [[CustomControlsViewController alloc] init];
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
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)enterModInstaller {
    UIDocumentPickerViewController *documentPicker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[[UTType typeWithMIMEType:@"application/java-archive"]]
        asCopy:YES];
    documentPicker.delegate = self;
    documentPicker.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:documentPicker animated:YES completion:nil];
}

- (void)enterModInstallerWithPath:(NSString *)path hitEnterAfterWindowShown:(BOOL)hitEnter {
    JavaGUIViewController *vc = [[JavaGUIViewController alloc] init];
    vc.filepath = path;
    vc.hitEnterAfterWindowShown = hitEnter;
    if (!vc.requiredJavaVersion) {
        return;
    }
    [self invokeAfterJITEnabled:^{
        vc.modalPresentationStyle = UIModalPresentationFullScreen;
        NSLog(@"[ModInstaller] launching %@", vc.filepath);
        [self presentViewController:vc animated:YES completion:nil];
    }];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentAtURL:(NSURL *)url {
    [self enterModInstallerWithPath:url.path hitEnterAfterWindowShown:NO];
}

- (void)showDragonLoading {
    if(UIDevice.currentDevice.userInterfaceIdiom!=UIUserInterfaceIdiomPhone||self.dragonLoading)return;
    UIView *cover=[[UIView alloc] initWithFrame:self.view.bounds];
    cover.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    cover.backgroundColor=[UIColor colorWithRed:.055 green:.021 blue:.04 alpha:1];
    self.dragonLoading=cover;
    UIImageView *logo=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    logo.contentMode=UIViewContentModeScaleAspectFit;
    [logo.heightAnchor constraintEqualToConstant:72].active=YES;
    UILabel *title=[UILabel new];title.text=@"DRAGON LAUNCHER";
    title.font=[UIFont systemFontOfSize:28 weight:UIFontWeightBlack];
    title.textColor=UIColor.whiteColor;title.textAlignment=NSTextAlignmentCenter;
    title.adjustsFontSizeToFitWidth=YES;
    UIProgressView *bar=[[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    bar.progressTintColor=[UIColor colorWithRed:.95 green:.08 blue:.14 alpha:1];
    bar.trackTintColor=[UIColor colorWithWhite:1 alpha:.17];
    self.dragonLoadingProgress=bar;
    UIButton *details=[UIButton buttonWithType:UIButtonTypeSystem];
    [details setTitle:@"Preparando o jogo  ·  Detalhes ›" forState:UIControlStateNormal];
    details.tintColor=UIColor.whiteColor;
    [details.heightAnchor constraintEqualToConstant:44].active=YES;
    [details addTarget:self action:@selector(dragonLoadingDetails:) forControlEvents:UIControlEventPrimaryActionTriggered];
    UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:@[logo,title,bar,details]];
    stack.axis=UILayoutConstraintAxisVertical;stack.spacing=10;
    stack.translatesAutoresizingMaskIntoConstraints=NO;[cover addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:cover.safeAreaLayoutGuide.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:cover.safeAreaLayoutGuide.centerYAnchor],
        [stack.widthAnchor constraintEqualToAnchor:cover.safeAreaLayoutGuide.widthAnchor multiplier:.58]
    ]];
    [self.view addSubview:cover];
}
- (void)dragonLoadingDetails:(UIButton *)sender {
    if(self.task)[self performInstallOrShowDetails:sender];
}
- (void)hideDragonLoading {
    self.dragonLoadingProgress.observedProgress=nil;
    [self.dragonLoading removeFromSuperview];
    self.dragonLoading=nil;
}

- (void)setInteractionEnabled:(BOOL)enabled forDownloading:(BOOL)downloading {
    if(enabled)[self hideDragonLoading];
    self.versionTextField.alpha = enabled ? 1 : 0.2;
    self.versionTextField.enabled = enabled;
    self.progressViewMain.hidden = enabled;
    self.progressText.text = nil;
    if (downloading) {
        if(self.buttonInstall) {
            [self.buttonInstall setTitle:localize(enabled ? @"Play" : @"Details", nil) forState:UIControlStateNormal];
            self.buttonInstall.enabled = YES;
        } else {
            self.buttonInstallItem.title = localize(enabled ? @"Play" : @"Details", nil);
            self.buttonInstallItem.enabled = YES;
        }
    } else {
        self.buttonInstall.enabled = enabled;
        self.buttonInstallItem.enabled = enabled;
    }
    UIApplication.sharedApplication.idleTimerDisabled = !enabled;
    [self dragonRefreshHome];
}

- (void)launchMinecraft:(UIButton *)sender {
    if (!self.versionTextField.hasText) {
        [self.versionTextField becomeFirstResponder];
        return;
    }

    if (BaseAuthenticator.current == nil) {
        // Present the account selector if none selected
        [sidebarViewController selectAccount:sender];
        return;
    }

    [self setInteractionEnabled:NO forDownloading:YES];

    [self showDragonLoading];
    NSString *versionId = PLProfiles.current.profiles[self.versionTextField.text][@"lastVersionId"];
    NSDictionary *object = [remoteVersionList filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"(id == %@)", versionId]].firstObject;
    if (!object) {
        object = @{
            @"id": versionId,
            @"type": @"custom"
        };
    }

    self.task = [MinecraftResourceDownloadTask new];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        __weak LauncherNavigationController *weakSelf = self;
        self.task.handleError = ^{
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf setInteractionEnabled:YES forDownloading:YES];
                weakSelf.task = nil;
                weakSelf.progressVC = nil;
            });
        };
        [self.task downloadVersion:object];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.progressViewMain.observedProgress = self.task.progress;
            self.dragonLoadingProgress.observedProgress=self.task.progress;
            [self.task.progress addObserver:self
                forKeyPath:@"fractionCompleted"
                options:NSKeyValueObservingOptionInitial
                context:ProgressObserverContext];
        });
    });
}

- (void)performInstallOrShowDetails:(id)sender {
    BOOL usesBarButtonItem = [sender isKindOfClass:UIBarButtonItem.class];
    if (self.task) {
        if (!self.progressVC) {
            UIViewController *vc = [[DownloadProgressViewController alloc] initWithTask:self.task];
            self.progressVC = [[UINavigationController alloc] initWithRootViewController:vc];
            self.progressVC.modalPresentationStyle = UIModalPresentationPopover;
        } else if (self.progressVC.popoverPresentationController._isDismissing) {
            // FIXME: stock bug? it crashes when users dismisses and presents this vc too fast
            // "UIPopoverPresentationController () should have a non-nil sourceView or barButtonItem set before the presentation occurs."
            return;
        }
        
        if (usesBarButtonItem) {
            self.progressVC.popoverPresentationController.sourceView = nil;
            self.progressVC.popoverPresentationController.barButtonItem = sender;
        } else {
            self.progressVC.popoverPresentationController.barButtonItem = nil;
            self.progressVC.popoverPresentationController.sourceView = sender;
            self.progressVC.popoverPresentationController.sourceRect = ((UIView *)sender).bounds;
        }
        [self presentViewController:self.progressVC animated:YES completion:nil];
    } else {
        if (usesBarButtonItem) {
            sender = ((UIBarButtonItem *)sender).buttonGlassView;
        }
        [self launchMinecraft:sender];
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != ProgressObserverContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }

    // Calculate download speed and ETA
    static CGFloat lastMsTime;
    static NSUInteger lastSecTime, lastCompletedUnitCount;
    NSProgress *progress = self.task.textProgress;
    struct timeval tv;
    gettimeofday(&tv, NULL); 
    NSInteger completedUnitCount = self.task.progress.totalUnitCount * self.task.progress.fractionCompleted;
    progress.completedUnitCount = completedUnitCount;
    if (lastSecTime < tv.tv_sec) {
        CGFloat currentTime = tv.tv_sec + tv.tv_usec / 1000000.0;
        NSInteger throughput = (completedUnitCount - lastCompletedUnitCount) / (currentTime - lastMsTime);
        progress.throughput = @(throughput);
        progress.estimatedTimeRemaining = @((progress.totalUnitCount - completedUnitCount) / throughput);
        lastCompletedUnitCount = completedUnitCount;
        lastSecTime = tv.tv_sec;
        lastMsTime = currentTime;
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        self.progressText.text = progress.localizedAdditionalDescription;

        if (!progress.finished) return;
        [self hideDragonLoading];
        [self.progressVC dismissModalViewControllerAnimated:NO];

        self.progressViewMain.observedProgress = nil;
        if (self.task.metadata) {
            __block NSDictionary *metadata = self.task.metadata;
            [self invokeAfterJITEnabled:^{
                UIKit_launchMinecraftSurfaceVC(self.view.window, metadata);
            }];
        } else {
            [self reloadProfileList];
        }
        self.task = nil;
        [self setInteractionEnabled:YES forDownloading:YES];
    });
}

- (void)receiveNotification:(NSNotification *)notification {
    if (![notification.name isEqualToString:@"InstallModpack"]) {
        return;
    }
    [self setInteractionEnabled:NO forDownloading:YES];
    self.task = [MinecraftResourceDownloadTask new];
    NSDictionary *userInfo = notification.userInfo;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        __weak LauncherNavigationController *weakSelf = self;
        self.task.handleError = ^{
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf setInteractionEnabled:YES forDownloading:YES];
                weakSelf.task = nil;
                weakSelf.progressVC = nil;
            });
        };
        [self.task downloadModpackFromAPI:notification.object detail:userInfo[@"detail"] atIndex:[userInfo[@"index"] unsignedLongValue]];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.progressViewMain.observedProgress = self.task.progress;
            [self.task.progress addObserver:self
                forKeyPath:@"fractionCompleted"
                options:NSKeyValueObservingOptionInitial
                context:ProgressObserverContext];
        });
    });
}

- (void)invokeAfterJITEnabled:(void(^)(void))handler {
    localVersionList = remoteVersionList = nil;
    BOOL hasTrollStoreJIT = getEntitlementValue(@"jb.pmap_cs.custom_trust");
    BOOL isLiveContainer = getenv("LC_HOME_PATH") != NULL;

    if (isJITEnabled(false)) {
        [ALTServerManager.sharedManager stopDiscovering];
        handler();
        return;
    } else if (hasTrollStoreJIT) {
        NSURL *jitURL = [NSURL URLWithString:[NSString stringWithFormat:@"apple-magnifier://enable-jit?bundle-id=%@", NSBundle.mainBundle.bundleIdentifier]];
        [UIApplication.sharedApplication openURL:jitURL options:@{} completionHandler:nil];
        // Do not return, wait for TrollStore to enable JIT and jump back
    } else if (getPrefBool(@"debug.debug_skip_wait_jit")) {
        NSLog(@"Debug option skipped waiting for JIT. Java might not work.");
        handler();
        return;
    } else if (@available(iOS 17.4, *)) {
        NSString *scriptDataString = @"";
        if(DeviceHasJITFlags(JIT_FLAG_FORCE_MIRRORED | JIT_FLAG_HAS_TXM)) {
            NSData *scriptData = [NSData dataWithContentsOfFile:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"UniversalJIT26.js"]];
            scriptDataString = [@"&script-data=" stringByAppendingString:[scriptData base64EncodedStringWithOptions:0]];
        }
        [UIApplication.sharedApplication openURL:[NSURL URLWithString:[NSString stringWithFormat:@"stikjit://enable-jit?bundle-id=%@&pid=%d%@", NSBundle.mainBundle.bundleIdentifier, getpid(), scriptDataString]] options:@{} completionHandler:nil];
    } else {
        // Assuming 16.7-17.3.1. SideStore still lacks this URL scheme at the time of writing, so it only jumps to SideStore.
        [UIApplication.sharedApplication openURL:[NSURL URLWithString:[NSString stringWithFormat:@"sidestore://sidejit-enable?pid=%d", getpid()]] options:@{} completionHandler:nil];
    }

    self.progressText.text = localize(@"launcher.wait_jit.title", nil);

    UIAlertController* alert = [UIAlertController alertControllerWithTitle:localize(@"launcher.wait_jit.title", nil)
        message:hasTrollStoreJIT ? localize(@"launcher.wait_jit_trollstore.message", nil) : localize(@"launcher.wait_jit.message", nil)
        preferredStyle:UIAlertControllerStyleAlert];
/* TODO:
    UIAlertAction *cancel = [UIAlertAction actionWithTitle:localize(@"Cancel", nil) style:UIAlertActionStyleCancel handler:^{
        
    }];
    [alert addAction:cancel];
*/
    [self presentViewController:alert animated:YES completion:nil];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        while (!isJITEnabled(false)) {
            // Perform check for every 200ms
            usleep(1000*200);
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [alert dismissViewControllerAnimated:YES completion:handler];
        });
    });
}

#pragma mark - UIPopoverPresentationControllerDelegate
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller traitCollection:(UITraitCollection *)traitCollection {
    return UIModalPresentationNone;
}

#pragma mark - UIPickerView stuff
- (void)pickerView:(PLPickerView *)pickerView didSelectRow:(NSInteger)row inComponent:(NSInteger)component {
    self.profileSelectedAt = row;
    //((UIImageView *)self.versionTextField.leftView).image = [pickerView imageAtRow:row column:component];
    ((UIImageView *)self.versionTextField.leftView).image = [pickerView imageAtRow:row column:component];
    self.versionTextField.text = [self pickerView:pickerView titleForRow:row forComponent:component];
    PLProfiles.current.selectedProfileName = self.versionTextField.text;
    [self dragonRefreshHome];
}

- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)pickerView {
    return 1;
}

- (NSInteger)pickerView:(UIPickerView *)pickerView numberOfRowsInComponent:(NSInteger)component {
    return PLProfiles.current.profiles.count;
}

- (NSString *)pickerView:(UIPickerView *)pickerView titleForRow:(NSInteger)row forComponent:(NSInteger)component {
    return PLProfiles.current.profiles.allValues[row][@"name"];
}

- (void)pickerView:(UIPickerView *)pickerView enumerateImageView:(UIImageView *)imageView forRow:(NSInteger)row forComponent:(NSInteger)component {
    UIImage *fallbackImage = [[UIImage imageNamed:@"DefaultProfile"] _imageWithSize:CGSizeMake(40, 40)];
    NSString *urlString = PLProfiles.current.profiles.allValues[row][@"icon"];
    [imageView setImageWithURL:[NSURL URLWithString:urlString] placeholderImage:fallbackImage];
}

- (void)versionClosePicker {
    [self.versionTextField endEditing:YES];
    [self pickerView:self.versionPickerView didSelectRow:[self.versionPickerView selectedRowInComponent:0] inComponent:0];
}

#pragma mark - View controller UI mode

- (BOOL)prefersHomeIndicatorAutoHidden {
    return YES;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [sidebarViewController updateAccountInfo];
    [self dragonUpdateChrome];
    if (self.globalToolbarItems) {
        if (!self.viewControllers.firstObject.toolbarItems) {
            self.viewControllers.firstObject.toolbarItems = self.globalToolbarItems;
        }
        // resize textFieldContainer to fit, need dispatch queue or it freezes for some reason...
        dispatch_async(dispatch_get_main_queue(), ^{
            self.versionTextField.superview.frame = CGRectMake(0, 0, MIN(self.view.frame.size.width,self.view.frame.size.height)*0.8 - 40, 36);
        });
    }
}

@end
