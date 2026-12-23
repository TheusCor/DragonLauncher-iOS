#import "SurfaceViewController.h"

#include "jni.h"
#include <assert.h>
#include <dlfcn.h>

#include <pthread.h>
#include <stdint.h>
#include <stdatomic.h>
#include <time.h>
#include "DragonBenchmark.h"
#include "DragonThermal.h"
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/types.h>

#include "EGL/egl.h"
#include "EGL/eglext.h"
#include "GL/osmesa.h"

#include "glfw_keycodes.h"
#include "ctxbridges/bridge_tbl.h"
#include "ctxbridges/osmesa_internal.h"
#include "utils.h"

int clientAPI;

// Static labels only. Never serialize environment variables or filesystem paths.
static _Atomic(const char *) dragonRendererLabel;
const char *DragonCaptureRenderer(void) {
    const char *name=atomic_load_explicit(&dragonRendererLabel,memory_order_acquire);
    return name?name:"unknown";
}

void JNI_LWJGL_changeRenderer(const char* value_c) {
    JNIEnv *env;
    (*runtimeJavaVMPtr)->GetEnv(runtimeJavaVMPtr, (void **)&env, JNI_VERSION_1_4);
    jstring key = (*env)->NewStringUTF(env, "org.lwjgl.opengl.libname");
    jstring value = (*env)->NewStringUTF(env, value_c);
    jclass clazz = (*env)->FindClass(env, "java/lang/System");
    jmethodID method = (*env)->GetStaticMethodID(env, clazz, "setProperty", "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;");
    (*env)->CallStaticObjectMethod(env, clazz, method, key, value);
}

void pojavTerminate() {
    CallbackBridge_nativeSetInputReady(NO);
    if (!br_terminate) return;
    br_terminate();
}

void* pojavGetCurrentContext() {
    return br_get_current();
}

int pojavInit(BOOL useStackQueue) {
    clientAPI = GLFW_OPENGL_API;
    isInputReady = 1;
    isUseStackQueueCall = useStackQueue;
    return JNI_TRUE;
}

int pojavInitOpenGL() {
    NSString *renderer = NSProcessInfo.processInfo.environment[@"RENDERER"];
    BOOL isAuto = [renderer isEqualToString:@"auto"];
    if (isAuto || [renderer isEqualToString:@ RENDERER_NAME_GL4ES]) {
        // At this point, if renderer is still auto (unspecified major version), pick gl4es
        renderer = @ RENDERER_NAME_GL4ES;
        setenv("RENDERER", renderer.UTF8String, 1);
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGLUES]) {
        renderer = @ RENDERER_NAME_MOBILEGLUES;
        setenv("RENDERER", renderer.UTF8String, 1);
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MTL_ANGLE]) {
        set_gl_bridge_tbl();
    } else if ([renderer hasPrefix:@"libOSMesa"]) {
        setenv("GALLIUM_DRIVER","zink",1);
        set_osm_bridge_tbl();
    }
    JNI_LWJGL_changeRenderer(renderer.UTF8String);
    // Preload renderer library
    dlopen([NSString stringWithFormat:@"@rpath/%@", renderer].UTF8String, RTLD_GLOBAL);

    bool initialized=br_init();
    const char *label="unknown";
    if(initialized){
        if([renderer isEqualToString:@ RENDERER_NAME_GL4ES])label="gl4es";
        else if([renderer isEqualToString:@ RENDERER_NAME_MOBILEGLUES])label="mobileglues";
        else if([renderer isEqualToString:@ RENDERER_NAME_MTL_ANGLE])label="angle";
        else if([renderer hasPrefix:@"libOSMesa"])label="zink";
    }
    atomic_store_explicit(&dragonRendererLabel,label,memory_order_release);
    return !initialized;
    //return 0;
}

void pojavSetWindowHint(int hint, int value) {
    if (hint == GLFW_CLIENT_API) {
        clientAPI = value;
    } else if (strcmp(getenv("RENDERER"), "auto")==0 && hint == GLFW_CONTEXT_VERSION_MAJOR) {
        switch (value) {
            case 1:
            case 2:
                setenv("RENDERER", RENDERER_NAME_GL4ES, 1);
                JNI_LWJGL_changeRenderer(RENDERER_NAME_GL4ES);
                break;
            // case 4: use Zink?
            default:
                setenv("RENDERER", RENDERER_NAME_MOBILEGLUES, 1);
                JNI_LWJGL_changeRenderer(RENDERER_NAME_MOBILEGLUES);
                break;
        }
    }
}

