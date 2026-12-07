#import <UIKit/UIKit.h>

@interface LauncherProfilesViewController : UITableViewController

@end


// The home dashboard lives in the same translation unit as the profiles screen.
@interface DragonHomeViewController : UIViewController
- (void)refreshDashboard;
@end

@interface DragonControlsViewController : UITableViewController
@end
