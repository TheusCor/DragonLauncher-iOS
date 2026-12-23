#include "../Natives/DragonBenchmark.h"
#include <assert.h>
#include <inttypes.h>
#include <stdio.h>

static void emit(DragonBenchmarkSample s) {
    printf("{\"seconds\":1.0,\"swaps\":%" PRIu64 ",\"intervals\":%" PRIu64
           ",\"dropped\":%" PRIu64 ",\"p50_ms\":%.6f,\"p95_ms\":%.6f,"
           "\"p99_ms\":%.6f,\"max_ms\":%.6f,\"over50\":%" PRIu64
           ",\"over100\":%" PRIu64 ",\"memory_mib\":null,\"thermal\":0,\"cpu_pct\":null}",
           s.swaps, s.intervals, s.dropped, s.p50_ms, s.p95_ms, s.p99_ms, s.max_ms,
           s.stalls50, s.stalls100);
}

static void replay(bool stutter, bool json) {
    DragonBenchmark b = DRAGON_BENCHMARK_INIT;
    const unsigned count = stutter ? 48 : 60;
    if (json) printf("{\"schema\":1,\"source\":\"synthetic\",\"scenario\":\"%s\","
                     "\"revision\":\"P1\",\"samples\":[", stutter ? "stutter" : "steady");
    for (unsigned sec = 0; sec < 30; ++sec) {
        for (unsigned i = 0; i < count; ++i) {
            uint64_t t = sec * 1000000000ULL + i * 1000000000ULL / 60;
            if (stutter && i >= 20) t += 120000000;
            if (stutter && i >= 40) t += 80000000;
            DragonBenchmarkRecord(&b, t);
        }
        DragonBenchmarkSample s = DragonBenchmarkSnapshot(&b);
        assert(s.swaps == count && s.intervals == count - (sec == 0) && !s.dropped);
        assert(s.p50_ms >= 16.66 && s.p95_ms <= 16.71);
        assert(s.p50_ms <= s.p95_ms && s.p95_ms <= s.p99_ms && s.p99_ms <= s.max_ms);
        assert(s.stalls50 == (stutter ? 2u : 0u) && s.stalls100 == (unsigned)stutter);
        assert(s.eventCount == s.stalls50 && !s.eventDropped);
        for (uint64_t j = 0; j < s.eventCount; ++j) {
            DragonStallEvent e = s.events[j];
            assert(!e.split && !e.presentNs && !e.outsideNs && e.cpuNs == UINT64_MAX);
            assert(e.durationNs >= 50000000 && e.endNs / 1000000000 == sec);
        }
        assert(stutter ? s.p99_ms > 136 : s.max_ms < 17);
        if (json) {
            if (sec) putchar(',');
            emit(s);
        }
    }
    if (json) puts("]}");
}

