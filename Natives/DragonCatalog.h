#pragma once
// Included from LauncherProfilesViewController. The pack installer keeps its original path.
@interface DragonCatalog : UIViewController <UISearchBarDelegate>
@property(nonatomic,strong) UISearchBar *query;
@property(nonatomic,strong) UIScrollView *grid;
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,strong) NSArray<UIButton *> *tabs;
@property(nonatomic,strong) NSArray<NSDictionary *> *items;
@property(nonatomic,strong) NSURLSessionDataTask *request;
@property(nonatomic) NSInteger category;
@property(nonatomic) NSUInteger ticket;
@end
@implementation DragonCatalog
- (BOOL)dragonGamepadForceSelection { return YES; }
- (void)closeCatalog { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.backgroundColor=[UIColor colorWithRed:.057 green:.046 blue:.078 alpha:1];
    self.query=[UISearchBar new];self.query.delegate=self;self.query.searchBarStyle=UISearchBarStyleMinimal;
    [self.view addSubview:self.query];
    self.grid=[UIScrollView new];self.grid.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;
    self.grid.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;[self.view addSubview:self.grid];
    self.status=[UILabel new];self.status.textAlignment=NSTextAlignmentCenter;
    self.status.numberOfLines=0;self.status.textColor=UIColor.lightGrayColor;[self.view addSubview:self.status];
    NSMutableArray *buttons=[NSMutableArray array];
    for(NSString *label in @[@"Mods",@"Shaders",@"Modpacks",@"‹ Voltar"]){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=buttons.count;
        b.tintColor=UIColor.whiteColor;b.layer.cornerRadius=10;b.titleLabel.font=[UIFont boldSystemFontOfSize:14];
        [b setTitle:label forState:UIControlStateNormal];
        [b addTarget:self action:@selector(selectTab:) forControlEvents:UIControlEventPrimaryActionTriggered];
        [self.view addSubview:b];[buttons addObject:b];
    }
    self.tabs=buttons;[self selectTab:self.tabs.firstObject];
}
- (void)selectTab:(UIButton *)tab {
    [self.view endEditing:YES];
    if(tab.tag==3){[self closeCatalog];return;}
    if(tab.tag==2){
        UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:[ModpackInstallViewController new]];
        [self presentViewController:nav animated:YES completion:nil];return;
    }
    self.category=tab.tag;
    for(UIButton *b in self.tabs)b.backgroundColor=b==tab?DragonRed():[UIColor colorWithWhite:1 alpha:.08];
    self.query.placeholder=tab.tag?@"Buscar shaders no Modrinth":@"Buscar mods no Modrinth";
    self.query.text=@"";[self search];
}
- (void)searchBarSearchButtonClicked:(UISearchBar *)bar { [bar resignFirstResponder];[self search]; }
- (void)searchBar:(UISearchBar *)bar textDidChange:(NSString *)text {
    self.ticket++;[self.request cancel];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(search) object:nil];
    [self performSelector:@selector(search) withObject:nil afterDelay:.42];
}
- (void)search {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(search) object:nil];
    [self.request cancel];NSUInteger ticket=++self.ticket;
    self.items=nil;[self rebuildGrid];self.status.text=@"Buscando no Modrinth…";
    NSURLComponents *url=[NSURLComponents componentsWithString:@"https://api.modrinth.com/v2/search"];
    NSString *type=self.category?@"shader":@"mod";
    NSString *facet=[NSString stringWithFormat:@"[[\"project_type:%@\"]]",type];
    url.queryItems=@[[NSURLQueryItem queryItemWithName:@"query" value:self.query.text?:@""],
        [NSURLQueryItem queryItemWithName:@"limit" value:@"30"],[NSURLQueryItem queryItemWithName:@"facets" value:facet]];
    NSMutableURLRequest *req=[NSMutableURLRequest requestWithURL:url.URL];
    [req setValue:@"TheusCor/DragonLauncher-iOS/0.3 (github.com/TheusCor/DragonLauncher-iOS)" forHTTPHeaderField:@"User-Agent"];
    __weak DragonCatalog *owner=self;
    self.request=[NSURLSession.sharedSession dataTaskWithRequest:req completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
        id result=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
        id hits=[result isKindOfClass:NSDictionary.class]?result[@"hits"]:nil;
        NSMutableArray *valid=[NSMutableArray array];
        if([hits isKindOfClass:NSArray.class])for(NSDictionary *hit in hits){
            if(![hit isKindOfClass:NSDictionary.class] || ![hit[@"title"] isKindOfClass:NSString.class] ||
               ![hit[@"project_id"] isKindOfClass:NSString.class])continue;
            NSString *pid=hit[@"project_id"];
            if(pid.length && [pid rangeOfCharacterFromSet:NSCharacterSet.alphanumericCharacterSet.invertedSet].location==NSNotFound)
                [valid addObject:hit];
        }
        dispatch_async(dispatch_get_main_queue(),^{
            DragonCatalog *vc=owner;if(!vc || vc.ticket!=ticket)return;
            vc.items=valid;[vc rebuildGrid];
            vc.status.text=valid.count?nil:([hits isKindOfClass:NSArray.class]?@"Nenhum resultado. Tente outro nome.":@"Sem conexão com o catálogo. Toque na categoria para tentar de novo.");
        });
    }];
    [self.request resume];
}
- (void)dealloc { [_request cancel]; }
- (void)rebuildGrid {
    for(UIView *v in self.grid.subviews)if([v isKindOfClass:UIButton.class])[v removeFromSuperview];
    self.grid.contentOffset=CGPointZero;
    for(NSDictionary *hit in self.items){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=[self.items indexOfObjectIdenticalTo:hit];
        b.backgroundColor=[UIColor colorWithWhite:1 alpha:.08];b.layer.cornerRadius=12;
        b.accessibilityLabel=[hit[@"title"] stringByAppendingString:@", abrir no Modrinth"];
        [b addTarget:self action:@selector(project:) forControlEvents:UIControlEventPrimaryActionTriggered];
        UIImageView *icon=[[UIImageView alloc] initWithFrame:CGRectMake(10,12,42,42)];
        icon.layer.cornerRadius=8;icon.clipsToBounds=YES;
        icon.image=[UIImage imageNamed:@"DefaultProfile"];
        NSURL *url=[hit[@"icon_url"] isKindOfClass:NSString.class]?[NSURL URLWithString:hit[@"icon_url"]]:nil;
        if([url.scheme isEqualToString:@"https"])[icon setImageWithURL:url placeholderImage:icon.image];
        [b addSubview:icon];b.frame=CGRectMake(0,0,200,92);
        for(int i=0;i<3;i++){
            UILabel *l=[[UILabel alloc] initWithFrame:CGRectMake(60,7+i*22,132,i==1?32:18)];
            l.autoresizingMask=UIViewAutoresizingFlexibleWidth;l.numberOfLines=i==1?2:1;
            l.font=i?[UIFont systemFontOfSize:12]:[UIFont boldSystemFontOfSize:14];
            l.textColor=i==0?UIColor.whiteColor:(i==1?UIColor.lightGrayColor:[UIColor colorWithRed:1 green:.43 blue:.42 alpha:1]);
            id value=i==0?hit[@"title"]:(i==1?hit[@"description"]:@"Abrir no Modrinth ↗");
            l.text=[value isKindOfClass:NSString.class]?value:@"";
            if(i==2)l.frame=CGRectOffset(l.frame,0,14);
            [b addSubview:l];
        }
        [self.grid addSubview:b];
    }
    [self.view setNeedsLayout];
}
- (void)project:(UIButton *)b {
    if(b.tag>=self.items.count)return;
    NSString *url=[NSString stringWithFormat:@"https://modrinth.com/%@/%@",self.category?@"shader":@"mod",self.items[b.tag][@"project_id"]];
    [UIApplication.sharedApplication openURL:[NSURL URLWithString:url] options:@{} completionHandler:nil];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect r=CGRectInset(self.view.safeAreaLayoutGuide.layoutFrame,10,6);
    CGFloat x=r.origin.x,y=r.origin.y,w=r.size.width-112,h=r.size.height;
    for(UIButton *b in self.tabs)b.frame=CGRectMake(x,y+(b.tag==3?h-44:b.tag*48),104,44);
    self.query.frame=CGRectMake(x+112,y,w,48);
    self.grid.frame=CGRectMake(x+112,y+50,w,h-50);self.status.frame=self.grid.frame;
    NSInteger n=w>=470?2:1;CGFloat cw=floor(w/n);
    for(UIView *v in self.grid.subviews)if([v isKindOfClass:UIButton.class])
        v.frame=CGRectMake(4+cw*(v.tag%n),96*(v.tag/n),cw-8,90);
    self.grid.contentSize=CGSizeMake(w,96*((self.items.count+n-1)/n));
}
@end
