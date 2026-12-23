#ifndef DRAGON_BENCHMARK_H
#define DRAGON_BENCHMARK_H
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

// At most 20 non-overlapping 50 ms stalls fit in a second. Keep extra
// headroom for delayed snapshots. The histogram includes even overflow.
enum { DragonEventCapacity = 32 };
typedef struct {
    uint64_t endNs, durationNs, presentNs, outsideNs;
    uint64_t pacedNs;
    uint64_t cpuNs; // CPU on the swap thread over this interval, UINT64_MAX if unavailable.
    bool split;
} DragonStallEvent;

// One shared collector per swap stream. Intervals measure call cadence,
// not GPU time, presentation on the panel, or the cause of a slow frame.
typedef struct {
    uint64_t swaps, intervals, dropped, stalls50, stalls100;
    uint64_t splitCount, presentStalls;
    double presentMs, outsideMs, maxPresentMs, maxOutsideMs;
    double p50_ms, p95_ms, p99_ms, max_ms;
    uint64_t eventCount, eventDropped;
    DragonStallEvent events[DragonEventCapacity];
} DragonBenchmarkSample;

// Upper bounds in 0.1 ms steps to 100 ms and 1 ms steps to 1 s.
// Bin 1901 contains all longer gaps and reports their observed maximum.
enum { DragonBenchmarkBins = 1902 };
typedef struct {
    uint32_t bins[DragonBenchmarkBins];
    uint64_t splitCount, presentStalls;
    uint64_t presentNs, outsideNs, maxPresentNs, maxOutsideNs;
    uint64_t swaps, intervals, stalls50, stalls100, max_ns;
    DragonStallEvent events[DragonEventCapacity];
} DragonBenchmarkWindow;

typedef struct {
    atomic_flag gate;
    _Atomic unsigned int losses;
    _Atomic uint64_t generation;
    unsigned int seen, reported;
    uint64_t previous, previousCpuNs, previousThread;
    bool started;
    DragonBenchmarkWindow window;
} DragonBenchmark;

#define DRAGON_BENCHMARK_INIT { .gate = ATOMIC_FLAG_INIT, .losses = 0 }

// Call only at a session boundary with capture disabled.
static inline void DragonBenchmarkReset(DragonBenchmark *b) {
    while (atomic_flag_test_and_set_explicit(&b->gate, memory_order_acquire)) {}
    atomic_fetch_add_explicit(&b->generation,1,memory_order_relaxed);
    b->seen = b->reported = atomic_load_explicit(&b->losses, memory_order_relaxed);
    b->started = false;
    memset(&b->window, 0, sizeof b->window);
    atomic_flag_clear_explicit(&b->gate, memory_order_release);
}

// The caller supplies monotonic nanoseconds. Never retry on the render path.
static inline void DragonBenchmarkRecordSwapPaced(DragonBenchmark *b, uint64_t entry,
        uint64_t now, uint64_t generation, uint64_t threadId, uint64_t cpuNs, uint64_t pacedNs) {
    if (atomic_flag_test_and_set_explicit(&b->gate, memory_order_acquire)) {
        atomic_fetch_add_explicit(&b->losses, 1u, memory_order_relaxed);
        return;
    }
    // An in-flight swap may straddle a menu or a session reset.
    if (generation != atomic_load_explicit(&b->generation,memory_order_relaxed)) {
        atomic_flag_clear_explicit(&b->gate,memory_order_release);
        return;
    }
    if (b->started && now <= b->previous) {
        atomic_fetch_add_explicit(&b->losses, 1u, memory_order_relaxed);
    } else {
        DragonBenchmarkWindow *w = &b->window;
        unsigned int losses = atomic_load_explicit(&b->losses, memory_order_relaxed);
        ++w->swaps;
        // Do not turn a missing timestamp into a fabricated stall.
        if (b->started && losses == b->seen) {
            uint64_t ns = now - b->previous;
            bool split = entry != UINT64_MAX && entry >= b->previous && entry <= now;
            if (split) {
                uint64_t in = now-entry, out = entry-b->previous;
                w->splitCount++;
                w->presentNs+=in;
                w->outsideNs+=out;
                if(in>w->maxPresentNs)w->maxPresentNs=in;
                if(out>w->maxOutsideNs)w->maxOutsideNs=out;
                w->presentStalls+=in>=50000000;
            }
            uint64_t bin = ns <= 100000000 ? (ns + 99999) / 100000 :
                           ns <= 1000000000 ? 900 + (ns + 999999) / 1000000 : 1901;
            ++w->bins[bin];
            ++w->intervals;
            if (ns >= 50000000) {
                if (w->stalls50 < DragonEventCapacity) {
                    // Never subtract clocks from different threads or generations.
                    // Discard impossible deltas rather than clipping to wall time.
                    bool validCPU = threadId && threadId == b->previousThread &&
                        cpuNs != UINT64_MAX && cpuNs >= b->previousCpuNs &&
                        cpuNs - b->previousCpuNs <= ns;
                    w->events[w->stalls50] = (DragonStallEvent){
                        .endNs = now, .durationNs = ns, .split = split,
                        .pacedNs = split && pacedNs<=entry-b->previous ? pacedNs : UINT64_MAX,
                        .cpuNs = validCPU ? cpuNs - b->previousCpuNs : UINT64_MAX,
                        .presentNs = split ? now - entry : 0,
                        .outsideNs = split ? entry - b->previous : 0
                    };
                }
                ++w->stalls50;
            }
            w->stalls100 += ns >= 100000000;
            if (ns > w->max_ns) w->max_ns = ns;
        }
        b->seen = losses;
        b->previous = now;
        b->previousCpuNs = cpuNs;
        b->previousThread = threadId;
        b->started = true;
    }
    atomic_flag_clear_explicit(&b->gate, memory_order_release);
}

