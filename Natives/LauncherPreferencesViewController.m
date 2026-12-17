#import <Foundation/Foundation.h>

#import "DBNumberedSlider.h"
#import "HostManagerBridge.h"
#import "LauncherNavigationController.h"
#import "LauncherMenuViewController.h"
#import "LauncherPreferences.h"
#import "LauncherPreferencesViewController.h"
#import "DragonGlassStyle.h"
#import "LauncherPrefContCfgViewController.h"
#import "LauncherPrefManageJREViewController.h"
#import "UIKit+hook.h"

#import "config.h"
#import "ios_uikit_bridge.h"
#import "utils.h"

@interface LauncherPreferencesViewController()
@property(nonatomic) NSArray<NSString*> *rendererKeys, *rendererList;
@end

@implementation LauncherPreferencesViewController

- (id)init {
    self = [super init];
    self.title = localize(@"Settings", nil);
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    return self;
}

- (NSString *)imageName {
    return @"MenuSettings";
}

- (void)viewDidLoad
{
    self.getPreference = ^id(NSString *section, NSString *key){
        NSString *keyFull = [NSString stringWithFormat:@"%@.%@", section, key];
        return getPrefObject(keyFull);
    };
    self.setPreference = ^(NSString *section, NSString *key, id value){
        NSString *keyFull = [NSString stringWithFormat:@"%@.%@", section, key];
        setPrefObject(keyFull, value);
    };
    
    self.dragonStackedValues = self.navigationController != nil;
    self.hasDetail = YES;
    self.prefDetailVisible = self.navigationController == nil;
    
    self.prefSections = @[@"general", @"video", @"control", @"java", @"debug"];

    self.rendererKeys = getRendererKeys(NO);
    self.rendererList = getRendererNames(NO);
    
    BOOL(^whenNotInGame)() = ^BOOL(){
        return self.navigationController != nil;
    };
    self.prefContents = @[
        @[
            // General settings
            @{@"icon": @"cube"},
            @{@"key": @"check_sha",
              @"hasDetail": @YES,
              @"icon": @"lock.shield",
              @"type": self.typeSwitch,
              @"enableCondition": whenNotInGame
            },
            @{@"key": @"cosmetica",
              @"hasDetail": @YES,
              @"icon": @"eyeglasses",
              @"type": self.typeSwitch,
              @"enableCondition": whenNotInGame
            },
            @{@"key": @"debug_logging",
              @"hasDetail": @YES,
              @"icon": @"doc.badge.gearshape",
              @"type": self.typeSwitch,
              @"action": ^(BOOL enabled){
                  debugLogEnabled = enabled;
                  NSLog(@"[Debugging] Debug log enabled: %@", enabled ? @"YES" : @"NO");
              }
            },
            @{@"key": @"appicon",
              @"hasDetail": @YES,
              @"icon": @"paintbrush",
              @"type": self.typePickField,
              @"enableCondition": ^BOOL(){
                  return UIApplication.sharedApplication.supportsAlternateIcons;
              },
              @"action": ^void(NSString *iconName) {
                  if ([iconName isEqualToString:@"AppIcon-Light"]) {
                      iconName = nil;
                  }
                  [UIApplication.sharedApplication setAlternateIconName:iconName completionHandler:^(NSError * _Nullable error) {
                      if (error == nil) return;
                      NSLog(@"Error in appicon: %@", error);
                      showDialog(localize(@"Error", nil), error.localizedDescription);
                  }];
              },
              @"pickKeys": @[
                  @"AppIcon-Light",
              ],
              @"pickList": @[
                  localize(@"preference.title.appicon-default", nil)
              ]
            },
            @{@"key": @"hidden_sidebar",
              @"hasDetail": @YES,
              @"icon": @"sidebar.leading",
              @"type": self.typeSwitch,
              @"enableCondition": whenNotInGame
            },
            @{@"key": @"reset_warnings",
              @"icon": @"exclamationmark.triangle",
              @"type": self.typeButton,
              @"enableCondition": whenNotInGame,
              @"action": ^void(){
                  resetWarnings();
              }
            },
            @{@"key": @"reset_settings",
              @"icon": @"trash",
              @"type": self.typeButton,
              @"enableCondition": whenNotInGame,
              @"requestReload": @YES,
              @"showConfirmPrompt": @YES,
              @"destructive": @YES,
              @"action": ^void(){
                  loadPreferences(YES);
                  [self.tableView reloadData];
              }
            },
            @{@"key": @"erase_demo_data",
              @"icon": @"trash",
              @"type": self.typeButton,
              @"enableCondition": ^BOOL(){
                  NSString *demoPath = [NSString stringWithFormat:@"%s/.demo", getenv("AME_HOME")];
                  int count = [NSFileManager.defaultManager contentsOfDirectoryAtPath:demoPath error:nil].count;
                  return whenNotInGame() && count > 0;
              },
              @"showConfirmPrompt": @YES,
              @"destructive": @YES,
              @"action": ^void(){
                  NSString *demoPath = [NSString stringWithFormat:@"%s/.demo", getenv("AME_HOME")];
                  NSError *error;
                  if([NSFileManager.defaultManager removeItemAtPath:demoPath error:&error]) {
                      [NSFileManager.defaultManager createDirectoryAtPath:demoPath
                                              withIntermediateDirectories:YES attributes:nil error:nil];
                      [NSFileManager.defaultManager changeCurrentDirectoryPath:demoPath];
                      if (getenv("DEMO_LOCK")) {
                          [(LauncherNavigationController *)self.navigationController fetchLocalVersionList];
                      }
                  } else {
                      NSLog(@"Error in erase_demo_data: %@", error);
                      showDialog(localize(@"Error", nil), error.localizedDescription);
                  }
              }
            }
        ], @[
            // Video and renderer settings
            @{@"icon": @"video"},
            @{@"key": @"renderer",
              @"hasDetail": @YES,
              @"icon": @"cpu",
              @"type": self.typePickField,
              @"enableCondition": whenNotInGame,
              @"pickKeys": self.rendererKeys,
              @"pickList": self.rendererList
            },
            @{@"key": @"resolution",
              @"hasDetail": @YES,
              @"icon": @"viewfinder",
              @"type": self.typeSlider,
              @"min": @(25),
              @"max": @(150)
            },
            @{@"key": @"max_framerate",
              @"hasDetail": @YES,
              @"icon": @"timelapse",
              @"type": self.typeSwitch,
              @"enableCondition": ^BOOL(){
                  return whenNotInGame() && (UIScreen.mainScreen.maximumFramesPerSecond > 60);
              }
            },
            @{@"key": @"performance_hud",
              @"hasDetail": @YES,
              @"icon": @"waveform.path.ecg",
              @"type": self.typeSwitch,
              @"enableCondition": ^BOOL(){
                  return [CAMetalLayer instancesRespondToSelector:@selector(developerHUDProperties)];
              }
            },
            @{@"key": @"fullscreen_airplay",
              @"hasDetail": @YES,
              @"icon": @"airplayvideo",
              @"type": self.typeSwitch,
              @"action": ^(BOOL enabled){
                  if (self.navigationController != nil) return;
                  if (UIApplication.sharedApplication.connectedScenes.count < 2) return;
                  if (enabled) {
                      [self.presentingViewController performSelector:@selector(switchToExternalDisplay)];
                  } else {
                      [self.presentingViewController performSelector:@selector(switchToInternalDisplay)];
                  }
              }
            },
            @{@"key": @"silence_other_audio",
              @"hasDetail": @YES,
              @"icon": @"speaker.slash",
              @"type": self.typeSwitch
            },
            @{@"key": @"silence_with_switch",
              @"hasDetail": @YES,
              @"icon": @"speaker.zzz",
              @"type": self.typeSwitch
            },
            @{@"key": @"allow_microphone",
              @"hasDetail": @YES,
              @"icon": @"mic",
              @"type": self.typeSwitch
            },
        ], @[
            // Control settings
            @{@"icon": @"gamecontroller"},
            @{@"key": @"dragon_floating_joystick",
                @"hasDetail": @YES,
                @"icon": @"circle.circle",
                @"type": self.typeSwitch,
                @"enableCondition": whenNotInGame,
                @"requestReload": @YES
            },
            @{@"key": @"dragon_joystick_sprint",
                @"hasDetail": @YES, @"icon": @"figure.run",
                @"type": self.typeSwitch,
                @"enableCondition": ^BOOL(){ return whenNotInGame() && getPrefBool(@"control.dragon_floating_joystick"); }
            },
            @{@"key": @"dragon_joystick_minimal",
                @"hasDetail": @YES, @"icon": @"circle.dotted",
                @"type": self.typeSwitch,
                @"enableCondition": ^BOOL(){ return whenNotInGame() && getPrefBool(@"control.dragon_floating_joystick"); }
            },
            @{@"key": @"dragon_joystick_size",
                @"hasDetail": @YES, @"icon": @"arrow.up.left.and.arrow.down.right.circle",
                @"type": self.typeSlider, @"min": @(64), @"max": @(160),
                @"enableCondition": ^BOOL(){ return whenNotInGame() && getPrefBool(@"control.dragon_floating_joystick"); }
            },
            @{@"key": @"dragon_joystick_opacity",
                @"hasDetail": @YES, @"icon": @"circle.lefthalf.filled",
                @"type": self.typeSlider, @"min": @(15), @"max": @(100),
                @"enableCondition": ^BOOL(){ return whenNotInGame() && getPrefBool(@"control.dragon_floating_joystick"); }
            },
            @{@"key": @"dragon_joystick_sensitivity",
                @"hasDetail": @YES, @"icon": @"speedometer",
                @"type": self.typeSlider, @"min": @(50), @"max": @(200),
                @"enableCondition": ^BOOL(){ return whenNotInGame() && getPrefBool(@"control.dragon_floating_joystick"); }
            },
            @{@"key": @"dragon_joystick_deadzone",
                @"hasDetail": @YES, @"icon": @"scope",
                @"type": self.typeSlider, @"min": @(10), @"max": @(50),
                @"enableCondition": ^BOOL(){ return whenNotInGame() && getPrefBool(@"control.dragon_floating_joystick"); }
            },
            @{@"key": @"default_gamepad_ctrl",
                @"icon": @"hammer",
                @"type": self.typeChildPane,
                @"canDismissWithSwipe": @NO,
                @"class": LauncherPrefContCfgViewController.class
            },
            @{@"key": @"dragon_native_gamepad",
                @"icon": @"gamecontroller", @"hasDetail": @YES, @"type": self.typeSwitch
            },
            @{@"key": @"dragon_native_mouse",
                @"icon": @"cursorarrow", @"hasDetail": @YES, @"type": self.typeSwitch
            },
            @{@"key": @"dragon_java_menu_selection",
                @"icon": @"arrow.up.and.down.and.arrow.left.and.right", @"hasDetail": @YES, @"type": self.typeSwitch
            },
            @{@"key": @"dragon_gamepad_home_menu",
                @"icon": @"house", @"hasDetail": @YES, @"type": self.typeSwitch
            },
            @{@"key": @"dragon_gamepad_menu_chord",
                @"icon": @"gamecontroller", @"hasDetail": @YES, @"type": self.typeSwitch
            },
            @{@"key": @"dragon_gamepad_quick_guide", @"icon": @"list.bullet.rectangle", @"hasDetail": @YES, @"type": self.typeSwitch},
            @{@"key": @"dragon_gamepad_monitor",
                @"icon": @"gamecontroller.fill", @"hasDetail": @YES,
                @"type": self.typeSwitch, @"requestReload": @YES
            },
            @{@"key": @"dragon_gamepad_monitor_corner",
                @"icon": @"square.dashed", @"type": self.typePickField,
                @"pickKeys": @[@"tr", @"tl", @"br", @"bl"],
                @"pickList": @[localize(@"dragon.monitor.tr", nil), localize(@"dragon.monitor.tl", nil),
                    localize(@"dragon.monitor.br", nil), localize(@"dragon.monitor.bl", nil)],
                @"enableCondition": ^BOOL(){ return getPrefBool(@"control.dragon_gamepad_monitor"); }
            },
            @{@"key": @"dragon_gamepad_monitor_size",
                @"icon": @"arrow.up.left.and.arrow.down.right", @"type": self.typeSlider,
                @"min": @(20), @"max": @(45),
                @"enableCondition": ^BOOL(){ return getPrefBool(@"control.dragon_gamepad_monitor"); }
            },
            @{@"key": @"dragon_gamepad_monitor_opacity",
                @"icon": @"circle.lefthalf.filled", @"type": self.typeSlider,
                @"min": @(25), @"max": @(100),
                @"enableCondition": ^BOOL(){ return getPrefBool(@"control.dragon_gamepad_monitor"); }
            },
            @{@"key": @"hardware_hide",
                @"icon": @"eye.slash",
                @"hasDetail": @YES,
                @"type": self.typeSwitch,
            },
            @{@"key": @"recording_hide",
                @"icon": @"eye.slash",
                @"hasDetail": @YES,
                @"type": self.typeSwitch,
            },
            @{@"key": @"gesture_mouse",
                @"icon": @"cursorarrow.click",
                @"hasDetail": @YES,
                @"type": self.typeSwitch,
            },
            @{@"key": @"gesture_hotbar",
                @"icon": @"hand.tap",
                @"hasDetail": @YES,
                @"type": self.typeSwitch,
            },
            @{@"key": @"disable_haptics",
                @"icon": @"wave.3.left",
                @"hasDetail": @NO,
                @"type": self.typeSwitch,
            },
            @{@"key": @"slideable_hotbar",
                @"hasDetail": @YES,
                @"icon": @"slider.horizontal.below.rectangle",
                @"type": self.typeSwitch
            },
            @{@"key": @"press_duration",
                @"hasDetail": @YES,
                @"icon": @"cursorarrow.click.badge.clock",
                @"type": self.typeSlider,
                @"min": @(100),
                @"max": @(1000),
            },
            @{@"key": @"button_scale",
                @"hasDetail": @YES,
                @"icon": @"aspectratio",
                @"type": self.typeSlider,
                @"min": @(50), // 80?
                @"max": @(500)
            },
            @{@"key": @"mouse_scale",
                @"hasDetail": @YES,
                @"icon": @"arrow.up.left.and.arrow.down.right.circle",
                @"type": self.typeSlider,
                @"min": @(25),
                @"max": @(300)
            },
            @{@"key": @"mouse_speed",
                @"hasDetail": @YES,
                @"icon": @"cursorarrow.motionlines",
                @"type": self.typeSlider,
                @"min": @(25),
                @"max": @(300)
            },
            @{@"key": @"virtmouse_enable",
                @"hasDetail": @YES,
                @"icon": @"cursorarrow.rays",
                @"type": self.typeSwitch
            },
            @{@"key": @"gyroscope_enable",
                @"hasDetail": @YES,
                @"icon": @"gyroscope",
                @"type": self.typeSwitch,
                @"enableCondition": ^BOOL(){
                    return realUIIdiom != UIUserInterfaceIdiomTV;
                }
            },
            @{@"key": @"gyroscope_invert_x_axis",
                @"hasDetail": @YES,
                @"icon": @"arrow.left.and.right",
                @"type": self.typeSwitch,
                @"enableCondition": ^BOOL(){
                    return realUIIdiom != UIUserInterfaceIdiomTV;
                }
            },
            @{@"key": @"gyroscope_sensitivity",
                @"hasDetail": @YES,
                @"icon": @"move.3d",
                @"type": self.typeSlider,
                @"min": @(50),
                @"max": @(300),
                @"enableCondition": ^BOOL(){
                    return realUIIdiom != UIUserInterfaceIdiomTV;
                }
            }
        ], @[
        // Java tweaks
            @{@"icon": @"sparkles"},
            @{@"key": @"manage_runtime",
                @"hasDetail": @YES,
                @"icon": @"cube",
                @"type": self.typeChildPane,
                @"canDismissWithSwipe": @YES,
                @"class": LauncherPrefManageJREViewController.class,
                @"enableCondition": whenNotInGame
            },
            @{@"key": @"java_args",
                @"hasDetail": @YES,
                @"icon": @"slider.vertical.3",
                @"type": self.dragonStackedValues ? self.typePickField : self.typeTextField,
                @"enableCondition": whenNotInGame
            },
            @{@"key": @"env_variables",
                @"hasDetail": @YES,
                @"icon": @"terminal",
                @"type": self.dragonStackedValues ? self.typePickField : self.typeTextField,
                @"enableCondition": whenNotInGame
            },
            @{@"key": @"auto_ram",
                @"hasDetail": @YES,
                @"icon": @"slider.horizontal.3",
                @"type": self.typeSwitch,
                @"enableCondition": whenNotInGame,
                @"warnCondition": ^BOOL(){
                    return !isJailbroken;
                },
                @"warnKey": @"auto_ram_warn",
                @"requestReload": @YES
            },
            @{@"key": @"allocated_memory",
                @"hasDetail": @YES,
                @"icon": @"memorychip",
                @"type": self.typeSlider,
                @"min": @(250),
                @"max": @((NSProcessInfo.processInfo.physicalMemory / 1048576) * 0.85),
                @"enableCondition": ^BOOL(){
                    return !getPrefBool(@"java.auto_ram") && whenNotInGame();
                },
                @"warnCondition": ^BOOL(DBNumberedSlider *view){
                    return view.value >= NSProcessInfo.processInfo.physicalMemory / 1048576 * 0.37;
                },
                @"warnKey": @"mem_warn"
            }
        ], @[
            // Debug settings - only recommended for developer use
            @{@"icon": @"ladybug"},
            @{@"key": @"debug_always_attached_jit",
                @"hasDetail": @YES,
                @"icon": @"app.connected.to.app.below.fill",
                @"type": self.typeSwitch,
                @"enableCondition": ^BOOL(){
                    return DeviceHasJITFlags(JIT_FLAG_FORCE_MIRRORED | JIT_FLAG_HAS_TXM) && whenNotInGame();
                },
            },
            @{@"key": @"debug_skip_wait_jit",
                @"hasDetail": @YES,
                @"icon": @"forward",
                @"type": self.typeSwitch,
                @"enableCondition": whenNotInGame
            },
            @{@"key": @"debug_hide_home_indicator",
                @"hasDetail": @YES,
                @"icon": @"iphone.and.arrow.forward",
                @"type": self.typeSwitch,
                @"enableCondition": ^BOOL(){
                    return
                        self.splitViewController.view.safeAreaInsets.bottom > 0 ||
                        self.view.safeAreaInsets.bottom > 0;
                }
            },
            @{@"key": @"debug_ipad_ui",
                @"hasDetail": @YES,
                @"icon": @"ipad",
                @"type": self.typeSwitch,
                @"enableCondition": whenNotInGame
            },
            @{@"key": @"debug_auto_correction",
                @"hasDetail": @YES,
                @"icon": @"textformat.abc.dottedunderline",
                @"type": self.typeSwitch
            }
        ]
    ];

    // The Controls tab owns these launch-time actions. The game sheet and
    // tvOS have no tab strip, so retain their independent access.
    if(self.dragonStackedValues && realUIIdiom!=UIUserInterfaceIdiomTV){
        NSSet *inControls=[NSSet setWithArray:@[@"default_gamepad_ctrl",@"dragon_gamepad_monitor",@"dragon_floating_joystick"]];
        NSMutableArray *sections=[self.prefContents mutableCopy];
        NSMutableArray *advanced=[NSMutableArray array];
        for(NSDictionary *item in sections[2]){
            if(!item[@"key"] || ![inControls containsObject:item[@"key"]])[advanced addObject:item];
        }
        sections[2]=advanced;
        self.prefContents=sections;
    }
    [super viewDidLoad];
    // The in-game sheet has no navigation controller. Keep that distinction
    // for preference permissions and callbacks, never for appearance.
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    DragonStyleTable(self.tableView, @"DragonBackdrop");
    self.tableView.tintColor = DragonGlassRed();
    if (@available(iOS 15.0, *)) self.tableView.sectionHeaderTopPadding = 0;
    self.tableView.sectionHeaderHeight = 8;
    self.tableView.sectionFooterHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedSectionFooterHeight = 8;
    if (NSProcessInfo.processInfo.isMacCatalystApp) {
        UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeClose];
        closeButton.frame = CGRectOffset(closeButton.frame, 10, 10);
        [closeButton addTarget:self action:@selector(actionClose) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:closeButton];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // Sliders may depend on toggles changed in the Controls tab.
    [self.tableView reloadData];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (self.navigationController == nil) {
        [self.presentingViewController performSelector:@selector(updatePreferenceChanges)];
    }
}

