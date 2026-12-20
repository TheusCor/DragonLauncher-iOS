#pragma once
#import <UIKit/UIKit.h>
#import <SceneKit/SceneKit.h>
#include <stdlib.h>
#include "DragonFlight.h"
#include "DragonHomePacing.h"

typedef NS_ENUM(NSInteger, DLWQuality) { DLWEco, DLWBalanced, DLWHigh, DLWCool };
enum { DLWDay, DLWDusk, DLWNight, DLWDawn };
static UIColor *DLWRGB(uint32_t rgb) {
    return [UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255. alpha:1];
}
static UIColor *DLWMix(uint32_t a,uint32_t b,CGFloat f) {
    const CGFloat m=1-f;
    return [UIColor colorWithRed:((a>>16)*m+(b>>16)*f)/255.
        green:(((a>>8)&255)*m+((b>>8)&255)*f)/255.
        blue:((a&255)*m+(b&255)*f)/255. alpha:1];
}
// Single pixel tile shared by the terrain. Mipmaps keep the ridgeline quiet.
static UIImage *DLWTexture(void) {
    UIGraphicsImageRendererFormat *format=[UIGraphicsImageRendererFormat defaultFormat];
    format.scale=1;format.opaque=YES;
    UIGraphicsImageRenderer *bitmap=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(16,16) format:format];
    return [bitmap imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        for(int y=0;y<16;y++)for(int x=0;x<16;x++){
            CGContextSetGrayFillColor(ctx.CGContext,DLWGrain(x,y)/255.,1);
            CGContextFillRect(ctx.CGContext,CGRectMake(x,y,1,1));
        }
    }];
}
// The opaque terrain borrows vertex alpha for a bending mask. Restore it
// before lighting. No time source other than the Home's pausable clock.
static NSString *const DLWCanopyShader=
    @"#pragma arguments\n"
     "float dlwSeconds;\n"
     "#pragma body\n"
     "float dlwTag = float(_geometry.color.a);\n"
     "_geometry.color.a = 1.0;\n"
     "float dlwX = _geometry.position.x;\n"
     "float dlwZ = _geometry.position.z;\n"
     "if (dlwTag < 0.01) {\n"
     "    float ripple = sin(dlwX*1.7 + dlwZ*2.1 - dlwSeconds*2.4);\n"
     "    float glint = max(0.0, ripple * sin(dlwX*0.63 - dlwZ*1.2 + dlwSeconds*1.5));\n"
     "    _geometry.color.r += 0.17*glint*glint;\n"
     "    _geometry.color.g *= 1.08 + 0.17*ripple;\n"
     "    _geometry.color.b *= 1.12 + 0.12*ripple;\n"
     "} else if (dlwTag < 1.0) {\n"
     "    float bend = 1.0 - dlwTag;\n"
     "    float phase = dlwX*0.23 + dlwZ*0.096 - dlwSeconds*1.84;\n"
     "    float gust = 0.68 + 0.32*sin(phase*0.39 + dlwZ*0.13);\n"
     "    float flutter = sin(phase*2.6 + _geometry.position.y*0.91);\n"
     "    float swing = (0.05 + 0.13*sin(phase) + 0.075*flutter)*gust*bend;\n"
     "    _geometry.position.x += swing;\n"
     "    _geometry.position.z += swing*0.34 + bend*0.045*cos(phase*1.6);\n"
     "    _geometry.position.y -= swing*swing*0.19;\n"
     "    _geometry.color.r *= 1.05 + bend*(0.32 + 0.16*flutter);\n"
     "    _geometry.color.g *= 1.0 + bend*(0.18 + 0.12*flutter);\n"
     "} else {\n"
     "    float rim = max(0.0, float(_geometry.normal.y));\n"
     "    _geometry.color.r *= 0.97 + 0.13*rim;\n"
     "    _geometry.color.b *= 1.12 - 0.12*rim;\n"
     "}\n";
