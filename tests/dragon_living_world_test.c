#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "../Natives/DragonWorldMesh.h"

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
    size_t trees=0,snow=0;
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
        float submerged=DLWOffset(0,row,col);
        for(size_t i=0;i<m->count;i++){
            assert(m->v[i].y+submerged<.22f);
            assert(m->v[i].y>=0);
        }
        assert(DLWOffset(2.2f,row,col)==0);
        for(float t=0;t<2.2f;t+=.005f)assert(DLWOffset(t+.005f,row,col)>=DLWOffset(t,row,col));
        assert(m->count>=DLWCell*DLWCell*4 && m->count<DLWMaxQuads*4 && m->count%4==0);
        triangles+=m->count/2;
        if(m->count>highest)highest=m->count;
        for(size_t i=0;i<m->count;i+=4) verifyQuad(m->v+i);
        float start=DLWDelay(row,col);
        assert(DLWLift(0,row,col)==-11 && DLWLift(start,row,col)==-11);
        assert(fabsf(DLWLift(start+.46f,row,col)+11.f/8)<.0001f);
        assert(DLWLift(2.2f,row,col)==0);
        for(float t=0;t<2.2f;t+=.003f)assert(DLWLift(t+.003f,row,col)>=DLWLift(t,row,col));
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
    free(check);
    printf("%d square chunks; %zu triangles; max %zu vertices/chunk; ridge %d blocks.\n",
        DLWDepth*DLWAcross,triangles,highest,ridge);
    free(m);return 0;
}