// UI publishes a cap only for an active game and explicit opt-in. No queue,
// allocation, lock or UIKit access on the render thread.
static _Atomic(int) dragonFrameCap;
static _Atomic(uint64_t) dragonPacedNs;
void DragonSetFrameCap(int cap) {
    atomic_store_explicit(&dragonFrameCap,cap,memory_order_relaxed);
}
uint64_t DragonTakePacedNs(void) {
    return atomic_exchange_explicit(&dragonPacedNs,0,memory_order_relaxed);
}
static _Thread_local uint64_t dragonFrameWait;
static inline void DragonPaceGame(bool measuring) {
    dragonFrameWait=0;
    static _Thread_local DragonPacer pace;
    int cap=atomic_load_explicit(&dragonFrameCap,memory_order_relaxed);
    if(!cap){ pace.previous=0; return; }
    if(pthread_main_np())return;
    uint64_t now=clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
    uint64_t wait=DragonWaitNs(&pace,cap,now);
    if(!wait)return;
    struct timespec delay={0,(long)wait};
    nanosleep(&delay,NULL);
    uint64_t after=clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
    pace.previous=after;
    if(measuring && after>=now){
        dragonFrameWait=after-now;
        atomic_fetch_add_explicit(&dragonPacedNs,dragonFrameWait,memory_order_relaxed);
    }
}
// Optional swap diagnostics.
static DragonBenchmark dragonCapture = DRAGON_BENCHMARK_INIT;
static _Atomic(bool) dragonCaptureEnabled;
void DragonCaptureSetActive(bool enabled) {
    if(enabled)DragonBenchmarkReset(&dragonCapture);
    atomic_store_explicit(&dragonCaptureEnabled,enabled,memory_order_release);
}
DragonBenchmarkSample DragonCaptureRead(void) {
    return DragonBenchmarkSnapshot(&dragonCapture);
}
static _Atomic(bool) dragonPerfCounting;
static _Atomic(uint64_t) dragonPerfSwaps;
void DragonPerformanceSetCounting(bool enabled) {
    atomic_store_explicit(&dragonPerfCounting,enabled,memory_order_relaxed);
}
uint64_t DragonPerformanceSwapCount(void) {
    return atomic_load_explicit(&dragonPerfSwaps,memory_order_relaxed);
}
void pojavSwapBuffers() {
    bool capture=atomic_load_explicit(&dragonCaptureEnabled,memory_order_acquire);
    DragonPaceGame(capture);
    uint64_t generation=0, entry=0;
    if(capture){
        generation=atomic_load_explicit(&dragonCapture.generation,memory_order_relaxed);
        entry=clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
    }
    br_swap_buffers();
    if(capture){
        uint64_t exitTime=clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
        if(atomic_load_explicit(&dragonCaptureEnabled,memory_order_acquire)){
            uint64_t cpu=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID);
            static _Thread_local uint64_t threadId;
            if(!threadId && pthread_threadid_np(NULL,&threadId)!=0)threadId=0;
            DragonBenchmarkRecordSwapPaced(&dragonCapture,entry,exitTime,generation,
                                         threadId,cpu ? cpu : UINT64_MAX,dragonFrameWait);
        }
    }
    if(atomic_load_explicit(&dragonPerfCounting,memory_order_relaxed))
        atomic_fetch_add_explicit(&dragonPerfSwaps,1,memory_order_relaxed);
}

void pojavMakeCurrent(basic_render_window_t* window) {
    br_make_current(window);
}

void* pojavCreateContext(basic_render_window_t* contextSrc) {
    if (clientAPI == GLFW_NO_API) {
        // Game has selected Vulkan API to render
        return (__bridge void *)SurfaceViewController.surface.layer;
    }

    static BOOL inited = NO;
    if (!inited) {
        inited = YES;
        pojavInitOpenGL();
    }

    return br_init_context(contextSrc);
}

void pojavSwapInterval(int interval) {
    if (!br_swap_interval) return;
    br_swap_interval(interval);
}