static void boundaries(void) {
    DragonBenchmark b = DRAGON_BENCHMARK_INIT;
    DragonBenchmarkSample s = DragonBenchmarkSnapshot(&b);
    assert(!s.swaps && !s.intervals && !s.max_ms && !s.p50_ms && !s.dropped);
    DragonBenchmarkRecord(&b, 0);
    s = DragonBenchmarkSnapshot(&b);
    assert(s.swaps == 1 && !s.intervals && !s.p99_ms);
    DragonBenchmarkRecord(&b, 49999999);
    DragonBenchmarkRecord(&b, 99999999);
    DragonBenchmarkRecord(&b, 199999999);
    s = DragonBenchmarkSnapshot(&b);
    assert(s.intervals == 3 && s.stalls50 == 2 && s.stalls100 == 1);
    assert(s.eventCount == 2 && s.events[0].durationNs == 50000000);
    assert(s.events[0].endNs == 99999999 && s.events[1].endNs == 199999999);
    assert(s.p50_ms == 50 && s.p95_ms == 100 && s.max_ms == 100);
    DragonBenchmarkRecord(&b, 190000000); // Clock moved backwards.
    DragonBenchmarkRecord(&b, 199999999); // Duplicate.
    bool locked = atomic_flag_test_and_set(&b.gate);
    assert(!locked);
    DragonBenchmarkRecord(&b, 400000000); // Must return without waiting.
    atomic_flag_clear(&b.gate);
    s = DragonBenchmarkSnapshot(&b);
    assert(s.dropped == 3 && !s.swaps && !s.intervals);
    assert(!s.eventCount && !s.eventDropped);
    DragonBenchmarkRecord(&b, 500000000);
    s = DragonBenchmarkSnapshot(&b);
    assert(!s.intervals && !s.dropped && !s.stalls100);
    DragonBenchmarkRecord(&b, 1500000000);
    DragonBenchmarkRecord(&b, 3100000000ULL);
    s = DragonBenchmarkSnapshot(&b);
    assert(s.p50_ms == 1000 && s.p99_ms == 1600 && s.stalls100 == 2);
    DragonBenchmarkReset(&b);
    DragonBenchmarkRecord(&b, 1);
    DragonBenchmarkRecord(&b, 1000002);
    s = DragonBenchmarkSnapshot(&b);
    assert(s.swaps == 2 && s.intervals == 1 && !s.dropped && s.max_ms < 1.01);
    DragonBenchmarkReset(&b);
    uint64_t t = 0;
    DragonBenchmarkRecord(&b, t);
    for (unsigned i = 1; i <= 100; ++i) {
        t += i * 1000000ULL;
        DragonBenchmarkRecord(&b, t);
    }
    s = DragonBenchmarkSnapshot(&b);
    assert(s.p50_ms == 50 && s.p95_ms == 95 && s.p99_ms == 99 && s.max_ms == 100);
    assert(s.eventCount == DragonEventCapacity && s.eventDropped == 51 - DragonEventCapacity);
    assert(s.eventCount + s.eventDropped == s.stalls50 && !s.dropped);
    for (uint64_t i = 0; i < s.eventCount; ++i) {
        assert(s.events[i].durationNs == (50+i)*1000000);
        if (i) assert(s.events[i].endNs - s.events[i-1].endNs == s.events[i].durationNs);
    }
    DragonBenchmarkRecord(&b, t + 100000000);
    s = DragonBenchmarkSnapshot(&b);
    assert(s.eventCount == 1 && !s.eventDropped && s.events[0].endNs == t+100000000);
}

static void split(void) {
    DragonBenchmark b=DRAGON_BENCHMARK_INIT;
    DragonBenchmarkReset(&b);
    uint64_t epoch=atomic_load(&b.generation);
    DragonBenchmarkRecordSwap(&b,0,1000000,epoch);
    DragonBenchmarkRecordSwap(&b,11000000,61000000,epoch);
    DragonBenchmarkRecordSwap(&b,161000000,165000000,epoch);
    DragonBenchmarkSample a=DragonBenchmarkSnapshot(&b);
    assert(a.splitCount==2 && a.presentMs==54 && a.outsideMs==110);
    assert(a.maxPresentMs==50 && a.maxOutsideMs==100 && a.presentStalls==1);
    assert(a.intervals==2 && a.stalls50==2 && a.stalls100==1);
    assert(a.eventCount==2 && !a.eventDropped);
    assert(a.events[0].split && a.events[0].durationNs==60000000);
    assert(a.events[0].presentNs==50000000 && a.events[0].outsideNs==10000000);
    assert(a.events[1].split && a.events[1].durationNs==104000000);
    assert(a.events[1].presentNs==4000000 && a.events[1].outsideNs==100000000);
    DragonBenchmarkRecordSwap(&b,164000000,170000000,epoch);
    a=DragonBenchmarkSnapshot(&b);
    assert(!a.splitCount && a.intervals==1);
    DragonBenchmarkRecordSwap(&b,169000000,220000000,epoch);
    a=DragonBenchmarkSnapshot(&b);
    assert(a.eventCount==1 && !a.events[0].split && a.events[0].durationNs==50000000);
    DragonBenchmarkRecordSwap(&b,220000000,320000000,epoch);
    DragonBenchmarkReset(&b);
    DragonBenchmarkRecordSwap(&b,171000000,999000000,epoch);
    a=DragonBenchmarkSnapshot(&b);
    assert(!a.swaps && !a.intervals);
    assert(!a.eventCount && !a.eventDropped);
    DragonBenchmarkRecordSwap(&b,2000000000,2060000000,epoch+1);
    a=DragonBenchmarkSnapshot(&b);
    assert(a.swaps==1 && !a.splitCount);
    DragonBenchmarkRecordSwap(&b,2070000000,2075000000,epoch+1);
    a=DragonBenchmarkSnapshot(&b);
    assert(a.splitCount==1 && a.presentMs==5 && a.outsideMs==10);
    puts("Dragon Lab: presentation, outside, overlap, reset and snapshot boundaries passed");
}

