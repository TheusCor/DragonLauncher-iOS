#import "authenticator/BaseAuthenticator.h"
#import "AccountListViewController.h"
#import "AFNetworking.h"
#import "ALTServerConnection.h"
#import "LauncherNavigationController.h"
#import "LauncherMenuViewController.h"
#import "LauncherNewsViewController.h"
#import "LauncherPreferences.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherProfilesViewController.h"
#import "DragonGlassStyle.h"
#import "PLProfiles.h"
#import "UIButton+AFNetworking.h"
#import "UIImageView+AFNetworking.h"
#import "UIKit+hook.h"
#import "ios_uikit_bridge.h"
#import "utils.h"

#include <dlfcn.h>

@implementation LauncherMenuCustomItem

+ (LauncherMenuCustomItem *)title:(NSString *)title imageName:(NSString *)imageName action:(id)action {
    LauncherMenuCustomItem *item = [[LauncherMenuCustomItem alloc] init];
    item.title = title;
    item.imageName = imageName;
    item.action = action;
    return item;
}

+ (LauncherMenuCustomItem *)vcClass:(Class)class {
    id vc = [class new];
    LauncherMenuCustomItem *item = [[LauncherMenuCustomItem alloc] init];
    item.title = [vc title];
    item.imageName = [vc imageName];
    // View controllers are put into an array to keep its state
    item.vcArray = @[vc];
    return item;
}

@end

@interface LauncherMenuViewController()
@property(nonatomic) NSMutableArray<LauncherMenuCustomItem*> *options;
@property(nonatomic) UILabel *statusLabel;
@property(nonatomic, strong) UIBarButtonItem *dragonJITSpinner;
@property(nonatomic, strong) UIBarButtonItem *dragonJITStatus;
@property(nonatomic) int lastSelectedIndex;
@property(nonatomic,copy) NSArray<NSNumber *> *visibleRoutes;
- (void)activateRoute:(NSInteger)route;
@end

@implementation LauncherMenuViewController

#define contentNavigationController ((LauncherNavigationController *)self.splitViewController.viewControllers[1])

