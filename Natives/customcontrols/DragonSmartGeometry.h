#pragma once
#include <math.h>
#include <stddef.h>
typedef struct { double x,y,w,h; } DragonSmartRect;
static inline int DragonSmartIntersects(DragonSmartRect a,DragonSmartRect b,double gap) {
    return a.x < b.x+b.w+gap && a.x+a.w+gap > b.x &&
           a.y < b.y+b.h+gap && a.y+a.h+gap > b.y;
}
static inline int DragonSmartFits(DragonSmartRect r,double w,double h,const DragonSmartRect *blocked,size_t count,double gap) {
    if (!isfinite(r.x)||!isfinite(r.y)||!isfinite(r.w)||!isfinite(r.h)||r.w<=0||r.h<=0||
        r.x<0||r.y<0||r.x+r.w>w+1e-7||r.y+r.h>h+1e-7) return 0;
    for(size_t i=0;i<count;i++) if(DragonSmartIntersects(r,blocked[i],gap)) return 0;
    return 1;
}
// Pick the closest safe point, retaining button dimensions and deterministic ordering.
static inline int DragonSmartPlace(DragonSmartRect preferred,double w,double h,const DragonSmartRect *blocked,size_t count,DragonSmartRect *out) {
    if(!out||!isfinite(w)||!isfinite(h)||w<=0||h<=0||w>10000||h>10000||
       !isfinite(preferred.w)||!isfinite(preferred.h)||!isfinite(preferred.x)||!isfinite(preferred.y)||
       preferred.w<=0||preferred.h<=0||preferred.w>w||preferred.h>h) return 0;
    double maxX=w-preferred.w,maxY=h-preferred.h;
    preferred.x=fmax(0,fmin(maxX,preferred.x)); preferred.y=fmax(0,fmin(maxY,preferred.y));
    if(DragonSmartFits(preferred,w,h,blocked,count,4)){*out=preferred;return 1;}
    double best=INFINITY; int found=0;
    for(double y=0;;y=fmin(y+6,maxY)){
        for(double x=0;;x=fmin(x+6,maxX)){
            DragonSmartRect r={x,y,preferred.w,preferred.h};
            double dx=x-preferred.x,dy=y-preferred.y,cost=dx*dx+dy*dy;
            if(cost<best&&DragonSmartFits(r,w,h,blocked,count,4)){best=cost;*out=r;found=1;}
            if(x>=maxX)break;
        }
        if(y>=maxY)break;
    }
    return found;
}
static inline int DragonSmartModeVisible(unsigned mask,int pinned,unsigned mode){
    return mode==65536u || pinned || ((mask&0xffffu)&(mode&0xffffu))!=0;
}

// Three legacy bits plus thirteen additional slots; reject composite/invalid mode IDs.
static inline int DragonSmartCustomModeValid(unsigned mode){return mode>=8u && mode<=32768u && !(mode&(mode-1u));}
static inline unsigned DragonSmartNextMode(unsigned used){for(unsigned bit=8;bit<=32768u;bit<<=1)if(!(used&bit))return bit;return 0;}

static inline int DragonSmartModeIDValid(unsigned mode){return mode && mode<=32768u && !(mode&(mode-1u));}
static inline unsigned DragonSmartNextUniversalMode(unsigned used){for(unsigned bit=1;bit<=32768u;bit<<=1)if(!(used&bit))return bit;return 0;}

static inline unsigned DragonSmartScope(unsigned flags){return flags>=1&&flags<=3?flags:1;}
static inline unsigned DragonSmartContext(unsigned base,unsigned scope,unsigned explicitFlags,int pinned){
    if(explicitFlags>=1&&explicitFlags<=3)return explicitFlags&scope;
    if(!pinned&&scope==2)return 2;
    return base&scope;
}
static inline double DragonSmartPosition(double fraction,double available){
    if(!isfinite(fraction)||!isfinite(available))return 0;
    return fmax(0,fmin(1,fraction))*fmax(0,available);
}

// Category IDs also match the picker filter; classification has no effect on gameplay.
static inline unsigned DragonSmartPickerCategory(int pinned,int essential){return pinned?3u:essential?1u:2u;}
static inline int DragonSmartBulkSelected(int selectAll,int locked,int selected){return locked?!!selected:!!selectAll;}
