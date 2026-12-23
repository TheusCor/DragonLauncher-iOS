#pragma once
// Private to SurfaceViewController.m. UIKit and session state stay on the main queue.
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <sys/resource.h>
#include "DragonBenchmark.h"
#import "DragonTraceReader.h"
#include "DragonGuide.h"
#include <time.h>
#import "DragonOptimizer.h"

extern void DragonCaptureSetActive(bool enabled);
extern DragonBenchmarkSample DragonCaptureRead(void);
extern const char *DragonCaptureRenderer(void);

// One instance per capture, accessed exclusively on the serial writer queue.
// Encode only the suffix. Every file on disk remains a standalone atomic JSON.
@interface DragonReportBuffer : NSObject
@property(nonatomic,strong) NSMutableData *prefix;
@property(nonatomic) NSUInteger count;
- (NSData *)encode:(NSDictionary *)payload;
@end
@implementation DragonReportBuffer
- (NSData *)encode:(NSDictionary *)payload {
    NSArray *rows=payload[@"samples"];
    if(!self.prefix){
        NSMutableDictionary *metadata=[payload mutableCopy];
        [metadata removeObjectForKey:@"samples"];
        NSData *head=[NSJSONSerialization dataWithJSONObject:metadata options:0 error:NULL];
        if(!head.length)return nil;
        self.prefix=[head mutableCopy];
        self.prefix.length-=1;
        [self.prefix appendData:[@",\"samples\":[" dataUsingEncoding:NSUTF8StringEncoding]];
    }
    if(rows.count<self.count)return nil;
    if(rows.count>self.count){
        NSArray *next=[rows subarrayWithRange:NSMakeRange(self.count,rows.count-self.count)];
        NSData *batch=[NSJSONSerialization dataWithJSONObject:next options:0 error:NULL];
        if(batch.length<2)return nil;
        if(self.count)[self.prefix appendBytes:"," length:1];
        [self.prefix appendBytes:((const uint8_t *)batch.bytes)+1 length:batch.length-2];
        self.count=rows.count;
    }
    NSMutableData *file=[self.prefix mutableCopy];
    [file appendBytes:"]}" length:2];
    return file;
}
@end

static double DragonProcessSeconds(void) {
    struct rusage r;
    if(getrusage(RUSAGE_SELF,&r)!=0)return -1;
    return (double)r.ru_utime.tv_sec+r.ru_stime.tv_sec+
        (r.ru_utime.tv_usec+r.ru_stime.tv_usec)/1000000.;
}

