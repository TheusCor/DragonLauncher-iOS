#import <UIKit/UIKit.h>

NSMutableArray<NSDictionary *> *localVersionList, *remoteVersionList;

@interface LauncherNavigationController : UINavigationController

@property(nonatomic) UIProgressView *progressViewMain, *progressViewSub;
@property(nonatomic) UILabel* progressText;

- (void)enterModInstallerWithPath:(NSString *)path hitEnterAfterWindowShown:(BOOL)hitEnter;
- (void)fetchLocalVersionList;
- (void)enterCustomControls;
- (void)performInstallOrShowDetails:(id)sender;
- (void)dragonSelectProfile:(NSString *)name;
- (BOOL)dragonCanSelectProfile;
- (BOOL)dragonCanPlay;
- (BOOL)dragonHasDownload;
- (NSString *)dragonPlayTitle;
- (void)dragonRefreshHome;
- (void)dragonUpdateChrome;
- (BOOL)dragonBackToLobby;
- (BOOL)dragonGamepadStepTab:(NSInteger)direction;
- (BOOL)dragonIsProfileInstalled;
- (void)setInteractionEnabled:(BOOL)enable forDownloading:(BOOL)downloading;

@end
