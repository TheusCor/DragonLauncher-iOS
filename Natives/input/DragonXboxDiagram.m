#import "DragonXboxDiagram.h"
#import "../glfw_keycodes.h"
static UIColor *DGGray(CGFloat v){return [UIColor colorWithWhite:v alpha:1];}
static void DGShade(CGContextRef c,UIBezierPath *p,UIColor *a,UIColor *b,CGPoint top,CGPoint bottom){
    CGContextSaveGState(c);[p addClip];
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient=CGGradientCreateWithColors(cs,(__bridge CFArrayRef)@[(__bridge id)a.CGColor,(__bridge id)b.CGColor],NULL);
    CGContextDrawLinearGradient(c,gradient,top,bottom,0);CGGradientRelease(gradient);CGColorSpaceRelease(cs);CGContextRestoreGState(c);
}
@interface DragonXboxDiagram ()
@property(nonatomic,strong) NSArray<UIButton *> *buttons;
@property(nonatomic,strong) UIImage *controllerPhoto;
@end
@implementation DragonXboxDiagram
- (instancetype)initWithFrame:(CGRect)frame{
    if((self=[super initWithFrame:frame])){
        self.backgroundColor=UIColor.clearColor;self.contentMode=UIViewContentModeRedraw;
        self.controllerPhoto=[UIImage imageNamed:@"DragonXboxPhoto"];
        NSArray *spec=@[@[@"LT",@(GLFW_GAMEPAD_BUTTON_LEFT_TRIGGER)],@[@"RT",@(GLFW_GAMEPAD_BUTTON_RIGHT_TRIGGER)],
            @[@"LB",@(GLFW_GAMEPAD_BUTTON_LEFT_BUMPER)],@[@"RB",@(GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER)],
            @[@"L3",@(GLFW_GAMEPAD_BUTTON_LEFT_THUMB)],@[@"R3",@(GLFW_GAMEPAD_BUTTON_RIGHT_THUMB)],
            @[@"↑",@(GLFW_GAMEPAD_BUTTON_DPAD_UP)],@[@"↓",@(GLFW_GAMEPAD_BUTTON_DPAD_DOWN)],@[@"←",@(GLFW_GAMEPAD_BUTTON_DPAD_LEFT)],@[@"→",@(GLFW_GAMEPAD_BUTTON_DPAD_RIGHT)],
            @[@"Y",@(GLFW_GAMEPAD_BUTTON_Y)],@[@"X",@(GLFW_GAMEPAD_BUTTON_X)],@[@"B",@(GLFW_GAMEPAD_BUTTON_B)],@[@"A",@(GLFW_GAMEPAD_BUTTON_A)],
            @[@"▣",@(GLFW_GAMEPAD_BUTTON_BACK)],@[@"☰",@(GLFW_GAMEPAD_BUTTON_START)],@[@"⊗",@(GLFW_GAMEPAD_BUTTON_GUIDE)]];
        NSMutableArray *buttons=[NSMutableArray new];
        for(NSArray *item in spec){
            UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=[item[1] integerValue];[b setTitle:item[0] forState:UIControlStateNormal];
            b.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightHeavy];b.titleLabel.adjustsFontSizeToFitWidth=YES;
            UIColor *color=@{@"A":UIColor.systemGreenColor,@"B":UIColor.systemRedColor,@"X":UIColor.systemBlueColor,@"Y":UIColor.systemYellowColor}[item[0]]?:UIColor.lightGrayColor;
            [b setTitleColor:color forState:UIControlStateNormal];b.backgroundColor=[UIColor colorWithWhite:.075 alpha:.92];
            b.layer.borderWidth=.8;b.layer.borderColor=DGGray(.34).CGColor;b.layer.shadowColor=UIColor.blackColor.CGColor;b.layer.shadowOpacity=.75;b.layer.shadowRadius=2;b.layer.shadowOffset=CGSizeMake(0,2);
            [b addTarget:self action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside];[self addSubview:b];[buttons addObject:b];
        }
        self.buttons=buttons;
    }return self;
}
- (void)pick:(UIButton *)sender{if(self.choose)self.choose(sender.tag);}
- (void)setGuideSelectedButton:(NSNumber *)value{_guideSelectedButton=[value copy];[self setNeedsLayout];}
- (void)setGuideHighlightedButtons:(NSSet<NSNumber *> *)value{_guideHighlightedButtons=[value copy];[self setNeedsLayout];}
- (void)setGuideActionLabels:(NSDictionary<NSNumber *,NSString *> *)value{_guideActionLabels=[value copy];[self setNeedsLayout];}
- (void)setMarkingsHidden:(BOOL)hidden{
    _markingsHidden=hidden;for(UIButton *button in self.buttons){button.hidden=hidden;button.accessibilityElementsHidden=hidden;}
}
- (CGRect)photoFrame{
    CGSize image=self.controllerPhoto.size;CGRect bounds=CGRectInset(self.bounds,4,4);
    if(image.width<=0||image.height<=0||bounds.size.width<=0||bounds.size.height<=0)return CGRectZero;
    CGFloat scale=MIN(bounds.size.width/image.width,bounds.size.height/image.height);
    CGFloat w=image.width*scale,h=image.height*scale;
    return CGRectMake(CGRectGetMidX(bounds)-w/2,CGRectGetMidY(bounds)-h/2,w,h);
}
- (void)layoutSubviews{
    [super layoutSubviews];
    // Normalized physical positions measured against the exact photograph in Build 40.
    // Trigger labels sit on the visible upper shoulder; rear trigger faces are not visible head-on.
    const CGFloat photoCenters[][4]={{.28,.070,.082,.050},{.74,.070,.082,.050},{.22,.134,.082,.050},{.80,.130,.082,.048},{.268,.274,.128,.128},{.665,.552,.128,.128},{.403,.460,.066,.086},{.403,.627,.066,.086},{.345,.544,.066,.086},{.461,.544,.066,.086},{.794,.213,.070,.080},{.738,.312,.070,.094},{.867,.312,.070,.094},{.802,.420,.070,.094},{.459,.290,.064,.082},{.611,.290,.064,.082},{.536,.161,.075,.093}};
    const CGFloat rects[][4]={{67,5,53,24},{240,5,53,24},{48,30,72,24},{240,30,72,24},{77,69,42,42},{190,114,42,42},{126,110,26,25},{126,156,26,25},{101,133,26,25},{151,133,26,25},{261,64,30,30},{234,92,30,30},{288,92,30,30},{261,120,30,30},{145,83,26,24},{190,83,26,24},{165,48,30,30}};
    CGFloat scale=MIN(self.bounds.size.width/360,self.bounds.size.height/200),ox=(self.bounds.size.width-360*scale)/2,oy=(self.bounds.size.height-200*scale)/2;
    CGRect photo=[self photoFrame];
    for(NSUInteger i=0;i<self.buttons.count;i++){
        UIButton *b=self.buttons[i];
        if(!CGRectIsEmpty(photo)){
            const CGFloat *pos=photoCenters[i];CGFloat w=photo.size.width*pos[2],h=photo.size.height*pos[3];
            CGFloat x=photo.origin.x+photo.size.width*pos[0],y=photo.origin.y+photo.size.height*pos[1];
            b.frame=CGRectMake(x-w/2,y-h/2,w,h);b.backgroundColor=[UIColor colorWithWhite:0 alpha:.46];b.layer.borderColor=[UIColor colorWithWhite:1 alpha:.40].CGColor;b.layer.shadowOpacity=0;
            b.titleLabel.font=[UIFont systemFontOfSize:MAX(6,MIN(12,h*.69)) weight:UIFontWeightSemibold];
        }else b.frame=CGRectMake(ox+rects[i][0]*scale,oy+rects[i][1]*scale,rects[i][2]*scale,rects[i][3]*scale);
        b.layer.cornerRadius=MIN(b.bounds.size.width,b.bounds.size.height)*.47;
        if(self.guideActionLabels){
            NSNumber *code=@(b.tag);BOOL selected=[self.guideSelectedButton isEqual:code],highlight=[self.guideHighlightedButtons containsObject:code];
            b.accessibilityLabel=[NSString stringWithFormat:@"%@: %@",[b titleForState:UIControlStateNormal],self.guideActionLabels[code]?:@""];
            b.layer.borderColor=(selected?[UIColor colorWithRed:1 green:.72 blue:.36 alpha:1]:highlight?[UIColor colorWithRed:.93 green:.33 blue:.40 alpha:1]:[UIColor colorWithWhite:1 alpha:.40]).CGColor;
            b.layer.borderWidth=selected?2:highlight?1.5:.8;
            b.backgroundColor=selected?[UIColor colorWithRed:.46 green:.23 blue:.10 alpha:.92]:highlight?[UIColor colorWithRed:.42 green:.09 blue:.15 alpha:.92]:[UIColor colorWithWhite:0 alpha:.46];
        }
    }
}
- (void)drawRect:(CGRect)rect{
    (void)rect;CGRect photo=[self photoFrame];if(!CGRectIsEmpty(photo)){[self.controllerPhoto drawInRect:photo];return;}
    CGContextRef c=UIGraphicsGetCurrentContext();CGFloat scale=MIN(self.bounds.size.width/360,self.bounds.size.height/200);
    CGContextTranslateCTM(c,(self.bounds.size.width-360*scale)/2,(self.bounds.size.height-200*scale)/2);CGContextScaleCTM(c,scale,scale);
    UIBezierPath *body=[UIBezierPath bezierPath];[body moveToPoint:CGPointMake(58,37)];
    [body addCurveToPoint:CGPointMake(302,37) controlPoint1:CGPointMake(105,8) controlPoint2:CGPointMake(255,8)];
    [body addCurveToPoint:CGPointMake(343,179) controlPoint1:CGPointMake(324,66) controlPoint2:CGPointMake(356,151)];
    [body addCurveToPoint:CGPointMake(285,180) controlPoint1:CGPointMake(334,203) controlPoint2:CGPointMake(302,201)];
    [body addLineToPoint:CGPointMake(240,152)];[body addQuadCurveToPoint:CGPointMake(120,152) controlPoint:CGPointMake(180,176)];
    [body addLineToPoint:CGPointMake(75,180)];[body addCurveToPoint:CGPointMake(17,179) controlPoint1:CGPointMake(58,201) controlPoint2:CGPointMake(26,203)];
    [body addCurveToPoint:CGPointMake(58,37) controlPoint1:CGPointMake(4,151) controlPoint2:CGPointMake(36,66)];[body closePath];
    CGContextSaveGState(c);CGContextSetShadowWithColor(c,CGSizeMake(0,5),8,UIColor.blackColor.CGColor);[DGGray(.09) setFill];[body fill];CGContextRestoreGState(c);
    DGShade(c,body,DGGray(.32),DGGray(.065),CGPointMake(0,18),CGPointMake(0,190));[DGGray(.45) setStroke];body.lineWidth=.8;[body stroke];
    for(NSValue *value in @[[NSValue valueWithCGRect:CGRectMake(67,60,62,62)],[NSValue valueWithCGRect:CGRectMake(180,104,62,62)]]){
        CGRect ring=value.CGRectValue;UIBezierPath *p=[UIBezierPath bezierPathWithOvalInRect:ring];DGShade(c,p,DGGray(.035),DGGray(.28),CGPointMake(0,CGRectGetMinY(ring)),CGPointMake(0,CGRectGetMaxY(ring)));[DGGray(.1) setStroke];p.lineWidth=2;[p stroke];
    }
    for(int i=0;i<3;i++){UIBezierPath *dot=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(174+i*5,111,2,2)];[DGGray(.14) setFill];[dot fill];}
}
@end
