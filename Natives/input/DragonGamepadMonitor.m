#import "DragonGamepadMonitor.h"
#include "DragonGamepadMonitorMath.h"

typedef NS_OPTIONS(uint32_t, DragonMonitorButtons) {
    DM_A=1u<<0, DM_B=1u<<1, DM_X=1u<<2, DM_Y=1u<<3,
    DM_LB=1u<<4, DM_RB=1u<<5, DM_L3=1u<<6, DM_R3=1u<<7,
    DM_Up=1u<<8, DM_Down=1u<<9, DM_Left=1u<<10, DM_Right=1u<<11,
    DM_View=1u<<12, DM_Menu=1u<<13, DM_Home=1u<<14, DM_Share=1u<<15,
    DM_LT=1u<<16, DM_RT=1u<<17
};
@interface DragonGamepadMonitor ()
@property(nonatomic) uint32_t buttons;
@property(nonatomic) int lx,ly,rx,ry,lt,rt;
@property(nonatomic) BOOL shareAvailable;
@property(nonatomic,strong) UIImage *photo;
@end

static UIColor *DMColor(unsigned rgb) {
    return [UIColor colorWithRed:((rgb>>16)&255)/255.0 green:((rgb>>8)&255)/255.0 blue:(rgb&255)/255.0 alpha:1];
}
static void DMRound(CGRect frame, CGFloat radius, UIColor *fill, UIColor *stroke) {
    UIBezierPath *path=[UIBezierPath bezierPathWithRoundedRect:frame cornerRadius:radius];
    [fill setFill]; [path fill];
    if(stroke){[stroke setStroke];path.lineWidth=.7;[path stroke];}
}
static void DMCircle(CGFloat x,CGFloat y,CGFloat r,UIColor *fill,UIColor *stroke) {
    DMRound(CGRectMake(x-r,y-r,r*2,r*2),r,fill,stroke);
}
static void DMText(NSString *text,CGFloat x,CGFloat y,CGFloat size,UIColor *color) {
    NSDictionary *attrs=@{NSFontAttributeName:[UIFont boldSystemFontOfSize:size],NSForegroundColorAttributeName:color};
    CGSize extent=[text sizeWithAttributes:attrs];
    [text drawAtPoint:CGPointMake(x-extent.width/2,y-extent.height/2) withAttributes:attrs];
}
static void DMButton(CGFloat x,CGFloat y,CGFloat radius,NSString *label,UIColor *color,BOOL down) {
    if(down)DMCircle(x,y,radius+2,[color colorWithAlphaComponent:.3],nil);
    DMCircle(x,y,radius,down?color:DMColor(0x18181c),color);
    DMText(label,x,y,7.5,down?DMColor(0x111111):color);
}
static void DMStick(CGFloat x,CGFloat y,int ax,int ay,BOOL down) {
    DMCircle(x,y,14,DMColor(0x141416),down?DMColor(0xe9bd77):DMColor(0x73737a));
    DMCircle(x,y,9,UIColor.clearColor,DMColor(0x43434a));
    double dx=ax/100.0,dy=ay/100.0,mag=hypot(dx,dy);
    if(mag>1){dx/=mag;dy/=mag;}
    UIBezierPath *line=[UIBezierPath bezierPath];
    [line moveToPoint:CGPointMake(x,y)];[line addLineToPoint:CGPointMake(x+dx*9,y-dy*9)];
    [DMColor(0xee6864) setStroke];line.lineWidth=1.5;[line stroke];
    DMCircle(x+dx*9,y-dy*9,7.5,down?DMColor(0xe9bd77):mag>.05?DMColor(0xd92732):DMColor(0x53535a),DMColor(0xa3a3a8));
}

