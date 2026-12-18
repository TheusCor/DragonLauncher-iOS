#pragma once
#import "DragonCompanion.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

typedef struct { CGFloat x,pivot,offset,w,h,d; } DragonBone;
static const DragonBone DragonBones[]={
#include "DragonRig.inc"
};

@interface DragonLobbyAvatar : UIView
@property(nonatomic,strong) CATransformLayer *root,*lift,*waist,*gaze;
- (void)lookAt:(CGPoint)point tracking:(BOOL)tracking;
@property(nonatomic,strong) NSArray<CATransformLayer *> *bones;
@property(nonatomic,strong) CALayer *shadow;
@property(nonatomic) BOOL moving;
@property(nonatomic,strong) DLWolf *wolf;
@property(nonatomic,strong) CALayer *lids,*wolfShade,*frontSkin;
@property(nonatomic) NSUInteger gestureTicket,visitTicket;
@property(nonatomic) BOOL tracking,acting;
- (void)life:(BOOL)active;
- (void)companion:(BOOL)active;
- (void)applySkin:(UIImage *)skin;
- (void)performEmote:(NSInteger)kind;
@end

@implementation DragonLobbyAvatar
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=NO;
    _shadow=[CALayer layer];_shadow.backgroundColor=[UIColor colorWithWhite:0 alpha:.34].CGColor;
    [self.layer addSublayer:_shadow];
    _wolf=[DLWolf new];
    _wolf.body.hidden=YES;
    _wolfShade=[CALayer layer];_wolfShade.hidden=YES;_wolfShade.backgroundColor=[UIColor colorWithWhite:0 alpha:.32].CGColor;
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
    self.root.transform=CATransform3DRotate(pose,-.31,0,1,0);
    self.shadow.frame=CGRectMake(self.root.position.x-80*s,self.root.position.y+151*s,160*s,19*s);
    self.shadow.cornerRadius=9*s;
    self.shadow.shadowColor=UIColor.blackColor.CGColor;self.shadow.shadowOpacity=.65;
    self.shadow.shadowOffset=CGSizeMake(12*s,4*s);self.shadow.shadowRadius=6*s;
    CGFloat unit=self.root.transform.m11;
    self.wolf.body.position=CGPointMake(self.root.position.x-79.1*8*unit,self.root.position.y+159*s);
    self.wolf.rig.transform=CATransform3DRotate(CATransform3DMakeScale(8*unit,8*unit,8*unit),-.112,1,0,0);
    self.wolfShade.bounds=CGRectMake(0,0,144*unit,16*unit);
    self.wolfShade.position=CGPointZero;
    self.wolfShade.cornerRadius=8*unit;
    [CATransaction commit];
}
// UV origin is the front face. Each plane is individually backface culled.
- (void)box:(DragonBone)b on:(CATransformLayer *)joint image:(CGImageRef)image
         uv:(CGRect)uv mirror:(BOOL)mirror inflate:(CGFloat)inflate {
    CGFloat u=uv.origin.x,v=uv.origin.y,d=b.d,w=b.w,h=b.h;
    CGRect rects[]={uv,{u+w+d,v,w,h},{u-d,v,d,h},{u+w,v,d,h},{u,v-d,w,d},{u+w,v-d,w,d}};
    // A sleeve shares its pixel rows with the upper arm, without duplicating the cuff.
    if(b.h==6){
        for(int n=0;n<4;n++){
            rects[n].size.height=6;
            if(b.offset==3)rects[n].origin.y+=6;
        }
    }
    CGFloat W=w*10+inflate,H=h*10+inflate,D=d*10+inflate;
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
        CGFloat bleed=inflate?0:.24;
        face.bounds=CGRectMake(0,0,f[3]+bleed,f[4]+bleed);
        face.edgeAntialiasingMask=0;
        face.minificationFilter=kCAFilterNearest;
        if(joint==self.bones[0] && !inflate && k==0)self.frontSkin=face;
        face.position=CGPointMake(f[0],b.offset*10+f[1]);
        CATransform3D t=CATransform3DMakeTranslation(0,0,f[2]);
        t=CATransform3DRotate(t,f[5],1,0,0);
        face.transform=CATransform3DRotate(t,f[6],0,1,0);
        face.magnificationFilter=kCAFilterNearest;
        face.contents=(__bridge id)pixels;
        CGImageRelease(pixels);
        if(mirror || k==5){
            CALayer *flipped=[CALayer layer];
            flipped.frame=face.bounds;flipped.contents=face.contents;face.contents=nil;
            flipped.magnificationFilter=kCAFilterNearest;
            flipped.transform=CATransform3DMakeScale(mirror?-1:1,k==5?-1:1,1);[face addSublayer:flipped];
        }
        if(f[7] && !inflate){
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
    self.lids=nil;self.frontSkin=nil;
    CGRect base[]={{8,8,8,8},{20,20,8,12},{44,20,4,12},{36,52,4,12},{4,20,4,12},{20,52,4,12}};
    CGRect outer[]={{40,8,8,8},{20,36,8,12},{44,36,4,12},{52,52,4,12},{4,36,4,12},{4,52,4,12}};
    BOOL legacy=skin && CGImageGetHeight(skin.CGImage)==32;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for(int i=0;i<6;i++){
        CATransformLayer *joint=self.bones[i];joint.sublayers=nil;
        BOOL mirror=legacy && (i==3||i==5);
        BOOL arm=(i==2||i==3);
        if(arm){
            self.bones[i+4].sublayers=nil;
            [joint addSublayer:self.bones[i+4]];
        }
        for(int segment=0;segment<(arm?2:1);segment++){
            DragonBone bone=DragonBones[i];
            if(arm){bone.h=6;bone.offset=segment?3:1;}
            CATransformLayer *piece=segment?self.bones[i+4]:joint;
            [self box:bone on:piece image:skin.CGImage uv:base[mirror?i-1:i] mirror:mirror inflate:0];
            if(!legacy||i==0)
                [self box:bone on:piece image:skin.CGImage uv:outer[i] mirror:NO inflate:i?5:10];
        }
    }
    // Cover only the two eye windows with texels from the cheeks.
    self.lids=[CALayer layer];self.lids.frame=self.frontSkin.bounds;
    // The eyelids are composited inside the facial tile, never a separate depth plane.
    self.lids.doubleSided=NO;self.lids.opacity=0;
    for(int i=1;i<=5;i+=4){
        CGImageRef patch=CGImageCreateWithImageInRect(skin.CGImage,CGRectMake(8+i,13,2,1));
        if(!patch)continue;
        CALayer *lid=[CALayer layer];lid.frame=CGRectMake(i*10,40,20,10);
        lid.contents=(__bridge id)patch;CGImageRelease(patch);lid.magnificationFilter=kCAFilterNearest;
        [self.lids addSublayer:lid];
    }
    [self.frontSkin addSublayer:self.lids];
    [CATransaction commit];
    [self life:self.moving && !self.acting];
}
- (void)life:(BOOL)active {
    NSUInteger ticket=++self.visitTicket;
    [self companion:NO];
    [self.lids removeAllAnimations];
    if(!active)return;
    DLCycle(self.lids,@"opacity",@[@0,@.26,@.265,@.28,@.285,@.77,@.775,@.79,@.795,@1],
        @[@0,@0,@1,@1,@0,@0,@1,@1,@0,@0],7.4);
    if(self.tracking || self.acting)return;
    DLCycle(self.bones[0],@"transform.rotation.y",@[@0,@.13,@.35,@.57,@.81,@1],
        @[@0,@.52,@.12,@(-.26),@.09,@0],13);
    DLCycle(self.bones[0],@"transform.rotation.x",nil,@[@0,@.12,@0,@(-.13),@0],11);
    __weak DragonLobbyAvatar *owner=self;
    int64_t delay=(30+arc4random_uniform(31))*NSEC_PER_SEC;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,delay),dispatch_get_main_queue(),^{
        if(!owner.moving || owner.acting || owner.tracking || owner.visitTicket!=ticket)return;
        [owner companion:YES];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(DLWolfLoop*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            if(owner.moving && !owner.acting && owner.visitTicket==ticket)[owner life:YES];
        });
    });
}
- (void)companion:(BOOL)active {
    for(CALayer *layer in @[self.bones[0],self.bones[2],self.bones[6],self.wolf.body])
        for(NSString *key in layer.animationKeys)if([key hasPrefix:@"life."])[layer removeAnimationForKey:key];
    CFTimeInterval start=CACurrentMediaTime();
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.wolf.body.hidden=self.wolfShade.hidden=!active;
    [CATransaction commit];
    [self.wolf animate:active at:start];
    if(!active)return;
    DLCycleAt(self.wolf.body,@"position.x",DLWolfTravelTimes(),
        DLWolfTravelValues(self.root.transform.m11),DLWolfLoop,start);
    // Match the two glances in the approved clip, keeping the current skin.
    NSArray *t=@[@0,@.034,@.095,@.213,@.32,@.63,@.70,@.84,@.96,@1];
    if(!self.tracking){
        DLCycleAt(self.bones[0],@"transform.rotation.y",t,@[@0,@0,@(-.46),@(-.46),@0,@0,@(-.44),@(-.44),@0,@0],DLWolfLoop,start);
        DLCycleAt(self.bones[0],@"transform.rotation.x",t,@[@0,@0,@(-.32),@(-.32),@0,@0,@(-.30),@(-.30),@0,@0],DLWolfLoop,start);
    }
    CAKeyframeAnimation *fade=[CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    fade.keyTimes=@[@0,@.03,@.968,@1];fade.values=@[@0,@1,@1,@0];
    fade.duration=DLWolfLoop;fade.beginTime=[self.wolf.body convertTime:start fromLayer:nil];
    fade.fillMode=kCAFillModeBoth;fade.removedOnCompletion=NO;
    [self.wolf.body addAnimation:fade forKey:@"life.fade"];
}
- (void)track:(CALayer *)joint path:(NSString *)path frames:(NSArray *)frames idle:(BOOL)idle {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:path];
    a.values=frames;a.duration=idle?3.8:1.65;
    a.calculationMode=kCAAnimationCubic;
    a.additive=YES;
    if(idle)a.repeatCount=HUGE_VALF;
    NSString *key=[(idle?@"rest.":@"act.") stringByAppendingString:path];
    [joint addAnimation:a forKey:key];
}
- (void)lookAt:(CGPoint)point tracking:(BOOL)tracking {
    if(!self.moving)return;
    if(self.tracking!=tracking){
        self.tracking=tracking;
        if(!self.acting)[self life:YES];
    }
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
    _moving=moving;
    self.tracking=NO;self.acting=NO;self.gestureTicket++;
    [self life:moving];
    if(!moving){
        [CATransaction begin];[CATransaction setDisableActions:YES];
        self.gaze.transform=CATransform3DIdentity;[self.shadow removeAllAnimations];
        for(CALayer *joint in self.bones)[joint removeAllAnimations];
        [CATransaction commit];
        return;
    }
    // Breathe from the waist. The feet and their contact shadow stay planted.
    [self track:self.waist path:@"transform.scale.y" frames:@[@0,@.012,@.022,@.018,@.006,@0,@0] idle:YES];
    [self track:self.waist path:@"transform.rotation.y" frames:@[@0,@.028,@0,@(-.024),@0] idle:YES];
    [self track:self.bones[0] path:@"transform.rotation.x" frames:@[@0,@.009,@.041,@.024,@(-.008),@0] idle:YES];
    [self track:self.bones[0] path:@"transform.rotation.y" frames:@[@0,@.065,@.073,@0,@(-.03),@0] idle:YES];
    [self track:self.bones[2] path:@"transform.rotation.z" frames:@[@.034,@.049,@.082,@.05,@.034] idle:YES];
    [self track:self.bones[3] path:@"transform.rotation.z" frames:@[@(-.034),@(-.046),@(-.074),@(-.049),@(-.034)] idle:YES];
    for(int i=6;i<8;i++)
        [self track:self.bones[i] path:@"transform.rotation.x" frames:@[@.075,@.10,@.14,@.115,@.075] idle:YES];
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
    [layer addAnimation:anim forKey:[@"act." stringByAppendingString:path]];
}
- (void)performEmote:(NSInteger)kind {
    if(UIAccessibilityIsReduceMotionEnabled())return;
    self.acting=YES;[self life:NO];
    NSUInteger ticket=++self.gestureTicket;
    __weak DragonLobbyAvatar *owner=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)((kind==3?5.05:1.72)*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if(ticket==owner.gestureTicket){owner.acting=NO;if(owner.moving)[owner life:YES];}
    });
    for(CALayer *part in self.bones)
        for(NSString *key in part.animationKeys)if([key hasPrefix:@"act."])[part removeAnimationForKey:key];
    [self.shadow removeAllAnimations];
    NSArray *b=self.bones;
    if(kind==3){
        NSArray *ticks=@[@0,@25,@70,@90,@100];
        [self clip:b[0] path:@"transform.rotation.y" ticks:ticks values:@[@0,@.698,@(-.698),@0,@0]];
        for(CALayer *joint in @[self.waist,b[4],b[5]])
            [self clip:joint path:@"transform.rotation.y" ticks:ticks values:@[@0,@(-.349),@.349,@0,@0]];
    }else if(kind==4){
        NSArray *ticks=@[@0,@15,@25,@35,@40];
        [self clip:self.lift path:@"transform.translation.y" ticks:ticks values:@[@0,@1,@(-28),@0,@0]];
        [self clip:self.shadow path:@"transform.scale.x" ticks:ticks values:@[@0,@0,@(-.32),@0,@0]];
        for(int i=2;i<=3;i++){
            [self clip:b[i] path:@"transform.rotation.x" ticks:ticks values:@[@0,@0,@2.793,@0,@0]];
            [self clip:b[i+2] path:@"transform.rotation.x" ticks:@[@0,@10,@15,@25,@40] values:@[@0,@(-.262),@(-.131),@0,@0]];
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
}
@end
