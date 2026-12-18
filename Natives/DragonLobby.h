#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

typedef struct { CGFloat x,pivot,offset,w,h,d; } DragonBone;
static const DragonBone DragonBones[]={
#include "DragonRig.inc"
};

@interface DragonLobbyAvatar : UIView
@property(nonatomic,strong) CATransformLayer *root;
@property(nonatomic,strong) NSArray<CATransformLayer *> *bones;
@property(nonatomic,strong) CALayer *shadow;
@property(nonatomic) BOOL moving;
- (void)applySkin:(UIImage *)skin;
- (void)performEmote:(NSInteger)kind;
@end

@implementation DragonLobbyAvatar
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=NO;
    _shadow=[CALayer layer];_shadow.backgroundColor=[UIColor colorWithWhite:0 alpha:.34].CGColor;
    [self.layer addSublayer:_shadow];
    _root=[CATransformLayer layer];[self.layer addSublayer:_root];
    NSMutableArray *parts=[NSMutableArray array];
    for(int i=0;i<6;i++){
        CATransformLayer *joint=[CATransformLayer layer];
        joint.position=CGPointMake(DragonBones[i].x*10,(DragonBones[i].pivot-16)*10);
        [_root addSublayer:joint];[parts addObject:joint];
    }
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
    [CATransaction commit];
}
// UV origin is the front face. Each plane is individually backface culled.
- (void)box:(DragonBone)b on:(CATransformLayer *)joint image:(CGImageRef)image
         uv:(CGRect)uv mirror:(BOOL)mirror inflate:(CGFloat)inflate {
    CGFloat u=uv.origin.x,v=uv.origin.y,d=b.d,w=b.w,h=b.h;
    CGRect rects[]={uv,{u+w+d,v,w,h},{u-d,v,d,h},{u+w,v,d,h},{u,v-d,w,d},{u+w,v-d,w,d}};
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
        face.bounds=CGRectMake(0,0,f[3],f[4]);
        face.position=CGPointMake(f[0],b.offset*10+f[1]);
        CATransform3D t=CATransform3DMakeTranslation(0,0,f[2]);
        t=CATransform3DRotate(t,f[5],1,0,0);
        face.transform=CATransform3DRotate(t,f[6],0,1,0);
        face.magnificationFilter=kCAFilterNearest;
        face.contents=(__bridge id)pixels;
        CGImageRelease(pixels);
        if(mirror){
            CALayer *flipped=[CALayer layer];
            flipped.frame=face.bounds;flipped.contents=face.contents;face.contents=nil;
            flipped.magnificationFilter=kCAFilterNearest;
            flipped.transform=CATransform3DMakeScale(-1,1,1);[face addSublayer:flipped];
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
    CGRect base[]={{8,8,8,8},{20,20,8,12},{44,20,4,12},{36,52,4,12},{4,20,4,12},{20,52,4,12}};
    CGRect outer[]={{40,8,8,8},{20,36,8,12},{44,36,4,12},{52,52,4,12},{4,36,4,12},{4,52,4,12}};
    BOOL legacy=skin && CGImageGetHeight(skin.CGImage)==32;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for(int i=0;i<6;i++){
        CATransformLayer *joint=self.bones[i];joint.sublayers=nil;
        BOOL mirror=legacy && (i==3||i==5);
        [self box:DragonBones[i] on:joint image:skin.CGImage uv:base[mirror?i-1:i] mirror:mirror inflate:0];
        if(!legacy||i==0)
            [self box:DragonBones[i] on:joint image:skin.CGImage uv:outer[i] mirror:NO inflate:i?5:10];
    }
    [CATransaction commit];
}
- (void)animate:(int)i axis:(NSString *)axis values:(NSArray *)values idle:(BOOL)idle {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:[@"transform.rotation." stringByAppendingString:axis]];
    a.values=values;a.duration=idle?3.5:1.5;a.calculationMode=kCAAnimationCubic;
    a.additive=YES;
    if(idle)a.repeatCount=HUGE_VALF;
    [self.bones[i] addAnimation:a forKey:idle?@"idle":@"gesture"];
}
- (void)setMoving:(BOOL)moving {
    if(_moving==moving)return;
    _moving=moving;
    if(!moving){
        for(CALayer *joint in self.bones)[joint removeAllAnimations];
        return;
    }
    [self animate:0 axis:@"y" values:@[@0,@.18,@.13,@0,@(-.09),@0] idle:YES];
    [self animate:2 axis:@"x" values:@[@0,@.07,@0,@(-.07),@0] idle:YES];
    [self animate:3 axis:@"x" values:@[@0,@(-.07),@0,@.07,@0] idle:YES];
}
- (void)performEmote:(NSInteger)kind {
    if(UIAccessibilityIsReduceMotionEnabled()||!self.moving)return;
    for(CALayer *part in self.bones)[part removeAnimationForKey:@"gesture"];
    if(kind==0){
        [self animate:2 axis:@"z" values:@[@0,@2.4,@1.8,@2.55,@1.8,@2.45,@0] idle:NO];
        [self animate:0 axis:@"z" values:@[@0,@(-.14),@(-.14),@0] idle:NO];
    }else if(kind==1){
        [self animate:2 axis:@"z" values:@[@0,@2.3,@2.3,@0] idle:NO];
        [self animate:3 axis:@"z" values:@[@0,@(-2.3),@(-2.3),@0] idle:NO];
        [self animate:5 axis:@"x" values:@[@0,@.58,@0,@.58,@0] idle:NO];
    }else{
        [self animate:0 axis:@"z" values:@[@0,@.21,@(-.21),@.21,@(-.21),@0] idle:NO];
        [self animate:2 axis:@"z" values:@[@0,@1.6,@.2,@1.6,@.2,@0] idle:NO];
        [self animate:3 axis:@"z" values:@[@0,@(-.2),@(-1.6),@(-.2),@(-1.6),@0] idle:NO];
        [self animate:4 axis:@"x" values:@[@0,@.4,@(-.4),@.4,@(-.4),@0] idle:NO];
        [self animate:5 axis:@"x" values:@[@0,@(-.4),@.4,@(-.4),@.4,@0] idle:NO];
    }
}
@end
