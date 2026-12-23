// Exercise the production session on macOS. The only simulated boundary is the swap stream.
#import "../Natives/DragonProfiler.h"
#include <assert.h>
#include <stdio.h>
static DragonBenchmark bench=DRAGON_BENCHMARK_INIT;
static bool enabled;
const char *DragonCaptureRenderer(void){return "angle";}
void DragonCaptureSetActive(bool active) {
    if(active)DragonBenchmarkReset(&bench);
    enabled=active;
}
DragonBenchmarkSample DragonCaptureRead(void) {return DragonBenchmarkSnapshot(&bench);}
int main(int argc,char **argv) {
    @autoreleasepool {
        assert(argc==2);
        DragonProfiler *p=[DragonProfiler new];
        assert(!enabled && !p.running);
        [p start:2];
        assert(!enabled && p.running);
        p.file=[NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[1]]];
        [p resume];
        assert(enabled);
        p.origin=0;
        DragonBenchmarkRecord(&bench,100);
        DragonBenchmarkRecord(&bench,17000100);
        [p collect:1 memory:@128];
        [p pause];
        [p collect:1 memory:nil];
        assert(!enabled && p.running && p.samples.count==1);
        [p resume];
        DragonBenchmarkRecord(&bench,90000000000ULL);
        DragonBenchmarkRecord(&bench,90120000000ULL);
        [p collect:1 memory:nil];
        assert(!p.running && !enabled && p.samples.count==2);
        NSDate *limit=[NSDate dateWithTimeIntervalSinceNow:5];
        while(![p.status hasPrefix:@"Salvo"] && limit.timeIntervalSinceNow>0)
            [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]];
        assert([p.status hasPrefix:@"Salvo"]);
        NSData *data=[NSData dataWithContentsOfURL:p.file];
        NSDictionary *doc=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        NSArray *rows=doc[@"samples"];
        assert([rows[1][@"segment"] intValue]==2);
        NSDictionary *event=[rows[1][@"events"] firstObject];
        assert([event[@"duration_ms"] intValue]==120 && [event[@"end_ms"] intValue]==90120);
        assert(event[@"outside_ms"]==NSNull.null && event[@"thread_cpu_ms"]==NSNull.null);
        assert(rows.count==2 && [rows[0][@"p95_ms"] doubleValue]==17);
        assert([rows[1][@"intervals"] intValue]==1 && [rows[1][@"over100"] intValue]==1);
        assert([rows[1][@"max_ms"] doubleValue]==120 && rows[1][@"memory_mib"]==NSNull.null);
        assert([p.completedFile isEqual:p.file] && [p.summary containsString:@"120 ms"]);
        assert([p.summary containsString:@"≥ 100 ms: 1"] && [p.summary containsString:@"128 MiB"]);
        NSString *missing=DragonReportSummary(@[@{@"seconds":@1,@"intervals":@0,@"dropped":@1}]);
        assert([missing containsString:@"FPS indisponível"] && [missing containsString:@"parcial"]);
        assert(![missing containsString:@"0.0 FPS"]);
        NSURL *destination=p.file;
        __block int completed=0;
        p.didFinishSaving=^{completed++;};
        [p start:120];
        assert(!p.completedFile && !p.summary);
        p.file=destination;
        [p resume];
        uint64_t stamp=1000000;
        for(int sec=0;sec<120;sec++){
            if(sec==60){
                [p pause];
                stamp+=9000000000ULL;
                [p collect:9 memory:nil];
                assert(p.remaining==60 && !enabled);
                [p resume];
            }
            for(int i=0;i<60;i++){
                DragonBenchmarkRecordSwap(&bench,stamp-1000000,stamp,atomic_load(&bench.generation));
                stamp+=16666667ULL;
            }
            [p collect:1 memory:@(200+sec)];
            assert(p.running==(sec<119));
        }
        assert(!enabled && p.samples.count==120 && !p.completedFile);
        limit=[NSDate dateWithTimeIntervalSinceNow:5];
        while(!completed && limit.timeIntervalSinceNow>0)
            [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]];
        assert(completed==1 && [p.completedFile isEqual:destination]);
        assert([p.summary containsString:@"120 s de partida"] && [p.summary containsString:@"60.0 FPS"]);
        assert([p.summary containsString:@"319 MiB"] && [p.summary containsString:@"≥ 50 ms: 0"]);
        assert(![p.summary containsString:@"parcial"]);
        NSData *capture=[NSData dataWithContentsOfURL:p.completedFile];
        NSDictionary *finished=[NSJSONSerialization JSONObjectWithData:capture options:0 error:NULL];
        assert([finished[@"samples"] count]==120);
        assert([finished[@"schema"] intValue]==3 && [finished[@"renderer"] isEqual:@"angle"]);
        assert([finished[@"samples"][0][@"split_count"] intValue]==59);
        assert([finished[@"samples"][1][@"present_ms"] doubleValue]==60);
        assert([finished[@"samples"][60][@"split_count"] intValue]==59);
        assert([p.summary containsString:@"Apresentação 1.0 ms"]);
        assert(p.buffer.count==120);
        DragonReportBuffer *cache=[DragonReportBuffer new];
        NSUInteger baseline=0;
        NSMutableArray *all=[NSMutableArray array];
        for(int n=1;n<=1200;n++){
            [all addObject:@{@"n":@(n)}];
            if(n%30)continue;
            @autoreleasepool {
                NSDictionary *source=@{@"schema":@2,@"samples":all};
                baseline+=n;
                NSData *packed=[cache encode:source];
                NSDictionary *decoded=[NSJSONSerialization JSONObjectWithData:packed options:0 error:NULL];
                assert([decoded isEqual:source]);
            }
        }
        assert(baseline==24600 && cache.count==1200);
        puts("P3: 40 atomic payloads equivalent, 24600 -> 1200 encoded rows, no duplicate after pause");
        puts("Dragon P10: 120 s simulated, 7200 swaps, menu pause excluded, summary and final export passed");
        NSMutableArray *paired=[NSMutableArray array];
        for(int i=0;i<240;i++){
            [paired addObject:@{@"seconds":@1,@"block":@(1+i/60),@"thermal":@1,
                @"swaps":@45,@"intervals":@45,@"split_count":@45}];
        }
        assert([DragonReportSummary(paired) containsString:@"Economia · 45.0"]);
        NSMutableArray *stable=[NSMutableArray array];
        for(int i=0;i<240;i++){
            [stable addObject:@{@"seconds":@1,@"block":@0,@"thermal":@2,@"cpu_pct":@120,
                @"swaps":@45,@"intervals":@45,@"split_count":@45}];
        }
        assert([DragonReportSummary(stable) containsString:@"4 de 4"]);
        stable[0]=@{@"seconds":@1,@"thermal":@3};
        assert([DragonReportSummary(stable) containsString:@"inconclusivas"]);
        [paired removeLastObject];
        assert([DragonReportSummary(paired) containsString:@"inconclusivo"]);
        DragonTraceReader *reader=[DragonTraceReader new];
        reader.root=[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        NSFileManager *manager=NSFileManager.defaultManager;
        assert([manager createDirectoryAtPath:reader.root withIntermediateDirectories:NO attributes:nil error:NULL]);
        reader.token=23;
        NSString *path=[reader.root stringByAppendingPathComponent:@"samples"];
        long long probeStamp=(long long)(NSDate.date.timeIntervalSince1970*1000);
        NSString *first=[NSString stringWithFormat:@"22,%lld,2,2,2,2,2\n23,%lld,1,5,3,0,7\n23,%lld,2",probeStamp,probeStamp,probeStamp];
        assert([first writeToFile:path atomically:YES encoding:NSASCIIStringEncoding error:NULL]);
        reader.offsetMS=probeStamp-100;
        NSArray *trace=[reader takeUntil:NSDate.date.timeIntervalSince1970*1000-reader.offsetMS];
        assert(trace.count==1 && [trace[0][1] intValue]==1);
        NSString *full=[first stringByAppendingString:@",3,-1,-1,-1\n"];
        assert([full writeToFile:path atomically:YES encoding:NSASCIIStringEncoding error:NULL]);
        trace=[reader takeUntil:NSDate.date.timeIntervalSince1970*1000-reader.offsetMS];
        assert(trace.count==1 && [trace[0][1] intValue]==2);
        [reader stop];
        assert([manager removeItemAtPath:reader.root error:NULL]);
        [p start:360];
        assert(p.guided && p.remaining==360 && !enabled);
        [p finish];
        [p start:241];
        assert(p.remaining==240 && ![p.policy isEqualToString:@"abba"]);
        [p finish];
        [p start:240];
        assert(p.remaining==240 && [p.policy isEqualToString:@"abba"]);
        [p finish];
        [p start:20];[p finish];
        assert(!p.completedFile && !p.summary);
        assert(!enabled && !p.running && !p.samples.count);
        puts("Dragon Profiler: opt-in, pause, resume, cutoff and atomic JSON passed");
    }
    return 0;
}
