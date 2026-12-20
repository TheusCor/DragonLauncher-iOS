#pragma once
#import "DragonCompanion.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

typedef struct { CGFloat x,pivot,offset,w,h,d; } DragonBone;
static const DragonBone DragonBones[]={
#include "DragonRig.inc"
};

// A local PNG lacks the model metadata supplied by a Microsoft account.
// Both arm nets must end at column 13. A blank or ambiguous net stays classic.
static BOOL DLSlimArmNet(const unsigned char *alpha) {
    BOOL painted=NO;
    for(int row=0;row<16;row++,alpha+=16){
        if(alpha[14] || alpha[15])return NO;
        if(alpha[13])painted=YES;
    }
    return painted;
}
static BOOL DLLocalSlim(CGImageRef image) {
    if(!image || CGImageGetWidth(image)!=64 || CGImageGetHeight(image)!=64)return NO;
    for(int arm=0;arm<2;arm++){
        unsigned char alpha[256]={0};
        CGRect net=CGRectMake(arm?32:40,arm?48:16,16,16);
        CGImageRef pixels=CGImageCreateWithImageInRect(image,net);
        if(!pixels)return NO;
        CGContextRef mask=CGBitmapContextCreate(alpha,16,16,8,16,NULL,kCGImageAlphaOnly);
        if(mask){
            CGContextSetInterpolationQuality(mask,kCGInterpolationNone);
            CGContextDrawImage(mask,CGRectMake(0,0,16,16),pixels);
            CGContextRelease(mask);
        }
        CGImageRelease(pixels);
        if(!DLSlimArmNet(alpha))return NO;
    }
    return YES;
}

// Bake the falloff once. Only the layer bounds and jump scale change in motion.
static CGImageRef DLContactShadow(void) {
    static UIImage *texture;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        UIGraphicsImageRendererFormat *format=[UIGraphicsImageRendererFormat defaultFormat];
        format.scale=1;
        UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(256,48) format:format];
        texture=[renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx){
            CGContextRef g=ctx.CGContext;
            CGColorSpaceRef space=CGColorSpaceCreateDeviceGray();
            CGFloat colors[]={0,.56, 0,.39, 0,.12, 0,0};
            CGFloat stops[]={0,.34,.68,1};
            CGGradientRef ramp=CGGradientCreateWithColorComponents(space,colors,stops,4);
            CGContextTranslateCTM(g,128,24);
            CGContextScaleCTM(g,128,24);
            CGContextDrawRadialGradient(g,ramp,CGPointZero,0,CGPointZero,1,0);
            CGGradientRelease(ramp);
            CGColorSpaceRelease(space);
        }];
    });
    return texture.CGImage;
}

@interface DragonLobbyAvatar : UIView
@property(nonatomic,strong) CATransformLayer *root,*lift,*waist,*gaze;
- (void)lookAt:(CGPoint)point tracking:(BOOL)tracking;
@property(nonatomic,strong) NSArray<CATransformLayer *> *bones;
@property(nonatomic,strong) CALayer *shadow;
@property(nonatomic) BOOL moving,slimArms;
@property(nonatomic,strong) DLWolf *wolf;
@property(nonatomic,strong) CALayer *lids,*wolfShade,*frontSkin;
@property(nonatomic) NSUInteger gestureTicket,visitTicket;
@property(nonatomic) BOOL tracking,acting,visited;
@property(nonatomic) CGPoint pointer;
@property(nonatomic) CFTimeInterval visitStart;
- (void)callCompanion;
- (void)clearGesture;
- (void)blendOutPose;
- (void)restPose;
- (void)blink;
- (void)life:(BOOL)active;
- (void)companion:(BOOL)active;
- (void)applySkin:(UIImage *)skin;
- (void)performEmote:(NSInteger)kind;
@end

