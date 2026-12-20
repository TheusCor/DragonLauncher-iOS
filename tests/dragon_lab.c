#define _POSIX_C_SOURCE 200809L
#include <inttypes.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

// Synthetic CPU experiments. None of these operations reach an OpenGL driver.
enum { DRAWS=1048576, BLOCKS=65536, WORDS=64, RUNS=9 };
typedef struct { uint32_t value, operations; } Result;
typedef Result (*Kernel)(bool);

static void require(bool success) {
    if (!success) { fputs("Dragon Lab: invalid result\n",stderr); exit(1); }
}
static uint32_t mix(uint32_t v,uint32_t item) {
    return (v ^ item) * UINT32_C(16777619);
}
static void bind_state(uint32_t *slot,uint32_t id) { *slot=id; }
// Keep the indirect call even in optimized builds.
static void (*volatile bind_call)(uint32_t *,uint32_t)=bind_state;
static Result draw(bool cache,uint32_t run) {
    Result r={0};
    uint32_t current=UINT32_MAX, previous=UINT32_MAX;
    for(uint32_t i=0;i<DRAWS;i++) {
        // A simulated context change must invalidate the cache, even mid-run.
        if(i%65537==0)previous=current=UINT32_MAX;
        uint32_t id=(i/run)%29;
        if(!cache || id!=previous) {
            bind_call(&current,id);
            previous=id;
            r.operations++;
        }
        r.value=mix(r.value,current+i);
    }
    return r;
}
static Result repeated(bool cached) { return draw(cached,16); }
static Result changing(bool cached) { return draw(cached,1); }

static void *(*volatile alloc_call)(size_t)=malloc;
static void (*volatile free_call)(void *)=free;
static Result buffers(bool reuse) {
    Result r={0};
    uint32_t *block=NULL;
    for(uint32_t i=0;i<BLOCKS;i++) {
        if(!reuse || i==0) {
            block=alloc_call(WORDS*sizeof(*block));
            require(block!=NULL);
            r.operations++;
        }
        // Every element is written before use. The next buffer has no dependency
        // on the previous one, unlike a buffer still referenced by a live GPU.
        for(uint32_t k=0;k<WORDS;k++)block[k]=i*31u+k;
        uint32_t sum=0;
        for(uint32_t k=0;k<WORDS;k++)sum+=block[k];
        r.value=mix(r.value,sum);
        if(!reuse)free_call(block);
    }
    if(reuse)free_call(block);
    return r;
}

// Only the final count is observable here. Never batch a live frame deadline.
static Result publications(bool batch) {
    _Atomic(uint32_t) count=0;
    Result r={0};
    uint32_t step=batch?64:1;
    for(uint32_t i=0;i<DRAWS;i+=step) {
        atomic_fetch_add_explicit(&count,step,memory_order_relaxed);
        r.operations++;
    }
    r.value=atomic_load_explicit(&count,memory_order_relaxed);
    return r;
}
static uint64_t nanos(void) {
    struct timespec t;
    require(clock_gettime(CLOCK_MONOTONIC,&t)==0);
    return (uint64_t)t.tv_sec*UINT64_C(1000000000)+(uint64_t)t.tv_nsec;
}
static int order(const void *a,const void *b) {
    uint64_t x=*(const uint64_t *)a,y=*(const uint64_t *)b;
    return (x>y)-(x<y);
}
static void measure(const char *label,Kernel fn,uint32_t n0,uint32_t n1) {
    Result expected[2]={fn(false),fn(true)};
    require(expected[0].value==expected[1].value);
    require(expected[0].operations==n0 && expected[1].operations==n1);
    uint64_t samples[2][RUNS];
    for(int i=0;i<RUNS;i++) {
        for(int j=0;j<2;j++) {
            int k=(i+j)%2;
            uint64_t start=nanos();
            Result r=fn(k!=0);
            uint64_t end=nanos();
            require(end>start && r.value==expected[k].value && r.operations==expected[k].operations);
            samples[k][i]=end-start;
        }
    }
    for(int k=0;k<2;k++)qsort(samples[k],RUNS,sizeof(uint64_t),order);
    printf("| %s | %" PRIu32 " → %" PRIu32 " | %.3f | %.3f | %08" PRIx32 " |\n",
           label,n0,n1,samples[0][RUNS/2]/1e6,samples[1][RUNS/2]/1e6,expected[0].value);
}
int main(int argc,char **argv) {
    if(argc==2 && !strcmp(argv[1],"--reference")) {
        Result a=repeated(true),b=changing(true);
        printf("%08" PRIx32 " %" PRIu32 " %08" PRIx32 " %" PRIu32 "\n",
               a.value,a.operations,b.value,b.operations);
        return 0;
    }
    require(argc==1);
    puts("| Trabalho sintético | Operações antes → depois | Antes (ms) | Depois (ms) | Assinatura igual |");
    puts("|---|---:|---:|---:|---:|");
    measure("Estado repetido 16 vezes · chamadas",repeated,DRAWS,DRAWS/16+15);
    measure("Estado sempre diferente · chamadas",changing,DRAWS,DRAWS);
    measure("Buffer de 256 bytes · alocações",buffers,BLOCKS,1);
    measure("Contador atômico · publicações",publications,DRAWS,DRAWS/64);
    return 0;
}
