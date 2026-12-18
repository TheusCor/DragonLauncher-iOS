#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// Original block character. Each limb rotates around its own joint.
// Core Animation only runs during an emote, with no display link.
@interface DragonLobbyAvatar : UIView
@property(nonatomic,strong) UIView *torso,*rig,*arm,*other,*head,*foot,*leg;
- (void)applySkin:(UIImage *)skin;
- (void)performEmote:(NSInteger)kind;
@end
@implementation DragonLobbyAvatar
- (UIView *)block:(CGRect)frame color:(NSUInteger)rgb in:(UIView *)parent {
    UIView *part=[[UIView alloc] initWithFrame:frame];
    part.backgroundColor=[UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255. alpha:1];
    [parent addSubview:part];
    return part;
}
- (UIView *)joint:(CGRect)r color:(NSUInteger)c {
    UIView *v=[self block:r color:c in:self.rig];
    v.layer.anchorPoint=CGPointMake(.5,.15);
    v.frame=r;
    UIView *edge=[self block:CGRectMake(r.size.width-5,0,5,r.size.height) color:0 in:v];
    edge.alpha=.32;
    return v;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=NO;
    self.rig=[[UIView alloc] initWithFrame:CGRectMake(0,0,144,232)];
    [self addSubview:self.rig];
    UIView *shade=[self block:CGRectMake(15,217,114,13) color:0 in:self.rig];
    shade.layer.cornerRadius=6;shade.alpha=.36;
    self.leg=[self joint:CGRectMake(41,136,30,86) color:0x272737];
    self.foot=[self joint:CGRectMake(73,136,30,86) color:0x323344];
    for(UIView *v in @[self.leg,self.foot]){
        [self block:CGRectMake(0,60,30,22) color:0x131522 in:v];
        [self block:CGRectMake(0,79,30,5) color:0xb52030 in:v];
    }
    self.arm=[self joint:CGRectMake(10,62,30,84) color:0x252432];
    self.other=[self joint:CGRectMake(104,62,30,84) color:0x292939];
    for(UIView *v in @[self.arm,self.other]){
        [self block:CGRectMake(0,0,30,21) color:0xab1223 in:v];
        [self block:CGRectMake(0,51,30,8) color:0xed2334 in:v];
        [self block:CGRectMake(0,73,30,11) color:0x15151e in:v];
    }
    UIView *torso=[self joint:CGRectMake(40,60,64,86) color:0x171823];
    self.torso=torso;
    UIImageView *mark=[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"DefaultProfile"]];
    mark.frame=CGRectMake(8,13,46,46);[torso addSubview:mark];
    [self block:CGRectMake(0,70,64,9) color:0xa91824 in:torso];
    self.head=[self joint:CGRectMake(37,1,70,68) color:0x262634];
    [self block:CGRectMake(5,8,55,54) color:0x10111a in:self.head];
    [self block:CGRectMake(6,25,52,17) color:0xc58564 in:self.head];
    for(int x=13;x<49;x+=25){
        [self block:CGRectMake(x,29,12,8) color:0xffeddb in:self.head];
        [self block:CGRectMake(x+3,29,6,8) color:0x2e1721 in:self.head];
    }
    [self block:CGRectMake(0,14,65,8) color:0xce1329 in:self.head];
    [self block:CGRectMake(22,14,12,15) color:0x15151e in:self.head];
    [self block:CGRectMake(6,43,52,6) color:0x92212a in:self.head];
    return self;
}
// Front UVs in classic 64-pixel format. Legacy arms and legs are mirrored.
- (void)applySkin:(UIImage *)skin {
    NSArray<UIView *> *parts=@[self.head,self.torso,self.arm,self.other,self.leg,self.foot];
    CGRect base[]={{8,8,8,8},{20,20,8,12},{44,20,4,12},{36,52,4,12},{4,20,4,12},{20,52,4,12}};
    CGRect outer[]={{40,8,8,8},{20,36,8,12},{44,36,4,12},{52,52,4,12},{4,36,4,12},{4,52,4,12}};
    BOOL legacy=skin && CGImageGetHeight(skin.CGImage)==32;
    for(int i=0;i<6;i++){
        UIView *part=parts[i];
        [[part viewWithTag:19043] removeFromSuperview];
        for(UIView *detail in part.subviews)detail.hidden=(skin!=nil);
        if(!skin)continue;
        BOOL mirror=legacy && (i==3||i==5);
        UIView *surface=[[UIView alloc] initWithFrame:part.bounds];
        surface.tag=19043;
        for(int layer=0;layer<2;layer++){
            if(layer && legacy && i!=0)break;
            CGRect uv=layer?outer[i]:base[mirror?i-1:i];
            CGImageRef crop=CGImageCreateWithImageInRect(skin.CGImage,uv);
            if(!crop)continue;
            CALayer *pixels=[CALayer layer];
            pixels.frame=surface.bounds;
            pixels.contents=(__bridge id)crop;
            pixels.magnificationFilter=kCAFilterNearest;
            [surface.layer addSublayer:pixels];
            CGImageRelease(crop);
        }
        if(mirror)surface.transform=CGAffineTransformMakeScale(-1,1);
        [part addSubview:surface];
    }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat scale=MIN(self.bounds.size.width/144,self.bounds.size.height/232);
    self.rig.center=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    self.rig.transform=CGAffineTransformMakeScale(scale,scale);
}
- (void)move:(UIView *)part values:(NSArray *)values {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
    a.values=values;a.duration=1.45;a.calculationMode=kCAAnimationCubic;
    [part.layer addAnimation:a forKey:@"gesture"];
}
- (void)performEmote:(NSInteger)kind {
    for(UIView *part in @[self.arm,self.other,self.head,self.leg,self.foot])[part.layer removeAnimationForKey:@"gesture"];
    if(UIAccessibilityIsReduceMotionEnabled())return;
    if(kind==0){
        [self move:self.arm values:@[@0,@2.4,@1.8,@2.55,@1.8,@2.45,@0]];
        [self move:self.head values:@[@0,@(-.14),@(-.14),@0]];
    }else if(kind==1){
        [self move:self.arm values:@[@0,@2.35,@2.35,@2.35,@0]];
        [self move:self.other values:@[@0,@(-2.35),@(-2.35),@(-2.35),@0]];
        [self move:self.foot values:@[@0,@(-.42),@0,@(-.42),@0]];
    }else{
        [self move:self.head values:@[@0,@.25,@(-.25),@.25,@(-.25),@0]];
        [self move:self.arm values:@[@0,@1.6,@.2,@1.6,@.2,@0]];
        [self move:self.other values:@[@0,@(-.2),@(-1.6),@(-.2),@(-1.6),@0]];
        [self move:self.leg values:@[@0,@.4,@0,@.4,@0,@0]];
        [self move:self.foot values:@[@0,@0,@(-.4),@0,@(-.4),@0]];
    }
}
@end
