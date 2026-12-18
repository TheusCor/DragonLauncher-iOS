#pragma once
#import <UIKit/UIKit.h>
#import <CoreImage/CoreImage.h>

// A compact original pixel alphabet, five columns per glyph, top bit first.
static UIImage *DragonNamePlate(NSString *name) {
    static NSString *const alphabet=@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_";
    static const uint8_t letters[][5]={
        {126,9,9,9,126},{127,73,73,73,54},{62,65,65,65,34},{127,65,65,65,62},
        {127,73,73,73,65},{127,9,9,9,1},{62,65,73,73,122},{127,8,8,8,127},
        {0,65,127,65,0},{32,64,65,63,1},{127,8,20,34,65},{127,64,64,64,64},
        {127,2,12,2,127},{127,4,8,16,127},{62,65,65,65,62},{127,9,9,9,6},
        {62,65,81,33,94},{127,9,25,41,70},{38,73,73,73,50},{1,1,127,1,1},
        {63,64,64,64,63},{31,32,64,32,31},{127,32,24,32,127},{99,20,8,20,99},
        {3,4,120,4,3},{97,81,73,69,67},
        {32,84,84,84,120},{127,68,68,68,56},{56,68,68,68,40},{56,68,68,68,127},
        {56,84,84,84,24},{8,126,9,1,2},{12,82,82,82,62},{127,4,4,4,120},
        {0,0,125,0,0},{32,64,64,61,0},{127,16,40,68,0},{0,1,127,64,0},
        {124,4,24,4,120},{124,4,4,4,120},{56,68,68,68,56},{124,20,20,20,8},
        {8,20,20,20,124},{124,8,4,4,8},{72,84,84,84,36},{4,63,68,64,32},
        {60,64,64,64,124},{28,32,64,32,28},{60,64,48,64,60},{68,40,16,40,68},
        {12,80,80,80,60},{68,100,84,76,68},
        {62,81,73,69,62},{0,66,127,64,0},{98,81,73,73,70},{34,65,73,73,54},
        {24,20,18,127,16},{39,69,69,69,57},{62,73,73,73,48},{1,113,9,5,3},
        {54,73,73,73,54},{6,73,73,73,62},{64,64,64,64,64}
    };
    if(!name.length || name.length>16)return nil;
    uint8_t buffer[96]={0}; uint8_t *pixels=buffer;
    int width=0;
    for(NSUInteger n=0;n<name.length;n++){
        NSRange index=[alphabet rangeOfString:[name substringWithRange:NSMakeRange(n,1)]];
        if(index.location>=sizeof(letters)/sizeof(letters[0]))return nil;
        const uint8_t *column=letters[index.location];
        for(int x=0;x<5;x++)if(column[x])pixels[width++]=column[x];
        width++;
    }
    CGFloat unit=width>80?1.75:2;
    CGSize size=CGSizeMake((width+5)*unit,11*unit);
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:size];
    UIImage *image=[renderer imageWithActions:^(UIGraphicsImageRendererContext *context){
        [[UIColor colorWithWhite:0 alpha:.55] setFill];UIRectFill(CGRectMake(0,0,size.width,size.height));
        for(int pass=1;pass>=0;pass--){
            [[UIColor colorWithWhite:pass?.2:1 alpha:1] setFill];
            for(int i=0;i<width;i++)for(int y=0;y<7;y++)if(pixels[i]&(1<<y))
                UIRectFill(CGRectMake((i+2+pass)*unit,(y+1.5+pass)*unit,unit,unit));
        }
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

// Core Image runs once per scene change. Motion only composites small texture layers.
@interface DragonValley : UIImageView
@property(nonatomic,strong) CALayer *world,*flow,*leftBough,*rightBough;
@property(nonatomic) NSUInteger generation;
@property(nonatomic,strong) NSArray<CALayer *> *crowns;
- (void)scene:(NSString *)asset;
- (void)wind:(BOOL)active;
@end
@implementation DragonValley
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    _world=[CALayer layer];_world.bounds=CGRectMake(0,0,1000,540);
    [self.layer addSublayer:_world];
    CALayer *channel=[CALayer layer];channel.frame=CGRectMake(669,176,40,130);
    channel.masksToBounds=YES;[_world addSublayer:channel];
    _flow=[CALayer layer];_flow.frame=CGRectMake(0,-64,40,256);
    _flow.contents=(__bridge id)[UIImage imageNamed:@"DragonStream"].CGImage;
    [channel addSublayer:_flow];
    NSMutableArray *groups=[NSMutableArray array];
    for(int i=0;i<4;i++){
        CALayer *leaves=[CALayer layer];
        leaves.frame=CGRectMake((i%2)*500,112,500,306);
        leaves.contentsRect=CGRectMake((i%2)*.5,112./540.,.5,306./540.);
        leaves.mask=[CALayer layer];leaves.mask.frame=leaves.bounds;
        [_world addSublayer:leaves];[groups addObject:leaves];
    }
    _crowns=groups;
    _leftBough=[CALayer layer];_rightBough=[CALayer layer];
    _leftBough.frame=CGRectMake(0,0,256,188);
    _rightBough.frame=CGRectMake(744,0,256,188);
    [_world addSublayer:_leftBough];[_world addSublayer:_rightBough];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat zoom=MAX(self.bounds.size.width/1000.,self.bounds.size.height/540.);
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.world.position=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    self.world.transform=CATransform3DMakeScale(zoom,zoom,1);
    [CATransaction commit];
}
- (void)scene:(NSString *)asset {
    UIImage *source=[UIImage imageNamed:asset];
    self.image=source;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.leftBough.contents=(__bridge id)[UIImage imageNamed:[asset stringByAppendingString:@"Left"]].CGImage;
    self.rightBough.contents=(__bridge id)[UIImage imageNamed:[asset stringByAppendingString:@"Right"]].CGImage;
    for(int i=0;i<4;i++){
        NSString *key=[asset stringByAppendingFormat:@"Tree%d",i];
        self.crowns[i].mask.contents=(__bridge id)[UIImage imageNamed:key].CGImage;
        self.crowns[i].contents=(__bridge id)source.CGImage;
    }
    BOOL dark=[asset hasSuffix:@"Night"];
    self.flow.opacity=dark?.53:.9;
    [CATransaction commit];
    NSUInteger ticket=++self.generation;
    if(!source.CGImage)return;
    __weak DragonValley *owner=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
        @autoreleasepool {
            CIImage *input=[CIImage imageWithCGImage:source.CGImage];
            CIImage *lit=[input imageByApplyingFilter:@"CIExposureAdjust" withInputParameters:@{@"inputEV":dark?@(-.09):@(-.42)}];
            CIImage *shaded=[lit imageByApplyingFilter:@"CIVignette" withInputParameters:@{@"inputIntensity":@.8,@"inputRadius":@1.7}];
            if(!shaded)return;
            CIContext *context=[CIContext contextWithOptions:nil];
            CGImageRef rendered=[context createCGImage:shaded fromRect:input.extent];
            if(!rendered)return;
            UIImage *result=[UIImage imageWithCGImage:rendered];
            CGImageRelease(rendered);
            dispatch_async(dispatch_get_main_queue(),^{
                DragonValley *valley=owner;
                if(valley.generation!=ticket)return;
                [CATransaction begin];[CATransaction setDisableActions:YES];
                valley.image=result;
                for(CALayer *tree in valley.crowns)tree.contents=(__bridge id)result.CGImage;
                [CATransaction commit];
            });
        }
    });
}
- (void)wind:(BOOL)active {
    if(!active){
        for(CALayer *tree in self.crowns)[tree removeAnimationForKey:@"valley"];
        for(CALayer *layer in @[self.flow,self.leftBough,self.rightBough])[layer removeAnimationForKey:@"valley"];
        return;
    }
    if([self.flow animationForKey:@"valley"])return;
    CABasicAnimation *fall=[CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    fall.fromValue=@0;fall.toValue=@64;fall.duration=.63;fall.repeatCount=HUGE_VALF;
    fall.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [self.flow addAnimation:fall forKey:@"valley"];
    for(int i=0;i<4;i++){
        CAKeyframeAnimation *rustle=[CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
        CGFloat reach=i<2?3.6:1.9;
        rustle.values=@[@0,@(reach),@(reach*.48),@(reach*.83),@(-reach*.69),@(-reach*.28),@0];
        rustle.duration=3.7+.47*i;rustle.timeOffset=i*.71;
        rustle.calculationMode=kCAAnimationCubic;rustle.repeatCount=HUGE_VALF;
        [self.crowns[i] addAnimation:rustle forKey:@"valley"];
    }
    for(CALayer *branch in @[self.leftBough,self.rightBough]){
        BOOL left=branch==self.leftBough;
        CAKeyframeAnimation *sway=[CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        sway.values=left?@[@0,@.042,@.016,@.031,@(-.021),@0]:@[@0,@(-.023),@.019,@(-.037),@.012,@0];
        sway.duration=left?4.6:5.3;sway.calculationMode=kCAAnimationCubic;sway.repeatCount=HUGE_VALF;
        [branch addAnimation:sway forKey:@"valley"];
    }
}
@end
