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
    if([n containsString:@"KI ATAQUE"])return @"burst.fill";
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
static inline unsigned DragonSmartMask(NSDictionary *p) { return p[@"dragonModes"]?[p[@"dragonModes"] unsignedIntValue]:7u; }
static inline BOOL DragonSmartPinned(NSDictionary *p) {return [p[@"dragonPinned"] boolValue]||[p[@"dragonModeSelector"] boolValue];}
static inline BOOL DragonSmartPropertyVisible(NSDictionary *p,unsigned mode) {
    return DragonSmartModeVisible(DragonSmartMask(p),DragonSmartPinned(p),mode);
}
// Legacy layouts are read unchanged until the owner edits their mode definitions.
static inline NSArray<NSString *> *DragonSmartModeIcons(void){
    return @[@"sparkles",@"bolt.shield",@"location",@"bird",@"cube",@"hammer",@"gearshape",@"flame",@"bolt",@"leaf",@"star",@"book"];
}
static inline NSArray<NSDictionary *> *DragonSmartModes(NSDictionary *layout) {
    NSDictionary *config=DragonSmartConfig(layout);
    id universal=config[@"universalModes"];
    BOOL modern=[universal isKindOfClass:NSArray.class];
    NSMutableArray *rows=[NSMutableArray new];
    unsigned used=0;
    if(!modern){
        [rows addObjectsFromArray:@[@{@"id":@1,@"name":DragonSmartModeTitle(1),@"icon":@"bolt.shield",@"enabled":@YES,@"scope":@1},@{@"id":@2,@"name":DragonSmartModeTitle(2),@"icon":@"location",@"enabled":@YES,@"scope":@1},@{@"id":@4,@"name":DragonSmartModeTitle(4),@"icon":@"bird",@"enabled":@YES,@"scope":@1}]];
        used=7;
    }
    id entries=modern?universal:config[@"customModes"];
    if(![entries isKindOfClass:NSArray.class])return rows;
    for(id entry in entries){
        if(![entry isKindOfClass:NSDictionary.class]||![entry[@"id"] isKindOfClass:NSNumber.class]||![entry[@"name"] isKindOfClass:NSString.class])continue;
        unsigned bit=[entry[@"id"] unsignedIntValue];
        NSString *name=[entry[@"name"] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if(!DragonSmartModeIDValid(bit)||(!modern&&!DragonSmartCustomModeValid(bit))||(used&bit)||!name.length||name.length>40)continue;
        used|=bit;
        NSString *icon=[DragonSmartModeIcons() containsObject:entry[@"icon"]?:@""]?entry[@"icon"]:@"sparkles";
        id enabled=entry[@"enabled"];
        [rows addObject:@{@"id":@(bit),@"name":name,@"icon":icon,@"enabled":@(![enabled respondsToSelector:@selector(boolValue)]||[enabled boolValue]),@"scope":@(DragonSmartScope([entry[@"scope"] respondsToSelector:@selector(unsignedIntValue)]?[entry[@"scope"] unsignedIntValue]:1))}];
    }
    return rows;
}
static inline NSArray<NSDictionary *> *DragonSmartActiveModes(NSDictionary *layout){
    NSMutableArray *rows=[NSMutableArray new];
    for(NSDictionary *row in DragonSmartModes(layout))if([row[@"enabled"] boolValue])[rows addObject:row];
    return rows;
}
static inline unsigned DragonSmartInitialMode(NSDictionary *layout){
    // Retain old initial behavior when possible; otherwise start with a safe unfiltered HUD.
    for(NSDictionary *row in DragonSmartActiveModes(layout))if([row[@"id"] unsignedIntValue]==1&&([row[@"scope"] unsignedIntValue]&1))return 1;
    return 65536u;
}
static inline NSString *DragonSmartLayoutModeTitle(NSDictionary *layout,unsigned mode){
    for(NSDictionary *row in DragonSmartModes(layout))if([row[@"id"] unsignedIntValue]==mode)return row[@"name"];
    return localize(@"dragon.smart.all_controls",nil);
}

static inline unsigned DragonSmartModeScope(NSDictionary *layout,unsigned mode){
    if(mode==65536u||!mode)return 3;
    for(NSDictionary *row in DragonSmartModes(layout))if([row[@"id"] unsignedIntValue]==mode)return DragonSmartScope([row[@"scope"] unsignedIntValue]);
    return 1;
}
static inline NSString *DragonSmartModeKey(unsigned mode){return [NSString stringWithFormat:@"%u",mode];}
static inline unsigned DragonSmartBaseContext(NSDictionary *p,NSDictionary *parent){
    return ([p[@"displayInGame"]?:parent[@"displayInGame"] boolValue]?1u:0u)|([p[@"displayInMenu"]?:parent[@"displayInMenu"] boolValue]?2u:0u);
}
static inline unsigned DragonSmartControlContext(NSDictionary *p,NSDictionary *parent,NSDictionary *layout,unsigned mode){
    unsigned base=DragonSmartBaseContext(p,parent);
    if(!DragonSmartModeIDValid(mode)||[p[@"dragonModeSelector"] boolValue])return base;
    id flags=p[@"dragonModeContexts"];
    id value=[flags isKindOfClass:NSDictionary.class]?flags[DragonSmartModeKey(mode)]:nil;
    unsigned override=[value respondsToSelector:@selector(unsignedIntValue)]?[value unsignedIntValue]:0;
    return DragonSmartContext(base,DragonSmartModeScope(layout,mode),override,DragonSmartPinned(p));
}
static inline BOOL DragonSmartContextVisible(NSDictionary *p,NSDictionary *parent,NSDictionary *layout,unsigned mode,unsigned context){
    return DragonSmartPropertyVisible(p,mode)&&(DragonSmartControlContext(p,parent,layout,mode)&context)!=0;
}
static inline CGRect DragonSmartProfileFrame(NSDictionary *p,unsigned mode,CGRect frame,CGSize bounds){
    if(!DragonSmartModeIDValid(mode))return frame;
    id positions=p[@"dragonModePositions"];
    id pos=[positions isKindOfClass:NSDictionary.class]?positions[DragonSmartModeKey(mode)]:nil;
    if(![pos isKindOfClass:NSDictionary.class]||![pos[@"x"] isKindOfClass:NSNumber.class]||![pos[@"y"] isKindOfClass:NSNumber.class])return frame;
    frame.origin=CGPointMake(DragonSmartPosition([pos[@"x"] doubleValue],bounds.width-frame.size.width),DragonSmartPosition([pos[@"y"] doubleValue],bounds.height-frame.size.height));
    return frame;
}
