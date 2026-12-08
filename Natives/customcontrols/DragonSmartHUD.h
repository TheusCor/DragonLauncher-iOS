#pragma once
#import <UIKit/UIKit.h>
#import "../glfw_keycodes.h"
#import "../utils.h"
#import "DragonSmartGeometry.h"
static inline NSDictionary *DragonSmartConfig(NSDictionary *layout) {
    id config=layout[@"dragonSmartHUD"];
    return [config isKindOfClass:NSDictionary.class]?config:nil;
}
static inline BOOL DragonSmartEnabled(NSDictionary *layout) { return [DragonSmartConfig(layout)[@"enabled"] boolValue]; }
static inline NSString *DragonSmartName(NSDictionary *p) {
    NSString *n=[p[@"name"] isKindOfClass:NSString.class]?p[@"name"]:@"";
    return [[n stringByFoldingWithOptions:NSDiacriticInsensitiveSearch|NSCaseInsensitiveSearch locale:[NSLocale localeWithLocaleIdentifier:@"pt_BR"]] uppercaseString];
}
static inline BOOL DragonSmartSingleKey(NSDictionary *p,int key) {
    NSArray *keys=p[@"keycodes"];
    if(![keys isKindOfClass:NSArray.class])return NO;
    BOOL found=NO;
    for(NSNumber *n in keys){int k=n.intValue;if(k==key&&!found)found=YES;else if(k!=0)return NO;}
    return found;
}
static inline NSString *DragonSmartSymbol(NSDictionary *p) {
    NSString *n=DragonSmartName(p);
    if(DragonSmartSingleKey(p,GLFW_KEY_F3))return @"waveform.path.ecg";
    if(DragonSmartSingleKey(p,GLFW_KEY_F5))return @"camera.rotate";
    if(DragonSmartSingleKey(p,GLFW_KEY_ESCAPE))return @"pause.fill";
    if(DragonSmartSingleKey(p,GLFW_KEY_E))return @"backpack.fill";
    if([n containsString:@"KI ATAQUE"])return @"sparkburst.fill";
    if([n containsString:@"KI +"]||[n containsString:@"CARREGAR"])return @"bolt.fill";
    if([n containsString:@"ALVO"])return @"scope";
    if([n containsString:@"VOO"]||[n isEqual:@"VOAR"])return @"bird.fill";
    if([n containsString:@"TRANSF"]||[n containsString:@"FORMAS"])return @"flame.fill";
    if([n containsString:@"TURBO"])return @"chevron.right.2";
    if([n containsString:@"DESCER"])return @"arrow.down";
    if([n containsString:@"PULAR"]||DragonSmartSingleKey(p,GLFW_KEY_SPACE))return @"arrow.up";
    if([n containsString:@"AGACHAR"])return @"figure.cooldown";
    if(DragonSmartSingleKey(p,SPECIALBTN_MOUSEPRI))return @"hand.raised.fingers.spread.fill";
    if(DragonSmartSingleKey(p,SPECIALBTN_MOUSESEC))return @"hand.tap.fill";
    if(DragonSmartSingleKey(p,SPECIALBTN_KEYBOARD))return @"keyboard";
    if(DragonSmartSingleKey(p,SPECIALBTN_MENU))return @"gearshape.fill";
    if(DragonSmartSingleKey(p,SPECIALBTN_VIRTUALMOUSE))return @"computermouse";
    if(DragonSmartSingleKey(p,SPECIALBTN_SCROLLDOWN))return @"chevron.down";
    if(DragonSmartSingleKey(p,SPECIALBTN_SCROLLUP))return @"chevron.up";
    if([n containsString:@"MAPA"]||[n isEqual:@"MAP"])return @"map.fill";
    if([n containsString:@"CHAT"])return @"bubble.left.fill";
    if([n containsString:@"DROP"])return @"arrow.down.to.line";
    if([n containsString:@"MENU"]||[n containsString:@"UTILIDADES"])return @"ellipsis";
    return nil;
}
static inline NSString *DragonSmartModeTitle(unsigned mode) {
    return localize(mode==2?@"dragon.smart.explore":mode==4?@"dragon.smart.flight":@"dragon.smart.combat",nil);
}
static inline BOOL DragonSmartPropertyVisible(NSDictionary *p,unsigned mode) {
    return DragonSmartModeVisible(p[@"dragonModes"]?[p[@"dragonModes"] unsignedIntValue]:7u,[p[@"dragonPinned"] boolValue],mode);
}