// Only summarize immutable completed data, on the file writer queue.
static NSString *DragonReportSummary(NSArray<NSDictionary *> *rows) {
    double seconds=0,swaps=0,maxGap=0,peak=-1,cpu=0,cpuSeconds=0;
    double hot=0,paced=0,threadCPU=0,threadTime=0;
    double present=0,outside=0;NSUInteger split=0;
    NSUInteger eventLoss=0,inside=0,outsideCount=0,observed=0,dropped=0,over50=0,over100=0,worst=0;
    for(NSDictionary *row in rows){
        double dt=[row[@"seconds"] doubleValue];
        seconds+=dt;
        if([row[@"thermal"] integerValue]>=2)hot+=dt;
        paced+=[row[@"paced_ms"] doubleValue];
        eventLoss+=[row[@"events_dropped"] unsignedIntegerValue];
        for(NSDictionary *ev in row[@"events"]){
            if([ev[@"thread_cpu_ms"] isKindOfClass:NSNumber.class]){
                threadCPU+=[ev[@"thread_cpu_ms"] doubleValue];
                threadTime+=[ev[@"duration_ms"] doubleValue];
            }
            if([ev[@"present_ms"] isKindOfClass:NSNumber.class]){
                if([ev[@"present_ms"] doubleValue]>=[ev[@"outside_ms"] doubleValue])inside++;
                else outsideCount++;
            }
        }
        split+=[row[@"split_count"] unsignedIntegerValue];
        present+=[row[@"present_ms"] doubleValue];
        outside+=[row[@"outside_ms"] doubleValue];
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
    if(split)[text appendFormat:@"\nApresentação %.1f ms · fora %.1f ms",present/split,outside/split];
    if(inside+outsideCount)[text appendFormat:@"\nPausas por trecho predominante · fora %lu · apresentação %lu",(unsigned long)outsideCount,(unsigned long)inside];
    if(eventLoss)[text appendFormat:@"\n%lu pausas sem detalhe",(unsigned long)eventLoss];
    if(peak>=0)[text appendFormat:@"\nPico de memória: %.0f MiB",peak];
    if(cpuSeconds>0)[text appendFormat:@"\nCPU média do processo: %.0f%%",cpu/cpuSeconds];
    NSArray *states=@[@"nominal",@"moderado",@"sério",@"crítico"];
    [text appendFormat:@"\nPior estado térmico: %@",worst<states.count?states[worst]:@"desconhecido"];
    [text appendFormat:@"\nSério ou crítico · %.0f%% da sessão",100*hot/seconds];
    if(paced>0)[text appendFormat:@"\nLimite térmico · %.2f s de espera",paced/1000.];
    if(threadTime>0)[text appendFormat:@"\nCPU da thread nas pausas · %.0f%%",100*threadCPU/threadTime];
    if(dropped || observed<rows.count)
        [text appendFormat:@"\nMedição parcial · %lu/%lu janelas com intervalos · %lu perdas",
            (unsigned long)observed,(unsigned long)rows.count,(unsigned long)dropped];
    if([rows.firstObject[@"phase"] intValue]){
        NSUInteger count=0,client=0,server=0;
        for(NSDictionary *row in rows)for(NSArray *point in row[@"probe"]){
            count++;
            if([point[1] intValue]>=0)client++;
            if([point[2] intValue]>=0)server++;
        }
        [text appendFormat:@"\nGuia · etapa %d/6",[rows.lastObject[@"phase"] intValue]];
        if(count)[text appendFormat:@"\nJava · %lu cliente · %lu servidor",(unsigned long)client,(unsigned long)server];
        else [text appendString:@"\nSem amostras Java · análise nativa"];
    }else if(![rows.firstObject[@"block"] intValue] && seconds>=240 && seconds<=242){
        BOOL complete=!dropped && !eventLoss && worst<3 && observed==rows.count && cpuSeconds==seconds;
        for(NSDictionary *r in rows)
            if(![r[@"intervals"] isEqual:r[@"split_count"]])complete=NO;
        if(complete){
            int hits=(swaps/seconds>=45)+(over50<100)+(maxGap<150)+(cpu/cpuSeconds<125);
            [text appendFormat:@"\nMetas P9 · %d de 4",hits];
        }else [text appendString:@"\nMetas P9 · inconclusivas"];
    }
    if([rows.firstObject[@"block"] intValue]){
        double dt[4]={0},rate[4]={0},stalls[4]={0};
        NSInteger firstHeat=[rows.firstObject[@"thermal"] integerValue];
        BOOL valid=!eventLoss && !dropped && firstHeat<2;
        for(NSDictionary *r in rows){
            int i=[r[@"block"] intValue]-1;
            if(i<0 || i>3){valid=NO;break;}
            dt[i]+=[r[@"seconds"] doubleValue];
            rate[i]+=[r[@"swaps"] doubleValue];
            stalls[i]+=[r[@"over50"] doubleValue];
            if([r[@"thermal"] integerValue]!=firstHeat || ![r[@"intervals"] unsignedIntegerValue] ||
               ![r[@"intervals"] isEqual:r[@"split_count"]])valid=NO;
        }
        for(int i=0;i<4;i++)if(dt[i]<58 || dt[i]>62)valid=NO;
        if(valid && seconds>=240){
            for(int i=0;i<2;i++){
                double duration=dt[i]+dt[3-i];
                [text appendFormat:@"\n%@ · %.1f FPS est. · %.1f pausas/min",i?@"Economia":@"P4",
                  (rate[i]+rate[3-i])/duration,60*(stalls[i]+stalls[3-i])/duration];
            }
            [text appendString:@"\nCompare apenas com percurso equivalente."];
        }else [text appendString:@"\nA/B inconclusivo · confira duração, cobertura e temperatura."];
    }
    return text;
}

@interface DragonProfiler : NSObject
@property(nonatomic,strong) NSMutableArray<NSDictionary *> *samples;
@property(nonatomic,strong) NSURL *file,*completedFile;
@property(nonatomic,copy) NSString *summary;
@property(nonatomic,copy) void (^didFinishSaving)(void);
@property(nonatomic,copy) NSString *status;
@property(nonatomic) double remaining,previousCPU;
@property(nonatomic) BOOL running,recording,guided;
@property(nonatomic,strong) DragonTraceReader *trace;
@property(nonatomic) NSUInteger generation,segment;
@property(nonatomic) uint64_t origin;
@property(nonatomic) int capFPS;
@property(nonatomic) double pacedMS;
@property(nonatomic,copy) NSString *policy;
@property(nonatomic,strong) DragonReportBuffer *buffer;
@property(nonatomic,copy) NSString *renderer;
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
    self.buffer=[DragonReportBuffer new];
    self.renderer=nil;
    self.capFPS=0;self.pacedMS=0;
    self.guided=seconds==360;
    self.trace=self.guided?[DragonTraceReader new]:nil;
    self.remaining=seconds==241?240:seconds;
    self.policy=seconds==240?@"abba":DragonPolicyName();
    self.origin=clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
    self.segment=0;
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
    NSString *revision=[NSBundle.mainBundle objectForInfoDictionaryKey:@"DragonBuildRevision"]?:@"P10";
    DragonReportBuffer *buffer=self.buffer;
    NSDictionary *payload=@{@"schema":@3,@"profile":self.policy,@"renderer":self.renderer?:@"unknown",@"source":@"device",@"scenario":@"gameplay",
                            @"revision":revision,@"samples":[self.samples copy]};
    dispatch_async(writer,^{
        @autoreleasepool {
            NSURL *dir=file.URLByDeletingLastPathComponent;
            NSData *json=[buffer encode:payload];
            BOOL ok=json && [NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES
                attributes:nil error:NULL] && [json writeToURL:file options:NSDataWritingAtomic error:NULL];
            if(ok)[file setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
            NSString *summary=ok && final?[NSString stringWithFormat:@"%@ · %@",[payload[@"renderer"] uppercaseString],DragonReportSummary(payload[@"samples"])]:nil;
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
    [self.trace stop];
    self.status=@"Pausado no menu";
    [self save:NO];
}
- (void)resume {
    if(!self.running || self.recording)return;
    if(!self.renderer)self.renderer=[NSString stringWithUTF8String:DragonCaptureRenderer()];
    self.previousCPU=DragonProcessSeconds();
    self.segment++;
    self.recording=YES;
    self.status=@"Coletando";
    [self.trace startAt:self.origin];
    DragonCaptureSetActive(true);
}
- (void)finish {
    if(!self.running)return;
    if(self.recording)DragonCaptureSetActive(false);
    [self.trace stop];
    self.running=self.recording=NO;
    self.status=self.samples.count?@"Salvando…":@"Sem amostras";
    [self save:YES];
}
- (void)collect:(double)seconds memory:(NSNumber *)memory {
    if(!self.recording || seconds<1)return;
    DragonBenchmarkSample s=DragonCaptureRead();
    double windowEnd=(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)-self.origin)/1e6;
    NSArray *points=[self.trace takeUntil:windowEnd]?:@[];
    double cpu=DragonProcessSeconds();
    id percent=self.previousCPU>=0 && cpu>=self.previousCPU ?
        @((cpu-self.previousCPU)*100./seconds) : (id)NSNull.null;
    self.previousCPU=cpu;
    NSMutableArray *events=[NSMutableArray arrayWithCapacity:(NSUInteger)s.eventCount];
    for(uint64_t i=0;i<s.eventCount;i++){
        DragonStallEvent e=s.events[i];
        [events addObject:@{@"end_ms":@((e.endNs-self.origin)/1e6),
            @"duration_ms":@(e.durationNs/1e6),
            @"present_ms":e.split?@(e.presentNs/1e6):(id)NSNull.null,
            @"outside_ms":e.split?@(e.outsideNs/1e6):(id)NSNull.null,
            @"paced_ms":e.pacedNs==UINT64_MAX?(id)NSNull.null:@(e.pacedNs/1e6),
            @"thread_cpu_ms":e.cpuNs==UINT64_MAX?(id)NSNull.null:@(e.cpuNs/1e6)}];
    }
    [self.samples addObject:@{@"phase":@(self.guided?DragonGuidePhase(self.remaining):0),
        @"window_end_ms":@(windowEnd),@"probe":points,@"cap_fps":@(self.capFPS),@"paced_ms":@(self.pacedMS),@"events":[events copy],@"events_dropped":@(s.eventDropped),
        @"block":@([self.policy isEqualToString:@"abba"]?DragonBlock(self.remaining):0),@"segment":@(self.segment),@"seconds":@(seconds),@"swaps":@(s.swaps),@"intervals":@(s.intervals),
        @"dropped":@(s.dropped),@"p50_ms":@(s.p50_ms),@"p95_ms":@(s.p95_ms),@"p99_ms":@(s.p99_ms),
        @"max_ms":@(s.max_ms),@"over50":@(s.stalls50),@"over100":@(s.stalls100),
        @"split_count":@(s.splitCount),@"present_stalls":@(s.presentStalls),
        @"present_ms":@(s.presentMs),@"outside_ms":@(s.outsideMs),
        @"max_present_ms":@(s.maxPresentMs),@"max_outside_ms":@(s.maxOutsideMs),
        @"thermal":@(NSProcessInfo.processInfo.thermalState),@"memory_mib":memory?:NSNull.null,
        @"cpu_pct":percent}];
    self.remaining-=seconds;
    if(self.remaining<=0 || self.samples.count>=1800)[self finish];
    else if(self.samples.count%([NSProcessInfo processInfo].thermalState>=NSProcessInfoThermalStateSerious?60:30)==0)[self save:NO];
}
@end
