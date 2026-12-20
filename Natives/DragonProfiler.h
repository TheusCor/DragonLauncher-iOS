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

// Only summarize immutable completed data, on the file writer queue.
static NSString *DragonReportSummary(NSArray<NSDictionary *> *rows) {
    double seconds=0,swaps=0,maxGap=0,peak=-1,cpu=0,cpuSeconds=0;
    NSUInteger observed=0,dropped=0,over50=0,over100=0,worst=0;
    for(NSDictionary *row in rows){
        double dt=[row[@"seconds"] doubleValue];
        seconds+=dt;
        swaps+=[row[@"swaps"] doubleValue];
        if([row[@"intervals"] unsignedLongLongValue])observed++;
        maxGap=MAX(maxGap,[row[@"max_ms"] doubleValue]);
        dropped+=[row[@"dropped"] unsignedIntegerValue];
        over50+=[row[@"over50"] unsignedIntegerValue];
        over100+=[row[@"over100"] unsignedIntegerValue];
        worst=MAX(worst,[row[@"thermal"] unsignedIntegerValue]);
        if([row[@"memory_mib"] isKindOfClass:NSNumber.class])
            peak=MAX(peak,[row[@"memory_mib"] doubleValue]);
        if([row[@"cpu_pct"] isKindOfClass:NSNumber.class]){
            cpu+=dt*[row[@"cpu_pct"] doubleValue];
            cpuSeconds+=dt;
        }
    }
    if(seconds<=0)return @"Sem tempo de jogo medido.";
    NSMutableString *text=[NSMutableString stringWithFormat:@"%.0f s de partida",seconds];
    if(observed){
        [text appendFormat:@"\n%.1f FPS estimados · maior intervalo %.0f ms",swaps/seconds,maxGap];
        [text appendFormat:@"\nPausas ≥ 50 ms: %lu (≥ 100 ms: %lu)",(unsigned long)over50,(unsigned long)over100];
    }else [text appendString:@"\nFPS indisponível nesta captura."];
    if(peak>=0)[text appendFormat:@"\nPico de memória: %.0f MiB",peak];
    if(cpuSeconds>0)[text appendFormat:@"\nCPU média do processo: %.0f%%",cpu/cpuSeconds];
    NSArray *states=@[@"nominal",@"moderado",@"sério",@"crítico"];
    [text appendFormat:@"\nPior estado térmico: %@",worst<states.count?states[worst]:@"desconhecido"];
    if(dropped || observed<rows.count)
        [text appendFormat:@"\nMedição parcial · %lu/%lu janelas com intervalos · %lu perdas",
            (unsigned long)observed,(unsigned long)rows.count,(unsigned long)dropped];
    return text;
}

@interface DragonProfiler : NSObject
@property(nonatomic,strong) NSMutableArray<NSDictionary *> *samples;
@property(nonatomic,strong) NSURL *file,*completedFile;
@property(nonatomic,copy) NSString *summary;
@property(nonatomic,copy) void (^didFinishSaving)(void);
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
    self.completedFile=nil;self.summary=nil;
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
    NSString *revision=[NSBundle.mainBundle objectForInfoDictionaryKey:@"DragonBuildRevision"]?:@"P1.2";
    NSDictionary *payload=@{@"schema":@1,@"source":@"device",@"scenario":@"gameplay",
                            @"revision":revision,@"samples":[self.samples copy]};
    dispatch_async(writer,^{
        @autoreleasepool {
            NSURL *dir=file.URLByDeletingLastPathComponent;
            NSData *json=[NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
            BOOL ok=json && [NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES
                attributes:nil error:NULL] && [json writeToURL:file options:NSDataWritingAtomic error:NULL];
            if(ok)[file setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
            NSString *summary=ok && final?DragonReportSummary(payload[@"samples"]):nil;
            dispatch_async(dispatch_get_main_queue(),^{
                if(self.generation!=generation)return;
                if(!ok)self.status=@"Falha ao gravar JSON";
                if(ok && final){
                    self.completedFile=file;
                    self.summary=summary;
                    self.status=@"Salvo · segure para ver";
                }
                if(final && self.didFinishSaving)self.didFinishSaving();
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
