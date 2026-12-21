#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "../Natives/DragonBenchmark.h"

typedef struct { uint64_t segment, end_ns, duration_ns; } Event;
typedef struct { uint64_t severe, bursts, longest, peak_ns; } Summary;
typedef int32_t (*Analyzer)(const Event *, size_t, Summary *);
#ifdef USE_RUST
extern int32_t dragon_rust_bursts(const Event *, size_t, Summary *);
#endif

// A burst contains at least two stalls separated by at most 250 ms of
// non-stalled time. This clustering threshold does not identify the cause.
static int32_t reference(const Event *events, size_t n, Summary *out) {
    if ((!events && n) || !out) return 0;
    Summary r = {0};
    uint64_t run = 0;
    for (size_t i=0; i<n; ++i) {
        Event e = events[i];
        if (e.duration_ns < 50000000 || e.duration_ns > e.end_ns) return 0;
        if (i && e.segment < events[i-1].segment) return 0;
        if (!i || e.segment != events[i-1].segment) run = 0;
        else {
            uint64_t start = e.end_ns - e.duration_ns;
            if (start < events[i-1].end_ns) return 0;
            if (start - events[i-1].end_ns > 250000000) run = 0;
        }
        ++run;
        r.bursts += run == 2;
        r.severe += e.duration_ns >= 100000000;
        if (run > r.longest) r.longest = run;
        if (e.duration_ns > r.peak_ns) r.peak_ns = e.duration_ns;
    }
    *out = r;
    return 1;
}

static void compare(Summary a, Summary b) {
    assert(a.severe == b.severe && a.bursts == b.bursts &&
           a.longest == b.longest && a.peak_ns == b.peak_ns);
}

static void test(Analyzer analyze) {
    Summary r;
    assert(analyze(NULL, 0, &r));
    compare(r, (Summary){0});
    assert(!analyze(NULL, 1, &r));
    assert(!analyze(NULL, 0, NULL));
    DragonBenchmark b = DRAGON_BENCHMARK_INIT;
    DragonBenchmarkRecord(&b, 0);
    DragonBenchmarkRecord(&b, 50000000);
    DragonBenchmarkRecord(&b, 150000000);
    DragonBenchmarkSample sample = DragonBenchmarkSnapshot(&b);
    assert(sample.eventCount == 2);
    Event rows[5] = {{0}};
    for (size_t i=0; i<2; ++i)
        rows[i] = (Event){1, sample.events[i].endNs, sample.events[i].durationNs};
    rows[2] = (Event){1,450000000,50000000};
    rows[3] = (Event){1,750000001,50000000};
    rows[4] = (Event){2,800000001,50000000};
    assert(analyze(rows,5,&r));
    compare(r,(Summary){1,1,3,100000000});
    rows[4].segment = 0;
    assert(!analyze(rows,5,&r));
    rows[4] = (Event){1,800000000,50000000};
    assert(!analyze(rows,5,&r));
    rows[4] = (Event){2,50000000,49999999};
    assert(!analyze(rows,5,&r));
    rows[4] = (Event){2,1,50000000};
    assert(!analyze(rows,5,&r));
}

static uint64_t now(void) {
    struct timespec t;
    assert(clock_gettime(CLOCK_MONOTONIC,&t) == 0);
    return (uint64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}
static int order(const void *a, const void *b) {
    uint64_t x=*(const uint64_t *)a, y=*(const uint64_t *)b;
    return (x>y)-(x<y);
}

int main(int argc, char **argv) {
    (void)argv;
    Analyzer volatile methods[] = {reference,
#ifdef USE_RUST
        dragon_rust_bursts,
#endif
    };
    enum { K = sizeof methods / sizeof *methods, N = 8192, repeats = 64 };
    static Event data[N];
    for (size_t i=0; i<K; ++i) test(methods[i]);
    if (argc > 1) {
        size_t n;
        if (scanf("%zu",&n) != 1 || n>N) return 1;
        for (size_t i=0; i<n; ++i)
            if (scanf("%" SCNu64 " %" SCNu64 " %" SCNu64,
                      &data[i].segment,&data[i].end_ns,&data[i].duration_ns)!=3) return 1;
        Summary r, result;
        if (!reference(data,n,&r)) return 1;
        for (size_t i=0; i<K; ++i) {
            assert(methods[i](data,n,&result));
            compare(result,r);
        }
        printf("Eventos %zu · ≥100 ms %" PRIu64 " · rajadas %" PRIu64
               " · maior sequência %" PRIu64 " · pico %.2f ms\n",
               n,r.severe,r.bursts,r.longest,r.peak_ns/1e6);
        return 0;
    }
    uint64_t end = 0, times[K][9];
    uint32_t seed = 17;
    for (size_t i=0; i<N; ++i) {
        seed = seed*1664525u + 1013904223u;
        uint64_t duration = 50000000 + seed%125000000;
        end += duration + (seed>>1)%500000000;
        data[i] = (Event){i/512,end,duration};
    }
    Summary expected;
    assert(reference(data,N,&expected));
    for (size_t round=0; round<10; ++round) {
        for (size_t i=0; i<K; ++i) {
            size_t k = (round+i)%K;
            Summary result;
            uint64_t start = now();
            for (int j=0; j<repeats; ++j) {
                assert(methods[k](data,N,&result));
                compare(expected,result);
            }
            if (round) times[k][round-1] = now()-start;
        }
    }
    puts("Mediana de nove rodadas após aquecimento, 64 chamadas de 8192 eventos sintéticos por rodada.");
    for (size_t k=0; k<K; ++k) {
        qsort(times[k],9,sizeof(uint64_t),order);
        printf("- %s · %.2f ns/evento\n",k ? "C → Rust" : "C",times[k][4]/(double)(N*repeats));
    }
    puts(K==2 ? "Paridade C e Rust verificada." : "Apenas referência C. Rust indisponível.");
    return 0;
}
