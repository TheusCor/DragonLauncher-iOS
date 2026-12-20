// Exercise the production session on macOS. The only simulated boundary is the swap stream.
#import "../Natives/DragonProfiler.h"
#include <assert.h>
#include <stdio.h>
static DragonBenchmark bench=DRAGON_BENCHMARK_INIT;
static bool enabled;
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
        assert(rows.count==2 && [rows[0][@"p95_ms"] doubleValue]==17);
        assert([rows[1][@"intervals"] intValue]==1 && [rows[1][@"over100"] intValue]==1);
        assert([rows[1][@"max_ms"] doubleValue]==120 && rows[1][@"memory_mib"]==NSNull.null);
        [p start:20];[p finish];
        assert(!enabled && !p.running && !p.samples.count);
        puts("Dragon Profiler: opt-in, pause, resume, cutoff and atomic JSON passed");
    }
    return 0;
}
