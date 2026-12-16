#import "DragonModBindings.h"
#import "DragonLegacyKeys.h"
#import "../LauncherPreferences.h"
#import "../PLProfiles.h"
#import "../customcontrols/CustomControlsUtils.h"
#import "../glfw_keycodes.h"
#import "../utils.h"
#import "../external/UnzipKit/UZKArchive.h"
#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h>

static int DragonMouseKey(int code){
    switch(code){
        case -100:return SPECIALBTN_MOUSEPRI;
        case -99:return SPECIALBTN_MOUSESEC;
        case -98:return SPECIALBTN_MOUSEMID;
        default:return code;
    }
}
static NSString *DragonBindingDirectory(void){
    const char *home=getenv("AME_HOME");if(!home)return nil;
    return [NSString stringWithFormat:@"%s/instances/%@/%@",home,getPrefObject(@"general.game_directory"),[PLProfiles resolveKeyForCurrentProfile:@"gameDir"]].stringByStandardizingPath;
}
NSString *DragonBindingModsDirectory(void){return [DragonBindingDirectory() stringByAppendingPathComponent:@"mods"];}
static NSString *DragonReadOptionsText(void){
    NSString *dir=DragonBindingDirectory();if(!dir)return nil;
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
        NSString *suffix=[[line componentsSeparatedByString:@":"] lastObject];
        NSDictionary *modifierCodes=@{@"CONTROL":@(GLFW_KEY_LEFT_CONTROL),@"SHIFT":@(GLFW_KEY_LEFT_SHIFT),@"ALT":@(GLFW_KEY_LEFT_ALT)};
        NSNumber *modifier=modifierCodes[suffix];BOOL modifierSuffix=modifier!=nil||[suffix isEqual:@"NONE"];
        NSString *bindingLine=modifierSuffix&&[line rangeOfString:@":"].location!=NSNotFound?[line substringToIndex:line.length-suffix.length-1]:line;
        NSString *beforeSuffix=[[bindingLine componentsSeparatedByString:@":"] lastObject];
        if([bindingLine rangeOfString:@":"].location==NSNotFound|| (modifierSuffix&&![beforeSuffix hasPrefix:@"key.keyboard."]&&![beforeSuffix hasPrefix:@"key.mouse."]&&![beforeSuffix hasPrefix:@"scancode."])){bindingLine=line;modifier=nil;}
        NSRange sep=[bindingLine rangeOfString:@":" options:NSBackwardsSearch];
        if(sep.location==NSNotFound||sep.location<4||sep.location+1>=line.length)continue;
        NSString *name=[line substringWithRange:NSMakeRange(4,sep.location-4)];
        NSString *value=[[bindingLine substringFromIndex:sep.location+1] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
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
        if(code!=0&&code!=GLFW_KEY_UNKNOWN){NSMutableDictionary *entry=[@{@"name":name,@"value":value,@"code":@(code)} mutableCopy];if(modifier){entry[@"modifiers"]=@[modifier];entry[@"value"]=[NSString stringWithFormat:@"%@ + %@",[suffix isEqual:@"CONTROL"]?@"Ctrl":[suffix capitalizedString],value];}[out addObject:entry];}
        else if(unbound)[out addObject:@{@"name":name,@"value":value,@"code":@0,@"unbound":@YES}];
        if(out.count>=2048)break;
    }
    return [out sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];}];
}

