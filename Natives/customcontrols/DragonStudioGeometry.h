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

// A visual grid is deliberately not an input to this calculation. Only explicit snap rounds.
static inline double DragonStudioDragAxis(double position,double extent,double control,int snap) {
    if(!isfinite(position)||!isfinite(extent)||!isfinite(control)||extent<=0||control<=0)return 0;
    if(snap)position=round(position/16.0)*16.0;
    return fmax(0,fmin(fmax(0,extent-control),position));
}

static inline int DragonStudioDrawerChildVisible(int parentVisible,int drawerOpen,int childVisible) {
    return parentVisible && drawerOpen && childVisible;
}
// Use dimensions at touch-down so rounding intermediate sizes never distorts the original ratio.
static inline double DragonStudioAspectHeight(double oldW,double oldH,double newW,double availableH,int square) {
    if(!isfinite(oldW)||!isfinite(oldH)||!isfinite(newW)||!isfinite(availableH))return 16;
    double h=square?newW:round(fmax(16,oldH)*newW/fmax(16,oldW));
    return fmax(16,fmin(availableH,h));
}

// Clamp to the existing editor zoom range. The anchor remains under the moving centroid.
static inline double DragonStudioZoom(double current,double multiplier) {
    if(!isfinite(current)||current<=0)current=1;
    if(!isfinite(multiplier)||multiplier<=0)multiplier=1;
    return fmax(1.0,fmin(1.75,current*multiplier));
}
static inline double DragonStudioZoomCenter(double center,double previous,double current,double ratio) {
    return current+(center-previous)*ratio;
}

// Responsive inspector; keep at least 55% of the safe width available to the canvas.
static inline double DragonStudioInspectorWidth(double safeWidth,int profiles){if(!isfinite(safeWidth)||safeWidth<=0)return 0;return fmin(safeWidth*.45,profiles?fmin(300,fmax(245,safeWidth*.39)):fmin(270,fmax(220,safeWidth*.35)));}