static inline void DragonBenchmarkRecordSwapCPU(DragonBenchmark *b, uint64_t entry,
        uint64_t now, uint64_t generation, uint64_t threadId, uint64_t cpuNs) {
    DragonBenchmarkRecordSwapPaced(b,entry,now,generation,threadId,cpuNs,0);
}
static inline void DragonBenchmarkRecordSwap(DragonBenchmark *b, uint64_t entry,
                                              uint64_t now, uint64_t generation) {
    DragonBenchmarkRecordSwapCPU(b,entry,now,generation,0,UINT64_MAX);
}

// Legacy replay supplies only the return time. Do not invent presentation data.
static inline void DragonBenchmarkRecord(DragonBenchmark *b, uint64_t now) {
    DragonBenchmarkRecordSwap(b,UINT64_MAX,now,atomic_load_explicit(&b->generation,memory_order_relaxed));
}

// Single reader, typically once a second. Keep the preceding timestamp so an
// interval crossing a window boundary is counted exactly once in the next.
static inline DragonBenchmarkSample DragonBenchmarkSnapshot(DragonBenchmark *b) {
    while (atomic_flag_test_and_set_explicit(&b->gate, memory_order_acquire)) {}
    DragonBenchmarkWindow w = b->window;
    memset(&b->window, 0, sizeof b->window);
    unsigned int losses = atomic_load_explicit(&b->losses, memory_order_relaxed);
    unsigned int dropped = losses - b->reported;
    b->reported = losses;
    atomic_flag_clear_explicit(&b->gate, memory_order_release);

    DragonBenchmarkSample s = {
        .splitCount=w.splitCount, .presentStalls=w.presentStalls,
        .presentMs=w.presentNs/1e6, .outsideMs=w.outsideNs/1e6,
        .maxPresentMs=w.maxPresentNs/1e6, .maxOutsideMs=w.maxOutsideNs/1e6,
        .swaps = w.swaps, .intervals = w.intervals, .dropped = dropped,
        .stalls50 = w.stalls50, .stalls100 = w.stalls100, .max_ms = w.max_ns / 1e6
    };
    if (!w.intervals) return s;
    s.eventCount = w.stalls50 < DragonEventCapacity ? w.stalls50 : DragonEventCapacity;
    s.eventDropped = w.stalls50 - s.eventCount;
    memcpy(s.events, w.events, s.eventCount * sizeof s.events[0]);
    uint64_t cumulative = 0;
    for (int i = 1; i < DragonBenchmarkBins; ++i) {
        if (!w.bins[i]) continue;
        cumulative += w.bins[i];
        double ms = i <= 1000 ? i / 10.0 : i <= 1900 ? i - 900 : s.max_ms;
        if (ms > s.max_ms) ms = s.max_ms;
        if (!s.p50_ms && cumulative * 100 >= w.intervals * 50) s.p50_ms = ms;
        if (!s.p95_ms && cumulative * 100 >= w.intervals * 95) s.p95_ms = ms;
        if (cumulative * 100 >= w.intervals * 99) {
            s.p99_ms = ms;
            break;
        }
    }
    return s;
}
#endif
