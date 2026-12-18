#pragma once
#import <UIKit/UIKit.h>
#import <SceneKit/SceneKit.h>
#include <stdlib.h>
#include "DragonWorldMesh.h"

typedef NS_ENUM(NSInteger, DLWMode) { DLWDynamic, DLWStatic, DLWOff, DLWClassic };
typedef NS_ENUM(NSInteger, DLWQuality) { DLWEco, DLWBalanced, DLWHigh };
typedef NS_ENUM(NSInteger, DLWEnvironment) { DLWDay, DLWDusk, DLWNight, DLWAuto };
static NSString *const DLWModeKey=@"dragon.home.dlw.mode";
static NSString *const DLWQualityKey=@"dragon.home.dlw.quality";
static NSString *const DLWEnvironmentKey=@"dragon.home.dlw.environment";

static NSInteger DLWPref(NSString *key,NSInteger defaultValue,NSInteger maximum) {
    NSUserDefaults *prefs=NSUserDefaults.standardUserDefaults;
    if(![prefs objectForKey:key])return defaultValue;
    NSInteger value=[prefs integerForKey:key];
    return value>=0 && value<=maximum?value:defaultValue;
}
static UIColor *DLWRGB(uint32_t rgb) {
    return [UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255. alpha:1];
}
static UIColor *DLWMix(uint32_t a,uint32_t b,CGFloat f) {
    const CGFloat m=1-f;
    return [UIColor colorWithRed:((a>>16)*m+(b>>16)*f)/255.
        green:(((a>>8)&255)*m+((b>>8)&255)*f)/255.
        blue:((a&255)*m+(b&255)*f)/255. alpha:1];
}
static SCNGeometry *DLWGeometry(const DLWMesh *mesh,SCNMaterial *material) {
    const NSUInteger count=mesh->count;
    if(!count || count>UINT16_MAX)return nil;
    NSData *vertices=[NSData dataWithBytes:mesh->v length:count*sizeof(DLWVertex)];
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
        source(SCNGeometrySourceSemanticColor,offsetof(DLWVertex,r),4)] elements:@[element]];
    geometry.firstMaterial=material;
    return geometry;
}

@interface DragonLivingWorld : UIView
@property(nonatomic,strong) SCNView *renderer;
@property(nonatomic,strong) SCNNode *cameraNode,*sunNode,*ambientNode;
@property(nonatomic,strong) NSArray<SCNNode *> *chunks,*clouds;
@property(nonatomic,strong) CAGradientLayer *sky;
@property(nonatomic,strong) CALayer *sunDisc;
@property(nonatomic,strong) NSTimer *clock;
@property(nonatomic) CGFloat elapsed,lastPaletteTime;
@property(nonatomic) CFTimeInterval lastTick;
@property(nonatomic) NSInteger quality,environment;
@property(nonatomic) BOOL settling;
- (BOOL)available;
- (void)configureQuality:(NSInteger)quality environment:(NSInteger)environment;
- (void)setAnimating:(BOOL)animate settle:(BOOL)settle;
@end

