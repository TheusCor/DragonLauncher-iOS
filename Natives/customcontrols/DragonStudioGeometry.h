#pragma once
#include <math.h>
typedef struct { double x,y,width,height,scale; } DragonStudioFit;
// Aspect-fit the complete logical screen. Saved HUD data stays in logical points.
static inline DragonStudioFit DragonStudioFitRect(double logicalW,double logicalH,double x,double y,double width,double height) {
    if (!isfinite(logicalW) || !isfinite(logicalH) || !isfinite(x) || !isfinite(y) ||
        !isfinite(width) || !isfinite(height) || logicalW<=0 || logicalH<=0 || width<=0 || height<=0)
        return (DragonStudioFit){0,0,0,0,1};
    double scale=fmin(1.0,fmin(width/logicalW,height/logicalH));
    double w=logicalW*scale,h=logicalH*scale;
    return (DragonStudioFit){x+(width-w)/2,y+(height-h)/2,w,h,scale};
}
