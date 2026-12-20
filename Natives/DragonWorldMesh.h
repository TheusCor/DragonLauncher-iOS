#pragma once
#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>

enum { DLWCell=8, DLWAcross=10, DLWDepth=9, DLWWidth=DLWAcross*DLWCell,
       DLWLength=DLWDepth*DLWCell, DLWMaxQuads=896 };
typedef struct { float x,y,z,nx,ny,nz,r,g,b,a,u,v,flex; } DLWVertex;
typedef struct { float r,g,b; } DLWColor;
typedef struct { DLWVertex v[DLWMaxQuads*4]; size_t count; bool overflow; } DLWMesh;
typedef struct { uint8_t height[DLWLength][DLWWidth], tree[DLWLength][DLWWidth]; } DLWMap;

static inline float DLWClamp(float v,float lo,float hi) { return fminf(hi,fmaxf(lo,v)); }
static inline uint32_t DLWHash(int x,int z) {
    uint32_t h=(uint32_t)x*0x9e3779b1u^(uint32_t)z*0x85ebca77u^0x56a34f5bu;
    h^=h>>16;h*=0x7feb352du;h^=h>>15;h*=0x846ca68bu;return h^(h>>16);
}
// A continuous ridge is visible from frame zero. No underwater staging.
static const float DLWRiseDuration=3.65f;
static inline float DLWSmooth(float t) {
    float u=DLWClamp(t,0,1);
    return u*u*(3-2*u);
}
static inline float DLWDelay(int row,int column) {
    return .18f+(DLWDepth-1-row)*.238f+((column*3+row*5)%7)*.019f;
}
static inline float DLWRise(float t,int row,int column) {
    float u=DLWSmooth((t-DLWDelay(row,column))/1.38f);
    return .49f+.51f*u;
}
static inline float DLWRevealAlpha(float t) {
    return .23f+.77f*DLWSmooth((t-.08f)/1.75f);
}
// Piecewise local time. Interpolate across midnight without jumping palettes.
static inline float DLWCivilPhase(int minute) {
    if(minute<300)return 2;
    if(minute<390)return 2+(minute-300)/90.f;
    if(minute<510)return 3+(minute-390)/120.f;
    if(minute<810)return 0;
    if(minute<1080)return (minute-810)/270.f;
    if(minute<1200)return 1+(minute-1080)/120.f;
    return 2;
}
static inline float DLWWind(float x,float z,float t) {
    float wave=.29f*x+.16f*z-t*2.06f;
    float gust=.63f+.37f*sinf(wave*.44f+z*.051f);
    return .019f+gust*(.087f*sinf(wave)+.024f*sinf(2.35f*wave+.63f*z));
}
static inline float DLWRiver(int z) {
    return 40.f-6.6f*sinf(z*.133f+.88f)+1.9f*sinf(z*.231f)+.055f*z;
}
static inline float DLWPeak(float x,float z,float cx,float cz,float summit,float slope) {
    float u=x-cx, v=(z-cz)*.86f;
    return summit-slope*(fmaxf(fabsf(u),fabsf(v))+.45f*fminf(fabsf(u),fabsf(v)));
}
static inline int DLWHeight(int x,int z) {
    x=(int)DLWClamp(x,0,DLWWidth-1);z=(int)DLWClamp(z,0,DLWLength-1);
    float shore=fabsf(x-DLWRiver(z))-(4.3f-.029f*z+.53f*cosf(z*.49f));
    if(shore<0)return 0;
    float folds=1.45f*sinf(.34f*x+.19f*z)+1.05f*cosf(.48f*z-.21f*x)+.52f*sinf(.88f*x-.5f*z);
    float crest=fmaxf(DLWPeak(x,z,14,49,30,1.15f),DLWPeak(x,z,24,64,21,1.14f));
    crest=fmaxf(crest,DLWPeak(x,z,68,53,31,1.10f));
    crest=fmaxf(crest,DLWPeak(x,z,76,46,22,.89f));
    crest=fmaxf(crest,DLWPeak(x,z,50,69,14,1.28f));
    float hill=1.7f+shore*.36f+.045f*z+1.8f*cosf(.23f*x+.13f*z)+folds*.65f;
    float rock=crest+folds+1.4f*sinf(.86f*x+.21f*z);
    float bank=1+shore*(.41f+.075f*cosf(z*.31f))+DLWClamp((shore-1.f)*.21f,0,2);
    float h=fminf(fmaxf(hill,rock),bank+DLWClamp((shore-1)*.11f,0,1)*DLWClamp((z-27)*.72f,0,20));
    h=fminf(h,2+z*.74f+.08f*shore);
    return (int)DLWClamp(floorf(h),shore<1.1f?1:2,31);
}
static inline void DLWPrepareMap(DLWMap *map) {
    for(int z=0;z<DLWLength;z++)for(int x=0;x<DLWWidth;x++){
        int h=DLWHeight(x,z);
        map->height[z][x]=(uint8_t)h;
        uint32_t r=DLWHash(x+97,z-37);
        int i=x%DLWCell,j=z%DLWCell;
        bool site=i>=1 && i<=6 && j>=1 && j<=6 && z>4 && h>=3 && h<14;
        // Local priority prevents neighbouring crowns intersecting, also at chunk edges.
        bool tree=site && r<0x1cffffffu;
        for(int dz=-1;tree && dz<=1;dz++)for(int dx=-1;dx<=1;dx++)
            if(DLWHash(x+dx+97,z+dz-37)<r)tree=false;
        map->tree[z][x]=(uint8_t)tree;
    }
}
static inline int DLWSample(const DLWMap *map,int x,int z) {
    return (unsigned)x<DLWWidth && (unsigned)z<DLWLength?map->height[z][x]:0;
}
static inline DLWColor DLWShade(DLWColor c,float light) {
    return (DLWColor){fminf(1,c.r*light),fminf(1,c.g*light),fminf(1,c.b*light)};
}
static inline DLWColor DLWRgb8(uint32_t rgb) {
    return (DLWColor){(rgb>>16)/255.f,((rgb>>8)&255)/255.f,(rgb&255)/255.f};
}
static inline int DLWSnowline(int x,int z) {
    return 17+(int)(DLWHash(x/2,z/2)%4)+((x+z)%5==0);
}
static inline DLWColor DLWTop(int x,int z,int h) {
    uint32_t r=DLWHash(x,z);
    float light=.90f+(r&255u)*(.17f/255);
    if(!h){
        float depth=fabsf(x-DLWRiver(z));
        return DLWShade(DLWRgb8(depth>3?0x44dfdc:depth>1.8f?0x19bdd2:0x1586bc),light);
    }
    uint32_t hex=h==1?0xffca78:h>=DLWSnowline(x,z)?0xfffbfb:
        h>=13+(int)(r%3)?(r&8?0x9797bc:0x777fa8):
        h>=11?0x6fa955:(r&4?0xabde4c:0x8cda49);
    return DLWShade(DLWRgb8(hex),light);
}
static inline void DLWQuad(DLWMesh *m,DLWColor c,float nx,float ny,float nz,const float p[12]) {
    if(m->count+4>DLWMaxQuads*4){m->overflow=true;return;}
    for(int i=0;i<4;i++){
        float x=p[i*3],y=p[i*3+1],z=p[i*3+2];
        m->v[m->count++]=(DLWVertex){x,y,z,nx,ny,nz,c.r,c.g,c.b,1,nx?z:x,ny?z:y,0};
    }
}
static inline void DLWTopQuad(DLWMesh *m,DLWColor c,float x,float z,float X,float Z,float y) {
    DLWQuad(m,c,0,1,0,(float[]){x,y,z,x,y,Z,X,y,Z,X,y,z});
}
static inline void DLWXSide(DLWMesh *m,DLWColor c,float x,float z,float Z,float b,float y,int side) {
    if(y<=b)return;
    if(side<0){float tmp=z;z=Z;Z=tmp;}
    DLWQuad(m,c,side,0,0,(float[]){x,b,z,x,y,z,x,y,Z,x,b,Z});
}
static inline void DLWZSide(DLWMesh *m,DLWColor c,float z,float x,float X,float b,float y,int side) {
    if(y<=b)return;
    if(side>0){float tmp=x;x=X;X=tmp;}
    DLWQuad(m,c,0,0,side,(float[]){x,b,z,x,y,z,X,y,z,X,b,z});
}
static inline void DLWBox(DLWMesh *m,DLWColor c,float x,float y,float z,float w,float h,float d) {
    DLWTopQuad(m,DLWShade(c,1.12f),x,z,x+w,z+d,y+h);
    DLWXSide(m,DLWShade(c,1.06f),x,z,z+d,y,y+h,-1);DLWXSide(m,DLWShade(c,.77f),x+w,z,z+d,y,y+h,1);
    DLWZSide(m,DLWShade(c,.92f),z,x,x+w,y,y+h,-1);DLWZSide(m,DLWShade(c,.91f),z+d,x,x+w,y,y+h,1);
    DLWQuad(m,DLWShade(c,.66f),0,-1,0,(float[]){x,y,z,x+w,y,z,x+w,y,z+d,x,y,z+d});
}