- (void)actionClose {
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark UITableView
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [super tableView:tableView cellForRowAtIndexPath:indexPath];
    cell.backgroundColor = DragonGlassCard();
    cell.tintColor = DragonGlassRed();
    UIView *selection = cell.selectedBackgroundView ?: [UIView new];
    selection.backgroundColor = DragonGlassSelected();
    cell.selectedBackgroundView = selection;
    cell.detailTextLabel.numberOfLines = 0;
    cell.detailTextLabel.lineBreakMode = NSLineBreakByWordWrapping;
    cell.textLabel.font = [UIFont preferredFontForTextStyle:indexPath.row == 0 ? UIFontTextStyleHeadline : UIFontTextStyleBody];
    cell.detailTextLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.detailTextLabel.adjustsFontForContentSizeCategory = YES;
    cell.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(indexPath.row?9:15,16,indexPath.row?9:15,16);
    if (indexPath.row == 0) {
        BOOL expanded=[self.prefSectionsVisibility[indexPath.section] boolValue];
        cell.backgroundColor=expanded?DragonGlassSelected():DragonGlassCard();
        cell.textLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleTitle3];
        cell.textLabel.text = localize(@[@"dragon.settings_general", @"dragon.settings_video", @"dragon.settings_controls", @"dragon.settings_java", @"dragon.settings_advanced"][indexPath.section], nil);
        UIImageView *chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:[self.prefSectionsVisibility[indexPath.section] boolValue] ? @"chevron.up" : @"chevron.down"]];
        cell.detailTextLabel.text = localize(@[@"dragon.desc_general", @"dragon.desc_video", @"dragon.desc_controls", @"dragon.desc_java", @"dragon.desc_advanced"][indexPath.section], nil);
        if(expanded)cell.detailTextLabel.text=nil;
        cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
        cell.detailTextLabel.numberOfLines = 2;
        chevron.tintColor = expanded?UIColor.whiteColor:UIColor.secondaryLabelColor;
        cell.accessoryView = chevron;
    }
    NSDictionary *item = self.prefContents[indexPath.section][indexPath.row];
    NSString *key = item[@"key"];
    if (self.dragonStackedValues && ([key isEqualToString:@"java_args"] || [key isEqualToString:@"env_variables"])) {
        cell.detailTextLabel.numberOfLines = 2;
        cell.detailTextLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        if (!cell.detailTextLabel.text.length) cell.detailTextLabel.text = localize(@"dragon.not_configured", nil);
    }
    if ([cell.accessoryView isKindOfClass:DBNumberedSlider.class]) {
        CGRect frame = cell.accessoryView.frame;
        frame.size.width = MAX(104, MIN(156, tableView.bounds.size.width * 0.36));
        cell.accessoryView.frame = frame;
        cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    }
    if ([cell.accessoryView isKindOfClass:UISwitch.class]) {
        ((UISwitch *)cell.accessoryView).onTintColor = DragonGlassRed();
    }
    if (! [cell.imageView.tintColor isEqual:UIColor.systemRedColor]) {
        cell.imageView.tintColor = [UIColor colorWithRed:228/255.0 green:194/255.0 blue:159/255.0 alpha:1];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *item = self.prefContents[indexPath.section][indexPath.row];
    NSString *key = item[@"key"];
    if (!self.dragonStackedValues || (![key isEqualToString:@"java_args"] && ![key isEqualToString:@"env_variables"])) {
        [super tableView:tableView didSelectRowAtIndexPath:indexPath];
        return;
    }
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *section = self.prefSections[indexPath.section];
    NSString *title = localize([NSString stringWithFormat:@"preference.title.%@", key], nil);
    NSString *message = localize([NSString stringWithFormat:@"preference.detail.%@", key], nil);
    UIAlertController *editor = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [editor addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = self.getPreference(section, key);
        field.placeholder = localize([NSString stringWithFormat:@"preference.placeholder.%@", key], nil);
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.spellCheckingType = UITextSpellCheckingTypeNo;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [editor addAction:[UIAlertAction actionWithTitle:localize(@"Cancel", nil) style:UIAlertActionStyleCancel handler:nil]];
    __weak UIAlertController *weakEditor = editor;
    [editor addAction:[UIAlertAction actionWithTitle:localize(@"OK", nil) style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UITextField *field = weakEditor.textFields.firstObject;
        if (!field) return;
        self.setPreference(section, key, field.text ?: @"");
        [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
    }]];
    [self presentViewController:editor animated:YES completion:nil];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (![self.prefSectionsVisibility[section] boolValue]) return nil;
    NSString *footer = NSLocalizedStringWithDefaultValue(([NSString stringWithFormat:@"preference.section.footer.%@", self.prefSections[section]]), @"Localizable", NSBundle.mainBundle, @" ", nil);
    if ([footer isEqualToString:@" "]) {
        return nil;
    }
    return footer;
}

@end