static SCNGeometry *DLWGeometry(const DLWMesh *mesh,SCNMaterial *material) {
    const NSUInteger count=mesh->count;
    if(mesh->overflow || !count || count>UINT16_MAX)return nil;
    NSMutableData *vertices=[NSMutableData dataWithBytes:mesh->v length:count*sizeof(DLWVertex)];
    // Vertex colors feed the linear lighting pass. The palette is authored in display RGB.
    DLWVertex *v=vertices.mutableBytes;
    for(NSUInteger i=0;i<count;i++){
        v[i].a=v[i].flex<0?0:1-v[i].flex;
        v[i].r*=v[i].r;v[i].g*=v[i].g;v[i].b*=v[i].b;
    }
    NSMutableData *indices=[NSMutableData dataWithLength:count/4*6*sizeof(uint16_t)];
    uint16_t *idx=indices.mutableBytes;
    for(NSUInteger i=0;i<count;i+=4) {
        *idx++=(uint16_t)i;*idx++=(uint16_t)(i+1);*idx++=(uint16_t)(i+2);
        *idx++=(uint16_t)i;*idx++=(uint16_t)(i+2);*idx++=(uint16_t)(i+3);
    }
    SCNGeometrySource *(^source)(SCNGeometrySourceSemantic,NSUInteger,NSInteger)=
    ^SCNGeometrySource *(SCNGeometrySourceSemantic semantic,NSUInteger offset,NSInteger components) {
        return [SCNGeometrySource geometrySourceWithData:vertices semantic:semantic vectorCount:count
            floatComponents:YES componentsPerVector:components bytesPerComponent:sizeof(float)
            dataOffset:offset dataStride:sizeof(DLWVertex)];
    };
    SCNGeometryElement *element=[SCNGeometryElement geometryElementWithData:indices
        primitiveType:SCNGeometryPrimitiveTypeTriangles primitiveCount:count/2 bytesPerIndex:sizeof(uint16_t)];
    SCNGeometry *geometry=[SCNGeometry geometryWithSources:@[source(SCNGeometrySourceSemanticVertex,offsetof(DLWVertex,x),3),
        source(SCNGeometrySourceSemanticNormal,offsetof(DLWVertex,nx),3),
        source(SCNGeometrySourceSemanticTexcoord,offsetof(DLWVertex,u),2),
        source(SCNGeometrySourceSemanticColor,offsetof(DLWVertex,r),4)] elements:@[element]];
    geometry.firstMaterial=material;
    return geometry;
}

// The run loop retains its target. Keep the route back to the Home weak.
@class DragonLivingWorld;
@interface DLWDisplayClock : NSObject
@property(nonatomic,weak) DragonLivingWorld *world;
@property(nonatomic,strong) CADisplayLink *link;
@property(nonatomic,readonly) BOOL valid;
- (void)invalidate;
- (void)tick:(CADisplayLink *)link;
@end

@interface DragonLivingWorld : UIView {
    float _riseScale[DLWAcross*DLWDepth];
}
@property(nonatomic,copy) NSData *treeAnchors;
@property(nonatomic,strong) SCNView *renderer;
@property(nonatomic,strong) SCNNode *cameraNode,*sunNode,*ambientNode;
@property(nonatomic,strong) NSArray<SCNNode *> *chunks,*clouds;
@property(nonatomic,strong) NSArray<SCNNode *> *drake;
@property(nonatomic,strong) SCNMaterial *terrain;
@property(nonatomic) CGFloat lastBreath;
@property(nonatomic) BOOL pendingRise;
@property(nonatomic,strong) CAGradientLayer *sky;
@property(nonatomic,strong) CALayer *sunDisc,*stars;
@property(nonatomic,strong) CAGradientLayer *glow;
@property(nonatomic,strong) NSArray<SCNNode *> *trees,*motes;
@property(nonatomic,strong) SCNNode *meadow;
@property(nonatomic) CGFloat contact,phase,night,flightStart;
@property(nonatomic) NSInteger localMinute;
@property(nonatomic,strong) DLWDisplayClock *clock;
@property(nonatomic) CGFloat elapsed,riseTime;
@property(nonatomic) CFTimeInterval lastTick;
@property(nonatomic) NSInteger quality;
@property(nonatomic) BOOL settling;
- (BOOL)available;
- (void)paintAtmosphere:(BOOL)transition;
- (void)applyFrame;
- (void)revealTerrain;
- (void)tapSky:(CGPoint)point;
- (void)syncMinute:(NSInteger)minute;
- (void)configureQuality:(NSInteger)quality;
- (void)setAnimating:(BOOL)animate settle:(BOOL)settle;
@end