// Shade each corner against the same global height field. No lighting seam
// between two tiles that finish rising at different times.
static inline void DLWContact(DLWMesh *m,const DLWMap *map,int x,int z,int h) {
    if(m->overflow)return;
    for(int k=0;k<4;k++){
        int dx=k<2?-1:1,dz=k==0||k==3?1:-1;
        int a=DLWSample(map,x+dx,z)>h, b=DLWSample(map,x,z+dz)>h;
        int c=DLWSample(map,x+dx,z+dz)>h;
        float f=1-.145f*(a+b)-.085f*c;
        DLWVertex *p=m->v+m->count-4+k;
        p->r*=f;p->g*=f;p->b*=.45f+.55f*f;
    }
}
static inline float DLWExposure(const DLWMap *map,int x,int z,int h) {
    if(map->tree[z][x])return .57f;
    for(int d=1;d<=6;d++){
        int u=x-d,v=z+(d+1)/2;
        if(u<0 || v>=DLWLength)break;
        int height=map->height[v][u]+(map->tree[v][u]?4:0);
        if(height>h+.72f*d)return .65f+.025f*d;
    }
    return 1;
}
// Exposed stone, a separate turf or snow cap and a darker foot on each riser.
static inline void DLWCliff(DLWMesh *m,float x,float z,int dx,int dz,float low,int h,
                            DLWColor face,DLWColor cap,float rim) {
    if(h<=low)return;
    float edge=fmaxf(low,h-rim);
    for(int part=0;part<2;part++){
        float y=part?h:edge,b=part?edge:low;
        if(y<=b)continue;
        DLWColor c=part?cap:face;
        c=DLWShade(c,dx<0?1.10f:dx>0?.74f:dz<0?.97f:.88f);
        if(dx)DLWXSide(m,c,x+(dx>0),z,z+1,b,y,dx);
        else DLWZSide(m,c,z+(dz<0),x,x+1,b,y,-dz);
        if(!part && !m->overflow)for(int k=0;k<4;k+=3){
            DLWVertex *p=m->v+m->count-4+k;
            p->r*=.64f;p->g*=.68f;p->b*=.84f;
        }
    }
}
static inline void DLWTree(DLWMesh *m,float x,float y,float z,uint32_t seed) {
    size_t root=m->count;
    float scale=.76f+((seed>>8)&15)*.035f;
    bool fir=(seed&3)!=0;
    DLWColor leaf=DLWRgb8(fir?(seed&4?0x15976b:0x43933e):seed&8?0xe99835:0x66b438);
    DLWBox(m,DLWRgb8(0x7e5136),x-.21f,y,z-.21f,.42f,2.5f*scale,.42f);
    int levels=fir?4:3;
    for(int i=0;i<levels;i++){
        float half=(fir?1.15f-.285f*i:(i==1?1.17f:i?.70f:1.02f))*scale;
        float bottom=(fir?1.14f+.77f*i:1.68f+.73f*i)*scale;
        DLWBox(m,DLWShade(leaf,.90f+.14f*i),x-half,y+bottom,z-half,2*half,.82f*scale,2*half);
    }
    // Adjacent faces share the same bending weight. Roots stay planted.
    for(size_t k=root;k<m->count;k++){
        float h=DLWClamp((m->v[k].y-y)/(4.25f*scale),0,1);
        m->v[k].flex=h*h*scale*.73f;
    }
}
static inline void DLWBuildTerrain(DLWMesh *m,const DLWMap *map,int row,int column,bool includeTrees) {
    m->count=0;m->overflow=false;
    for(int j=0;j<DLWCell;j++)for(int i=0;i<DLWCell;i++){
        int x=column*DLWCell+i,z=row*DLWCell+j,h=map->height[z][x];
        float X=x-DLWWidth*.5f,Z=-z-1,T=h?h:.35f;
        uint32_t r=DLWHash(x+97,z-37);
        DLWColor top=DLWShade(DLWTop(x,z,h),DLWExposure(map,x,z,h));
        size_t first=m->count;
        DLWTopQuad(m,top,X,Z,X+1,Z+1,T);
        if(!h){
            // Stepped shoreline and broken highlights, attached to the water tile.
            if(DLWSample(map,x-1,z)||DLWSample(map,x+1,z)||DLWSample(map,x,z-1))
                DLWTopQuad(m,DLWRgb8(0x91f6e7),X+.04f,Z+.24f,X+.85f,Z+.42f,T+.016f);
            else if(r%5==0)
                DLWTopQuad(m,DLWRgb8(r%3?0x79efff:0xffedb9),X+.12f,Z+.6f,X+.9f,Z+.68f,T+.016f);
            for(size_t k=first;k<m->count;k++)m->v[k].flex=-1;
            continue;
        }
        bool rock=h>=13+(int)(DLWHash(x,z)%3),snow=h>=DLWSnowline(x,z);
        DLWColor wall=DLWRgb8(h==1?0xc98b57:rock?(r&8?0x8f86b8:0x6973a2):h>=11?0x796b67:0xb57753);
        wall=DLWShade(wall,.90f+(r&31)*.006f);
        float rim=snow?1.25f:rock?0:h==1?.15f:.27f;
        for(int dir=0;dir<4;dir++){
            int dx=dir==0?-1:dir==1?1:0,dz=dir==2?-1:dir==3?1:0;
            bool seam=(dx<0 && i==0)||(dx>0 && i==DLWCell-1)||(dz<0 && j==0)||(dz>0 && j==DLWCell-1);
            float base=seam?0:fmaxf(.35f,DLWSample(map,x+dx,z+dz));
            DLWCliff(m,X,Z,dx,dz,base,h,wall,DLWShade(top,.89f),rim);
        }
        if(map->tree[z][x]){if(includeTrees)DLWTree(m,X+.5f,T,Z+.5f,r);}
        else if(h>=2 && h<11 && z<32 && r%6==0){
            size_t blade=m->count;
            float hh=.20f+(r%7)*.04f;
            DLWBox(m,DLWRgb8(0x59aa31),X+.45f,T,Z+.30f,.095f,hh,.11f);
            DLWBox(m,DLWRgb8(0xa0dd35),X+.23f,T,Z+.53f,.14f,hh*.67f,.12f);
            if(r%4==0)DLWBox(m,DLWRgb8(r%8?0xff5054:0xffec68),X+.38f,T+hh,Z+.23f,.24f,.18f,.24f);
            for(size_t k=blade;k<m->count;k++)m->v[k].flex=(m->v[k].y-T)*.49f;
        }
    }
}
static inline void DLWBuildChunkFromMap(DLWMesh *m,const DLWMap *map,int row,int column) {
    DLWBuildTerrain(m,map,row,column,true);
}
// A small shelf in camera space. Fixed contact under the feet with uneven
// edges, tufts and stones outside the dog's path. Same light and tile as the valley.
static inline void DLWMeadow(DLWMesh *m) {
    m->count=0;m->overflow=false;
    for(int x=-21;x<21;x++){
        float left=x*.36f;
        uint32_t r=DLWHash(x,68);
        float rear=-4.88f-.09f*(r%4)-.16f*cosf(x*.55f);
        for(int j=0;j<9;j++){
            float z=j==0?rear:-4.42f+(j-1)*.36f;
            float end=j==0?-4.42f:z+.36f;
            uint32_t k=DLWHash(x,j+71);
            float light=.92f+.08f*cosf(.64f*x+.44f*j)+.10f*(k%19)/18.f-.029f*j;
            DLWColor grass=DLWShade(DLWRgb8(k%5?0x8fca48:0x9ace48),light);
            DLWTopQuad(m,grass,left,z,left+.36f,end,0);
            for(size_t i=m->count-4;i<m->count;i++){
                m->v[i].u*=3.2f;m->v[i].v*=3.2f;
            }
        }
        if(fabsf(left)<.87f || (r%4)==0)continue;
        for(int b=0;b<2;b++){
            size_t first=m->count;
            DLWBox(m,DLWRgb8(b?0x65a138:0xb4e159),left+.16f*b,0,rear+.10f*b,
                   .065f,.08f+.035f*((r>>b)%4),.083f);
            for(size_t i=first;i<m->count;i++)m->v[i].flex=m->v[i].y*.78f;
        }
        if(r%3==1)DLWBox(m,DLWRgb8(0xb4af91),left+.12f,0,rear+.46f,.14f,.056f,.1f);
    }
}
static inline float DLWFootPlane(float contact) {
    return -4.9f*.91145f*(DLWClamp(contact,.81f,.96f)-.5f-.084f);
}
// Convenient entry point for single-chunk tools. The renderer prepares the map only once.
static inline void DLWBuildChunk(DLWMesh *m,int row,int column) {
    DLWMap map;DLWPrepareMap(&map);DLWBuildChunkFromMap(m,&map,row,column);
}
typedef struct { float x,y,z,aimX,aimY,aimZ; } DLWCamera;
static inline DLWCamera DLWCameraAt(float t) {
    return (DLWCamera){2.15f*sinf(t*.106f),11.8f+.23f*sinf(t*.154f),16.62f+.41f*sinf(t*.092f),
        6.3f+.69f*sinf(t*.106f),7.85f+.18f*sinf(t*.134f),-35};
}

