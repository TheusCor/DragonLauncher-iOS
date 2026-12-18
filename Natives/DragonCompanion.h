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
static void DLCycleAt(CALayer *joint,NSString *path,NSArray *times,NSArray *values,double duration,CFTimeInterval start) {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:path];
    a.values=values;a.keyTimes=times;a.duration=duration;a.additive=YES;
    a.repeatCount=HUGE_VALF;
    a.calculationMode=kCAAnimationLinear;
    if(start>0)a.beginTime=[joint convertTime:start fromLayer:nil];
    [joint addAnimation:a forKey:[@"life." stringByAppendingString:path]];
}
static void DLCycle(CALayer *joint,NSString *path,NSArray *times,NSArray *values,double duration) {
    DLCycleAt(joint,path,times,values,duration,0);
}
static const double DLWolfLoop=18,DLWolfTravel=44;
static NSArray *DLWolfTravelTimes(void) {return @[@0,@.21,@.33,@.60,@.72,@1];}
static NSArray *DLWolfTravelValues(double scale) {
    return @[@0,@0,@(DLWolfTravel*scale),@(DLWolfTravel*scale),@0,@0];
}
// In each half-step one diagonal pair is fixed to the ground. Subtract
// root travel from that pair's foot position before sending frames to CA.
static void DLWolfFoot(int pair,int step,double u,double *z,double *y) {
    const double targets[]={.375,.625,1,1};
    int last=(step&1)==pair?step-2:step-1;
    double foot=last<0?0:targets[last];
    *y=0;
    if((step&1)==pair){
        double ease=u*u*(3-2*u);
        foot+=(targets[step]-foot)*ease;
        *y=-8*sin(M_PI*u);
    }
    *z=(foot-(step+u)*.25)*DLWolfTravel;
}
@interface DLWolf : NSObject
@property(nonatomic,strong) CATransformLayer *body,*fur,*head,*tail;
@property(nonatomic,strong) NSMutableArray<CATransformLayer *> *legs;
- (void)animate:(BOOL)active at:(CFTimeInterval)start;
@end
@implementation DLWolf
- (instancetype)init {
    if(!(self=[super init]))return nil;
    _body=[CATransformLayer layer];_legs=[NSMutableArray array];
    CATransformLayer *fur=_fur=DLJoint(_body,0,0,0);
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
- (void)animate:(BOOL)active at:(CFTimeInterval)start {
    for(CALayer *p in [self.legs arrayByAddingObjectsFromArray:@[self.body,self.fur,self.head,self.tail]])[p removeAllAnimations];
    if(!active)return;
    DLCycleAt(self.body,@"transform.translation.x",DLWolfTravelTimes(),DLWolfTravelValues(1),DLWolfLoop,start);
    // Local +Z is the muzzle. Turn on the spot before advancing either way.
    DLCycleAt(self.fur,@"transform.rotation.y",@[@0,@.16,@.21,@.33,@.40,@.56,@.60,@.72,@.79,@1],
        @[@0,@0,@(M_PI_2-.97),@(M_PI_2-.97),@0,@0,@(-M_PI_2-.97),@(-M_PI_2-.97),@0,@0],DLWolfLoop,start);
    DLCycleAt(self.head,@"transform.rotation.x",@[@0,@.21,@.33,@.39,@.43,@.48,@.53,@.59,@.72,@1],
        @[@0,@0,@0,@.43,@.22,@.39,@.22,@0,@0,@0],DLWolfLoop,start);
    DLCycleAt(self.head,@"transform.rotation.y",@[@0,@.16,@.21,@.33,@.40,@.56,@.60,@.72,@.79,@1],
        @[@0,@0,@.54,@.54,@.62,@.62,@.54,@.54,@0,@0],DLWolfLoop,start);
    DLCycle(self.tail,@"transform.rotation.y",nil,@[@0,@.53,@0,@(-.53),@0],.78);
    for(int i=0;i<4;i++){
        int pair=(i==1 || i==2);
        NSMutableArray *times=[NSMutableArray arrayWithObject:@0];
        NSMutableArray *z=[NSMutableArray arrayWithObject:@0],*y=[NSMutableArray arrayWithObject:@0];
        for(int leg=0;leg<2;leg++){
            double begin=leg?.60:.21,end=leg?.72:.33;
            [times addObject:@(begin)];[z addObject:@0];[y addObject:@0];
            for(int step=0;step<4;step++)for(int sample=1;sample<=8;sample++){
                double u=sample/8.,fore,aheight;
                DLWolfFoot(pair,step,u,&fore,&aheight);
                [times addObject:@(step==3 && sample==8?end:begin+(end-begin)*(step+u)/4)];
                [z addObject:@(fore)];[y addObject:@(aheight)];
            }
        }
        [times addObject:@1];[z addObject:@0];[y addObject:@0];
        DLCycleAt(self.legs[i],@"transform.translation.z",times,z,DLWolfLoop,start);
        DLCycleAt(self.legs[i],@"transform.translation.y",times,y,DLWolfLoop,start);
    }
}
@end