NSInteger DragonBindingCategory(NSString *name){
    NSString *n=name.lowercaseString;
    NSArray *vanilla=@[@"key.forward",@"key.left",@"key.back",@"key.right",@"key.jump",@"key.sneak",@"key.sprint",@"key.inventory",@"key.attack",@"key.use",@"key.drop",@"key.chat",@"key.playerlist",@"key.pickitem",@"key.command",@"key.screenshot",@"key.toggleperspective",@"key.smoothcamera",@"key.fullscreen",@"key.spectatoroutlines",@"key.swapoffhand",@"key.advancements",@"key.socialinteractions",@"key.save_toolbar_activator",@"key.load_toolbar_activator"];
    if([vanilla containsObject:n]||[n hasPrefix:@"key.hotbar."])return 0;
    for(NSString *prefix in @[@"key.dbc.",@"key.jrmcore.",@"key.jbra.",@"key.jinryuu.",@"dbc.",@"jrmcore.",@"jbra.",@"jinryuu."])if([n hasPrefix:prefix])return 1;
    NSArray *dbc=@[@"charge",@"ki charge",@"charge energy",@"release energy",@"energy release",@"select technique",@"ki technique",@"technique selection",@"change technique",@"next technique",@"turbo",@"ascend",@"ascending",@"descend",@"descend form",@"scouter",@"ki sense",@"action menu",@"action_menu",@"sagas",@"saga system",@"saga menu",@"mission system",@"mission system screen",@"story system",@"story system screen",@"character sheet",@"character_sheet",@"2nd fn",@"2nd fn key",@"2nd function",@"second function",@"energy control/flight",@"energy control flight",@"3rd fn",@"3rd fn key",@"3rd function",@"bloodline power on",@"bloodline power off",@"data sheet",@"info panel"];
    if([dbc containsObject:n])return 1;
    return 2;
}
NSString *DragonBindingDisplayName(NSString *name){
    if(![name isKindOfClass:NSString.class])return @"";
    NSDictionary *known=@{@"key.inventory":@"dragon.binding.inventory",@"key.jump":@"dragon.binding.jump",@"key.attack":@"dragon.binding.attack",@"key.use":@"dragon.binding.use",@"key.sneak":@"dragon.binding.sneak",@"key.sprint":@"dragon.binding.sprint",@"key.drop":@"dragon.binding.drop",@"key.chat":@"dragon.binding.chat",@"key.toggleperspective":@"dragon.binding.perspective",@"key.forward":@"dragon.binding.forward",@"key.back":@"dragon.binding.back",@"key.left":@"dragon.binding.left",@"key.right":@"dragon.binding.right"};
    NSString *key=known[name.lowercaseString];if(key)return localize(key,nil);
    NSDictionary *legacy=@{@"2nd fn":@"dragon.r13.second_fn",@"3rd fn":@"dragon.r13.third_fn",@"action menu":@"dragon.r13.action_menu",@"energy control flight":@"dragon.r13.flight",@"energy control/flight":@"dragon.r13.flight",@"energy release":@"dragon.r13.release",@"story system":@"dragon.r13.story",@"bloodline power on":@"dragon.r13.blood_on",@"bloodline power off":@"dragon.r13.blood_off",@"data sheet":@"dragon.r13.data",@"info panel":@"dragon.r13.info"};
    key=legacy[name.lowercaseString];return key?localize(key,nil):name;
}

NSDictionary *DragonResolveBindingEntry(NSArray<NSDictionary *> *catalog,NSString *action){
    if(![action isKindOfClass:NSString.class]||!action.length)return nil;
    NSMutableSet *keys=[NSMutableSet new];NSDictionary *candidate=nil;
    for(NSDictionary *entry in catalog)if([entry[@"name"] isKindOfClass:NSString.class]&&[entry[@"name"] caseInsensitiveCompare:action]==NSOrderedSame&&[entry[@"code"] isKindOfClass:NSNumber.class]){
        [keys addObject:@[entry[@"code"],entry[@"modifiers"]?:@[]]];candidate=entry;
    }
    return keys.count==1?candidate:nil;
}
NSNumber *DragonResolveModBinding(NSArray<NSDictionary *> *catalog,NSString *action){
    NSNumber *unique=DragonResolveBindingEntry(catalog,action)[@"code"];return unique.intValue!=GLFW_KEY_UNKNOWN?unique:nil;
}