// Coarse silhouettes beyond the playable-looking valley. One mesh for both ranges.
static inline void DLWHorizon(DLWMesh *m) {
    m->count=0;m->overflow=false;
    DLWTopQuad(m,DLWRgb8(0x1c92c4),-155,-116,155,-9,.12f);
    DLWTopQuad(m,DLWRgb8(0x1c92c4),-55,-9,55,7,.12f);
    // Broken bands of reflected light on the lake before the valley arrives.
    for(int i=0;i<180;i++){
        float x=(int)(DLWHash(i,41)%90)-45,z=3-(int)(DLWHash(47,i)%70);
        float y=.131f+(i%5)*.001f;
        DLWTopQuad(m,DLWRgb8(i%5?0x5fdce6:0xffe4a9),x,z,x+.65f+i%4,z+.18f,y);
    }
    for(int band=0;band<2;band++)for(int n=-53;n<=53;n++){
        float x=n*3.f;
        float z=-80-22*band+fmodf(fabsf(x)*.32f,3);
        float h=roundf(7+band*6+7*fabsf(sinf(x*.068f+band))+
            3*sinf(x*.16f+band*6)+1.5f*cosf(x*.43f)+3*cosf(x*.08f+band*3));
        DLWColor c=DLWRgb8(band?0xb2abd8:0x787eb4);
        DLWZSide(m,DLWShade(c,n%4?1:.88f),z,x,x+3,0,h,1);
        DLWXSide(m,c,x<0?x+3:x,z-4,z,0,h,x<0?1:-1);
        DLWTopQuad(m,c,x,z-4,x+3,z,h);
        if(h>21)DLWZSide(m,DLWRgb8(0xffe3ec),z,x,x+3,h,h+1,1);
    }
}
enum { DLWCloudCount=7 };
static inline void DLWCloud(DLWMesh *m,int i) {
    m->count=0;m->overflow=false;
    float w=7+(i%4)*2;
    DLWBox(m,DLWRgb8(0xffe6d9),-w*.5f,0,-2,w,.56f,3);
    DLWBox(m,DLWRgb8(0xfffafe),-w*.27f,.56f,-1,w*.60f,1.03f,1.9f);
    DLWBox(m,DLWRgb8(0xffffff),-w*.15f,1.59f,-.8f,w*.23f,.75f,1.48f);
}
static inline void DLWCloudAt(int i,float t,float xyz[3]) {
    xyz[0]=-64+i*22.f+(i==2?15.f:0)+6*sinf(t*.047f+i*.43f);
    xyz[1]=24+(i*3)%5*1.84f;
    xyz[2]=-41-i%3*12.f;
}

typedef struct {
    uint32_t sky, mid, horizon, mist, bounce, sun, disc;
    float ambient, direct, altitude, elevation;
} DLWLight;
// Day, sunset, moonlight, dawn. Keep the sun to the left of the avatar.
static const DLWLight DLWLighting[4]={
    {0x2474ed,0x56bffc,0xfff4cd,0xa6ccef,0xd9ebff,0xfff4db,0xfffee2,720,810,.18f,.96f},
    {0x5056d7,0xff9a96,0xffdd88,0xc19fcb,0xe1daff,0xffcc8e,0xfff9c8,675,1220,.209f,.64f},
    {0x090e30,0x293377,0x8383cd,0x625997,0x759dfa,0x99e0ff,0xdbf4ff,390,420,.205f,.55f},
    {0x6268ce,0xff9c99,0xffeba5,0xc5aece,0xd4d6ff,0xffda92,0xfff6c8,655,970,.27f,.72f}
};
static const float DLWSunX=.349f, DLWFogStart=23, DLWFogEnd=129, DLWFov=49;
static inline uint8_t DLWGrain(int x,int y){
    uint32_t seed=DLWHash(x/2,y/2);
    return (uint8_t)(225+(seed%21)+(DLWHash(x,y)%10));
}