- (void)viewDidLoad {
    [super viewDidLoad];
    
    self.isInitialVc = YES;
    
    UILabel *brand = [UILabel new];
    brand.text = @"DRAGON LAUNCHER";
    brand.font = [UIFont systemFontOfSize:14 weight:UIFontWeightBold];
    brand.textColor = [UIColor colorWithRed:228/255.0 green:194/255.0 blue:159/255.0 alpha:1];
    brand.adjustsFontSizeToFitWidth = YES;
    brand.minimumScaleFactor = 0.7;
    brand.accessibilityTraits = UIAccessibilityTraitHeader;
    UIImageView *brandMark = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    brandMark.contentMode = UIViewContentModeScaleAspectFit;
    [brandMark.widthAnchor constraintEqualToConstant:30].active = YES;
    [brandMark.heightAnchor constraintEqualToConstant:30].active = YES;
    UIStackView *titleView = [[UIStackView alloc] initWithArrangedSubviews:@[brandMark, brand]];
    titleView.axis = UILayoutConstraintAxisHorizontal;
    titleView.alignment = UIStackViewAlignmentCenter;
    titleView.spacing = 6;
    [titleView sizeToFit];
    self.navigationItem.titleView = titleView;
    
    self.options = @[
        [LauncherMenuCustomItem vcClass:DragonHomeViewController.class],
        [LauncherMenuCustomItem vcClass:LauncherProfilesViewController.class],
        [LauncherMenuCustomItem vcClass:LauncherPreferencesViewController.class],
        [LauncherMenuCustomItem vcClass:LauncherNewsViewController.class],
    ].mutableCopy;
    // Use the existing home instance, rather than creating a second navigation root.
    self.options[0].vcArray = contentNavigationController.viewControllers;
    self.options[1].imageName = @"square.stack";
    self.options[2].imageName = @"gearshape";
    self.options[3].imageName = @"newspaper";
    if (realUIIdiom != UIUserInterfaceIdiomTV) {
        [self.options addObject:[LauncherMenuCustomItem vcClass:DragonControlsViewController.class]];
    }
    [self.options addObject:
     (id)[LauncherMenuCustomItem
          title:localize(@"launcher.menu.execute_jar", nil)
          imageName:@"shippingbox" action:^{
        [contentNavigationController performSelector:@selector(enterModInstaller)];
    }]];
    
    // TODO: Finish log-uploading service integration
    [self.options addObject:
     (id)[LauncherMenuCustomItem
          title:localize(@"login.menu.sendlogs", nil)
          imageName:@"square.and.arrow.up" action:^{
        NSString *latestlogPath = [NSString stringWithFormat:@"file://%s/latestlog.old.txt", getenv("AME_HOME")];
        NSLog(@"Path is %@", latestlogPath);
        UIActivityViewController *activityVC;
        if (realUIIdiom != UIUserInterfaceIdiomTV) {
            activityVC = [[UIActivityViewController alloc]
                          initWithActivityItems:@[[NSURL URLWithString:latestlogPath]]
                          applicationActivities:nil];
        } else {
            dlopen("/System/Library/PrivateFrameworks/SharingUI.framework/SharingUI", RTLD_GLOBAL);
            activityVC =
            [[NSClassFromString(@"SFAirDropSharingViewControllerTV") alloc]
             performSelector:@selector(initWithSharingItems:)
             withObject:@[[NSURL URLWithString:latestlogPath]]];
        }
        activityVC.popoverPresentationController.sourceView = titleView;
        activityVC.popoverPresentationController.sourceRect = titleView.bounds;
        [self presentViewController:activityVC animated:YES completion:nil];
    }]];
    
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    dateFormatter.dateFormat = @"MM-dd";
    NSString* date = [dateFormatter stringFromDate:NSDate.date];
    if([date isEqualToString:@"06-29"] || [date isEqualToString:@"06-30"] || [date isEqualToString:@"07-01"]) {
        [self.options addObject:(id)[LauncherMenuCustomItem
                                     title:@"Technoblade never dies!"
                                     imageName:@"" action:^{
            openLink(self, [NSURL URLWithString:@"https://youtu.be/DPMluEVUqS0"]);
        }]];
    }
    
    // The navigation stacks keep their stable IDs, independent of drawer rows.
    NSMutableArray *routes=[NSMutableArray array];
    for(NSUInteger i=0;i<self.options.count;i++){
        if(realUIIdiom==UIUserInterfaceIdiomTV || self.options[i].action != nil)
            [routes addObject:@(i)];
    }
    self.visibleRoutes=routes;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 58;
    DragonStyleTable(self.tableView, @"DragonBackdrop");
    
    self.navigationController.toolbarHidden = NO;
    UIActivityIndicatorViewStyle indicatorStyle = UIActivityIndicatorViewStyleMedium;
    UIActivityIndicatorView *toolbarIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:indicatorStyle];
    [toolbarIndicator startAnimating];
    self.dragonJITSpinner = [[UIBarButtonItem alloc] initWithCustomView:toolbarIndicator];
    self.dragonJITStatus = [[UIBarButtonItem alloc] init];
    self.dragonJITStatus.tintColor = UIColor.labelColor;
    self.toolbarItems = @[self.dragonJITSpinner, self.dragonJITStatus];
    
    // Setup the account button
    self.accountBtnItem = [self drawAccountButton];
    
    [self updateAccountInfo];
    
    [self activateRoute:0];
    self.lastSelectedIndex = 0;
    
    if (getEntitlementValue(@"get-task-allow")) {
        [self displayProgress:localize(@"login.jit.checking", nil)];
        if (isJITEnabled(false)) {
            [self displayProgress:localize(@"login.jit.enabled", nil)];
            [self displayProgress:nil];
        } else if (@available(iOS 17.0, *)) {
            // JIT is requested by the existing launch flow on iOS 17+.
            [self displayProgress:localize(@"dragon.jit.on_play", nil)];
            [self displayProgress:nil];
        } else {
            [self enableJITWithAltKit];
        }
    } else if (!NSProcessInfo.processInfo.macCatalystApp && !getenv("SIMULATOR_DEVICE_NAME")) {
        [self displayProgress:localize(@"login.jit.fail", nil)];
        [self displayProgress:nil];
        UIAlertController* alert = [UIAlertController alertControllerWithTitle:localize(@"login.jit.fail.title", nil)
            message:localize(@"login.jit.fail.description_unsupported", nil)
            preferredStyle:UIAlertControllerStyleAlert];
        UIAlertAction* okAction = [UIAlertAction actionWithTitle:localize(@"OK", nil) style:UIAlertActionStyleDefault handler:^(id action){
            exit(-1);
        }];
        [alert addAction:okAction];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self restoreHighlightedSelection];
}