@implementation DragonLivingWorld
- (BOOL)available { return self.renderer!=nil; }
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.userInteractionEnabled=NO; self.accessibilityElementsHidden=YES;
    self.clipsToBounds=YES; self.backgroundColor=DLWRGB(0x211b36);
    _quality=-1; _environment=-1; _lastPaletteTime=-100; _settling=YES;
    _sky=[CAGradientLayer layer];
    _sky.locations=@[@0,@.55,@.74,@1];
    [self.layer addSublayer:_sky];
    _sunDisc=[CALayer layer];_sunDisc.shadowOpacity=.58;_sunDisc.shadowRadius=18;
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
    scene.fogStartDistance=25;scene.fogEndDistance=115;scene.fogDensityExponent=1.2;
    SCNMaterial *ground=[SCNMaterial material];ground.diffuse.contents=UIColor.whiteColor;
    ground.lightingModelName=SCNLightingModelLambert;
    DLWTopQuad(mesh,(DLWColor){.22,.23,.18},-50,-80,50,21,-10.7f);
    [scene.rootNode addChildNode:[SCNNode nodeWithGeometry:DLWGeometry(mesh,ground)]];
    NSMutableArray *chunks=[NSMutableArray arrayWithCapacity:DLWAcross*DLWDepth];
    for(int row=0;row<DLWDepth;row++)for(int col=0;col<DLWAcross;col++) {
        DLWBuildChunk(mesh,row,col);
        SCNNode *chunk=[SCNNode nodeWithGeometry:DLWGeometry(mesh,ground)];
        [scene.rootNode addChildNode:chunk];[chunks addObject:chunk];
    }
    _chunks=[chunks copy];
    NSMutableArray *clouds=[NSMutableArray array];
    SCNMaterial *vapor=[SCNMaterial material];vapor.diffuse.contents=UIColor.whiteColor;
    vapor.lightingModelName=SCNLightingModelLambert;
    for(int i=0;i<5;i++){
        mesh->count=0;
        for(int b=0;b<3;b++) DLWBox(mesh,(DLWColor){.87f,.85f,.92f},b*3.2f,0,(i*b)%4-1,
            4.1f+b*.76f,.26f+b*.18f,1.7f+b);
        SCNNode *cloud=[SCNNode nodeWithGeometry:DLWGeometry(mesh,vapor)];cloud.castsShadow=NO;
        [scene.rootNode addChildNode:cloud];[clouds addObject:cloud];
    }
    _clouds=[clouds copy];free(mesh);
    _cameraNode=[SCNNode node];_cameraNode.camera=[SCNCamera camera];
    _cameraNode.camera.fieldOfView=52;_cameraNode.camera.zNear=.75;_cameraNode.camera.zFar=125;
    [scene.rootNode addChildNode:_cameraNode];
    _ambientNode=[SCNNode node];_ambientNode.light=[SCNLight light];_ambientNode.light.type=SCNLightTypeAmbient;
    _sunNode=[SCNNode node];_sunNode.light=[SCNLight light];_sunNode.light.type=SCNLightTypeDirectional;
    _sunNode.light.shadowMapSize=CGSizeMake(512,512);
    _sunNode.light.shadowRadius=1;
    _sunNode.light.shadowColor=[UIColor colorWithWhite:0 alpha:.35];
    [scene.rootNode addChildNode:_ambientNode];[scene.rootNode addChildNode:_sunNode];
    view.scene=scene;view.pointOfView=_cameraNode;
    [self configureQuality:DLWBalanced environment:DLWDusk];
    [self applyFrame];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.sky.frame=self.bounds;
    CGFloat side=MAX(12,MIN(34,self.bounds.size.height*.053));
    self.sunDisc.bounds=CGRectMake(0,0,side,side);
    [CATransaction commit];
    [self paintAtmosphere:NO];
}
- (void)paintAtmosphere:(BOOL)transition {
    if(!self.renderer)return;
    // Palette values are original; automatic loops continuously, starting at sunset.
    static const uint32_t palette[4][7]={
        {0x386084,0x6ba3bb,0xcad6be,0x9fb7a9,0xbad0ed,0xffe1ac,0xffefb1},
        {0x222043,0x67527c,0xee9d78,0xc78985,0xcfb0d9,0xffb16f,0xffe2a1},
        {0x0e142b,0x253359,0x626587,0x424866,0x7e9fdf,0xa6b5db,0xcddaf5},
        {0x312749,0x725c88,0xe7a998,0xc09aa4,0xb8b9ee,0xffc88b,0xffdab0}};
    static const CGFloat ambient[]={590,470,320,435}, sunlight[]={840,690,240,610},
        altitude[]={.19,.44,.24,.42}, pitch[]={-.85,-.30,-.52,-.37};
    CGFloat phase=self.environment==DLWAuto?fmod(1+self.elapsed/52,4):self.environment;
    NSUInteger a=(NSUInteger)phase,b=(a+1)%4;
    CGFloat f=phase-a;f=f*f*(3-2*f);
    UIColor *(^mix)(int)=^UIColor *(int k){return DLWMix(palette[a][k],palette[b][k],f);};
    [CATransaction begin];[CATransaction setDisableActions:!transition];
    [CATransaction setAnimationDuration:.48];
    self.sky.colors=@[(id)mix(0).CGColor,(id)mix(1).CGColor,(id)mix(2).CGColor,(id)mix(3).CGColor];
    self.sunDisc.backgroundColor=mix(6).CGColor;self.sunDisc.shadowColor=mix(5).CGColor;
    self.sunDisc.position=CGPointMake(self.bounds.size.width*.49,
        self.bounds.size.height*(altitude[a]+(altitude[b]-altitude[a])*f));
    [CATransaction commit];
    [SCNTransaction begin];[SCNTransaction setAnimationDuration:transition?.48:0];
    self.renderer.scene.fogColor=mix(3);
    self.ambientNode.light.color=mix(4);self.ambientNode.light.intensity=ambient[a]+(ambient[b]-ambient[a])*f;
    self.sunNode.light.color=mix(5);self.sunNode.light.intensity=sunlight[a]+(sunlight[b]-sunlight[a])*f;
    self.sunNode.eulerAngles=SCNVector3Make(pitch[a]+(pitch[b]-pitch[a])*f,-.72,0);
    [SCNTransaction commit];
}
- (void)applyFrame {
    if(!self.renderer)return;
    float t=(float)self.elapsed;
    DLWCamera camera=DLWCameraAt(t);
    [SCNTransaction begin];[SCNTransaction setAnimationDuration:0];
    self.cameraNode.position=SCNVector3Make(camera.x,camera.y,camera.z);
    [self.cameraNode lookAt:SCNVector3Make(camera.aimX,camera.aimY,camera.aimZ)];
    if(self.settling){
        NSUInteger index=0;
        for(SCNNode *chunk in self.chunks){
            chunk.position=SCNVector3Make(0,DLWLift(t,(int)(index/DLWAcross),(int)(index%DLWAcross)),0);
            index++;
        }
        if(t>=2.2f)self.settling=NO;
    }
    NSUInteger i=0;
    for(SCNNode *cloud in self.clouds){
        cloud.position=SCNVector3Make(-43+i*19.f+6*sinf(t*.047f+i*.43f),22+i%3*3.8f,-41-i%3*12.f);
        i++;
    }
    [SCNTransaction commit];
    if(self.environment==DLWAuto && self.elapsed-self.lastPaletteTime>=.15){
        self.lastPaletteTime=self.elapsed;[self paintAtmosphere:NO];
    }
}
- (void)configureQuality:(NSInteger)quality environment:(NSInteger)environment {
    if(!self.renderer)return;
    if(self.quality!=quality){
        [self.clock invalidate];self.clock=nil;self.lastTick=0;
        self.quality=quality;
        CGFloat scale=self.window.screen.scale?:UIScreen.mainScreen.scale;
        self.renderer.contentScaleFactor=MAX(1,scale*(quality==DLWEco?.53:quality==DLWBalanced?.70:.85));
        self.renderer.preferredFramesPerSecond=quality==DLWEco?20:quality==DLWBalanced?30:60;
        self.renderer.antialiasingMode=quality==DLWHigh?SCNAntialiasingModeMultisampling2X:SCNAntialiasingModeNone;
        self.sunNode.light.castsShadow=quality==DLWHigh;
    }
    if(self.environment!=environment){
        BOOL initial=self.environment<0;self.environment=environment;[self paintAtmosphere:!initial];
    }
}
- (void)setAnimating:(BOOL)animate settle:(BOOL)settle {
    if(!self.renderer)return;
    if(settle && self.settling){
        self.settling=NO;
        [SCNTransaction begin];[SCNTransaction setAnimationDuration:0];
        for(SCNNode *chunk in self.chunks)chunk.position=SCNVector3Make(0,0,0);
        [SCNTransaction commit];
    }
    if(!animate){
        [self.clock invalidate];self.clock=nil;self.lastTick=0;
        self.renderer.playing=NO;return;
    }
    if(self.clock)return;
    self.renderer.playing=YES;
    __weak DragonLivingWorld *world=self;
    NSTimer *timer=[NSTimer timerWithTimeInterval:1.0/MAX(1,self.renderer.preferredFramesPerSecond)
        repeats:YES block:^(NSTimer *tick) {
        DragonLivingWorld *view=world;
        if(!view || !view.window){[tick invalidate];view.clock=nil;return;}
        CFTimeInterval now=CACurrentMediaTime();
        if(view.lastTick>0)view.elapsed+=MIN(.12,now-view.lastTick);
        view.lastTick=now;
        [view applyFrame];
    }];
    self.clock=timer;
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if(!self.window)[self setAnimating:NO settle:NO];
}
- (void)dealloc { [_clock invalidate]; }
@end
