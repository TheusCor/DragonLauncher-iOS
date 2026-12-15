#import "DragonModBindings.h"
#import "DragonLegacyKeys.h"
#import "../LauncherPreferences.h"
#import "../PLProfiles.h"
#import "../customcontrols/CustomControlsUtils.h"
#import "../glfw_keycodes.h"
#import "../utils.h"

static int DragonMouseKey(int code){
    switch(code){
        case -100:return SPECIALBTN_MOUSEPRI;
        case -99:return SPECIALBTN_MOUSESEC;
        case -98:return SPECIALBTN_MOUSEMID;
        default:return code;
    }
}
static NSString *DragonReadOptionsText(void){
    const char *home=getenv("AME_HOME");if(!home)return nil;
    NSString *dir=[NSString stringWithFormat:@"%s/instances/%@/%@",home,getPrefObject(@"general.game_directory"),[PLProfiles resolveKeyForCurrentProfile:@"gameDir"]].stringByStandardizingPath;
    NSString *path=[dir stringByAppendingPathComponent:@"options.txt"];
    NSDictionary *attrs=[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    if(!attrs||[attrs fileSize]>4*1024*1024)return nil;
    return [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
}
NSDictionary *DragonReadGuiOptions(void){
    NSString *source=DragonReadOptionsText();int scale=0;BOOL unicode=NO;
    for(NSString *line in [source componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]){
        if([line hasPrefix:@"guiScale:"])scale=MAX(0,MIN(100,[[line substringFromIndex:9] intValue]));
        if([line hasPrefix:@"forceUnicodeFont:"])unicode=[[line substringFromIndex:17] boolValue];
    }
    return @{@"scale":@(scale),@"unicode":@(unicode)};
}
NSArray<NSDictionary *> *DragonReadModBindings(void){
    NSString *source=DragonReadOptionsText();if(!source)return @[];
    NSDictionary *codes=[NSDictionary dictionaryWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"glfw_keycodes" ofType:@"plist"]];
    NSDictionary *aliases=@{@"UP":@"DPAD_UP",@"DOWN":@"DPAD_DOWN",@"LEFT":@"DPAD_LEFT",@"RIGHT":@"DPAD_RIGHT",
        @"LEFT.CONTROL":@"LEFT_CONTROL",@"RIGHT.CONTROL":@"RIGHT_CONTROL",@"LEFT.SHIFT":@"LEFT_SHIFT",@"RIGHT.SHIFT":@"RIGHT_SHIFT",
        @"LEFT.ALT":@"LEFT_ALT",@"RIGHT.ALT":@"RIGHT_ALT",@"LEFT.WIN":@"LEFT_SUPER",@"RIGHT.WIN":@"RIGHT_SUPER"};
    NSMutableArray *out=[NSMutableArray new];
    for(NSString *line in [source componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]){
        if(![line hasPrefix:@"key_"])continue;
        NSRange sep=[line rangeOfString:@":" options:NSBackwardsSearch];
        if(sep.location==NSNotFound||sep.location<4||sep.location+1>=line.length)continue;
        NSString *name=[line substringWithRange:NSMakeRange(4,sep.location-4)];
        NSString *value=[[line substringFromIndex:sep.location+1] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        int code=0;BOOL unbound=[value caseInsensitiveCompare:@"NONE"]==NSOrderedSame||[value isEqualToString:@"key.keyboard.unknown"];
        NSScanner *scan=[NSScanner scannerWithString:value];int old;
        if([scan scanInt:&old]&&scan.isAtEnd){unbound=old==0;code=DragonMouseKey(DragonLegacyKeyToGLFW(old));}
        else if([value isEqualToString:@"key.mouse.left"])code=SPECIALBTN_MOUSEPRI;
        else if([value isEqualToString:@"key.mouse.right"])code=SPECIALBTN_MOUSESEC;
        else if([value isEqualToString:@"key.mouse.middle"])code=SPECIALBTN_MOUSEMID;
        else if([value hasPrefix:@"key.keyboard."]){
            NSString *suffix=[[value substringFromIndex:13] uppercaseString];
            NSString *key=aliases[suffix]?:[suffix stringByReplacingOccurrencesOfString:@"." withString:@"_"];
            if([key hasPrefix:@"KEYPAD_"])key=[@"NUMPAD_" stringByAppendingString:[key substringFromIndex:7]];
            code=[codes[ [@"GLFW_KEY_" stringByAppendingString:key] ] intValue];
        }
        if(code!=0&&code!=GLFW_KEY_UNKNOWN)[out addObject:@{@"name":name,@"value":value,@"code":@(code)}];
        else if(unbound)[out addObject:@{@"name":name,@"value":value,@"code":@0,@"unbound":@YES}];
        if(out.count>=2048)break;
    }
    return [out sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];}];
}