- (UIBarButtonItem *)drawAccountButton {
    if (!self.accountBtnItem) {
        self.accountButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [self.accountButton addTarget:self action:@selector(selectAccount:) forControlEvents:UIControlEventPrimaryActionTriggered];
        self.accountButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;

        self.accountButton.titleEdgeInsets = UIEdgeInsetsMake(0, 4, 0, -4);
        self.accountButton.imageView.contentMode = UIViewContentModeScaleAspectFit;
        self.accountButton.titleLabel.lineBreakMode = NSLineBreakByWordWrapping;
        self.accountBtnItem = [[UIBarButtonItem alloc] initWithCustomView:self.accountButton];
    }

    [self updateAccountInfo];
    
    return self.accountBtnItem;
}

- (void)openDragonPage:(NSInteger)index {
    // In landscape the primary column can still be cold at the first tap.
    [self loadViewIfNeeded];
    if (index < 0 || index >= (NSInteger)self.options.count) return;
    [self activateRoute:index];
    if (self.splitViewController.displayMode == UISplitViewControllerDisplayModeOneOverSecondary) {
        [self.splitViewController hideColumn:UISplitViewControllerColumnPrimary];
    }
}

- (void)restoreHighlightedSelection {
    NSUInteger row=[self.visibleRoutes indexOfObject:@(self.lastSelectedIndex)];
    NSIndexPath *path=row==NSNotFound?nil:[NSIndexPath indexPathForRow:row inSection:0];
    [self.tableView selectRowAtIndexPath:path animated:NO scrollPosition:UITableViewScrollPositionNone];
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.visibleRoutes.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"cell"];
    }

    NSInteger route=self.visibleRoutes[indexPath.row].integerValue;
    cell.textLabel.text = [self.options[route] title];
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.textLabel.numberOfLines=0;
    cell.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(15,18,15,16);
    cell.backgroundColor = DragonGlassCard();
    cell.imageView.tintColor = [UIColor colorWithRed:228/255.0 green:194/255.0 blue:159/255.0 alpha:1];
    UIView *selection = [UIView new];
    selection.backgroundColor = DragonGlassSelected();
    selection.layer.cornerRadius = 10;
    cell.selectedBackgroundView = selection;
    cell.imageView.image = nil;
    
    UIImage *origImage = [UIImage systemImageNamed:[self.options[route]
        performSelector:@selector(imageName)]];
    if (origImage) {
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(28, 28)];
        UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext*_Nonnull myContext) {
            CGFloat scaleFactor = 24/MAX(origImage.size.height, origImage.size.width);
            [origImage drawInRect:CGRectMake(14 - origImage.size.width*scaleFactor/2, 14 - origImage.size.height*scaleFactor/2, origImage.size.width*scaleFactor, origImage.size.height*scaleFactor)];
        }];
        cell.imageView.image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    
    if (cell.imageView.image == nil) {
        cell.imageView.layer.magnificationFilter = kCAFilterNearest;
        cell.imageView.layer.minificationFilter = kCAFilterNearest;
        cell.imageView.image = [UIImage imageNamed:[self.options[route]
            performSelector:@selector(imageName)]];
        cell.imageView.image = [cell.imageView.image _imageWithSize:CGSizeMake(28, 28)];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [self activateRoute:self.visibleRoutes[indexPath.row].integerValue];
}
- (void)activateRoute:(NSInteger)route {
    LauncherMenuCustomItem *selected = self.options[route];
    
    if (selected.action != nil) {
        [self restoreHighlightedSelection];
        ((LauncherMenuCustomItem *)selected).action();
    } else {
        if(self.isInitialVc) {
            self.isInitialVc = NO;
        } else if (self.lastSelectedIndex != route) {
            self.options[self.lastSelectedIndex].vcArray = contentNavigationController.viewControllers;
            BOOL animate = contentNavigationController.view.window != nil && !UIAccessibilityIsReduceMotionEnabled();
            if (animate) {
                [UIView transitionWithView:contentNavigationController.view duration:0.18
                    options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                    animations:^{
                        [contentNavigationController setViewControllers:selected.vcArray animated:NO];
                    } completion:nil];
            } else {
                [contentNavigationController setViewControllers:selected.vcArray animated:NO];
            }
            self.lastSelectedIndex = (int)route;
        } else if (contentNavigationController.viewControllers.count > 1) {
            [contentNavigationController popToRootViewControllerAnimated:!UIAccessibilityIsReduceMotionEnabled()];
        }
        UINavigationItem *item = selected.vcArray[0].navigationItem;
        // Profiles owns its add button; do not overwrite its right-side items.
        if (![selected.vcArray[0] isKindOfClass:LauncherProfilesViewController.class] &&
            ![selected.vcArray[0] isKindOfClass:DragonHomeViewController.class]) item.rightBarButtonItem = self.accountBtnItem;
        if (@available(iOS 26.0, *)) {
            item.leftBarButtonItem = nil;
            item.leftItemsSupplementBackButton = NO;
        } else {
            item.leftBarButtonItem = self.splitViewController.displayModeButtonItem;
            item.leftItemsSupplementBackButton = YES;
        }
        if(UIDevice.currentDevice.userInterfaceIdiom==UIUserInterfaceIdiomPhone && route>0 && route<=4){
            UIBarButtonItem *home=[[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"house.fill"] style:UIBarButtonItemStylePlain target:self action:@selector(dragonReturnHome)];
            home.accessibilityLabel=@"Início";
            item.leftBarButtonItems=item.leftBarButtonItem?@[home,item.leftBarButtonItem]:@[home];
        }
        [contentNavigationController dragonUpdateChrome];
    }
}

