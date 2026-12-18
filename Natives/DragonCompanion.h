#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// Same ten-point voxel scale and floor as the avatar. No display link.
static CATransformLayer *DLJoint(CALayer *parent,CGFloat x,CGFloat y,CGFloat z) {
    CATransformLayer *node=[CATransformLayer layer];
    node.position=CGPointMake(x,y);node.zPosition=z;[parent addSublayer:node];
    return node;
}
static void DLCube(CALayer *parent,CGFloat x,CGFloat y,CGFloat z,CGFloat w,CGFloat h,CGFloat d,int rgb) {
    CGFloat sides[][7]={{0,0,d/2,w,h,0,.93},{0,0,-d/2,w,h,M_PI,.72},
        {w/2,0,0,d,h,M_PI_2,.77},{-w/2,0,0,d,h,-M_PI_2,.82},
        {0,-h/2,0,w,d,M_PI_2,1},{0,h/2,0,w,d,-M_PI_2,.59}};
    for(int i=0;i<6;i++){
        CGFloat *s=sides[i],v=s[6]/255.;
        CALayer *p=[CALayer layer];p.doubleSided=NO;
        p.bounds=CGRectMake(0,0,s[3],s[4]);p.position=CGPointMake(x+s[0],y+s[1]);p.zPosition=z+s[2];
        p.transform=CATransform3DMakeRotation(s[5],i>=4,i<4,0);
        p.backgroundColor=[UIColor colorWithRed:(rgb>>16)*v green:((rgb>>8)&255)*v blue:(rgb&255)*v alpha:1].CGColor;
        [parent addSublayer:p];
    }
}
static void DLCycle(CALayer *joint,NSString *path,NSArray *times,NSArray *values,double duration) {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:path];
    a.values=values;a.keyTimes=times;a.duration=duration;a.additive=YES;
    a.repeatCount=HUGE_VALF;
    [joint addAnimation:a forKey:[@"life." stringByAppendingString:path]];
}
@interface DLWolf : NSObject
@property(nonatomic,strong) CATransformLayer *body,*head,*tail;
@property(nonatomic,strong) NSMutableArray<CATransformLayer *> *legs;
- (void)animate:(BOOL)active;
@end
@implementation DLWolf
- (instancetype)init {
    if(!(self=[super init]))return nil;
    _body=[CATransformLayer layer];_legs=[NSMutableArray array];
    CATransformLayer *fur=DLJoint(_body,0,0,0);
    fur.transform=CATransform3DMakeRotation(.97,0,1,0);
    DLCube(fur,0,-51,0,42,41,76,0xc2c5c4);
    DLCube(fur,0,-58,22,49,48,31,0xe3e4df);
    DLCube(fur,0,-69,37,50,13,15,0xd91f35);
    for(int i=0;i<4;i++){
        CATransformLayer *leg=DLJoint(fur,i%2?13:-13,-40,i<2?26:-26);
        DLCube(leg,0,17,0,14,34,15,0xc5c7ca);DLCube(leg,0,37,1,15,6,17,0xfff9ea);
        [_legs addObject:leg];
    }
    _tail=DLJoint(fur,0,-59,-34);_tail.transform=CATransform3DMakeRotation(-1.99,1,0,0);
    DLCube(_tail,0,20,0,15,40,16,0xb2b6bf);DLCube(_tail,0,46,0,15,12,16,0xfff9ed);
    _head=DLJoint(fur,0,-78,42);_head.transform=CATransform3DMakeRotation(-.54,0,1,0);
    DLCube(_head,0,-5,6,51,44,39,0xebede9);
    for(int i=-1;i<=1;i+=2){
        DLCube(_head,i*18,-33,3,13,19,12,0xa5a9b1);
        DLCube(_head,i*18,-34,10,7,11,2,0x65575b);
        DLCube(_head,i*14,-6,26,8,8,2,0x211e27);
    }
    DLCube(_head,0,7,34,24,18,19,0xfffaee);
    DLCube(_head,0,1,45,13,8,5,0x252331);
    return self;
}
- (void)animate:(BOOL)active {
    for(CALayer *p in [self.legs arrayByAddingObjectsFromArray:@[self.body,self.head,self.tail]])[p removeAllAnimations];
    if(!active)return;
    DLCycle(self.body,@"transform.translation.x",@[@0,@.21,@.33,@.60,@.72,@1],@[@0,@0,@44,@44,@0,@0],18);
    DLCycle(self.head,@"transform.rotation.x",@[@0,@.20,@.33,@.42,@.46,@.51,@.60,@.74,@1],
        @[@0,@0,@.43,@.22,@.39,@.22,@.43,@0,@0],18);
    DLCycle(self.head,@"transform.rotation.y",@[@0,@.22,@.33,@.61,@.75,@1],@[@0,@0,@.62,@.62,@0,@0],18);
    DLCycle(self.tail,@"transform.rotation.y",nil,@[@0,@.53,@0,@(-.53),@0],.78);
    for(int i=0;i<4;i++){
        CGFloat a=(i==1||i==2)?.39:-.39;
        DLCycle(self.legs[i],@"transform.rotation.x",@[@0,@.21,@.24,@.27,@.30,@.33,@.60,@.63,@.66,@.69,@.72,@1],
            @[@0,@0,@(a),@(-a),@(a),@0,@0,@(-a),@(a),@(-a),@0,@0],18);
    }
}
@end
