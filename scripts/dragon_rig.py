"""Run python scripts/dragon_textures.py with a local archive or python scripts/dragon_avatar.py then blender -b -P scripts/dragon_rig.py."""
import bpy, math
from pathlib import Path
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
scene.frame_end=192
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
for name,x,p,c,w,h,d,u,v in parts:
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
            elif normal.z>.5: U,V=u+w*(a+.5),v-d*(b+.5)
            else: U,V=u+w+w*(a+.5),v-d*(.5-b)
            mesh.uv_layers.active.data[i].uv=(U/64,1-V/64)
    for vert in mesh.vertices:
        a,b,z=vert.co;vert.co=(a*w,b*d,z*h+p-c)
    mesh.update();mesh.materials.append(mat)
    bpy.context.view_layer.update()
    rows.append('    { '+', '.join(str(round(k)) for k in (o.location.x,32-o.location.z,c-p,o.dimensions.x,o.dimensions.z,o.dimensions.y))+' },')
    assert all(round(j)==k for j,k in zip(o.dimensions,(w,d,h)))
Path('Natives/DragonRig.inc').write_text('// Blender export: x, pivotY, centerOffset, width, height, depth\n'+'\n'.join(rows)+'\n')
for name,f in [('Idle',1),('Wave',85),('Celebrate',121),('Dance',157)]:scene.timeline_markers.new(name,frame=f)
for f in range(1,194,3):
    t=(f-1)*math.tau/84
    angles=[(2*math.sin(t),0,10*math.sin(t)),(0,0,0),(4*math.sin(t),0,0),(-4*math.sin(t),0,0),(0,0,0),(0,0,0)]
    if 85<=f<=193:
        phase=((f-85)%36)/36
        lift=math.sin(math.pi*phase)**.6
        beat=math.sin(phase*math.tau*2)
        if f<121:angles[2]=(-18*lift,(122+26*beat)*lift,0)
        elif f<157:
            angles[2]=(0,130*lift,0);angles[3]=(0,-130*lift,0);angles[5]=(-32*lift,0,0)
        else:
            angles[2]=(0,(55+42*beat)*lift,0);angles[3]=(0,(-55+42*beat)*lift,0)
            angles[0]=(0,12*beat,0);angles[4]=(23*beat,0,0);angles[5]=(-23*beat,0,0)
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
bpy.ops.wm.save_as_mainfile(filepath=str(Path('../Dragon-R21.blend').resolve()))
scene.render.filepath='/tmp/rig20.png'
bpy.ops.render.render(write_still=True)
