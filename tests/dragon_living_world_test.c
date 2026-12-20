#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "../Natives/DragonFlight.h"

static void verifyQuad(const DLWVertex *p) {
    float ax=p[1].x-p->x, ay=p[1].y-p->y, az=p[1].z-p->z;
    float bx=p[2].x-p->x, by=p[2].y-p->y, bz=p[2].z-p->z;
    assert((ay*bz-az*by)*p->nx+(az*bx-ax*bz)*p->ny+(ax*by-ay*bx)*p->nz>0);
    for(int k=0;k<4;k++) {
        assert(isfinite(p[k].x)&&isfinite(p[k].y)&&isfinite(p[k].z));
        assert(isfinite(p[k].u)&&isfinite(p[k].v));
        assert(p[k].nx==p->nx && p[k].ny==p->ny && p[k].nz==p->nz);
        assert(p[k].r>=0&&p[k].r<=1&&p[k].g>=0&&p[k].g<=1&&p[k].b>=0&&p[k].b<=1&&p[k].a==1);
    }
}
int main(void) {
    DLWMesh *m=calloc(1,sizeof(*m));assert(m);
    size_t triangles=0, highest=0;
    DLWMesh *check=calloc(1,sizeof(*check));assert(check);
    DLWMap map;DLWPrepareMap(&map);
    assert(DLWDepth*DLWAcross==90);
    size_t trees=0,snow=0,leaves=0,water=0;
    for(int z=0;z<DLWLength;z++)for(int x=0;x<DLWWidth;x++){
        int h=map.height[z][x];
        assert(h==DLWHeight(x,z));
        if(h>=DLWSnowline(x,z))snow++;
        if(!map.tree[z][x])continue;
        trees++;assert(h>=3 && h<14);
        for(int dz=-1;dz<=1;dz++)for(int dx=-1;dx<=1;dx++)
            if(dx||dz)assert(!map.tree[z+dz][x+dx]);
    }
    assert(trees>=30 && snow>40);
    for(int row=0;row<DLWDepth;row++)for(int col=0;col<DLWAcross;col++){
        DLWBuildChunk(m,row,col);
        DLWBuildChunkFromMap(check,&map,row,col);
        assert(!m->overflow && !check->overflow && check->count==m->count);
        assert(!memcmp(m->v,check->v,m->count*sizeof(DLWVertex)));
        float first=DLWRise(0,row,col);
        DLWBuildTerrain(check,&map,row,col,false);
        assert(!check->overflow && check->count<=m->count);
        for(size_t i=0;i<check->count;i+=4)verifyQuad(check->v+i);
        for(size_t i=0;i<m->count;i++){
            float startY=.35f+(m->v[i].y-.35f)*first;
            if(m->v[i].y>=1)assert(startY>.35f);
            if(m->v[i].y==.35f)assert(startY==.35f);
            assert(m->v[i].y>=0);
            float flex=m->v[i].flex;
            assert(flex==-1 || (flex>=0 && flex<=.95f));
            if(flex<0){assert(m->v[i].y<.38f);water++;}
            if(flex>0)leaves++;

        }
        assert(DLWRise(DLWRiseDuration,row,col)==1);
        for(float t=0;t<DLWRiseDuration;t+=.005f)assert(DLWRevealAlpha(t+.005f)>=DLWRevealAlpha(t));
        assert(m->count>=DLWCell*DLWCell*4 && m->count<DLWMaxQuads*4 && m->count%4==0);
        triangles+=m->count/2;
        if(m->count>highest)highest=m->count;
        for(size_t i=0;i<m->count;i+=4) verifyQuad(m->v+i);
        float start=DLWDelay(row,col);
        assert(first==.49f && DLWRise(start,row,col)==first);
        assert(fabsf(DLWRise(start+.69f,row,col)-.745f)<.0001f);
        assert(DLWRise(start+1.39f,row,col)==1);
        for(float t=0;t<DLWRiseDuration;t+=.003f)assert(DLWRise(t+.003f,row,col)>=DLWRise(t,row,col));
        for(int other=0;other<DLWAcross;other++) {
            if(row>0)assert(start<DLWDelay(row-1,other));
        }
    }
    for(int z=0;z<DLWLength;z++)assert(DLWHeight((int)DLWRiver(z),z)==0);
    int ridge=0;for(int z=50;z<DLWLength;z++)for(int x=0;x<DLWWidth;x++)if(DLWHeight(x,z)>ridge)ridge=DLWHeight(x,z);
    assert(ridge>=21);
    for(int t=0;t<600;t++) {
        DLWCamera cam=DLWCameraAt((float)t);
        assert(fabsf(cam.x)<=2.16f && cam.z>16 && cam.z<18 && cam.aimZ<-30);
    }
    assert(triangles<60000);
    DLWHorizon(m);assert(m->count>0 && !m->overflow);
    for(size_t i=0;i<m->count;i+=4)verifyQuad(m->v+i);
    size_t decor=m->count/2;
    for(int i=0;i<DLWCloudCount;i++){
        DLWCloud(m,i);assert(m->count && !m->overflow);
        for(size_t v=0;v<m->count;v+=4)verifyQuad(m->v+v);
        decor+=m->count/2;
        float a[3],b[3];DLWCloudAt(i,0,a);DLWCloudAt(i,1,b);
        assert(a[1]>18 && a[2]<0 && fabsf(b[0]-a[0])<.30f);
    }
    assert(decor<2500);
    assert(DLWFogStart<DLWFogEnd && DLWFov>40 && DLWFov<60);
    for(size_t i=0;i<4;i++)assert(DLWLighting[i].altitude>.10f && DLWLighting[i].altitude<.35f);
    printf("%zu trees, %zu snow blocks and %zu horizon/cloud triangles.\n",trees,snow,decor);
    assert(water>500 && leaves>trees*36);
    m->count=0;DLWTree(m,0,4,0,341);
    for(size_t i=0;i<m->count;i++){
        if(m->v[i].y==4)assert(!m->v[i].flex);
        if(m->v[i].y>7)assert(m->v[i].flex>.2f);
    }
    assert(DLWRevealAlpha(0)>.2f && DLWRevealAlpha(1.9f)==1);
    assert(DLWCivilPhase(0)==2 && DLWCivilPhase(360)>2 && DLWCivilPhase(720)==0);
    assert(DLWCivilPhase(960)>0 && DLWCivilPhase(1080)==1 && DLWCivilPhase(1260)==2);
    for(int i=0;i<1440;i++){
        float phase=DLWCivilPhase(i),next=DLWCivilPhase((i+1)%1440);
        assert(phase>=0 && phase<4);
        assert(fminf(fabsf(phase-next),4-fabsf(phase-next))<.012f);
    }
    DLWMeadow(m);assert(!m->overflow && m->count>1200);
    for(size_t i=0;i<m->count;i+=4)verifyQuad(m->v+i);
    for(float y=.81f;y<.961f;y+=.01f){
        float d=-DLWFootPlane(y)/(.91145f*(y-.5f));
        assert(d>2 && d<4.5f);
    }
    for(int i=-20;i<=20;i++){
        float lo=1,hi=-1;
        for(float t=0;t<10;t+=.03f){
            float w=DLWWind(i,-20,t);
            assert(fabsf(w)<.14f && fabsf(w-DLWWind(i,-20,t+.03f))<.015f);
            lo=fminf(lo,w);hi=fmaxf(hi,w);
        }
        assert(hi-lo>.075f);
    }
    size_t dragon=0;
    for(int n=0;n<DLWPartCount;n++){
        DLWPart(m,n);assert(m->count && !m->overflow);
        for(size_t i=0;i<m->count;i+=4)verifyQuad(m->v+i);
        dragon+=m->count/2;
    }
    assert(dragon<1500);
    for(float aspect=1.4f;aspect<=2.6f;aspect+=.1f){
        float last=-100,wing=0;
        for(int i=0;i<=1800;i++){
            float t=.5f+14.f*i/1800.f;
            DLWCamera c=DLWCameraAt(t);
            DLWPose p=DLWFlight(t,aspect,c,10);
            float dx=c.aimX-c.x,dz=c.aimZ-c.z,n=hypotf(dx,dz);
            float d=((p.x-c.x)*dx+(p.z-c.z)*dz)/n;
            float x=(-(p.x-c.x)*dz+(p.z-c.z)*dx)/(n*d*2*tanf(DLWFov*.008726646f)*aspect)+.5f;
            assert(d>29 && d<37 && p.y>12 && p.y<24);
            assert(x>last && (i==0 || x-last<.001f));
            if(i==0)assert(x<-.09f);
            if(i==1800)assert(x>1.09f);
            if(i)assert(fabsf(p.wing-wing)<.06f);
            assert(p.fire>=0 && p.fire<=1);
            last=x;wing=p.wing;
        }
    }
    assert(DLWFlight(5,2,DLWCameraAt(5),.55f).fire>.8f);
    int passes=0, visible=0;
    bool previous=false;
    for(int i=0;i<180*60;i++){
        float t=(float)i/60;
        bool shown=DLWFlightVisible(t);
        if(shown && !previous)passes++;
        if(shown)visible++;
        previous=shown;
    }
    assert(passes==3 && visible==3*14*60);
    assert(!DLWFlightVisible(14.5f) && !DLWFlightVisible(60.49f) && DLWFlightVisible(60.5f));
    DLWCamera ref=DLWCameraAt(5);
    DLWPose first=DLWFlight(5,2,ref,10),later=DLWFlight(65,2,ref,10);
    assert(fabsf(first.x-later.x)<.001f && fabsf(first.z-later.z)<.001f);
    assert(DLWFlight(69.7f,2,ref,10).fire>.8f);
    puts("Home: 3 flights in 180 s, 14 s of flight and 46 s offscreen per cycle");
    printf("%zu articulated dragon triangles, %zu flexible vertices, %zu river vertices.\n",dragon,leaves,water);
    free(check);
    printf("%d square chunks; %zu triangles; max %zu vertices/chunk; ridge %d blocks.\n",
        DLWDepth*DLWAcross,triangles,highest,ridge);
    free(m);return 0;
}
