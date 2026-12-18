"""Run python scripts/dragon_textures.py with a local archive or python scripts/dragon_avatar.py then blender -b -P scripts/dragon_rig.py."""
import bpy, math
from pathlib import Path
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
scene.frame_end=380
skin=bpy.data.images.load(str(Path('DragonClassic.png').resolve()))
skin.pack()
mat=bpy.data.materials.new('Skin | 64 x 64')
mat.use_nodes=True
tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
tex.image=skin
tex.interpolation='Closest'
shader=mat.node_tree.nodes.get('Principled BSDF')
mat.node_tree.links.new(tex.outputs[0],shader.inputs[0])
shader.inputs['Roughness'].default_value=1
# name, shoulder/hip X, pivot below crown, centre below crown, W,H,D, front UV
parts=[('Head',0,8,4,8,8,8,8,8),('Torso',0,8,14,8,12,4,20,20),
       ('Arm.R',-6,10,14,4,12,4,44,20),('Arm.L',6,10,14,4,12,4,36,52),
       ('Leg.R',-2,20,26,4,12,4,4,20),('Leg.L',2,20,26,4,12,4,20,52)]
rig=[]
rows=[]
segments=parts.copy()
for i in (2,3):
    name,x,p,c,w,h,d,u,v=parts[i]
    segments[i]=(name,x,p,11,w,6,d,u,v)
    segments.append((name+'.Forearm',x,14,17,w,6,d,u,v+6))
for name,x,p,c,w,h,d,u,v in segments:
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0,32-p))
    o=bpy.context.object;o.name=name;rig.append(o)
    mesh=o.data
    for poly in mesh.polygons:
        normal=poly.normal
        for i in poly.loop_indices:
            a,b,z=mesh.vertices[mesh.loops[i].vertex_index].co
            if normal.y<-.5: U,V=u+w*(a+.5),v+h*(.5-z)
            elif normal.y>.5: U,V=u+w+d+w*(.5-a),v+h*(.5-z)
            elif normal.x<-.5: U,V=u-d*(b+.5),v+h*(.5-z)
            elif normal.x>.5: U,V=u+w+d*(b+.5),v+h*(.5-z)
            elif normal.z>.5: U,V=u+w*(a+.5),v-d*(b+.5)-(6 if name.endswith(".Forearm") else 0)
            else: U,V=u+w+w*(a+.5),v-d*(.5-b)-(6 if name.endswith(".Forearm") else 0)
            mesh.uv_layers.active.data[i].uv=(U/64,1-V/64)
    for vert in mesh.vertices:
        a,b,z=vert.co;vert.co=(a*w,b*d,z*h+p-c)
    mesh.update();mesh.materials.append(mat)
    bpy.context.view_layer.update()
    assert all(round(j)==k for j,k in zip(o.dimensions,(w,d,h)))
for name,x,p,c,w,h,d,u,v in parts:
    rows.append('    { '+', '.join(str(k) for k in (x,p,c-p,w,h,d))+' },')
Path('Natives/DragonRig.inc').write_text('// Blender export: x, pivotY, centerOffset, width, height, depth\n'+'\n'.join(rows)+'\n')
# Segmented sleeves and a waist pivot keep both feet stationary while breathing.
def empty(name,z):
    o=bpy.data.objects.new(name,None)
    scene.collection.objects.link(o)
    o.location.z=z
    o.empty_display_size=.6
    return o
lift=empty("Jump",0)
waist=empty("Waist",12)
waist.parent=lift
for i,o in enumerate(rig):
    if i<4:
        o.parent=waist
        o.location.z-=12
    elif i<6:o.parent=lift
    else:
        o.parent=rig[i-4]
        o.location=(0,0,-4)
for name,f in [('Idle',1),('Wave',93),('Celebrate',133),('Dance',173),('Look Around',213),('Jump',333)]:scene.timeline_markers.new(name,frame=f)
def key(t,times,values):
    for a,b,u,v in zip(times,times[1:],values,values[1:]):
        if a<=t<=b:
            k=(t-a)/(b-a)
            return u+(v-u)*k*k*(3-2*k)
    return 0
