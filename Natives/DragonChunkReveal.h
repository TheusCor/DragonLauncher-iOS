#pragma once
#include <math.h>

enum { DLChunkCols=10, DLChunkRows=3 };
static const double DLChunkHorizon=.46, DLChunkDuration=.40;

static inline double DLChunkDelay(int column,int row) {
    return .086*row+.043*fabs(column-(DLChunkCols-1)*.5)+.013*((column*7+row*3)%3);
}
static inline double DLChunkTexture(double pixel,double viewport,double drawnSize) {
    return .5+(pixel-viewport*.5)/drawnSize;
}