@implementation DragonLobbyAvatar
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=NO;
    _shadow=[CALayer layer];_shadow.contents=(__bridge id)DLContactShadow();
    [self.layer addSublayer:_shadow];
    _wolf=[DLWolf new];
    _wolf.body.hidden=YES;
    _wolfShade=[CALayer layer];_wolfShade.hidden=YES;_wolfShade.contents=_shadow.contents;_wolfShade.opacity=.79;
    // Keep the shadow and the rig in a single unrotated coordinate system.
    [self.layer addSublayer:_wolf.body];
    [_wolf.body insertSublayer:_wolfShade atIndex:0];
    _root=[CATransformLayer layer];[self.layer addSublayer:_root];
    _lift=[CATransformLayer layer];[_root addSublayer:_lift];
    _waist=[CATransformLayer layer];_waist.position=CGPointMake(0,40);[_lift addSublayer:_waist];
    _gaze=[CATransformLayer layer];_gaze.position=CGPointMake(0,-120);[_waist addSublayer:_gaze];
    NSMutableArray<CATransformLayer *> *parts=[NSMutableArray array];
    for(int i=0;i<6;i++){
        CATransformLayer *joint=[CATransformLayer layer];
        if(i)joint.position=CGPointMake(DragonBones[i].x*10,(DragonBones[i].pivot-(i<4?20:16))*10);
        CATransformLayer *parent=i==0?_gaze:(i<4?_waist:_lift);
        [parent addSublayer:joint];[parts addObject:joint];
    }
    for(int i=0;i<2;i++){
        CATransformLayer *elbow=[CATransformLayer layer];
        elbow.position=CGPointMake(0,40);
        [parts addObject:elbow];
    }
    [parts addObjectsFromArray:@[_waist,_lift,_gaze]];
    _bones=parts;
    [self applySkin:nil];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat s=MIN(self.bounds.size.width/208,self.bounds.size.height/346);
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.root.position=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    CATransform3D pose=CATransform3DMakeScale(s,s,s);
    pose=CATransform3DRotate(pose,-.10,1,0,0);
    CGFloat previousUnit=self.root.transform.m11;
    self.root.transform=CATransform3DRotate(pose,-.31,0,1,0);
    self.shadow.bounds=CGRectMake(0,0,164*s,34*s);
    self.shadow.position=CGPointMake(self.root.position.x,self.root.position.y+160*s);
    CGFloat unit=self.root.transform.m11;
    self.wolf.body.position=CGPointMake(self.root.position.x-79.1*8*unit,self.root.position.y+159*s);
    self.wolf.rig.transform=CATransform3DRotate(CATransform3DMakeScale(8*unit,8*unit,8*unit),-.112,1,0,0);
    if(self.visitStart && unit!=previousUnit)
        DLCycleAt(self.wolf.body,@"position.x",DLWolfTravelTimes(),
            DLWolfTravelValues(unit),DLWolfLoop,self.visitStart);
    self.wolfShade.bounds=CGRectMake(0,0,184*unit,31*unit);
    self.wolfShade.position=CGPointZero;
    [CATransaction commit];
}
// UV origin is the front face. Each plane is individually backface culled.
- (void)box:(DragonBone)b on:(CATransformLayer *)joint image:(CGImageRef)image
         uv:(CGRect)uv mirror:(BOOL)mirror outer:(const CGRect *)outer {
    CGFloat u=uv.origin.x,v=uv.origin.y,d=b.d,w=b.w,h=b.h;
    uv.size.width=w; // Slim fronts and sleeves must not sample a side texel.
    CGRect rects[]={uv,{u+w+d,v,w,h},{u-d,v,d,h},{u+w,v,d,h},{u,v-d,w,d},{u+w,v-d,w,d}};
    // A sleeve shares its pixel rows with the upper arm, without duplicating the cuff.
    if(b.h==6){
        // Elbow caps use the adjoining sleeve row, never duplicate the hand
        // or the shoulder inside a bent arm. Keep the actual extremities.
        rects[b.offset==3?4:5]=CGRectMake(u,v+(b.offset==3?6:5),w,1);
        for(int n=0;n<4;n++){
            rects[n].size.height=6;
            if(b.offset==3)rects[n].origin.y+=6;
        }
    }
    CGFloat W=w*10,H=h*10,D=d*10;
    CGFloat faces[][8]={
        {0,0,D/2,W,H,0,0,0},{0,0,-D/2,W,H,0,M_PI,.22},
        {-W/2,0,0,D,H,0,-M_PI_2,.08},{W/2,0,0,D,H,0,M_PI_2,.24},
        {0,-H/2,0,W,D,M_PI_2,0,0},{0,H/2,0,W,D,-M_PI_2,0,.32}
    };
    for(int k=0;k<6;k++){
        CGFloat *f=faces[k];
        int side=mirror && (k==2||k==3)?5-k:k;
        CGImageRef pixels=CGImageCreateWithImageInRect(image,rects[side]);
        if(!pixels)continue;
        CALayer *face=[CALayer layer];
        face.doubleSided=NO;
        // Keep every tile isolated at mip boundaries. Overlap opaque edges
        // slightly to close subpixel cracks when two planes rotate together.
        CGFloat bleed=.35;
        face.bounds=CGRectMake(0,0,f[3]+bleed,f[4]+bleed);
        face.edgeAntialiasingMask=0;
        face.minificationFilter=kCAFilterNearest;
        if(joint==self.bones[0] && k==0){
            self.frontSkin=face;
            [self.frontSkin addSublayer:self.lids];
        }
        face.position=CGPointMake(f[0],b.offset*10+f[1]);
        CATransform3D t=CATransform3DMakeTranslation(0,0,f[2]);
        t=CATransform3DRotate(t,f[5],1,0,0);
        face.transform=CATransform3DRotate(t,f[6],0,1,0);
        face.magnificationFilter=kCAFilterNearest;
        face.contents=(__bridge id)pixels;
        CGImageRelease(pixels);
        CALayer *surface=face;
        if(mirror || k==5){
            CALayer *flipped=[CALayer layer];
            flipped.frame=face.bounds;flipped.contents=face.contents;face.contents=nil;
            flipped.minificationFilter=flipped.magnificationFilter=kCAFilterNearest;
            flipped.transform=CATransform3DMakeScale(mirror?-1:1,k==5?-1:1,1);[face addSublayer:flipped];
            surface=flipped;
        }
        // Paint the overlay on the SAME planar surface. A second, larger
        // cuboid exposes sky between transparent cutouts and the skull.
        // The atlas offset also works for the two halves of a sleeve.
        if(outer){
            CGRect detail=CGRectOffset(rects[side],outer->origin.x-u,outer->origin.y-v);
            CGImageRef ink=CGImageCreateWithImageInRect(image,detail);
            if(ink){
                CALayer *paint=[CALayer layer];
                paint.frame=surface.bounds;
                paint.minificationFilter=paint.magnificationFilter=kCAFilterNearest;
                paint.edgeAntialiasingMask=0;
                paint.contents=(__bridge id)ink;
                CGImageRelease(ink);
                [surface addSublayer:paint];
            }
        }
        if(f[7]){
            CALayer *shade=[CALayer layer];shade.frame=face.bounds;
            shade.backgroundColor=[UIColor colorWithWhite:0 alpha:f[7]].CGColor;
            [face addSublayer:shade];
        }
        [joint addSublayer:face];
    }
}
- (void)applySkin:(UIImage *)skin {
    if(!skin)skin=[UIImage imageNamed:@"DragonClassic"];
    if(!skin.CGImage)return;
    self.lids=[CALayer layer];self.frontSkin=nil;
    CGRect base[]={{8,8,8,8},{20,20,8,12},{44,20,4,12},{36,52,4,12},{4,20,4,12},{20,52,4,12}};
    CGRect outer[]={{40,8,8,8},{20,36,8,12},{44,36,4,12},{52,52,4,12},{4,36,4,12},{4,52,4,12}};
    BOOL legacy=skin && CGImageGetHeight(skin.CGImage)==32;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for(int i=0;i<6;i++){
        CATransformLayer *joint=self.bones[i];joint.sublayers=nil;
        BOOL mirror=legacy && (i==3||i==5);
        BOOL arm=(i==2||i==3);
        if(arm){
            CGFloat pivot=(self.slimArms && !legacy)?55:60;
            joint.position=CGPointMake(i==2?-pivot:pivot,joint.position.y);
            self.bones[i+4].sublayers=nil;
            [joint addSublayer:self.bones[i+4]];
        }
        for(int segment=0;segment<(arm?2:1);segment++){
            DragonBone bone=DragonBones[i];
            if(arm){
                bone.h=6;bone.offset=segment?3:1;
                if(self.slimArms && !legacy)bone.w=3;
            }
            CATransformLayer *piece=segment?self.bones[i+4]:joint;
            const CGRect *detail=(!legacy || i==0)?&outer[i]:NULL;
            [self box:bone on:piece image:skin.CGImage uv:base[mirror?i-1:i] mirror:mirror outer:detail];
        }
    }
    // Cover only the two eye windows with texels from the cheeks.
    self.lids.frame=self.frontSkin.bounds;
    CGFloat pixel=CGRectGetWidth(self.frontSkin.bounds)/8;
    // The eyelids are composited inside the facial tile, never a separate depth plane.
    self.lids.doubleSided=NO;self.lids.opacity=0;
    for(int i=1;i<=5;i+=4){
        CGImageRef patch=CGImageCreateWithImageInRect(skin.CGImage,CGRectMake(8+i,13,2,1));
        if(!patch)continue;
        CALayer *lid=[CALayer layer];lid.frame=CGRectMake(i*pixel,4*pixel,2*pixel,pixel);
        lid.contents=(__bridge id)patch;CGImageRelease(patch);lid.magnificationFilter=kCAFilterNearest;
        // Closed eyes keep a short smiling crease tinted by this skin's iris.
        // Confine all pixels to the original two-by-one eye rectangle.
        CGImageRef iris=CGImageCreateWithImageInRect(skin.CGImage,CGRectMake(i==1?10:13,12,1,1));
        if(iris){
            for(int n=0;n<3;n++){
                CALayer *stroke=[CALayer layer];
                stroke.frame=CGRectMake(2+5*n,n==1?3:5,6,2.8);
                stroke.contents=(__bridge id)iris;stroke.opacity=.78;
                [lid addSublayer:stroke];
            }
            CGImageRelease(iris);
        }
        [self.lids addSublayer:lid];
    }
    [CATransaction commit];
    // Async skin replacement must not reset the visit clock or cancel an emote.
    [self blink];
}
- (void)blink {
    [self.lids removeAllAnimations];
    if(!self.moving)return;
    if(self.visitStart){
        // Two delighted squeezes during each greeting, then ordinary blinks.
        DLCycleAt(self.lids,@"opacity",
            @[@0,@.145,@.148,@.156,@.159,@.186,@.189,@.195,@.198,@.425,@.428,@.434,@.437,
              @.676,@.679,@.686,@.689,@.738,@.741,@.749,@.752,@.925,@.928,@.934,@.937,@1],
            @[@0,@0,@1,@1,@0,@0,@1,@1,@0,@0,@1,@1,@0,@0,@1,@1,@0,@0,@1,@1,@0,@0,@1,@1,@0,@0],
            DLWolfLoop,self.visitStart);
        return;
    }
    DLCycle(self.lids,@"opacity",@[@0,@.26,@.265,@.28,@.285,@.77,@.775,@.79,@.795,@1],
        @[@0,@0,@1,@1,@0,@0,@1,@1,@0,@0],7.4);
}
- (void)idleLook {
    if(self.tracking || self.acting || self.visitStart || !self.moving)return;
    DLCycle(self.bones[0],@"transform.rotation.y",@[@0,@.09,@.15,@.23,@.30,@.55,@.62,@.71,@.8,@1],
        @[@0,@0,@.49,@.46,@.08,@.04,@(-.25),@(-.23),@0,@0],8.6);
    DLCycle(self.bones[0],@"transform.rotation.x",nil,@[@0,@.09,@0,@(-.12),@0],6.8);
}
- (void)life:(BOOL)active {
    NSUInteger ticket=++self.visitTicket;
    [self companion:NO];
    [self blink];
    if(!active)return;
    [self idleLook];
    __weak DragonLobbyAvatar *owner=self;
    int64_t delay=(self.visited ? 30+arc4random_uniform(31) : 2)*NSEC_PER_SEC;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,delay),dispatch_get_main_queue(),^{
        if(!owner.moving || owner.acting || owner.visitTicket!=ticket)return;
        [owner callCompanion];
    });
}
- (void)callCompanion {
    if(!self.moving || UIAccessibilityIsReduceMotionEnabled())return;
    NSUInteger ticket=++self.visitTicket;
    ++self.gestureTicket;
    [self blendOutPose];
    [self clearGesture];
    self.acting=NO;
    self.visited=YES;
    [self companion:YES];
    [self blink];
    __weak DragonLobbyAvatar *owner=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(DLWolfLoop*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if(owner.moving && !owner.acting && owner.visitTicket==ticket)[owner life:YES];
    });
}
- (void)companion:(BOOL)active {
    for(CALayer *layer in @[self.bones[0],self.bones[2],self.bones[6],self.bones[3],self.bones[7],self.waist])
        for(NSString *key in layer.animationKeys)if([key hasPrefix:@"life."])[layer removeAnimationForKey:key];
    CFTimeInterval start=CACurrentMediaTime();
    BOOL wasVisiting=self.visitStart!=0;
    self.visitStart=active?start:0;
    if(self.tracking && wasVisiting!=active)[self lookAt:self.pointer tracking:YES];
    // On an emote interruption, let the dog finish the blend in its current
    // running pose. Background/Reduce Motion still stop the rig immediately.
    if(!active && wasVisiting && self.acting && self.moving){
        CALayer *visible=self.wolf.body.presentationLayer;
        CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue=@(visible?visible.opacity:0);fade.toValue=@0;
        fade.duration=.16;fade.fillMode=kCAFillModeForwards;fade.removedOnCompletion=NO;
        [self.wolf.body addAnimation:fade forKey:@"life.fade"];
        NSUInteger ticket=self.visitTicket;
        __weak DragonLobbyAvatar *owner=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,160*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            if(owner.visitTicket==ticket)[owner companion:NO];
        });
        return;
    }
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.wolf.body.hidden=self.wolfShade.hidden=!active;
    [CATransaction commit];
    [self.wolf animate:active at:start];
    if(!active)return;
    DLCycleAt(self.wolf.body,@"position.x",DLWolfTravelTimes(),
        DLWolfTravelValues(self.root.transform.m11),DLWolfLoop,start);

    // Seconds on the baked wolf clock. The ears settle near (-109,60) at
    // unit avatar scale. Lead with the eyes, then lean and brush twice.
    NSArray *seconds=@[@0,@0.19,@0.49,@0.69,@1.62,@1.92,@2.15,@2.43,@2.68,@2.83,
          @2.98,@3.13,@3.28,@3.43,@3.58,@3.73,@3.88,@4.13,@4.37,@4.68,
          @4.95,@5.3,@6.14,@6.52,@6.73,@7.2,@9,@9.4,@10.4,@10.86,
          @11.57,@11.92,@12.2,@12.47,@12.68,@12.85,@13.02,@13.19,@13.36,@13.53,
          @13.7,@13.87,@14.04,@14.21,@14.44,@14.73,@15.06,@15.36,@15.71,@16.31,
          @16.65,@17.15,@17.61,@(DLWolfLoop)];
    NSMutableArray *t=[NSMutableArray array],*leans=[NSMutableArray array];
    NSArray *weight=@[@0,@0,@(-0.05),@0,@0,@(-0.1),@0.12,@0.72,@1,@0.95,
          @0.98,@0.95,@1,@0.95,@0.98,@0.95,@1,@0.79,@0.28,@(-0.06),
          @0,@0,@0,@0,@0,@0,@0,@0,@0,@0,
          @0,@0,@(-0.08),@0.46,@0.88,@0.98,@0.95,@1,@0.95,@0.98,
          @0.95,@1,@0.95,@0.98,@0.82,@0.23,@(-0.06),@0,@0,@0,
          @0,@0,@0,@0];
    for(NSUInteger i=0;i<seconds.count;i++){
        [t addObject:@([seconds[i] doubleValue]/DLWolfLoop)];
        CGFloat amount=[weight[i] doubleValue];
        CATransform3D lean=CATransform3DMakeRotation(-.55*amount,0,0,1);
        lean=CATransform3DRotate(lean,-.26*amount,1,0,0);
        [leans addObject:[NSValue valueWithCATransform3D:lean]];
    }
    DLCycleAt(self.waist,@"transform",t,leans,DLWolfLoop,start);
    NSArray *reach=@[@0,@0,@0.12,@0.08,@0.04,@0.26,@0.59,@0.62,@0.54,@0.41,
          @0.36,@0.42,@0.54,@0.41,@0.36,@0.42,@0.54,@0.61,@0.53,@0.13,
          @0,@0,@0,@0,@0,@0,@0,@0,@0,@0,
          @0,@0.07,@0.22,@0.55,@0.54,@0.36,@0.42,@0.54,@0.41,@0.36,
          @0.42,@0.54,@0.41,@0.36,@0.55,@0.43,@0.14,@0,@0,@0,
          @0,@0,@0,@0];
    // Slim shoulders start five points closer to the chest. Correct only
    // while leaning over the dog, without changing breathing or idle poses.
    if(self.bones[2].position.x==-55){
        NSMutableArray *adjusted=[NSMutableArray array];
        for(NSUInteger i=0;i<reach.count;i++)
            [adjusted addObject:@([reach[i] doubleValue]+.075*[weight[i] doubleValue])];
        reach=adjusted;
    }
    DLCycleAt(self.bones[2],@"transform.rotation.z",t,reach,DLWolfLoop,start);
    DLCycleAt(self.bones[6],@"transform.rotation.x",t,
        @[@0,@0,@0.1,@0.22,@0.22,@0.4,@0.88,@1.38,@1.31,@1.44,
          @1.31,@1.44,@1.31,@1.44,@1.31,@1.44,@1.31,@1.43,@1.09,@0.42,
          @0,@0,@0,@0.09,@0.09,@0,@0,@0,@0,@0,
          @0,@0.2,@0.33,@1.1,@1.44,@1.31,@1.44,@1.31,@1.44,@1.31,
          @1.44,@1.31,@1.44,@1.31,@1.44,@0.95,@0.32,@0,@0,@0,
          @0,@0,@0,@0],DLWolfLoop,start);
    DLCycleAt(self.bones[0],@"transform.rotation.y",t,
        @[@0,@0,@(-0.56),@(-0.5),@(-0.49),@(-0.51),@(-0.55),@(-0.49),@(-0.47),@(-0.43),
          @(-0.36),@(-0.4),@(-0.47),@(-0.43),@(-0.36),@(-0.4),@(-0.47),@(-0.49),@(-0.55),@(-0.38),
          @(-0.26),@0,@0,@(-0.38),@(-0.34),@0,@0,@0.31,@0.29,@0,
          @0,@(-0.48),@(-0.52),@(-0.48),@(-0.45),@(-0.36),@(-0.4),@(-0.47),@(-0.43),@(-0.36),
          @(-0.4),@(-0.47),@(-0.43),@(-0.36),@(-0.49),@(-0.52),@(-0.48),@(-0.38),@0,@0,
          @(-0.42),@(-0.36),@0,@0],DLWolfLoop,start);
    DLCycleAt(self.bones[0],@"transform.rotation.x",t,
        @[@0,@0,@(-0.18),@(-0.15),@(-0.27),@(-0.34),@(-0.52),@(-0.67),@(-0.69),@(-0.61),
          @(-0.64),@(-0.6),@(-0.69),@(-0.61),@(-0.64),@(-0.6),@(-0.69),@(-0.61),@(-0.48),@(-0.41),
          @(-0.23),@0,@0,@(-0.35),@(-0.32),@0,@0,@0.08,@0.04,@0,
          @0,@(-0.42),@(-0.49),@(-0.58),@(-0.64),@(-0.64),@(-0.6),@(-0.69),@(-0.61),@(-0.64),
          @(-0.6),@(-0.69),@(-0.61),@(-0.64),@(-0.62),@(-0.52),@(-0.44),@(-0.34),@0,@0,
          @(-0.34),@(-0.32),@0,@0],DLWolfLoop,start);
    // Counterbalance with the free arm and relax the other elbow.
    NSMutableArray *support=[NSMutableArray array],*bend=[NSMutableArray array];
    for(NSNumber *lean in weight){
        [support addObject:@(-.58*lean.doubleValue)];
        [bend addObject:@(.43*lean.doubleValue)];
    }
    DLCycleAt(self.bones[3],@"transform.rotation.z",t,support,DLWolfLoop,start);
    DLCycleAt(self.bones[7],@"transform.rotation.x",t,bend,DLWolfLoop,start);
    CAKeyframeAnimation *fade=[CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    fade.keyTimes=@[@0,@.03,@.968,@1];fade.values=@[@0,@1,@1,@0];
    fade.duration=DLWolfLoop;fade.beginTime=[self.wolf.body convertTime:start fromLayer:nil];
    fade.fillMode=kCAFillModeBoth;fade.removedOnCompletion=NO;
    [self.wolf.body addAnimation:fade forKey:@"life.fade"];
}
- (void)track:(CALayer *)joint path:(NSString *)path frames:(NSArray *)frames idle:(BOOL)idle {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:path];
    a.values=frames;a.duration=idle?2.94:1.38;
    a.calculationMode=kCAAnimationCubic;
    a.additive=YES;
    if(idle)a.repeatCount=HUGE_VALF;
    else a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    NSString *key=[(idle?@"rest.":@"act.") stringByAppendingString:path];
    [joint addAnimation:a forKey:key];
}
- (void)lookAt:(CGPoint)point tracking:(BOOL)tracking {
    if(!self.moving)return;
    if(self.tracking!=tracking){
        self.tracking=tracking;
        if(!self.visitStart && !self.acting){
            if(tracking){
                [self.bones[0] removeAnimationForKey:@"life.transform.rotation.y"];
                [self.bones[0] removeAnimationForKey:@"life.transform.rotation.x"];
            }else [self idleLook];
        }
    }
    self.pointer=point;
    if(self.visitStart)tracking=NO;
    CGFloat dx=point.x-CGRectGetMidX(self.bounds);
    CGFloat dy=point.y-self.bounds.size.height*.16;
    CGFloat radius=MAX(50,self.bounds.size.height*.61);
    CGFloat yaw=tracking?.31+.74*dx/hypot(dx,radius):0;
    CGFloat pitch=tracking?-.10-.42*dy/hypot(dy,radius):0;
    [CATransaction begin];[CATransaction setAnimationDuration:tracking?.105:.34];
    self.gaze.transform=CATransform3DRotate(CATransform3DMakeRotation(yaw,0,1,0),pitch,1,0,0);
    [CATransaction commit];
}
- (void)setMoving:(BOOL)moving {
    if(_moving==moving)return;
    _moving=moving;self.visited=NO;
    self.tracking=NO;self.acting=NO;self.gestureTicket++;
    [self life:moving];
    if(!moving){
        [CATransaction begin];[CATransaction setDisableActions:YES];
        self.gaze.transform=CATransform3DIdentity;[self.shadow removeAllAnimations];
        for(CALayer *joint in self.bones)[joint removeAllAnimations];
        [CATransaction commit];
        return;
    }
    [self restPose];
}
- (void)restPose {
    // Breathe from the waist. The feet and their contact shadow stay planted.
    [self track:self.waist path:@"transform.scale.y" frames:@[@0,@.014,@.027,@.021,@.009,@.002,@0] idle:YES];
    [self track:self.waist path:@"transform.rotation.y" frames:@[@0,@.028,@0,@(-.024),@0] idle:YES];
    [self track:self.bones[0] path:@"transform.rotation.x" frames:@[@0,@.009,@.041,@.024,@(-.008),@0] idle:YES];
    [self track:self.bones[0] path:@"transform.rotation.y" frames:@[@0,@.065,@.073,@0,@(-.03),@0] idle:YES];
    [self track:self.bones[2] path:@"transform.rotation.z" frames:@[@0,@.049,@.082,@.05,@0] idle:YES];
    [self track:self.bones[3] path:@"transform.rotation.z" frames:@[@0,@(-.046),@(-.074),@(-.049),@0] idle:YES];
    for(int i=6;i<8;i++)
        [self track:self.bones[i] path:@"transform.rotation.x" frames:@[@0,@.10,@.14,@.115,@0] idle:YES];
}
// Preserve the composite pose, even when a third command interrupts a blend.
// All incoming additive tracks start at identity. Keep the pointer parent
// independent and restart breathing in phase with the new performance.
- (void)blendOutPose {
    NSArray<CALayer *> *parts=self.bones;
    for(CALayer *part in [parts arrayByAddingObject:self.shadow]){
        if(part==self.gaze)continue;
        CALayer *visible=part.presentationLayer;
        CATransform3D pose=visible?visible.transform:CATransform3DIdentity;
        [part removeAnimationForKey:@"pose.release"];
        if(CATransform3DIsIdentity(pose))continue;
        CABasicAnimation *release=[CABasicAnimation animationWithKeyPath:@"transform"];
        release.fromValue=[NSValue valueWithCATransform3D:pose];
        release.toValue=[NSValue valueWithCATransform3D:CATransform3DIdentity];
        release.additive=YES;release.duration=.16;
        release.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [part addAnimation:release forKey:@"pose.release"];
    }
    if(self.moving)[self restPose];
}
// Adapted from Kale Ko, Look Around and Jump, CC0-1.0.
// https://github.com/KosmX/Emotecraft-emotes/tree/3a0b644eb896542dc6c2c8fe519bf5a9e00a8a5f/emotes
// Source ticks at 20 Hz. Positive Y points down in the launcher.
- (void)clip:(CALayer *)layer path:(NSString *)path ticks:(NSArray<NSNumber *> *)ticks values:(NSArray *)values {
    CAKeyframeAnimation *anim=[CAKeyframeAnimation animationWithKeyPath:path];
    NSMutableArray *times=[NSMutableArray array];
    for(NSNumber *tick in ticks)[times addObject:@(tick.doubleValue/ticks.lastObject.doubleValue)];
    anim.keyTimes=times;anim.duration=ticks.lastObject.doubleValue/20.;
    anim.values=values;anim.additive=YES;anim.calculationMode=kCAAnimationCubic;
    anim.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [layer addAnimation:anim forKey:[@"act." stringByAppendingString:path]];
}
- (void)clearGesture {
    for(CALayer *part in self.bones)
        for(NSString *key in part.animationKeys)if([key hasPrefix:@"act."])[part removeAnimationForKey:key];
    for(NSString *key in self.shadow.animationKeys)
        if([key hasPrefix:@"act."])[self.shadow removeAnimationForKey:key];
}
- (void)performEmote:(NSInteger)kind {
    if(UIAccessibilityIsReduceMotionEnabled())return;
    NSUInteger ticket=++self.gestureTicket;
    [self blendOutPose];
    self.acting=YES;[self life:NO];
    [self clearGesture];
    // The longest actual track owns the end of the emote. Cancellation
    // also completes a transaction, so ignore callbacks from previous poses.
    __weak DragonLobbyAvatar *owner=self;
    [CATransaction begin];
    [CATransaction setCompletionBlock:^{
        if(ticket==owner.gestureTicket){
            owner.acting=NO;
            if(owner.moving)[owner life:YES];
        }
    }];
    NSArray *b=self.bones;
    if(kind==3){
        NSArray *ticks=@[@0,@9,@16,@30,@37,@48];
        [self clip:b[0] path:@"transform.rotation.y" ticks:ticks values:@[@0,@.58,@.53,@(-.58),@(-.51),@0]];
        [self clip:b[0] path:@"transform.rotation.x" ticks:ticks values:@[@0,@.09,@.03,@(-.12),@(-.06),@0]];
        [self clip:self.waist path:@"transform.rotation.y" ticks:ticks values:@[@0,@.23,@.22,@(-.21),@(-.2),@0]];
    }else if(kind==4){
        NSArray *ticks=@[@0,@4,@7,@10,@13,@16,@18,@23];
        [self clip:self.waist path:@"transform.scale.y" ticks:ticks values:@[@0,@(-.105),@.02,@.04,@.02,@0,@(-.09),@0]];
        [self clip:self.lift path:@"transform.translation.y" ticks:ticks values:@[@0,@0,@(-21),@(-33),@(-25),@0,@0,@0]];
        [self clip:self.shadow path:@"transform.scale.x" ticks:ticks values:@[@0,@0,@(-.16),@(-.29),@(-.19),@0,@0,@0]];
        for(int i=2;i<=3;i++){
            [self clip:b[i] path:@"transform.rotation.x" ticks:ticks values:@[@0,@(-.24),@1.19,@2.61,@2.17,@.64,@.15,@0]];
            [self clip:b[i+2] path:@"transform.rotation.x" ticks:ticks values:@[@0,@0,@(-.14),@(-.44),@(-.31),@0,@0,@0]];
        }
    }else if(kind==0){
        [self track:self.waist path:@"transform.rotation.z" frames:@[@0,@.035,@(-.09),@(-.07),@(-.05),@0] idle:NO];
        [self track:b[2] path:@"transform.rotation.z" frames:@[@0,@.16,@1.68,@1.87,@1.74,@1.86,@1.70,@.11,@0] idle:NO];
        [self track:b[6] path:@"transform.rotation.z" frames:@[@0,@.16,@.92,@.27,@1.03,@.26,@.99,@.15,@0] idle:NO];
        [self track:b[6] path:@"transform.rotation.x" frames:@[@0,@.26,@.34,@.12,@0] idle:NO];
        [self track:b[0] path:@"transform.rotation.z" frames:@[@0,@(-.06),@(-.18),@(-.12),@0] idle:NO];
    }else if(kind==1){
        [self track:self.waist path:@"transform.scale.y" frames:@[@0,@(-.09),@.015,@0,@0,@(-.08),@.01,@0] idle:NO];
        [self track:self.lift path:@"transform.translation.y" frames:@[@0,@0,@(-14),@(-23),@(-14),@0,@0,@0] idle:NO];
        [self track:self.shadow path:@"transform.scale.x" frames:@[@0,@0,@(-.12),@(-.25),@(-.12),@0,@0,@0] idle:NO];
        [self track:b[2] path:@"transform.rotation.z" frames:@[@0,@.22,@2.16,@2.34,@2.21,@1.97,@.24,@0] idle:NO];
        [self track:b[3] path:@"transform.rotation.z" frames:@[@0,@(-.22),@(-2.16),@(-2.34),@(-2.21),@(-1.97),@(-.24),@0] idle:NO];
        [self track:b[5] path:@"transform.rotation.x" frames:@[@0,@0,@.14,@.7,@.42,@0,@0,@0] idle:NO];
        [self track:b[0] path:@"transform.rotation.x" frames:@[@0,@(-.2),@.22,@.15,@.09,@(-.16),@0,@0] idle:NO];
    }else{
        [self track:self.waist path:@"transform.rotation.z" frames:@[@0,@.18,@0,@(-.18),@0,@.18,@0,@(-.14),@0] idle:NO];
        [self track:b[0] path:@"transform.rotation.z" frames:@[@0,@(-.26),@.26,@(-.26),@.26,@0] idle:NO];
        [self track:b[2] path:@"transform.rotation.z" frames:@[@0,@1.4,@.2,@1.4,@.2,@0] idle:NO];
        [self track:b[3] path:@"transform.rotation.z" frames:@[@0,@(-.2),@(-1.4),@(-.2),@(-1.4),@0] idle:NO];
        for(int i=6;i<8;i++)[self track:b[i] path:@"transform.rotation.x" frames:@[@0,@.65,@1.1,@.5,@.9,@0] idle:NO];
        [self track:b[4] path:@"transform.rotation.x" frames:@[@0,@.5,@0,@.5,@0,@0] idle:NO];
        [self track:b[5] path:@"transform.rotation.x" frames:@[@0,@0,@.5,@0,@.5,@0] idle:NO];
    }
    [CATransaction commit];
}
@end
