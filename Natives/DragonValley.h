#pragma once
#import <UIKit/UIKit.h>
#import <CoreImage/CoreImage.h>
#import "DragonChunkReveal.h"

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
// An anchored strip of terrain in front of the moving valley.
static UIImage *DLGrass(NSInteger theme) {
    static UIImage *tiles[3];
    if(tiles[theme])return tiles[theme];
    UIGraphicsImageRendererFormat *fmt=[UIGraphicsImageRendererFormat defaultFormat];fmt.scale=1;
    UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(320,38) format:fmt];
    tiles[theme]=[r imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        uint32_t seed=123;
        for(int x=0;x<320;x++){
            int rim=9+(int)(3*sin(x*.044))+((x/16)%3);
            for(int y=rim;y<38;y++){
                seed=1664525*seed+1013904223;
                CGFloat sun=.81+.13*cos(x*.055+y*.16)+.12*sin((x/8)*.64+y/4)+.20*(seed>>24)/255.-.009*(y-rim);
                if(y==rim)sun+=.15;
                if(theme==1)CGContextSetRGBFillColor(ctx.CGContext,.12*sun,.30*sun,.34*sun,1);
                else CGContextSetRGBFillColor(ctx.CGContext,(theme==0?.61:.40)*sun,.77*sun,.18*sun,1);
                CGContextFillRect(ctx.CGContext,CGRectMake(x,y,1,1));
            }
            if((seed>>24)<42 && (x<134||x>185)){
                CGContextSetRGBFillColor(ctx.CGContext,.64,.87,.24,theme==1?.22:.92);
                CGContextFillRect(ctx.CGContext,CGRectMake(x,rim-4,1,5));
                CGContextFillRect(ctx.CGContext,CGRectMake(x+1,rim-2,1,3));
            }
        }
    }];
    return tiles[theme];
}

