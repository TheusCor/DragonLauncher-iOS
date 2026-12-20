#pragma once
#include "DragonWorldMesh.h"

// Original voxel rig. Local +X points towards the snout, Z spans the wings.
enum { DLWBody, DLWNearArm, DLWFarArm, DLWNearTip, DLWFarTip,
       DLWTail, DLWMidTail, DLWTailTip, DLWFlame, DLWPartCount };
static inline void DLWPart(DLWMesh *m,int part) {
    m->count=0;m->overflow=false;
    DLWColor red=DLWRgb8(0xed3229),wine=DLWRgb8(0x8c1632),gold=DLWRgb8(0xffb643);
    DLWColor ember=DLWRgb8(0xff6230),horn=DLWRgb8(0xffebac),coal=DLWRgb8(0x381426);
    if(part==DLWBody){
        DLWBox(m,red,-4,-1.5,-1.65,8,3.5,3.3);
        DLWBox(m,gold,-2,-1.85,-1.3,6,1,2.6);
        DLWBox(m,red,3,-.6,-1.25,2.8,3.6,2.5);
        DLWBox(m,ember,4.5,1,-1.15,2,3,2.3);
        DLWBox(m,red,5.4,2,-1.7,4.2,3.5,3.4);
        DLWBox(m,red,9,2.2,-1.35,2.9,1.65,2.7);
        DLWBox(m,gold,8,1.72,-1.25,3.65,.66,2.5);
        DLWBox(m,wine,10.9,3.65,-.9,.72,.42,1.8);
        for(int k=0;k<4;k++)DLWBox(m,wine,-4+2*k,1.93,-.4,1,1+.19*k,.8);
        for(int s=-1;s<=1;s+=2){
            DLWBox(m,horn,4.5,5,1.05*s-.38,2.5,1,.76);
            DLWBox(m,horn,3.5,5.7,1.05*s-.28,1.6,.86,.56);
            DLWBox(m,coal,7.7,3.32,1.7*s-.12,1.5,1.3,.24);
            DLWBox(m,DLWRgb8(0xffe153),8.32,3.59,1.85*s-.12,.75,.78,.24);
            DLWBox(m,wine,6.9,4.57,1.66*s-.27,2.1,.6,.54);
            DLWBox(m,wine,-3.65,-2.7,1.63*s-.55,2,2.9,1.1);
            DLWBox(m,coal,-4.9,-3,1.63*s-.46,2.3,.85,.92);
            DLWBox(m,red,1.7,-2.6,1.38*s-.49,1.45,2.3,.98);
            DLWBox(m,coal,.9,-2.95,1.38*s-.4,1.9,.7,.8);
        }
    }else if(part<=DLWFarTip){
        bool outer=part>=DLWNearTip;
        int side=part==DLWNearArm||part==DLWNearTip?1:-1;
        // Overlapping ribs, swept leading edge and a scalloped trailing edge.
        for(int i=0;i<6;i++){
            float front=outer?2.4f-i*1.28f:.48f*i;
            float z=side>0?i-.06f:-i-1.06f;
            float span=outer?7.7f-1.03f*i:6.9f+.22f*i;
            if(i==2||i==3)span-=1.2f;
            DLWBox(m,i==0||i==5?wine:ember,front-span,-.22,z,span,.43,1.12);
            DLWBox(m,red,front-.9,-.45,z,1.35,.95,1.12);
        }
        if(outer)DLWBox(m,horn,1.4,.28,side>0?0:-.8,1.6,.8,.8);
    }else if(part<=DLWTailTip){
        float r=1.24f-.34f*(part-DLWTail);
        DLWBox(m,red,-3.55,-r,-r,3.98,2*r,2*r);
        DLWBox(m,wine,-2.3,r-.12,-.33,1.23,.96,.66);
        if(part==DLWTailTip){
            DLWBox(m,ember,-4.6,-.86,-.78,2,1.72,1.56);
            DLWBox(m,gold,-5.5,-.4,-.42,1.4,.8,.84);
        }
    }else if(part==DLWFlame){
        for(int i=0;i<8;i++){
            float r=.4f+.27f*(i<4?i:7-i);
            DLWBox(m,i%2?gold:ember,i,-r-.24*i,-r,1.15,2*r,2*r);
        }
    }
}
typedef struct {float x,y,z,scale,bank,yaw,pitch,wing,tip,tail[3],fire;} DLWPose;
// Keep the original traversal and camera-relative speed. Only extend the rest.
static inline float DLWFlightPhase(float elapsed) { return fmodf(elapsed,60.f); }
static inline bool DLWFlightVisible(float elapsed) {
    float sec=DLWFlightPhase(elapsed);
    return sec>=.5f && sec<14.5f;
}
static inline DLWPose DLWFlight(float t,float aspect,DLWCamera cam,float tapAge) {
    DLWPose p={0};
    float sec=DLWFlightPhase(t),u=DLWClamp((sec-.5f)/14.f,0,1);
    float beat=4.85f*t+.32f*sinf(1.6f*t);
    float flap=DLWClamp(.74f+.67f*cosf(1.11f*t),.06f,1);
    float depth=36-6*sinf(u*3.141593f),height=2*depth*tanf(DLWFov*.008726646f);
    float dx=cam.aimX-cam.x,dz=cam.aimZ-cam.z,len=hypotf(dx,dz);
    // Fly in the camera's horizontal basis so both ends are offscreen after rotation.
    float lateral=(u-.5f)*height*(aspect+.52f);
    p.x=cam.x+(depth*dx-lateral*dz)/len;
    p.z=cam.z+(depth*dz+lateral*dx)/len;
    p.y=cam.y+depth*(cam.aimY-cam.y)/len+height*(.214f+.080f*sinf(6.283185f*u-1.570796f)-.007f*flap*cosf(beat));
    p.scale=height*.0091f*DLWClamp(aspect,.67f,1);
    p.bank=.24f+.21f*sinf(6*u);
    p.yaw=-atan2f(dx,-dz)-.28f*cosf(3.141593f*u);
    p.pitch=.074f*cosf(7*u-.9f)+.039f*flap*sinf(beat);
    p.wing=.28f+flap*.83f*sinf(beat);
    p.tip=-.19f+flap*.40f*sinf(beat-.95f);
    for(int i=0;i<3;i++)p.tail[i]=.14f*cosf(2.45f*t-.74f*i)+(i==0?.16f:-.12f);
    float age=tapAge>=0 && tapAge<1.15f?tapAge:sec-9.15f;
    if(age>0 && age<1.15f)p.fire=sinf(age*2.73182f)*(.94f+.06f*sinf(age*32));
    return p;
}
