#pragma once
// Private to SurfaceViewController.m. UIKit and session state stay on the main queue.
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <sys/resource.h>
#include "DragonBenchmark.h"

extern void DragonCaptureSetActive(bool enabled);
extern DragonBenchmarkSample DragonCaptureRead(void);

static double DragonProcessSeconds(void) {
    struct rusage r;
    if(getrusage(RUSAGE_SELF,&r)!=0)return -1;
    return (double)r.ru_utime.tv_sec+r.ru_stime.tv_sec+
        (r.ru_utime.tv_usec+r.ru_stime.tv_usec)/1000000.;
}

@interface DragonProfiler : NSObject
@property(nonatomic,strong) NSMutableArray<NSDictionary *> *samples;
@property(nonatomic,strong) NSURL *file;
@property(nonatomic,copy) NSString *status;
@property(nonatomic) double remaining,previousCPU;
@property(nonatomic) BOOL running,recording;
@property(nonatomic) NSUInteger generation;
- (void)start:(NSUInteger)seconds;
- (void)pause;
- (void)resume;
- (void)finish;
- (void)collect:(double)seconds memory:(NSNumber *)memory;
@end

@implementation DragonProfiler
- (void)start:(NSUInteger)seconds {
    if(self.running)return;
    NSURL *root=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    if(!root){self.status=@"Arquivos indisponíveis";return;}
    self.generation++;
    self.samples=[NSMutableArray array];
    self.remaining=seconds;
    self.running=YES;
    NSString *name=[NSString stringWithFormat:@"Dragon-%@.json",NSUUID.UUID.UUIDString];
    self.file=[[root URLByAppendingPathComponent:@"DragonReports" isDirectory:YES] URLByAppendingPathComponent:name];
    self.status=@"Aguardando partida";
}
- (void)save:(BOOL)final {
    // Serialize only immutable copies, off the UI and swap threads, in FIFO order.
    if(!self.samples.count)return;
    static dispatch_queue_t writer;
    static dispatch_once_t token;
    dispatch_once(&token,^{writer=dispatch_queue_create("org.theuscor.dragonlauncher.reports",DISPATCH_QUEUE_SERIAL);});
    NSURL *file=self.file;
    NSUInteger generation=self.generation;
    NSString *revision=[NSBundle.mainBundle objectForInfoDictionaryKey:@"DragonBuildRevision"]?:@"P1";
    NSDictionary *payload=@{@"schema":@1,@"source":@"device",@"scenario":@"gameplay",
                            @"revision":revision,@"samples":[self.samples copy]};
    dispatch_async(writer,^{
        @autoreleasepool {
            NSURL *dir=file.URLByDeletingLastPathComponent;
            NSData *json=[NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
            BOOL ok=json && [NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES
                attributes:nil error:NULL] && [json writeToURL:file options:NSDataWritingAtomic error:NULL];
            if(ok)[file setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
            dispatch_async(dispatch_get_main_queue(),^{
                if(self.generation!=generation)return;
                if(!ok)self.status=@"Falha ao gravar JSON";
                else if(final)self.status=@"Salvo em DragonReports";
            });
        }
    });
}
- (void)pause {
    if(!self.recording)return;
    self.recording=NO;
    DragonCaptureSetActive(false);
    self.status=@"Pausado no menu";
    [self save:NO];
}
- (void)resume {
    if(!self.running || self.recording)return;
    self.previousCPU=DragonProcessSeconds();
    self.recording=YES;
    self.status=@"Coletando";
    DragonCaptureSetActive(true);
}
- (void)finish {
    if(!self.running)return;
    if(self.recording)DragonCaptureSetActive(false);
    self.running=self.recording=NO;
    self.status=self.samples.count?@"Salvando…":@"Sem amostras";
    [self save:YES];
}
- (void)collect:(double)seconds memory:(NSNumber *)memory {
    if(!self.recording || seconds<1)return;
    DragonBenchmarkSample s=DragonCaptureRead();
    double cpu=DragonProcessSeconds();
    id percent=self.previousCPU>=0 && cpu>=self.previousCPU ?
        @((cpu-self.previousCPU)*100./seconds) : (id)NSNull.null;
    self.previousCPU=cpu;
    [self.samples addObject:@{@"seconds":@(seconds),@"swaps":@(s.swaps),@"intervals":@(s.intervals),
        @"dropped":@(s.dropped),@"p50_ms":@(s.p50_ms),@"p95_ms":@(s.p95_ms),@"p99_ms":@(s.p99_ms),
        @"max_ms":@(s.max_ms),@"over50":@(s.stalls50),@"over100":@(s.stalls100),
        @"thermal":@(NSProcessInfo.processInfo.thermalState),@"memory_mib":memory?:NSNull.null,
        @"cpu_pct":percent}];
    self.remaining-=seconds;
    if(self.remaining<=0 || self.samples.count>=1800)[self finish];
    else if(self.samples.count%30==0)[self save:NO];
}
@end