NSInteger DragonBindingCategory(NSString *name){
    NSString *n=name.lowercaseString;
    NSArray *vanilla=@[@"key.forward",@"key.left",@"key.back",@"key.right",@"key.jump",@"key.sneak",@"key.sprint",@"key.inventory",@"key.attack",@"key.use",@"key.drop",@"key.chat",@"key.playerlist",@"key.pickitem",@"key.command",@"key.screenshot",@"key.toggleperspective",@"key.smoothcamera",@"key.fullscreen",@"key.spectatoroutlines",@"key.swapoffhand",@"key.advancements",@"key.socialinteractions",@"key.save_toolbar_activator",@"key.load_toolbar_activator"];
    if([vanilla containsObject:n]||[n hasPrefix:@"key.hotbar."])return 0;
    for(NSString *prefix in @[@"key.dbc.",@"key.jrmcore.",@"key.jinryuu.",@"dbc.",@"jrmcore.",@"jinryuu."])if([n hasPrefix:prefix])return 1;
    NSArray *dbc=@[@"charge",@"ki charge",@"charge energy",@"release energy",@"energy release",@"select technique",@"ki technique",@"technique selection",@"change technique",@"next technique",@"turbo",@"ascend",@"ascending",@"descend",@"descend form",@"scouter",@"ki sense",@"action menu",@"action_menu",@"sagas",@"saga system",@"saga menu",@"mission system",@"mission system screen",@"story system",@"story system screen",@"character sheet",@"character_sheet",@"2nd fn",@"2nd fn key",@"2nd function",@"second function",@"energy control/flight"];
    if([dbc containsObject:n])return 1;
    return 2;
}
NSString *DragonBindingDisplayName(NSString *name){
    if(![name isKindOfClass:NSString.class])return @"";
    NSDictionary *known=@{@"key.inventory":@"dragon.binding.inventory",@"key.jump":@"dragon.binding.jump",@"key.attack":@"dragon.binding.attack",@"key.use":@"dragon.binding.use",@"key.sneak":@"dragon.binding.sneak",@"key.sprint":@"dragon.binding.sprint",@"key.drop":@"dragon.binding.drop",@"key.chat":@"dragon.binding.chat",@"key.toggleperspective":@"dragon.binding.perspective",@"key.forward":@"dragon.binding.forward",@"key.back":@"dragon.binding.back",@"key.left":@"dragon.binding.left",@"key.right":@"dragon.binding.right"};
    NSString *key=known[name.lowercaseString];return key?localize(key,nil):name;
}

NSNumber *DragonResolveModBinding(NSArray<NSDictionary *> *catalog,NSString *action){
    if(![action isKindOfClass:NSString.class]||!action.length)return nil;
    NSMutableSet *keys=[NSMutableSet new];
    for(NSDictionary *entry in catalog)if([entry[@"name"] isKindOfClass:NSString.class]&&[entry[@"name"] caseInsensitiveCompare:action]==NSOrderedSame&&[entry[@"code"] isKindOfClass:NSNumber.class])
        [keys addObject:entry[@"code"]];
    NSNumber *unique=keys.count==1?keys.anyObject:nil;return unique.intValue!=GLFW_KEY_UNKNOWN?unique:nil;
}