- (void)dragonReturnHome { [self openDragonPage:0]; }

- (void)selectAccount:(UIButton *)sender {
    AccountListViewController *vc = [[AccountListViewController alloc] init];
    vc.whenDelete = ^void(NSString* name) {
        if ([name isEqualToString:getPrefObject(@"internal.selected_account")]) {
            BaseAuthenticator.current = nil;
            setPrefObject(@"internal.selected_account", @"");
            [self updateAccountInfo];
            if([sender.accessibilityIdentifier isEqual:@"dragon.lobby.account"])
                [NSNotificationCenter.defaultCenter postNotificationName:@"DragonLobbyAccountChanged" object:nil];
        }
    };
    vc.whenItemSelected = ^void() {
        setPrefObject(@"internal.selected_account", BaseAuthenticator.current.authData[@"username"]);
        [self updateAccountInfo];
        if ([sender.accessibilityIdentifier isEqual:@"dragon.lobby.account"]) {
            [NSNotificationCenter.defaultCenter postNotificationName:@"DragonLobbyAccountChanged" object:nil];
        } else if (sender != self.accountButton) {
            // Called from the play button, so call back to continue
            [sender sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
        }
    };
    vc.modalPresentationStyle = UIModalPresentationPopover;
    vc.preferredContentSize = CGSizeMake(350, 250);

    UIPopoverPresentationController *popoverController = vc.popoverPresentationController;
    popoverController.sourceView = sender;
    popoverController.sourceRect = sender.bounds;
    popoverController.permittedArrowDirections = UIPopoverArrowDirectionAny;
    popoverController.delegate = vc;
    // The sidebar may be off-screen while the landscape Home owns the button.
    UIViewController *presenter=contentNavigationController.visibleViewController;
    if(!presenter.viewIfLoaded.window || ![sender isDescendantOfView:presenter.view])presenter=self;
    if(!presenter.presentedViewController)[presenter presentViewController:vc animated:YES completion:nil];
}

- (void)updateAccountInfo {
    NSDictionary *selected = BaseAuthenticator.current.authData;
    CGSize size = CGSizeMake(contentNavigationController.view.frame.size.width, contentNavigationController.view.frame.size.height);
    
    if (selected == nil) {
        if((size.width / 3) > 200) {
            [self.accountButton setAttributedTitle:[[NSAttributedString alloc] initWithString:localize(@"login.option.select", nil)] forState:UIControlStateNormal];
        } else {
            [self.accountButton setAttributedTitle:(NSAttributedString *)@"" forState:UIControlStateNormal];
        }
        [self.accountButton setImage:[UIImage imageNamed:@"DefaultAccount"] forState:UIControlStateNormal];
        [self.accountButton sizeToFit];
        return;
    }

    // Remove the prefix "Demo." if there is
    BOOL isDemo = [selected[@"username"] hasPrefix:@"Demo."];
    NSMutableAttributedString *title = [[NSMutableAttributedString alloc] initWithString:[selected[@"username"] substringFromIndex:(isDemo?5:0)]];

    // Check if we're switching between demo and full mode
    BOOL shouldUpdateProfiles = (getenv("DEMO_LOCK")!=NULL) != isDemo;

    // Reset states
    unsetenv("DEMO_LOCK");
    setenv("GAME_DIR", [NSString stringWithFormat:@"%s/Library/Application Support/minecraft", getenv("AME_HOME")].UTF8String, 1);

    id subtitle;
    if (isDemo) {
        subtitle = localize(@"login.option.demo", nil);
        setenv("DEMO_LOCK", "1", 1);
        setenv("GAME_DIR", [NSString stringWithFormat:@"%s/.demo", getenv("AME_HOME")].UTF8String, 1);
    } else if (selected[@"xboxGamertag"] == nil) {
        subtitle = localize(@"login.option.local", nil);
    } else {
        // Display the Xbox gamertag for online accounts
        subtitle = selected[@"xboxGamertag"];
    }

    subtitle = [[NSAttributedString alloc] initWithString:subtitle attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:12]}];
    [title appendAttributedString:[[NSAttributedString alloc] initWithString:@"\n" attributes:nil]];
    [title appendAttributedString:subtitle];
    
    if((size.width / 3) > 200) {
        [self.accountButton setAttributedTitle:title forState:UIControlStateNormal];
    } else {
        [self.accountButton setAttributedTitle:(NSAttributedString *)@"" forState:UIControlStateNormal];
    }
    
    // TODO: Add caching mechanism for profile pictures
    NSURL *url = [NSURL URLWithString:[selected[@"profilePicURL"] stringByReplacingOccurrencesOfString:@"\\/" withString:@"/"]];
    UIImage *placeholder = [UIImage imageNamed:@"DefaultAccount"];
    [self.accountButton setImageForState:UIControlStateNormal withURL:url placeholderImage:placeholder];
    [self.accountButton.imageView setImageWithURL:url placeholderImage:placeholder];
    [self.accountButton sizeToFit];

    // Update profiles and local version list if needed
    if (shouldUpdateProfiles) {
        [contentNavigationController fetchLocalVersionList];
        [contentNavigationController performSelector:@selector(reloadProfileList)];
    }

    // Update tableView whenever we have
    UITableViewController *tableVC = contentNavigationController.viewControllers.lastObject;
    if ([tableVC isKindOfClass:UITableViewController.class]) {
        [tableVC.tableView reloadData];
    }
}