@interface DragonValley : UIImageView
@property(nonatomic,strong) CALayer *world,*flow,*leftBough,*rightBough;
@property(nonatomic) NSUInteger generation;
@property(nonatomic,strong) NSArray<CALayer *> *crowns;
- (void)scene:(NSString *)asset;
@property(nonatomic,strong) CALayer *flyer,*flame;
@property(nonatomic) BOOL revealed;
@property(nonatomic,strong) CALayer *terrainArt,*chunkReveal;
@property(nonatomic,strong) UIImage *pendingTerrain;
- (void)finishTerrainReveal;
- (void)applyTerrain:(UIImage *)image;
@property(nonatomic,strong) CAShapeLayer *nearWing,*farWing;
- (void)gentleWind;
- (void)wind:(BOOL)active;
@end
@implementation DragonValley
// World-space silhouette, behind the four crown masks. The same joint
// coordinates drive the two wings at different depths during a bank.
- (UIBezierPath *)wingPath:(CGFloat)lift depth:(CGFloat)d {
    UIBezierPath *p=[UIBezierPath bezierPath];
    [p moveToPoint:CGPointMake(46,29)];
    [p addLineToPoint:CGPointMake(51+d,29-13*lift)];
    [p addLineToPoint:CGPointMake(28+d,29-27*lift)];
    [p addQuadCurveToPoint:CGPointMake(34+d,29-17*lift) controlPoint:CGPointMake(36+d,29-20*lift)];
    [p addQuadCurveToPoint:CGPointMake(25+d,29-16*lift) controlPoint:CGPointMake(32+d,29-14*lift)];
    [p addQuadCurveToPoint:CGPointMake(36,30) controlPoint:CGPointMake(35,29-9*lift)];
    [p closePath];return p;
}
- (void)buildSkyDragon {
    _flyer=[CALayer layer];_flyer.bounds=CGRectMake(0,0,82,60);_flyer.position=CGPointMake(-80,120);
    [_world addSublayer:_flyer];
    _farWing=[CAShapeLayer layer];_nearWing=[CAShapeLayer layer];
    _farWing.fillColor=[UIColor colorWithRed:.27 green:.20 blue:.39 alpha:1].CGColor;
    _nearWing.fillColor=[UIColor colorWithRed:.125 green:.095 blue:.20 alpha:1].CGColor;
    [_flyer addSublayer:_farWing];
    void (^block)(CGFloat,CGFloat,CGFloat,CGFloat,int)=^(CGFloat x,CGFloat y,CGFloat w,CGFloat h,int rgb){
        CALayer *b=[CALayer layer];b.frame=CGRectMake(x,y,w,h);
        b.backgroundColor=[UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255. alpha:1].CGColor;
        [self.flyer addSublayer:b];
    };
    for(int i=0;i<9;i++){
        CGFloat y=32+5*cos(.49*i)-.54*i;
        block(4*i,y,5,2+i*.47,0x211831);block(4*i,y,4,1,0x63547b);
    }
    block(34,24,23,10,0x181326);block(34,24,23,2,0x594572);
    for(int i=0;i<2;i++){
        block(35+i*15,32,4,6,0x201632);block(36+i*15,36,6,2,0x201632);
        block(54+i*5,23-i*3,7,7,0x211a30);block(54+i*5,21-i*3,3,2,0x807393);
        block(60+i*6,13+i,3,6,0xaea0b4);
    }
    block(62,17,11,10,0x15101f);block(62,17,11,2,0x473d57);
    block(71,21,8,5,0x20172a);block(71,27,7,2,0x171221);block(67,20,5,2,0xe259ff);
    [_flyer addSublayer:_nearWing];
    _flame=[CALayer layer];_flame.anchorPoint=CGPointMake(0,.5);_flame.position=CGPointMake(78,26);
    _flame.bounds=CGRectMake(0,0,54,22);_flame.opacity=0;
    _flame.transform=CATransform3DMakeRotation(.32,0,0,1);
    for(int i=0;i<14;i++){
        CALayer *spark=[CALayer layer];CGFloat size=i<9?4+i:5;
        spark.frame=CGRectMake(i<9?i*5:(i-9)*6,11-size/2+2*sin(i*4.),size+3,size);
        spark.backgroundColor=[UIColor colorWithRed:1 green:i<9?.31:.92 blue:.14 alpha:.88].CGColor;
        [_flame addSublayer:spark];
    }
    _flame.shadowColor=UIColor.orangeColor.CGColor;_flame.shadowOpacity=.95;_flame.shadowRadius=6;
    [_flyer addSublayer:_flame];
}
- (void)finishTerrainReveal {
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CALayer *chunks=self.chunkReveal;
    self.chunkReveal=nil;
    self.terrainArt.mask=nil;
    [chunks removeFromSuperlayer];
    UIImage *pending=self.pendingTerrain;
    self.pendingTerrain=nil;
    if(pending)[self applyTerrain:pending];
    [CATransaction commit];
}
- (void)applyTerrain:(UIImage *)image {
    self.terrainArt.contents=(__bridge id)image.CGImage;
    for(CALayer *tree in self.crowns)tree.contents=(__bridge id)image.CGImage;
}
- (void)assemble {
    if(self.revealed || self.bounds.size.height<150 || self.bounds.size.width<=0)return;
    CGImageRef image=(__bridge CGImageRef)self.terrainArt.contents;
    if(!image)return;
    self.revealed=YES;
    if(UIAccessibilityIsReduceMotionEnabled() || NSProcessInfo.processInfo.lowPowerModeEnabled)return;
    const CGFloat width=self.bounds.size.width,height=self.bounds.size.height;
    const CGFloat horizon=height*DLChunkHorizon;
    const CGFloat cellWidth=width/DLChunkCols,cellHeight=(height-horizon)/DLChunkRows;
    const CGFloat iw=CGImageGetWidth(image),ih=CGImageGetHeight(image);
    const CGFloat zoom=MAX(width/iw,height/ih),drawnWidth=iw*zoom,drawnHeight=ih*zoom;
    CALayer *mask=[CALayer layer];mask.frame=CGRectMake(0,0,width,horizon);
    mask.backgroundColor=UIColor.blackColor.CGColor;
    CALayer *chunks=[CALayer layer];chunks.frame=self.terrainArt.frame;
    chunks.masksToBounds=YES;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.chunkReveal=chunks;
    self.terrainArt.mask=mask;
    [self.layer insertSublayer:chunks above:self.terrainArt];
    CFTimeInterval start=[chunks convertTime:CACurrentMediaTime() fromLayer:nil];
    __weak DragonValley *owner=self;
    [CATransaction setCompletionBlock:^{if(owner.chunkReveal==chunks)[owner finishTerrainReveal];}];
    for(int row=0;row<DLChunkRows;row++)for(int column=0;column<DLChunkCols;column++){
        CGFloat x=cellWidth*column,y=horizon+cellHeight*row;
        CALayer *tile=[CALayer layer];
        tile.anchorPoint=CGPointMake(.5,1);
        tile.bounds=CGRectMake(0,0,cellWidth,cellHeight);
        tile.position=CGPointMake(x+cellWidth*.5,y+cellHeight);
        tile.contents=(__bridge id)image;
        tile.contentsRect=CGRectMake(DLChunkTexture(x,width,drawnWidth),
                                      DLChunkTexture(y,height,drawnHeight),
                                      cellWidth/drawnWidth,cellHeight/drawnHeight);
        [chunks addSublayer:tile];
        CABasicAnimation *rise=[CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
        rise.fromValue=@(cellHeight*.68);rise.toValue=@0;rise.duration=DLChunkDuration;
        CABasicAnimation *grow=[CABasicAnimation animationWithKeyPath:@"transform.scale.y"];
        grow.fromValue=@.24;grow.toValue=@1;grow.duration=DLChunkDuration;
        CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue=@0;fade.toValue=@1;fade.duration=DLChunkDuration*.48;
        fade.fillMode=kCAFillModeForwards;fade.removedOnCompletion=NO;
        CAAnimationGroup *g=[CAAnimationGroup animation];
        g.animations=@[rise,grow,fade];g.duration=DLChunkDuration;
        g.beginTime=start+DLChunkDelay(column,row);g.fillMode=kCAFillModeBackwards;
        g.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        [tile addAnimation:g forKey:@"chunk"];
    }
    [CATransaction commit];
}
- (void)breath:(BOOL)automatic {
    if(![self.flyer animationForKey:@"pass"])return;
    CAKeyframeAnimation *burn=[CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    burn.values=@[@0,@1,@.78,@1,@.68,@.9,@0];
    CAKeyframeAnimation *jet=[CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    jet.values=@[@.12,@.7,@1,@.83,@1.1,@.94,@.2];
    burn.duration=jet.duration=1.28;
    burn.beginTime=jet.beginTime=automatic?10.6:0;
    CAAnimationGroup *burst=[CAAnimationGroup animation];burst.animations=@[burn,jet];
    burst.duration=automatic?38:1.28;burst.repeatCount=automatic?HUGE_VALF:1;
    [self.flame addAnimation:burst forKey:automatic?@"pass":@"tap"];
}
- (void)skyTap:(UITapGestureRecognizer *)tap {
    CGPoint p=[tap locationInView:self];
    CALayer *dragon=self.flyer.presentationLayer;
    if(dragon && CGRectContainsPoint(CGRectInset(dragon.frame,-20,-20),[self.world convertPoint:p fromLayer:self.layer]))
        [self breath:NO];
}
- (void)flyAcrossValley {
    if([self.flyer animationForKey:@"pass"])return;
    CAKeyframeAnimation *pass=[CAKeyframeAnimation animationWithKeyPath:@"position"];
    UIBezierPath *route=[UIBezierPath bezierPath];[route moveToPoint:CGPointMake(-80,152)];
    // Two connected arcs keep the muzzle travelling through the bank.
    [route addCurveToPoint:CGPointMake(515,91) controlPoint1:CGPointMake(154,152) controlPoint2:CGPointMake(311,41)];
    [route addCurveToPoint:CGPointMake(1080,175) controlPoint1:CGPointMake(719,141) controlPoint2:CGPointMake(885,229)];
    pass.path=route.CGPath;pass.rotationMode=kCAAnimationRotateAuto;pass.calculationMode=kCAAnimationPaced;
    pass.duration=15;
    CAKeyframeAnimation *bank=[CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    bank.values=@[@.65,@.84,@1,@.74,@.53];bank.duration=15;
    CAAnimationGroup *flight=[CAAnimationGroup animation];
    CAKeyframeAnimation *tilt=[CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.x"];
    tilt.values=@[@0,@(-.19),@(-.37),@(-.22),@.12,@0];
    tilt.keyTimes=@[@0,@.18,@.40,@.62,@.83,@1];
    tilt.beginTime=3.8;tilt.duration=7;tilt.additive=YES;
    flight.animations=@[pass,bank,tilt];flight.duration=38;flight.repeatCount=HUGE_VALF;
    [self.flyer addAnimation:flight forKey:@"pass"];
    [self breath:YES];
    for(CAShapeLayer *wing in @[self.nearWing,self.farWing]){
        CGFloat d=wing==self.nearWing?0:12;
        NSMutableArray *poses=[NSMutableArray array];
        for(NSNumber *lift in @[@.68,@1,@(-.62),@.32,@.68,@.63,@.68])
            [poses addObject:(__bridge id)[self wingPath:lift.doubleValue depth:d].CGPath];
        // Use the same flaps before and after the turn; stretch the existing
        // wings through the centre of the turn instead of freezing the flyer.
        NSMutableArray *frames=[NSMutableArray array],*times=[NSMutableArray array];
        NSArray *fractions=@[@0,@.13,@.26,@.42,@.58,@.85,@1];
        for(NSUInteger cycle=0;cycle<6;cycle++){
            for(NSUInteger j=cycle?1:0;j<fractions.count;j++){
                BOOL glide=(cycle==2 || cycle==3);
                CGFloat lift=(j==6 ? .68 : (j<4 ? .76 : .59));
                [frames addObject:glide?(__bridge id)[self wingPath:lift depth:d].CGPath:poses[j]];
                [times addObject:@((2.5*(cycle+[fractions[j] doubleValue]))/15.)];
            }
        }
        CAKeyframeAnimation *beat=[CAKeyframeAnimation animationWithKeyPath:@"path"];
        beat.values=frames;beat.keyTimes=times;beat.duration=15;
        CAAnimationGroup *beats=[CAAnimationGroup animation];beats.animations=@[beat];
        beats.duration=38;beats.repeatCount=HUGE_VALF;
        [wing addAnimation:beats forKey:@"pass"];
    }
}
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=YES;
    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(skyTap:)]];
    _terrainArt=[CALayer layer];
    _terrainArt.contentsGravity=kCAGravityResizeAspectFill;
    [self.layer addSublayer:_terrainArt];
    _world=[CALayer layer];_world.bounds=CGRectMake(0,0,1000,540);
    [self.layer addSublayer:_world];
    [self buildSkyDragon];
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
    if(self.chunkReveal && !CGRectEqualToRect(self.terrainArt.frame,self.bounds))[self finishTerrainReveal];
    self.terrainArt.frame=self.bounds;
    self.world.position=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    self.world.transform=CATransform3DMakeScale(zoom,zoom,1);
    [CATransaction commit];
}
- (void)scene:(NSString *)asset {
    UIImage *source=[UIImage imageNamed:asset];
    [self finishTerrainReveal];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    [self applyTerrain:source];
    self.leftBough.contents=(__bridge id)[UIImage imageNamed:[asset stringByAppendingString:@"Left"]].CGImage;
    self.rightBough.contents=(__bridge id)[UIImage imageNamed:[asset stringByAppendingString:@"Right"]].CGImage;
    for(int i=0;i<4;i++){
        NSString *key=[asset stringByAppendingFormat:@"Tree%d",i];
        self.crowns[i].mask.contents=(__bridge id)[UIImage imageNamed:key].CGImage;
    }
    BOOL dark=[asset hasSuffix:@"Night"];
    self.flow.opacity=dark?.53:.9;
    self.flyer.opacity=dark?.96:.79;
    [CATransaction commit];
    NSUInteger ticket=++self.generation;
    if(!source.CGImage)return;
    __weak DragonValley *owner=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
        @autoreleasepool {
            CIImage *input=[CIImage imageWithCGImage:source.CGImage];
            CIImage *lit=[input imageByApplyingFilter:@"CIExposureAdjust" withInputParameters:@{@"inputEV":dark?@(-.03):@(-.12)}];
            lit=[lit imageByApplyingFilter:@"CIColorControls" withInputParameters:@{@"inputSaturation":dark?@1.09:@1.26,@"inputContrast":@1.08}];
            CIImage *shaded=[lit imageByApplyingFilter:@"CIVignette" withInputParameters:@{@"inputIntensity":@.52,@"inputRadius":@1.7}];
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
                if(valley.chunkReveal)valley.pendingTerrain=result;
                else [valley applyTerrain:result];
                [CATransaction commit];
            });
        }
    });
}
- (void)gentleWind {
    if([self.flow animationForKey:@"gentle"])return;
    CABasicAnimation *water=[CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    water.fromValue=@0;water.toValue=@64;water.duration=1.4;water.repeatCount=HUGE_VALF;
    [self.flow addAnimation:water forKey:@"gentle"];
    CABasicAnimation *leaves=[CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    leaves.fromValue=@(-2);leaves.toValue=@2;leaves.duration=3.1;leaves.autoreverses=YES;leaves.repeatCount=HUGE_VALF;
    [self.crowns.firstObject addAnimation:leaves forKey:@"gentle"];
}
- (void)wind:(BOOL)active {
    [self.flow removeAnimationForKey:@"gentle"];
    [self.crowns.firstObject removeAnimationForKey:@"gentle"];
    if(!active){
        [self finishTerrainReveal];[self.flame removeAllAnimations];
        for(CALayer *part in @[self.flyer,self.nearWing,self.farWing])[part removeAnimationForKey:@"pass"];
        for(CALayer *tree in self.crowns)[tree removeAnimationForKey:@"valley"];
        for(CALayer *layer in @[self.flow,self.leftBough,self.rightBough])[layer removeAnimationForKey:@"valley"];
        return;
    }
    [self assemble];
    [self flyAcrossValley];
    if([self.flow animationForKey:@"valley"] && [self.crowns.firstObject animationForKey:@"valley"])return;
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
