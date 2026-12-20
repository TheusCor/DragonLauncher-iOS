#include <assert.h>
#include <stdio.h>
#include "../Natives/DragonWorldMesh.h"
#include "../Natives/DragonHomePacing.h"

static void exercise(int fps) {
    double prior=0, t=0;
    const double origin=10000;
    assert(DLWFrameDelta(&prior,origin,fps)==0);
    for (int i=1;i<=fps*60;i++) {
        double target=origin+(double)i/fps;
        double dt=DLWFrameDelta(&prior,target,fps);
        assert(fabs(dt-1./fps)<1e-9);
        t+=dt;
        assert(DLWFrameDelta(&prior,target,fps)==0);
        assert(DLWFrameDelta(&prior,target-.001,fps)==0);
        assert(DLWFrameDelta(&prior,NAN,fps)==0);
    }
    assert(fabs(t-60)<1e-8);
    double last=prior;
    assert(fabs(DLWFrameDelta(&prior,last+1,fps)-fmin(.12,2./fps))<1e-8);
    prior=0;
    assert(DLWFrameDelta(&prior,origin+600,fps)==0);
    assert(fabs(DLWFrameDelta(&prior,origin+600+1./fps,fps)-1./fps)<1e-8);
    float cache[DLWDepth][DLWAcross]={{0}};
    int old=0, writes=0;
    for(int replay=0;replay<2;replay++){
        for(int i=0;i<=(int)ceil(DLWRiseDuration*fps);i++){
            for(int r=0;r<DLWDepth;r++)for(int c=0;c<DLWAcross;c++){
                float scale=DLWRise((float)i/fps,r,c);
                old++;
                if(DLWUpdateRise(&cache[r][c],scale))writes++;
                assert(cache[r][c]==scale);
            }
        }
        for(int r=0;r<DLWDepth;r++)for(int c=0;c<DLWAcross;c++)
            assert(cache[r][c]==1.f);
    }
    assert(writes*2<old);
    printf("Home %d Hz: 60 s + duplicate, pause, resume and two reveals. Chunk updates %d -> %d.\n",fps,old,writes);
}
int main(void) {
    exercise(10);exercise(20);exercise(30);exercise(60);
    return 0;
}