static void thread_cpu(void) {
    DragonBenchmark b = DRAGON_BENCHMARK_INIT;
    DragonBenchmarkRecordSwapCPU(&b, 0, 0, 0, 2, 1);
    DragonBenchmarkSnapshot(&b);
    DragonBenchmarkRecordSwapCPU(&b, 45000000, 50000000, 0, 2, 40000001);
    DragonBenchmarkRecordSwapCPU(&b, 95000000, 100000000, 0, 3, 50000001);
    DragonBenchmarkRecordSwapCPU(&b, 145000000, 150000000, 0, 3, 50000001);
    DragonBenchmarkRecordSwapCPU(&b, 195000000, 200000000, 0, 3, 4);
    DragonBenchmarkRecordSwapCPU(&b, 245000000, 250000000, 0, 3, 60000000);
    DragonBenchmarkRecordSwapCPU(&b, 295000000, 300000000, 0, 3, UINT64_MAX);
    DragonBenchmarkRecordSwapCPU(&b, 345000000, 350000000, 0, 3, 80000000);
    DragonBenchmarkSample a = DragonBenchmarkSnapshot(&b);
    assert(a.eventCount == 7 && a.events[0].cpuNs == 40000000);
    assert(a.events[1].cpuNs == UINT64_MAX && a.events[2].cpuNs == 0);
    for (unsigned i = 3; i < 7; ++i) assert(a.events[i].cpuNs == UINT64_MAX);
    DragonBenchmarkReset(&b);
    DragonBenchmarkRecordSwapCPU(&b, 395000000, 400000000, 0, 3, 90000000);
    DragonBenchmarkRecordSwapCPU(&b, 445000000, 450000000, 1, 3, 100000000);
    a = DragonBenchmarkSnapshot(&b);
    assert(a.swaps == 1 && !a.eventCount);
}

int main(int argc, char **argv) {
    DragonBenchmark paced=DRAGON_BENCHMARK_INIT;
    DragonBenchmarkReset(&paced);
    uint64_t pe=atomic_load(&paced.generation);
    DragonBenchmarkRecordSwapPaced(&paced,0,1,pe,1,1,0);
    DragonBenchmarkRecordSwapPaced(&paced,59000001,60000001,pe,1,20,9000000);
    assert(DragonBenchmarkSnapshot(&paced).events[0].pacedNs==9000000);
    if (argc == 3 && !strcmp(argv[1], "--json")) {
        if (strcmp(argv[2], "steady") && strcmp(argv[2], "stutter")) return 2;
        replay(!strcmp(argv[2], "stutter"), true);
        return 0;
    }
    if (argc != 1) return 2;
    thread_cpu();
    split();
    boundaries();
    replay(false, false);
    replay(true, false);
    puts("Dragon Benchmark: steady, stutter, gaps, contention, resets and quantiles passed.");
    return 0;
}
