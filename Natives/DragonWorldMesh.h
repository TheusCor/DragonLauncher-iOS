#pragma once
#include <math.h>
#include <stddef.h>
#include <stdint.h>

enum { DLWCell=8, DLWAcross=10, DLWDepth=9, DLWWidth=DLWAcross*DLWCell,
       DLWLength=DLWDepth*DLWCell, DLWMaxQuads=DLWCell*DLWCell*5+160 };
typedef struct { float x,y,z,nx,ny,nz,r,g,b,a; } DLWVertex;
typedef struct { float r,g,b; } DLWColor;
typedef struct { DLWVertex v[DLWMaxQuads*4]; size_t count; } DLWMesh;

static inline float DLWClamp(float v,float lo,float hi) { return fminf(hi,fmaxf(lo,v)); }
static inline uint32_t DLWHash(int x,int z) {
    uint32_t h=(uint32_t)x*0x9e3779b1u^(uint32_t)z*0x85ebca77u^0x56a34f5bu;
    h^=h>>16;h*=0x7feb352du;h^=h>>15;h*=0x846ca68bu;return h^(h>>16);
}
static inline float DLWDelay(int row,int column) {
    return (DLWDepth-1-row)*.148f+((column*3+row*5)%7)*.011f;
}
static inline float DLWLift(float t,int row,int column) {
    float u=1-DLWClamp((t-DLWDelay(row,column))/.92f,0,1);
    return -11*u*u*u;
}
// The camera looks from positive Z; row 0 is foreground, row 8 the ridge.
static inline float DLWRiver(int z) { return 38+7*sinf(z*.083f)+3*sinf(z*.19f); }
static inline int DLWHeight(int x,int z) {
    x=(int)DLWClamp(x,0,DLWWidth-1);z=(int)DLWClamp(z,0,DLWLength-1);
    float d=fabsf(x-DLWRiver(z)), ridge=DLWClamp((z-13)/51.f,0,1.15f);
    float hill=5+2.3f*sinf(x*.19f+z*.105f)+1.6f*cosf(z*.245f-x*.065f);
    float side=DLWClamp((d-5)/21,0,1);
    float peaks=14+7*sinf((x-6)*.145f)+5*cosf(x*.277f+z*.11f);
    float shelf=d<(5.1f-z*.037f)?0:1+side*(hill+ridge*peaks)+2*ridge;
    return (int)DLWClamp(floorf(shelf),0,28);
}
static inline DLWColor DLWShade(DLWColor c,float light) { return (DLWColor){c.r*light,c.g*light,c.b*light}; }
static inline DLWColor DLWTop(int x,int z,int h) {
    float light=.79f+(DLWHash(x,z)&255u)*(.24f/255);
    DLWColor color=h==0?(DLWColor){.20,.46,.53}:h<2?(DLWColor){.66,.53,.34}:
        h>21?(DLWColor){.72,.76,.77}:h>15?(DLWColor){.37,.39,.42}:(DLWColor){.39,.53,.23};
    return DLWShade(color,light);
}
static inline void DLWQuad(DLWMesh *m,DLWColor c,float nx,float ny,float nz,const float p[12]) {
    if(m->count+4>DLWMaxQuads*4)return;
    for(int i=0;i<4;i++)m->v[m->count++]=(DLWVertex){p[i*3],p[i*3+1],p[i*3+2],nx,ny,nz,c.r,c.g,c.b,1};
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
    DLWXSide(m,DLWShade(c,.91f),x,z,z+d,y,y+h,-1); DLWXSide(m,c,x+w,z,z+d,y,y+h,1);
    DLWZSide(m,DLWShade(c,.83f),z,x,x+w,y,y+h,-1); DLWZSide(m,DLWShade(c,.94f),z+d,x,x+w,y,y+h,1);
}
static inline void DLWBuildChunk(DLWMesh *m,int row,int column) {
    m->count=0;
    for(int j=0;j<DLWCell;j++) for(int i=0;i<DLWCell;i++){
        int x=column*DLWCell+i,z=row*DLWCell+j,h=DLWHeight(x,z);
        float X=x-DLWWidth*.5f,Z=-z-1,T=h?h:.35f;
        DLWColor top=DLWTop(x,z,h);
        DLWColor bank=h<2?(DLWColor){.30,.29,.24}:h>14?(DLWColor){.27,.25,.27}:(DLWColor){.30,.255,.19};
        DLWTopQuad(m,top,X,Z,X+1,Z+1,T);
        // Exterior skirts connect each rising chunk to the foundation. Internal cells emit only exposed cliffs.
        DLWXSide(m,DLWShade(bank,.84f),X,Z,Z+1,i?fmaxf(.35f,DLWHeight(x-1,z)):-12,T,-1);
        DLWXSide(m,bank,X+1,Z,Z+1,i<DLWCell-1?fmaxf(.35f,DLWHeight(x+1,z)):-12,T,1);
        DLWZSide(m,DLWShade(bank,.77f),Z,X,X+1,j<DLWCell-1?fmaxf(.35f,DLWHeight(x,z+1)):-12,T,-1);
        DLWZSide(m,DLWShade(bank,.93f),Z+1,X,X+1,j?fmaxf(.35f,DLWHeight(x,z-1)):-12,T,1);
        uint32_t r=DLWHash(x+97,z-37);
        if(i>0 && i<DLWCell-1 && j>0 && j<DLWCell-1 && h>=3 && h<15 && z>7 && r%25==0){
            float height=1.55f+(r%5)*.26f;
            DLWBox(m,(DLWColor){.34,.23,.16},X+.30f,T,Z+.30f,.40f,height,.40f);
            DLWColor leaves=DLWShade((DLWColor){.29,.46,.21},.80f+((r>>8)&31)*.012f);
            DLWBox(m,leaves,X-.28f,T+height-.30f,Z-.28f,1.56f,.72f,1.56f);
            DLWBox(m,DLWShade(leaves,1.13f),X-.05f,T+height+.42f,Z-.05f,1.1f,.62f,1.1f);
        }else if(h>=2 && h<12 && z<55 && r%8==0){
            float hh=.19f+(r%7)*.045f;
            DLWBox(m,(DLWColor){.43,.56,.26},X+.17f,T,Z+.34f,.13f,hh,.14f);
            DLWBox(m,(DLWColor){.42,.61,.31},X+.35f,T,Z+.12f,.10f,hh*.79f,.11f);
        }
    }
}

typedef struct { float x,y,z,aimX,aimY,aimZ; } DLWCamera;
static inline DLWCamera DLWCameraAt(float t) {
    return (DLWCamera){2.15f*sinf(t*.106f),13+.36f*sinf(t*.154f),17+.62f*sinf(t*.092f),
        .75f*sinf(t*.106f),9+.28f*sinf(t*.134f),-35};
}