NSString *DragonBindingFriendlyName(NSString *name){
    NSString *display=DragonBindingDisplayName(name);if(![display isEqual:name])return display;
    if(![name isKindOfClass:NSString.class])return @"";
    NSString *s=name;
    if([s hasPrefix:@"key."])s=[s substringFromIndex:4];
    if([s hasPrefix:@"gui."])s=[s substringFromIndex:4];
    s=[s stringByReplacingOccurrencesOfString:@"([a-z])([A-Z])" withString:@"$1 $2" options:NSRegularExpressionSearch range:NSMakeRange(0,s.length)];
    s=[s stringByReplacingOccurrencesOfString:@"[._:/-]+" withString:@" " options:NSRegularExpressionSearch range:NSMakeRange(0,s.length)];
    s=[s stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    return s.length?[[s substringToIndex:1].uppercaseString stringByAppendingString:[s substringFromIndex:1]]:name;
}
static NSData *DragonJarData(UZKArchive *archive, NSDictionary *files,NSString *path,NSUInteger limit){
    if(![path isKindOfClass:NSString.class]||!path.length||[path hasPrefix:@"/"]||[path.pathComponents containsObject:@".."])return nil;
    UZKFileInfo *info=files[path];if(!info||info.isDirectory||info.isEncryptedWithPassword||info.uncompressedSize>limit)return nil;
    NSData *data=[archive extractData:info error:nil];return data.length<=limit?data:nil;
}
static NSDictionary *DragonJarJSON(UZKArchive *a,NSDictionary *f,NSString *path){
    NSData *d=DragonJarData(a,f,path,512*1024);id obj=d?[NSJSONSerialization JSONObjectWithData:d options:0 error:nil]:nil;return [obj isKindOfClass:NSDictionary.class]?obj:nil;
}
static UIImage *DragonJarIcon(UZKArchive *a,NSDictionary *f,NSString *path){
    NSData *d=DragonJarData(a,f,path,1024*1024);if(!d.length)return nil;
    CGImageSourceRef source=CGImageSourceCreateWithData((__bridge CFDataRef)d,NULL);if(!source)return nil;
    NSDictionary *properties=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,0,NULL));
    if([properties[(__bridge NSString *)kCGImagePropertyPixelWidth] unsignedLongLongValue]>4096||[properties[(__bridge NSString *)kCGImagePropertyPixelHeight] unsignedLongLongValue]>4096){CFRelease(source);return nil;}
    CGImageRef thumb=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@144,(__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform:@YES});
    UIImage *image=thumb?[UIImage imageWithCGImage:thumb]:nil;if(thumb)CGImageRelease(thumb);CFRelease(source);return image;
}
static NSString *DragonTOMLString(NSString *s,NSString *key){
    NSString *pattern=[NSString stringWithFormat:@"(?m)^\\s*%@\\s*=\\s*\"([^\"\\r\\n]+)\"",key];
    NSRegularExpression *re=[NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
    NSTextCheckingResult *m=[re firstMatchInString:s?:@"" options:0 range:NSMakeRange(0,s.length)];
    return m?[s substringWithRange:[m rangeAtIndex:1]]:nil;
}
static NSArray *DragonJarMetadata(NSString *path,NSSet *bindingIDs){
    UZKArchive *a=[[UZKArchive alloc] initWithPath:path error:nil];if(!a)return @[];
    NSArray *listing=[a listFileInfo:nil];if(listing.count>60000)return @[];
    NSMutableDictionary *files=[NSMutableDictionary new];for(UZKFileInfo *f in listing)if(f.filename.length)files[f.filename]=f;
    NSMutableArray *mods=[NSMutableArray new];
    NSDictionary *fabric=DragonJarJSON(a,files,@"fabric.mod.json");
    if(fabric){id icon=fabric[@"icon"];if([icon isKindOfClass:NSDictionary.class])icon=[icon allValues].firstObject;[mods addObject:@{@"id":fabric[@"id"]?:@"",@"name":fabric[@"name"]?:fabric[@"id"]?:@"",@"logo":[icon isKindOfClass:NSString.class]?icon:@""}];}
    NSData *legacy=DragonJarData(a,files,@"mcmod.info",512*1024);
    id legacyObj=legacy?[NSJSONSerialization JSONObjectWithData:legacy options:0 error:nil]:nil;
    NSArray *legacyMods=[legacyObj isKindOfClass:NSArray.class]?legacyObj:([legacyObj isKindOfClass:NSDictionary.class]&&[legacyObj[@"modList"] isKindOfClass:NSArray.class]?legacyObj[@"modList"]:@[]);
    for(id mod in legacyMods)if([mod isKindOfClass:NSDictionary.class])[mods addObject:@{@"id":mod[@"modid"]?:@"",@"name":mod[@"name"]?:mod[@"modid"]?:@"",@"logo":mod[@"logoFile"]?:@""}];
    NSData *toml=DragonJarData(a,files,@"META-INF/mods.toml",512*1024);
    NSString *raw=toml?[[NSString alloc] initWithData:toml encoding:NSUTF8StringEncoding]:nil;
    NSArray *blocks=[raw componentsSeparatedByString:@"[[mods]]"];
    for(NSUInteger i=1;i<blocks.count;i++){NSString *block=[blocks[i] componentsSeparatedByString:@"[["].firstObject;NSString *mid=DragonTOMLString(block,@"modId");if(mid.length)[mods addObject:@{@"id":mid,@"name":DragonTOMLString(block,@"displayName")?:mid,@"logo":DragonTOMLString(block,@"logoFile")?:@""}];}
    NSMutableArray *result=[NSMutableArray new];
    for(NSDictionary *m in mods){
        NSString *mid=m[@"id"],*name=m[@"name"];if(![mid isKindOfClass:NSString.class]||!mid.length||![name isKindOfClass:NSString.class])continue;
        NSString *base=[NSString stringWithFormat:@"assets/%@/lang/",mid.lowercaseString];NSMutableDictionary *lang=[NSMutableDictionary new];
        for(NSString *file in @[@"en_US.lang",@"en_us.lang",@"en_us.json",@"pt_BR.lang",@"pt_br.lang",@"pt_br.json"]){
            NSData *d=DragonJarData(a,files,[base stringByAppendingString:file],512*1024);if(!d.length)continue;
            if([file hasSuffix:@".json"]){id obj=[NSJSONSerialization JSONObjectWithData:d options:0 error:nil];if([obj isKindOfClass:NSDictionary.class])for(NSString *k in obj)if([obj[k] isKindOfClass:NSString.class]&&[obj[k] length]<=256&&([bindingIDs containsObject:k]||[bindingIDs containsObject:obj[k]])){lang[k]=obj[k];if([bindingIDs containsObject:obj[k]])lang[obj[k]]=obj[k];}}
            else{NSString *txt=[[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];for(NSString *line in [txt componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]){NSRange eq=[line rangeOfString:@"="];if(eq.location!=NSNotFound&&eq.location>0&&![line hasPrefix:@"#"]){NSString *key=[line substringToIndex:eq.location],*value=[line substringFromIndex:eq.location+1];if(value.length<=256&&([bindingIDs containsObject:key]||[bindingIDs containsObject:value])){lang[key]=value;if([bindingIDs containsObject:value])lang[value]=value;}}}}
        }
        NSMutableDictionary *item=[@{@"id":mid.lowercaseString,@"modName":name,@"lang":lang} mutableCopy];NSString *logo=[m[@"logo"] isKindOfClass:NSString.class]?m[@"logo"]:@"";if([logo hasPrefix:@"/"])logo=[logo substringFromIndex:1];UIImage *icon=DragonJarIcon(a,files,logo);NSMutableArray *candidates=[@[[NSString stringWithFormat:@"assets/%@/logo.png",mid.lowercaseString],[NSString stringWithFormat:@"assets/%@/icon.png",mid.lowercaseString],[NSString stringWithFormat:@"assets/%@/textures/gui/logo.png",mid.lowercaseString],[NSString stringWithFormat:@"assets/%@/textures/gui/icon.png",mid.lowercaseString]] mutableCopy];if(mods.count==1)[candidates addObjectsFromArray:@[@"logo.png",@"icon.png",@"mod.png"]];if(!icon)for(NSString *candidate in candidates){icon=DragonJarIcon(a,files,candidate);if(icon)break;}if(icon)item[@"modIcon"]=icon;[result addObject:item];
        if(result.count>=32)break;
    }return result;
}
NSArray<NSDictionary *> *DragonEnrichBindingCatalog(NSArray<NSDictionary *> *catalog,NSString *directory){
    // Called on the picker worker queue. Cache only bounded metadata and thumbnails.
    static NSMutableDictionary *cache;static NSString *cachedDirectory;static NSSet *cachedIDs;
    @synchronized(NSFileManager.defaultManager){
        NSMutableSet *ids=[NSMutableSet new];for(NSDictionary *entry in catalog)if([entry[@"name"] isKindOfClass:NSString.class])[ids addObject:entry[@"name"]];
        if(![cachedDirectory isEqual:directory]||![cachedIDs isEqual:ids]){cache=[NSMutableDictionary new];cachedDirectory=[directory copy];cachedIDs=ids.copy;}
        if(!directory.length)return catalog;
        NSArray *names=[[NSFileManager.defaultManager contentsOfDirectoryAtPath:directory error:nil] sortedArrayUsingSelector:@selector(compare:)];
        NSMutableArray *mods=[NSMutableArray new];NSMutableSet *seen=[NSMutableSet new];NSUInteger count=0;
        for(NSString *name in names){if(![name.pathExtension.lowercaseString isEqual:@"jar"])continue;if(++count>512)break;
            @autoreleasepool{NSString *path=[directory stringByAppendingPathComponent:name];NSDictionary *attrs=[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];if(![attrs[NSFileType] isEqual:NSFileTypeRegular])continue;
                NSString *stamp=[NSString stringWithFormat:@"%@/%@",attrs[NSFileModificationDate],attrs[NSFileSize]];NSDictionary *old=cache[name];NSArray *meta=[old[@"stamp"] isEqual:stamp]?old[@"mods"]:DragonJarMetadata(path,cachedIDs);
                cache[name]=@{@"stamp":stamp,@"mods":meta?:@[]};[seen addObject:name];[mods addObjectsFromArray:meta?:@[]];}
        }
        for(NSString *name in cache.allKeys)if(![seen containsObject:name])[cache removeObjectForKey:name];
        NSMutableArray *out=[NSMutableArray new];
        for(NSDictionary *entry in catalog){NSMutableDictionary *e=[entry mutableCopy];NSString *key=entry[@"name"];e[@"display"]=DragonBindingFriendlyName(key);
            if(DragonBindingCategory(key)!=0){NSMutableArray *matches=[NSMutableArray new];NSString *lower=key.lowercaseString;
                for(NSDictionary *mod in mods){NSString *mid=mod[@"id"];if(mod[@"lang"][key]||[lower hasPrefix:[NSString stringWithFormat:@"key.%@.",mid]]||[lower hasPrefix:[NSString stringWithFormat:@"key.%@_",mid]]||[lower hasPrefix:[mid stringByAppendingString:@"."]]||[lower hasPrefix:[mid stringByAppendingString:@":"]]||[lower hasPrefix:[mid stringByAppendingString:@"_"]])[matches addObject:mod];}
                if(matches.count==1){NSDictionary *m=matches.firstObject;e[@"modID"]=m[@"id"];e[@"modName"]=m[@"modName"];NSString *mid=m[@"id"];if([@[@"dbc",@"dragonblockc",@"jrmcore",@"jbra",@"jinryuujrmcore",@"jinryuudragonblockc",@"jinryuujbra"] containsObject:mid])e[@"dbcFamily"]=@YES;if(m[@"modIcon"])e[@"modIcon"]=m[@"modIcon"];NSString *translated=m[@"lang"][key];if(translated.length&&[DragonBindingDisplayName(key) isEqual:key])e[@"display"]=translated;}
            }[out addObject:e];
        }return out;
    }
}