- (void)displayProgress:(NSString *)status {
    // AltKit may complete on a background queue. Keep UIKit mutations on main.
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self displayProgress:status]; });
        return;
    }
    if (!self.dragonJITStatus || !self.dragonJITSpinner) return;
    UIActivityIndicatorView *indicator = (UIActivityIndicatorView *)self.dragonJITSpinner.customView;
    if (status == nil) {
        [indicator stopAnimating];
        // Removing the item avoids the empty Liquid Glass circle after checking.
        [self setToolbarItems:@[self.dragonJITStatus] animated:NO];
    } else {
        self.dragonJITStatus.title = status;
        [indicator startAnimating];
        [self setToolbarItems:@[self.dragonJITSpinner, self.dragonJITStatus] animated:NO];
    }
}

- (void)enableJITWithAltKit {
    [ALTServerManager.sharedManager startDiscovering];
    [ALTServerManager.sharedManager autoconnectWithCompletionHandler:^(ALTServerConnection *connection, NSError *error) {
        if (error) {
            NSLog(@"[AltKit] Could not auto-connect to server. %@", error.localizedRecoverySuggestion);
            [self displayProgress:localize(@"login.jit.fail", nil)];
            [self displayProgress:nil];
        }
        [connection enableUnsignedCodeExecutionWithCompletionHandler:^(BOOL success, NSError *error) {
            if (success) {
                NSLog(@"[AltKit] Successfully enabled JIT compilation!");
                [ALTServerManager.sharedManager stopDiscovering];
                [self displayProgress:localize(@"login.jit.enabled", nil)];
                [self displayProgress:nil];
            } else {
                NSLog(@"[AltKit] Error enabling JIT: %@", error.localizedRecoverySuggestion);
                [self displayProgress:localize(@"login.jit.fail", nil)];
                [self displayProgress:nil];
            }
            [connection disconnect];
        }];
    }];
}

@end