for f in range(1,382):
    t=(f-1)*math.tau/91.2
    inhale=.5-.5*math.cos(t)
    angles=[[0.,0.,0.] for _ in rig]
    angles[0]=[-2*inhale,0,4*math.sin(t)]
    angles[2][1]=2+2.5*inhale;angles[3][1]=-2-2*inhale
    angles[6][0]=angles[7][0]=-4-4*inhale
    yaw=1.5*math.sin(t)
    lean=0;lift.location.z=0
    waist.scale.z=1+.022*inhale
    if 93<=f<213:
        phase=((f-93)%40)/40
        def curve(*data):
            return key(phase,[i/(len(data)-1) for i in range(len(data))],data)
        if f<133:
            angles[2][1]+=curve(0,9,96,107,100,107,97,6,0)
            angles[6][1]=curve(0,9,53,15,59,15,57,9,0)
            angles[6][0]-=curve(0,15,19,7,0)
            angles[0][1]=curve(0,-4,-10,-7,0)
            lean=curve(0,2,-5,-4,-3,0)
        elif f<173:
            waist.scale.z+=curve(0,-.09,.015,0,0,-.08,.01,0)
            lift.location.z=curve(0,0,1.4,2.3,1.4,0,0,0)
            angles[2][1]+=curve(0,12,124,134,127,113,14,0)
            angles[3][1]=-angles[2][1]
            angles[5][0]=curve(0,0,-8,-40,-24,0,0,0)
            angles[0][0]+=curve(0,11,-13,-9,-5,9,0,0)
        else:
            lean=curve(0,10,0,-10,0,10,0,-8,0)
            angles[2][1]+=curve(0,80,11,80,11,0)
            angles[3][1]+=curve(0,-11,-80,-11,-80,0)
            angles[0][1]=curve(0,-15,15,-15,15,0)
            for i in [6,7]:angles[i][0]-=curve(0,37,63,29,52,0)
            angles[4][0]=curve(0,-29,0,-29,0,0)
            angles[5][0]=curve(0,0,-29,0,-29,0)
    # CC0: Kale Ko, Look Around and Jump (KosmX/Emotecraft-emotes).
    elif 213<=f<333:
        look=key((f-213)/1.2,[0,25,70,90,100],[0,40,-40,0,0])
        angles[0][2]+=look
        yaw-=look/2
        angles[4][2]=angles[5][2]=-look/2
    elif f>=333:
        tick=(f-333)/1.2
        lift.location.z=key(tick,[0,15,25,35,40],[0,-.1,2.8,0,0])
        angles[2][0]=angles[3][0]=key(tick,[0,15,25,35,40],[0,0,-160,0,0])
        angles[4][0]=angles[5][0]=key(tick,[0,10,15,25,40],[0,15,7.5,0,0])
    waist.rotation_euler=(0,math.radians(lean),math.radians(yaw))
    waist.keyframe_insert('rotation_euler',frame=f);waist.keyframe_insert('scale',frame=f)
    lift.keyframe_insert('location',frame=f)
    for o,r in zip(rig,angles):
        o.rotation_euler=tuple(map(math.radians,r));o.keyframe_insert('rotation_euler',frame=f)
bpy.ops.object.camera_add(location=(28,-90,27))
cam=scene.camera=bpy.context.object
cam.rotation_euler=(Vector((0,0,16))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=37
scene.world=bpy.data.worlds.new('Sky');scene.world.color=(.65,.72,.85)
bpy.ops.object.light_add(type='SUN',rotation=(.72,-.4,-.25))
bpy.context.object.data.energy=2.4
scene.render.engine='CYCLES';scene.cycles.samples=5;scene.cycles.use_denoising=False
scene.render.film_transparent=True
scene.render.resolution_x=scene.render.resolution_y=512
scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
scene.frame_set(1)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='TEXTURE'
bpy.ops.wm.save_as_mainfile(filepath=str(Path('../Dragon-R23.blend').resolve()))
scene.render.filepath='/tmp/rig20.png'
bpy.ops.render.render(write_still=True)
