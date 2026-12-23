#pragma once
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <time.h>
#include <stdlib.h>
#include <math.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>

// A single-use opt-in. Consume the preference before JLI launch so a bad
// runtime cannot leave the next game launch dependent on this agent.
static inline BOOL DragonProbeEnabled(void) {
    return [NSUserDefaults.standardUserDefaults boolForKey:@"org.theuscor.dragonlauncher.probe8"];
}
static inline void DragonSetProbe(BOOL on) {
    [NSUserDefaults.standardUserDefaults setBool:on forKey:@"org.theuscor.dragonlauncher.probe8"];
}
static inline const void *DragonProbeKey(void) {
    return (const void *)sel_registerName("dragonProbeDirectoryP10");
}
static inline NSString *DragonProbeDirectory(void) {
    return objc_getAssociatedObject(NSProcessInfo.processInfo,DragonProbeKey());
}
static inline BOOL DragonProbeLaunched(void) { return DragonProbeDirectory()!=nil; }
static inline NSString *DragonProbePrepare(BOOL compatible) {
    objc_setAssociatedObject(NSProcessInfo.processInfo,DragonProbeKey(),nil,OBJC_ASSOCIATION_COPY);
    if(!compatible || !DragonProbeEnabled())return nil;
    DragonSetProbe(NO);
    NSString *jar=[NSBundle.mainBundle pathForResource:@"DragonProbe" ofType:@"jar"];
    if(!jar || [jar containsString:@"="])return nil;
    NSString *dir=[NSTemporaryDirectory() stringByAppendingPathComponent:
        [@"DragonProbe-" stringByAppendingString:NSUUID.UUID.UUIDString]];
    if(![NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:NO
        attributes:@{NSFilePosixPermissions:@0700} error:NULL])return nil;
    objc_setAssociatedObject(NSProcessInfo.processInfo,DragonProbeKey(),dir,OBJC_ASSOCIATION_COPY);
    return [NSString stringWithFormat:@"-javaagent:%@=%@",jar,dir];
}