@implementation DragonGamepadMonitor
- (instancetype)initWithFrame:(CGRect)frame {
    if((self=[super initWithFrame:frame])){
        self.photo=[UIImage imageNamed:@"DragonXboxPhoto"];
        self.userInteractionEnabled=NO;
        self.isAccessibilityElement=NO;
        self.accessibilityElementsHidden=YES;
        self.opaque=NO;
        self.backgroundColor=UIColor.clearColor;
        self.contentMode=UIViewContentModeRedraw;
        self.hidden=YES;
    }
    return self;
}
- (void)layoutInBounds:(CGRect)bounds safeInsets:(UIEdgeInsets)insets corner:(NSString *)corner sizePercent:(NSInteger)size opacityPercent:(NSInteger)opacity {
    int position=0;
    if([corner isEqualToString:@"tl"])position=1;
    else if([corner isEqualToString:@"br"])position=2;
    else if([corner isEqualToString:@"bl"])position=3;
    DragonMonitorRect rect=DragonMonitorFrame(bounds.size.width,bounds.size.height,insets.top,insets.left,insets.bottom,insets.right,(int)size,position);
    if(self.photo.size.width>0 && self.photo.size.height>0){
        // Preserve the corner preference. Leave room for a minimap in the upper corners.
        CGFloat ratio=self.photo.size.height/self.photo.size.width;
        CGFloat w=MIN(rect.w*.46,rect.h/ratio),h=w*ratio;
        CGFloat gap=position<2?MIN(rect.w-w,bounds.size.width*.075):0;
        CGFloat x=(position&1)?rect.x+gap:rect.x+rect.w-w-gap;
        CGFloat y=(position&2)?rect.y+rect.h-h:rect.y;
        self.frame=CGRectMake(bounds.origin.x+x,bounds.origin.y+y,w,h);
    }else self.frame=CGRectMake(bounds.origin.x+rect.x,bounds.origin.y+rect.y,rect.w,rect.h);
    self.alpha=DragonMonitorClamp(opacity,25,100)/100;
}
- (void)updateController:(GCController *)controller {
    GCExtendedGamepad *pad=controller.extendedGamepad;
    if(!pad){self.hidden=YES;return;}
    // Poll raw physical values only. Never replace callbacks or emit game input.
    uint32_t b=0;
#define DM_READ(input,bit) if((input).pressed)b|=(bit)
    DM_READ(pad.buttonA,DM_A);DM_READ(pad.buttonB,DM_B);DM_READ(pad.buttonX,DM_X);DM_READ(pad.buttonY,DM_Y);
    DM_READ(pad.leftShoulder,DM_LB);DM_READ(pad.rightShoulder,DM_RB);
    DM_READ(pad.leftThumbstickButton,DM_L3);DM_READ(pad.rightThumbstickButton,DM_R3);
    DM_READ(pad.dpad.up,DM_Up);DM_READ(pad.dpad.down,DM_Down);DM_READ(pad.dpad.left,DM_Left);DM_READ(pad.dpad.right,DM_Right);
    DM_READ(pad.buttonOptions,DM_View);DM_READ(pad.buttonMenu,DM_Menu);DM_READ(pad.buttonHome,DM_Home);
    DM_READ(pad.leftTrigger,DM_LT);DM_READ(pad.rightTrigger,DM_RT);
    GCControllerButtonInput *share=nil;
    if(@available(iOS 15.0,tvOS 15.0,*))share=controller.physicalInputProfile.buttons[GCInputButtonShare];
    DM_READ(share,DM_Share);
#undef DM_READ
    int lx=DragonMonitorAxis(pad.leftThumbstick.xAxis.value),ly=DragonMonitorAxis(pad.leftThumbstick.yAxis.value);
    int rx=DragonMonitorAxis(pad.rightThumbstick.xAxis.value),ry=DragonMonitorAxis(pad.rightThumbstick.yAxis.value);
    int lt=DragonMonitorTrigger(pad.leftTrigger.value),rt=DragonMonitorTrigger(pad.rightTrigger.value);
    BOOL available=share!=nil;
    if(self.hidden||b!=self.buttons||lx!=self.lx||ly!=self.ly||rx!=self.rx||ry!=self.ry||lt!=self.lt||rt!=self.rt||available!=self.shareAvailable){
        uint32_t fresh=b & ~self.buttons & 15u;
        if(fresh && self.photo && !UIAccessibilityIsReduceMotionEnabled()){
            const CGPoint centers[]={{.802,.420},{.867,.312},{.738,.312},{.794,.213}};
            for(unsigned i=0;i<4;i++)if(fresh&(1u<<i)){
                CAShapeLayer *pulse=[CAShapeLayer layer];
                CGFloat d=self.bounds.size.width*.08;
                pulse.bounds=CGRectMake(0,0,d,d);
                pulse.position=CGPointMake(centers[i].x*self.bounds.size.width,centers[i].y*self.bounds.size.height);
                pulse.path=[UIBezierPath bezierPathWithOvalInRect:pulse.bounds].CGPath;
                pulse.fillColor=UIColor.clearColor.CGColor;
                pulse.strokeColor=UIColor.whiteColor.CGColor;
                [self.layer addSublayer:pulse];
                [CATransaction begin];
                [CATransaction setCompletionBlock:^{[pulse removeFromSuperlayer];}];
                CABasicAnimation *grow=[CABasicAnimation animationWithKeyPath:@"transform.scale"];
                grow.fromValue=@1;grow.toValue=@1.6;grow.duration=.16;
                CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
                fade.fromValue=@0.9;fade.toValue=@0;fade.duration=.16;
                [pulse addAnimation:grow forKey:@"press"];[pulse addAnimation:fade forKey:@"fade"];
                [CATransaction commit];
            }
        }
        self.buttons=b;self.lx=lx;self.ly=ly;self.rx=rx;self.ry=ry;self.lt=lt;self.rt=rt;self.shareAvailable=available;
        self.hidden=NO;[self setNeedsDisplay];
    }
}
- (void)drawRect:(CGRect)rect {
    (void)rect;
    CGContextRef ctx=UIGraphicsGetCurrentContext();
    if(!ctx||self.bounds.size.width<=0||self.bounds.size.height<=0)return;
    if(self.photo){
        [self.photo drawInRect:self.bounds];
        CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
        // Same physical landmarks as DragonXboxDiagram, including simultaneous chords.
        const CGPoint centers[]={{.802,.420},{.867,.312},{.738,.312},{.794,.213},
            {.22,.134},{.80,.130},{.268,.274},{.665,.552},{.403,.460},{.403,.627},
            {.345,.544},{.461,.544},{.459,.290},{.611,.290},{.536,.161},{.535,.39}};
        const unsigned colors[]={0x68ff82,0xff5357,0x68bdff,0xffdf56};
        for(unsigned i=0;i<16;i++){
            BOOL pressed=(self.buttons&(1u<<i))!=0;
            CGPoint c=centers[i];
            if(i==6||i==7){
                int x=i==6?self.lx:self.rx,y=i==6?self.ly:self.ry;
                if(!pressed && !x && !y)continue;
                c.x+=.045*x/100.;c.y-=.06*y/100.;
            }else if(!pressed)continue;
            UIColor *color=DMColor(i<4?colors[i]:0xffcd88);
            CGFloat radius=w*((i==6||i==7)?.059:.039);
            CGContextSaveGState(ctx);
            CGContextSetShadowWithColor(ctx,CGSizeZero,4,color.CGColor);
            DMCircle(c.x*w,c.y*h,radius,[color colorWithAlphaComponent:pressed?.42:.19],color);
            DMCircle(c.x*w,c.y*h,radius+1.4,UIColor.clearColor,[color colorWithAlphaComponent:.55]);
            CGContextRestoreGState(ctx);
        }
        for(int i=0;i<2;i++){
            CGFloat pressure=(i?self.rt:self.lt)/100.;
            if(pressure>0)DMRound(CGRectMake((i?.67:.21)*w,.035*h,.14*w*pressure,3),1.5,DMColor(0xffb867),nil);
        }
        return;
    }
    CGContextSaveGState(ctx);
    CGContextScaleCTM(ctx,self.bounds.size.width/180,self.bounds.size.height/110);
    UIColor *gold=DMColor(0xe9bd77),*border=DMColor(0x77777d),*muted=DMColor(0x303035);
    DMRound(CGRectMake(.5,.5,179,109),8,[DMColor(0x0a0a0d) colorWithAlphaComponent:.7],border);

    DMCircle(168,9,2.4,DMColor(0x4ade80),nil);
    // Trigger and shoulder bars are independent; trigger fill is proportional.
    for(int i=0;i<2;i++){
        CGFloat x=i?119:25;int v=i?self.rt:self.lt;
        BOOL triggerDown=(self.buttons&(i?DM_RT:DM_LT))!=0;
        DMRound(CGRectMake(x,16,36,8),3,muted,triggerDown?gold:border);
        if(v>0)DMRound(CGRectMake(x,16,36*v/100.0,8),2,gold,nil);
        DMText(i?@"RT":@"LT",x+18,20,6.5,v>50?DMColor(0x111111):UIColor.whiteColor);
    }
    UIBezierPath *body=[UIBezierPath bezierPath];
    [body moveToPoint:CGPointMake(47,33)];
    [body addQuadCurveToPoint:CGPointMake(18,47) controlPoint:CGPointMake(24,30)];
    [body addLineToPoint:CGPointMake(8,88)];
    [body addQuadCurveToPoint:CGPointMake(20,101) controlPoint:CGPointMake(5,103)];
    [body addQuadCurveToPoint:CGPointMake(43,77) controlPoint:CGPointMake(29,100)];
    [body addLineToPoint:CGPointMake(56,74)];
    [body addQuadCurveToPoint:CGPointMake(124,74) controlPoint:CGPointMake(90,84)];
    [body addLineToPoint:CGPointMake(137,77)];
    [body addQuadCurveToPoint:CGPointMake(160,101) controlPoint:CGPointMake(151,100)];
    [body addQuadCurveToPoint:CGPointMake(172,88) controlPoint:CGPointMake(175,103)];
    [body addLineToPoint:CGPointMake(162,47)];
    [body addQuadCurveToPoint:CGPointMake(133,33) controlPoint:CGPointMake(156,30)];
    [body closePath];[DMColor(0x333338) setFill];[body fill];[border setStroke];body.lineWidth=.8;[body stroke];
    for(int i=0;i<2;i++){
        CGFloat x=i?119:25;BOOL down=(self.buttons&(i?DM_RB:DM_LB))!=0;
        DMRound(CGRectMake(x,26,36,9),3,down?gold:muted,border);
        DMText(i?@"RB":@"LB",x+18,30.5,6.5,down?DMColor(0x111111):UIColor.whiteColor);
    }
    DMStick(43,48,self.lx,self.ly,(self.buttons&DM_L3)!=0);
    DMStick(116,72,self.rx,self.ry,(self.buttons&DM_R3)!=0);
    DMCircle(64,73,13,DMColor(0x131316),nil);
    const CGRect dpad[]={{{60,61},{8,8}},{{60,77},{8,8}},{{52,69},{8,8}},{{68,69},{8,8}}};
    const uint32_t bits[]={DM_Up,DM_Down,DM_Left,DM_Right};
    for(int i=0;i<4;i++)DMRound(dpad[i],1.5,(self.buttons&bits[i])?gold:DMColor(0x54545a),nil);
    DMRound(CGRectMake(60,69,8,8),1,DMColor(0x54545a),nil);
    DMButton(140,37,6.5,@"Y",DMColor(0xfacc15),(self.buttons&DM_Y)!=0);
    DMButton(128,49,6.5,@"X",DMColor(0x60a5fa),(self.buttons&DM_X)!=0);
    DMButton(152,49,6.5,@"B",DMColor(0xf87171),(self.buttons&DM_B)!=0);
    DMButton(140,61,6.5,@"A",DMColor(0x4ade80),(self.buttons&DM_A)!=0);
    DMButton(90,39,7,@"X",DMColor(0xdedee3),(self.buttons&DM_Home)!=0);
    DMButton(76,53,4.7,@"V",gold,(self.buttons&DM_View)!=0);
    DMButton(104,53,4.7,@"M",gold,(self.buttons&DM_Menu)!=0);
    DMButton(90,62,4.7,@"S",self.shareAvailable?gold:DMColor(0x777777),(self.buttons&DM_Share)!=0);
    CGContextRestoreGState(ctx);
}
@end