@implementation DLWDisplayClock
- (BOOL)valid { return self.link!=nil; }
- (void)invalidate {
    CADisplayLink *link=self.link;
    self.link=nil;
    [link invalidate];
}
- (void)tick:(CADisplayLink *)link {
    if(link!=self.link)return;
    DragonLivingWorld *world=self.world;
    if(!world || world.clock!=self){[self invalidate];return;}
    if(!world.window || world.hidden){[world setAnimating:NO settle:NO];return;}
    double last=world.lastTick;
    double dt=DLWFrameDelta(&last,link.targetTimestamp,(int)link.preferredFramesPerSecond);
    world.lastTick=last;
    if(dt<=0)return;
    world.elapsed+=dt;
    if(world.settling)world.riseTime+=dt;
    [world applyFrame];
}
@end

@implementation DragonLivingWorld
- (BOOL)available { return self.renderer!=nil; }
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=NO; self.accessibilityElementsHidden=YES;
    self.clipsToBounds=YES; self.backgroundColor=DLWRGB(0x211b36);
    _quality=-1; _localMinute=-1; _contact=.87; _settling=YES; _pendingRise=YES;
    _sky=[CAGradientLayer layer];
    _sky.locations=@[@0,@.28,@.47,@1];
    [self.layer addSublayer:_sky];
    _stars=[CALayer layer];
    UIGraphicsImageRendererFormat *fmt=[UIGraphicsImageRendererFormat defaultFormat];fmt.scale=1;
    UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(640,120) format:fmt];
    UIImage *dots=[r imageWithActions:^(UIGraphicsImageRendererContext *context){
        for(int i=0;i<78;i++){
            CGFloat x=DLWHash(i,5)%640,y=DLWHash(7,i)%120,side=i%9?1:2;
            CGContextSetRGBFillColor(context.CGContext,.83,.96,1,.70-.004*y);
            CGContextFillRect(context.CGContext,CGRectMake(x,y,side,side));
        }
    }];
    _stars.contents=(__bridge id)dots.CGImage;[self.layer addSublayer:_stars];
    _glow=[CAGradientLayer layer];_glow.type=kCAGradientLayerRadial;
    _glow.startPoint=CGPointMake(.5,.5);_glow.endPoint=CGPointMake(1,1);
    _glow.locations=@[@0,@.46,@1];[self.layer addSublayer:_glow];
    _sunDisc=[CALayer layer];_sunDisc.shadowOpacity=.94;_sunDisc.shadowRadius=10;
    [self.layer addSublayer:_sunDisc];
    SCNView *view=[[SCNView alloc] initWithFrame:self.bounds
        options:@{SCNPreferredRenderingAPIKey:@(SCNRenderingAPIMetal)}];
    if(!view || view.renderingAPI!=SCNRenderingAPIMetal)return self;
    DLWMesh *mesh=calloc(1,sizeof(DLWMesh));
    if(!mesh)return self;
    view.opaque=NO;view.backgroundColor=UIColor.clearColor;
    view.allowsCameraControl=NO;view.autoenablesDefaultLighting=NO;
    view.rendersContinuously=NO;view.playing=NO;
    view.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [self addSubview:view];_renderer=view;

    SCNScene *scene=[SCNScene scene];
    scene.fogStartDistance=DLWFogStart;scene.fogEndDistance=DLWFogEnd;scene.fogDensityExponent=1.5;
    SCNMaterial *ground=[SCNMaterial material];
    ground.diffuse.contents=DLWTexture();
    ground.diffuse.wrapS=SCNWrapModeRepeat;ground.diffuse.wrapT=SCNWrapModeRepeat;
    ground.diffuse.magnificationFilter=SCNFilterModeNearest;
    ground.diffuse.minificationFilter=SCNFilterModeLinear;
    ground.diffuse.mipFilter=SCNFilterModeLinear;
    ground.lightingModelName=SCNLightingModelLambert;
    _terrain=ground;
    ground.shaderModifiers=@{SCNShaderModifierEntryPointGeometry:DLWCanopyShader};
    [ground setValue:@0.0f forKey:@"dlwSeconds"];
    SCNMaterial *plain=[SCNMaterial material];plain.diffuse.contents=UIColor.whiteColor;
    plain.lightingModelName=SCNLightingModelLambert;
    DLWHorizon(mesh);
    SCNNode *horizon=[SCNNode nodeWithGeometry:DLWGeometry(mesh,plain)];
    horizon.castsShadow=NO;
    [scene.rootNode addChildNode:horizon];
    DLWMap map;DLWPrepareMap(&map);
    NSMutableArray *trees=[NSMutableArray array];
    NSMutableData *anchors=[NSMutableData data];
    NSMutableArray *chunks=[NSMutableArray arrayWithCapacity:DLWAcross*DLWDepth];
    for(int row=0;row<DLWDepth;row++)for(int col=0;col<DLWAcross;col++) {
        DLWBuildTerrain(mesh,&map,row,col,false);
        SCNGeometry *geometry=DLWGeometry(mesh,ground);
        if(!geometry){free(mesh);_renderer=nil;return self;}
        SCNNode *chunk=[SCNNode nodeWithGeometry:geometry];
        [scene.rootNode addChildNode:chunk];[chunks addObject:chunk];
        // Pivot at the foot, in the same chunk that carries the tree upward.
        for(int j=0;j<DLWCell;j++)for(int i=0;i<DLWCell;i++){
            int x=col*DLWCell+i,z=row*DLWCell+j;
            if(!map.tree[z][x])continue;
            mesh->count=0;mesh->overflow=false;
            DLWTree(mesh,0,0,0,DLWHash(x+97,z-37));
            SCNNode *tree=[SCNNode nodeWithGeometry:DLWGeometry(mesh,ground)];
            tree.position=SCNVector3Make(x-DLWWidth*.5f+.5f,map.height[z][x],-z-.5f);
            SCNVector3 anchor=tree.position;
            [anchors appendBytes:&anchor length:sizeof(anchor)];
            [chunk addChildNode:tree];[trees addObject:tree];
        }
    }
    _trees=[trees copy];
    _treeAnchors=[anchors copy];
    _chunks=[chunks copy];
    NSMutableArray *clouds=[NSMutableArray array];
    for(int i=0;i<DLWCloudCount;i++){
        DLWCloud(mesh,i);
        SCNNode *cloud=[SCNNode nodeWithGeometry:DLWGeometry(mesh,plain)];cloud.castsShadow=NO;
        [scene.rootNode addChildNode:cloud];[clouds addObject:cloud];
    }
    _clouds=[clouds copy];
    _lastBreath=-10;
    NSMutableArray<SCNNode *> *parts=[NSMutableArray array];
    for(int i=0;i<DLWPartCount;i++){
        DLWPart(mesh,i);
        SCNNode *part=[SCNNode nodeWithGeometry:DLWGeometry(mesh,plain)];
        part.castsShadow=NO;
        SCNNode *parent=i==DLWBody?scene.rootNode:parts[DLWBody];
        if(i==DLWNearArm || i==DLWFarArm)part.position=SCNVector3Make(1,1.5,i==DLWNearArm?1:-1);
        if(i==DLWNearTip || i==DLWFarTip){
            parent=parts[i-2];
            part.position=SCNVector3Make(0,0,i==DLWNearTip?6:-6);
        }
        if(i>=DLWTail && i<=DLWTailTip){
            if(i>DLWTail)parent=parts[i-1];
            part.position=SCNVector3Make(i==DLWTail?-3.8:-3.4,0,0);
        }
        if(i==DLWFlame)part.position=SCNVector3Make(11.8,2.35,0);
        [parent addChildNode:part];[parts addObject:part];
    }
    _drake=[parts copy];
    DLWMeadow(mesh);
    _meadow=[SCNNode nodeWithGeometry:DLWGeometry(mesh,ground)];
    _meadow.castsShadow=NO;
    free(mesh);
    _cameraNode=[SCNNode node];_cameraNode.camera=[SCNCamera camera];
    _cameraNode.camera.fieldOfView=DLWFov;_cameraNode.camera.zNear=.75;_cameraNode.camera.zFar=196;
    [_cameraNode addChildNode:_meadow];
    [scene.rootNode addChildNode:_cameraNode];
    SCNBox *spark=[SCNBox boxWithWidth:.034 height:.034 length:.034 chamferRadius:0];
    SCNMaterial *light=[SCNMaterial material];
    light.diffuse.contents=DLWRGB(0xffe289);
    light.lightingModelName=SCNLightingModelConstant;spark.firstMaterial=light;
    NSMutableArray *motes=[NSMutableArray array];
    for(int i=0;i<12;i++){
        SCNNode *mote=[SCNNode nodeWithGeometry:spark];mote.castsShadow=NO;
        [_cameraNode addChildNode:mote];[motes addObject:mote];
    }
    _motes=[motes copy];
    _ambientNode=[SCNNode node];_ambientNode.light=[SCNLight light];_ambientNode.light.type=SCNLightTypeAmbient;
    _sunNode=[SCNNode node];_sunNode.light=[SCNLight light];_sunNode.light.type=SCNLightTypeDirectional;
    _sunNode.light.shadowMapSize=CGSizeMake(512,512);
    _sunNode.light.shadowRadius=1;
    _sunNode.light.orthographicScale=42;
    _sunNode.light.zFar=175;
    _sunNode.position=SCNVector3Make(-42,48,-62);
    _sunNode.light.shadowColor=[UIColor colorWithWhite:0 alpha:.35];
    [scene.rootNode addChildNode:_ambientNode];[scene.rootNode addChildNode:_sunNode];
    view.scene=scene;view.pointOfView=_cameraNode;
    [self configureQuality:DLWBalanced];
    [self applyFrame];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.sky.frame=self.bounds;
    self.stars.frame=CGRectMake(0,0,self.bounds.size.width,self.bounds.size.height*.39);
    CGFloat side=MAX(12,MIN(38,self.bounds.size.height*.068));
    self.sunDisc.bounds=CGRectMake(0,0,side,side);
    CGFloat diameter=self.bounds.size.height*.684;
    self.glow.bounds=CGRectMake(0,0,diameter,diameter);
    [CATransaction commit];
    [self paintAtmosphere:NO];
}
- (void)setContact:(CGFloat)contact {
    _contact=contact;
    [SCNTransaction begin];[SCNTransaction setAnimationDuration:0];
    self.meadow.position=SCNVector3Make(0,DLWFootPlane(contact),0);
    [SCNTransaction commit];
}
- (void)syncMinute:(NSInteger)minute {
    if(minute==self.localMinute)return;
    BOOL initial=self.localMinute<0;
    self.localMinute=minute;
    self.phase=DLWCivilPhase((int)minute);
    [self paintAtmosphere:!initial && !UIAccessibilityIsReduceMotionEnabled()];
}
- (void)paintAtmosphere:(BOOL)transition {
    if(!self.renderer || self.localMinute<0)return;
    CGFloat phase=self.phase;
    NSUInteger a=(NSUInteger)phase,b=(a+1)%4;
    CGFloat f=phase-a;f=f*f*(3-2*f);
    DLWLight first=DLWLighting[a],next=DLWLighting[b];
    CGFloat night=(a==DLWNight?1-f:b==DLWNight?f:0);
    UIColor *sun=DLWMix(first.sun,next.sun,f);
    [CATransaction begin];[CATransaction setDisableActions:!transition];
    [CATransaction setAnimationDuration:.48];
    UIColor *horizon=DLWMix(first.horizon,next.horizon,f);
    self.sky.colors=@[(id)DLWMix(first.sky,next.sky,f).CGColor,(id)DLWMix(first.mid,next.mid,f).CGColor,
        (id)horizon.CGColor,(id)horizon.CGColor];
    self.glow.colors=@[(id)[sun colorWithAlphaComponent:.91].CGColor,(id)[sun colorWithAlphaComponent:.26].CGColor,
        (id)[sun colorWithAlphaComponent:0].CGColor];
    self.stars.opacity=(float)night;self.night=night;
    self.sunDisc.backgroundColor=DLWMix(first.disc,next.disc,f).CGColor;
    self.sunDisc.shadowColor=sun.CGColor;
    self.glow.position=self.sunDisc.position=CGPointMake(self.bounds.size.width*DLWSunX,
        self.bounds.size.height*(first.altitude+(next.altitude-first.altitude)*f));
    [CATransaction commit];
    [SCNTransaction begin];[SCNTransaction setAnimationDuration:transition?.48:0];
    self.renderer.scene.fogColor=DLWMix(first.mist,next.mist,f);
    self.ambientNode.light.color=DLWMix(first.bounce,next.bounce,f);
    self.ambientNode.light.intensity=first.ambient+(next.ambient-first.ambient)*f;
    self.sunNode.light.color=sun;self.sunNode.light.intensity=first.direct+(next.direct-first.direct)*f;
    self.sunNode.eulerAngles=SCNVector3Make(-(first.elevation+(next.elevation-first.elevation)*f),-2.16,0);
    [SCNTransaction commit];
}
- (void)revealTerrain {
    if(!self.renderer)return;
    if(!self.clock.valid){self.pendingRise=YES;return;}
    self.pendingRise=NO;
    self.riseTime=0;self.lastTick=0;self.flightStart=self.elapsed;self.lastBreath=-10;
    self.settling=YES;[self applyFrame];
}
- (void)tapSky:(CGPoint)point {
    if(!self.clock.valid)return;
    SCNVector3 center=[self.renderer projectPoint:self.drake[DLWBody].position];
    if(!self.drake[DLWBody].hidden && hypot(point.x-center.x,point.y-center.y)<MAX(32,self.bounds.size.height*.15)){
        self.lastBreath=self.elapsed;
    }else if(self.drake[DLWBody].hidden){
        self.flightStart=self.elapsed-.5;
    }
}
- (void)applyFrame {
    if(!self.renderer)return;
    float t=(float)self.elapsed;
    DLWCamera camera=DLWCameraAt(t);
    [SCNTransaction begin];[SCNTransaction setAnimationDuration:0];
    self.cameraNode.position=SCNVector3Make(camera.x,camera.y,camera.z);
    [self.cameraNode lookAt:SCNVector3Make(camera.aimX,camera.aimY,camera.aimZ)];
    [self.terrain setValue:@(t) forKey:@"dlwSeconds"];
    // Coherent gusts across the valley, independent of the leaf shader.
    // Anchor positions are immutable in chunk-local space. Never decompose
    // the previous frame's sheared SceneKit transform to recover the base.
    const SCNVector3 *anchors=_treeAnchors.bytes;
    NSUInteger treeIndex=0;
    for(SCNNode *tree in self.trees){
        SCNVector3 foot=anchors[treeIndex++];
        float bend=DLWWind(foot.x,foot.z,t);
        SCNMatrix4 shear=SCNMatrix4Identity;
        shear.m21=bend;shear.m23=.36f*bend;
        shear.m41=foot.x;shear.m42=foot.y;shear.m43=foot.z;
        tree.transform=shear;
    }
    for(int i=0;i<12;i++){
        SCNNode *mote=self.motes[i];
        float life=fmodf(t*.16f+i*.384f,1.f);
        float pulse=sinf(life*3.141593f);
        float size=pulse*(.32f+.78f*self.night)*(.76f+.23f*cosf(t*3+i));
        mote.position=SCNVector3Make((i%2?-1:1)*(1.15f+(i%6)*.61f)+.35f*sinf(t*.64f+i),
            -1.62f+life*1.30f+.12f*sinf(1.85f*t+i),-5.9f);
        mote.scale=SCNVector3Make(size,size,size);
    }
    float flight=t-self.flightStart;
    DLWPose pose=DLWFlight(flight,self.bounds.size.width/MAX(1,self.bounds.size.height),camera,t-self.lastBreath);
    SCNNode *body=self.drake[DLWBody];
    body.hidden=fmodf(flight,18.f)<.5f || fmodf(flight,18.f)>14.5f;
    if(!body.hidden){
        body.position=SCNVector3Make(pose.x,pose.y,pose.z);
        body.scale=SCNVector3Make(pose.scale,pose.scale,pose.scale);
        body.eulerAngles=SCNVector3Make(pose.bank,pose.yaw,pose.pitch);
        for(int i=DLWNearArm;i<=DLWFarTip;i++){
            float angle=i<=DLWFarArm?pose.wing:pose.tip;
            self.drake[i].eulerAngles=SCNVector3Make(i%2?-angle:angle,0,0);
        }
        for(int i=0;i<3;i++)self.drake[DLWTail+i].eulerAngles=SCNVector3Make(0,pose.tail[i]*.7f,pose.tail[i]);
        self.drake[DLWFlame].hidden=pose.fire<=0;
        self.drake[DLWFlame].scale=SCNVector3Make(pose.fire,pose.fire,pose.fire);
    }
    if(self.settling){
        float rise=(float)self.riseTime;
        NSUInteger index=0;
        for(SCNNode *chunk in self.chunks){
            float y=DLWRise(rise,(int)(index/DLWAcross),(int)(index%DLWAcross));
            if(!DLWUpdateRise(&_riseScale[index++],y))continue;
            chunk.scale=SCNVector3Make(1,y,1);
            chunk.position=SCNVector3Make(0,.35f*(1-y),0);
        }
        self.renderer.alpha=DLWRevealAlpha(rise);
        if(rise>=DLWRiseDuration)self.settling=NO;
    }
    int i=0;
    for(SCNNode *cloud in self.clouds){
        float xyz[3];DLWCloudAt(i++,t,xyz);
        cloud.position=SCNVector3Make(xyz[0],xyz[1],xyz[2]);
    }
    [SCNTransaction commit];
    [self.renderer setNeedsDisplay];
}
- (void)configureQuality:(NSInteger)quality {
    if(!self.renderer)return;
    if(self.quality!=quality){
        [self.clock invalidate];self.clock=nil;self.lastTick=0;
        self.quality=quality;
        CGFloat scale=self.window.screen.scale?:UIScreen.mainScreen.scale;
        self.renderer.contentScaleFactor=MAX(1,scale*(quality==DLWCool?.38:quality==DLWEco?.53:quality==DLWBalanced?.70:.85));
        self.renderer.preferredFramesPerSecond=quality==DLWCool?10:quality==DLWEco?20:quality==DLWBalanced?30:60;
        self.renderer.antialiasingMode=quality==DLWHigh?SCNAntialiasingModeMultisampling2X:SCNAntialiasingModeNone;
        self.sunNode.light.castsShadow=quality==DLWHigh;
    }
}
- (void)setAnimating:(BOOL)animate settle:(BOOL)settle {
    if(!self.renderer)return;
    if(settle)self.pendingRise=YES;
    if(settle && self.settling){
        self.settling=NO;
        [SCNTransaction begin];[SCNTransaction setAnimationDuration:0];
        NSUInteger index=0;
        for(SCNNode *chunk in self.chunks){
            _riseScale[index++]=1;
            chunk.position=SCNVector3Make(0,0,0);chunk.scale=SCNVector3Make(1,1,1);
        }
        self.renderer.alpha=1;
        [SCNTransaction commit];
    }
    if(!animate){
        [self.clock invalidate];self.clock=nil;self.lastTick=0;
        self.renderer.rendersContinuously=NO;self.renderer.playing=NO;return;
    }
    if(self.clock.valid)return;
    // One display-synchronised producer. SceneKit draws changed content
    // on demand, with no independent continuous playback loop.
    DLWDisplayClock *clock=[DLWDisplayClock new];
    clock.world=self;
    CADisplayLink *link=[CADisplayLink displayLinkWithTarget:clock selector:@selector(tick:)];
    link.preferredFramesPerSecond=self.renderer.preferredFramesPerSecond;
    clock.link=link;
    self.clock=clock;
    if(self.pendingRise)[self revealTerrain];
    [link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if(!self.window)[self setAnimating:NO settle:NO];
}
- (void)dealloc { [_clock invalidate]; }
@end
