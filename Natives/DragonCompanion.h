#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// Same ten-point voxel scale and floor as the avatar. No display link.
static CATransformLayer *DLJoint(CALayer *parent,CGFloat x,CGFloat y,CGFloat z) {
    CATransformLayer *node=[CATransformLayer layer];
    node.position=CGPointMake(x,y);node.zPosition=z;[parent addSublayer:node];
    return node;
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
// Baked planes and sparse transforms from the approved rig. No GLB parser at runtime.
typedef struct {
    int joint;
    CGFloat u,v,du,dv,w,h,x,y,z,rx,ry,rz,dx,dy,dz,nx,ny,nz;
} DLWolfPlane;
#include "DragonWolf.inc"
static const double DLWolfLoop=18;
static double DLWolfTime(double frame) {
    // Preserve the entrance at 30 fps, then extend the idle to the visit duration.
    return frame<=90 ? frame/30 : 3+(frame-90)/18;
}
static double DLWolfDistance(double t) {
    double q=fmin(2.18,fmax(0,t-.14));
    return 32*(q<1.62?q:1.9-(2.18-q)*(2.18-q)/1.12);
}
static NSArray *DLWolfTravelTimes(void) {
    NSMutableArray *times=[NSMutableArray array];
    for(int i=0;i<=72;i++)[times addObject:@(i/(30*DLWolfLoop))];
    [times addObject:@1];return times;
}
static NSArray *DLWolfTravelValues(double scale) {
    NSMutableArray *values=[NSMutableArray array];
    for(int i=0;i<=72;i++)[values addObject:@(8*scale*DLWolfDistance(i/30.))];
    [values addObject:values.lastObject];return values;
}
@interface DLWolf : NSObject
@property(nonatomic,strong) CALayer *body;
@property(nonatomic,strong) CATransformLayer *rig;
@property(nonatomic,strong) NSMutableArray<CATransformLayer *> *parts;
- (void)animate:(BOOL)active at:(CFTimeInterval)start;
@end
@implementation DLWolf
- (instancetype)init {
    if(!(self=[super init]))return nil;
    _body=[CALayer layer];
    _rig=DLJoint(_body,0,0,0);
    _rig.transform=CATransform3DRotate(CATransform3DMakeScale(8,8,8),-.112,1,0,0);
    return self;
}
- (void)prepareRig {
    if(self.parts)return;
    UIImage *atlas=[UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:DLWolfPNG options:0]];
    self.parts=[NSMutableArray array];
    for(size_t i=0;i<sizeof(DLWolfTracks)/sizeof(*DLWolfTracks);i++)
        [self.parts addObject:DLJoint(self.rig,0,0,0)];
    for(size_t i=0;i<sizeof(DLWolfPlanes)/sizeof(*DLWolfPlanes);i++){
        DLWolfPlane p=DLWolfPlanes[i];
        CGImageRef tile=CGImageCreateWithImageInRect(atlas.CGImage,CGRectMake(p.u,p.v,p.du,p.dv));
        if(!tile)continue;
        CALayer *face=[CALayer layer];
        face.bounds=CGRectMake(0,0,p.w,p.h);
        face.doubleSided=NO;face.edgeAntialiasingMask=0;
        face.magnificationFilter=kCAFilterNearest;
        face.contents=(__bridge id)tile;CGImageRelease(tile);
        face.transform=(CATransform3D){p.rx,p.ry,p.rz,0,p.dx,p.dy,p.dz,0,p.nx,p.ny,p.nz,0,p.x,p.y,p.z,1};
        [self.parts[p.joint] addSublayer:face];
    }
}
- (void)animate:(BOOL)active at:(CFTimeInterval)start {
    for(CALayer *part in self.parts)[part removeAnimationForKey:@"pose"];
    [self.body removeAllAnimations];
    if(!active)return;
    [self prepareRig];
    for(NSUInteger i=0;i<self.parts.count;i++){
        NSData *data=[[NSData alloc] initWithBase64EncodedString:DLWolfTracks[i] options:0];
        NSMutableArray *times=[NSMutableArray array],*poses=[NSMutableArray array];
        for(NSUInteger pos=0;pos+26<=data.length;pos+=26){
            int16_t key[13];[data getBytes:key range:NSMakeRange(pos,sizeof key)];
            [times addObject:@(DLWolfTime(key[0])/DLWolfLoop)];
            CATransform3D m=CATransform3DIdentity;
            CGFloat matrix[4][4]={{0}};matrix[3][3]=1;
            for(int col=0;col<4;col++)for(int row=0;row<3;row++)
                matrix[col][row]=key[1+4*row+col]/1024.;
            memcpy(&m,matrix,sizeof m);
            [poses addObject:[NSValue valueWithCATransform3D:m]];
        }
        CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"transform"];
        a.values=poses;a.keyTimes=times;a.duration=DLWolfLoop;
        a.beginTime=[self.parts[i] convertTime:start fromLayer:nil];
        a.fillMode=kCAFillModeBoth;a.removedOnCompletion=NO;
        [self.parts[i] addAnimation:a forKey:@"pose"];
    }
}
@end
