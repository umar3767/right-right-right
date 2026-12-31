"""Pose Elena FF's Rigged hand for the navigator. Run from the repo root in Blender."""
from pathlib import Path
from hashlib import sha256
import sys
import bpy
from mathutils import Matrix, Vector

root = Path.cwd()
source = root / "assets/navigator/handRig_02.fbx"
textures = root / "game/navigator"
out = root / "build"
out.mkdir(exist_ok=True)
assert sha256(source.read_bytes()).hexdigest() == "55b5c5ba6eaa9d81109a0e54b325b6ecb673665539fe2c5ead2bb93e73a5a1a1"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(source), use_anim=False, use_image_search=False)
scene = bpy.context.scene
mesh = bpy.data.objects["handSmooth.001"]
rig = bpy.data.objects["Armature"]
assert len(mesh.data.vertices) == 14499 and len(mesh.data.uv_layers) == 1
rig.data.pose_position = "REST"
bpy.context.view_layer.update()


def capture():
    # Diagnostic cameras and bone overlay only. Do not modify the source mesh.
    for obj in scene.objects:
        obj.hide_render = obj.type == 'LIGHT'
    mat = mesh.data.materials[0]
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    bs = nodes.new('ShaderNodeBsdfPrincipled')
    links.new(bs.outputs[0], nodes.new('ShaderNodeOutputMaterial').inputs[0])
    for file, slot in [('hand_Co.jpeg','Base Color'), ('hand_Ro.jpeg','Roughness'), ('hand_No.png','Normal')]:
        tex = nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(str(textures / file))
        if slot != 'Base Color':
            tex.image.colorspace_settings.name = 'Non-Color'
        output = tex.outputs[0]
        if slot == 'Normal':
            normal = nodes.new('ShaderNodeNormalMap')
            links.new(output,normal.inputs['Color'])
            output = normal.outputs[0]
        links.new(output,bs.inputs[slot])
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 4
    scene.cycles.max_bounces = 2
    scene.render.resolution_x, scene.render.resolution_y = 560, 730
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'JPEG'
    scene.render.image_settings.quality = 94
    scene.world = bpy.data.worlds.new('Studio')
    scene.world.color = (0.19, 0.23, 0.28)
    center = Vector((0,-0.24,0.835))
    for x in [-1,1]:
        bpy.ops.object.light_add(type='AREA',location=(x*2,-1.35,2.6))
        light = bpy.context.object
        light.rotation_euler = (center-light.location).to_track_quat('-Z','Y').to_euler()
        light.data.energy, light.data.size = 135, 1.8
    bpy.ops.object.camera_add()
    cam = scene.camera = bpy.context.object
    cam.data.type, cam.data.ortho_scale = 'ORTHO', 1.78
    for key, side in [('palm',-1),('back',1),('rig',1)]:
        cam.location = center + Vector((4*side,0,0))
        cam.rotation_euler = (center-cam.location).to_track_quat('-Z','Y').to_euler()
        if key == 'rig':
            curve = bpy.data.curves.new('Deform bones','CURVE')
            curve.dimensions,curve.bevel_depth = '3D',0.007
            scene.collection.objects.link(bpy.data.objects.new('Bones',curve))
            for group in mesh.vertex_groups:
                b = rig.data.bones[group.name]
                line = curve.splines.new('POLY')
                line.points.add(1)
                for point, joint in zip(line.points, [b.head_local,b.tail_local]):
                    v = rig.matrix_world @ joint
                    point.co = (0.4,v.y,v.z,1)
        scene.render.filepath = str(out / ('sh1-'+key+'.jpg'))
        bpy.ops.render.render(write_still=True)


def pose():
    # Bone space to the right edge of the GPS, millimetres. Keep every bone
    # length and the original bind coordinates. Thumb opposition starts at CMC.
    base = (Matrix.Translation((51,-72,65)) @ Matrix.Rotation(0.29,4,'Y')
            @ Matrix.Rotation(3.14159265+0.52,4,'X'))
    transforms = {g.name: base for g in mesh.vertex_groups}
    def aim(name, parent, target):
        bone = rig.data.bones[name]
        start, end = (parent @ ((rig.matrix_world @ p)*117)
                      for p in (bone.head_local,bone.tail_local))
        rot = (end-start).rotation_difference(Vector(target)-start)
        transforms[name] = Matrix.Translation(start) @ rot.to_matrix().to_4x4() @ Matrix.Translation(-start) @ parent
        return transforms[name]

    for digit, goals in {
        'index': [(9,21,-30),(-7,28,-40),(-27,33,-38)],
        'middle': [(0,3,-43),(-18,6,-46),(-47,10,-41)],
        'ring': [(-5,-16,-45),(-23,-15,-45),(-48,-14,-41)],
        'pinky': [(0,-38,-42),(-14,-39,-43),(-32,-40,-37)]
    }.items():
        frame = base
        for j, target in enumerate(goals,1):
            frame = aim(f'{digit}_0{j}.R',frame,target)
    frame = aim('thumb_base.R',base,(19,-15,34))
    for j, target in enumerate([(16,6,37),(14,23,34),(4,46,26)],1):
        name = f'thumb_0{j}.R'
        frame = aim(name,frame,target)
        bone = rig.data.bones[name]
        h = frame @ (bone.head_local*117)
        axis = frame.to_3x3() @ (bone.tail_local-bone.head_local)
        roll = Matrix.Rotation(-0.37,4,axis)
        frame = transforms[name] = Matrix.Translation(h) @ roll @ Matrix.Translation(-h) @ frame

    mesh.modifiers.clear()
    weights = [transforms[g.name] for g in mesh.vertex_groups]
    for v in mesh.data.vertices:
        rest = (mesh.matrix_world @ v.co)*117
        total = sum(g.weight for g in v.groups)
        p = sum(((weights[g.group] @ rest)*g.weight for g in v.groups),Vector())/total
        # The 71 mm case has 32 mm corner radii. Use its continuous envelope
        # for both tiers (the actual shell chords are slightly inset).
        delta = Vector((max(0,p.x+32),0,p.z-max(-3.5,min(3.5,p.z))))
        distance = delta.length
        if distance < 49:
            pull = (5 if p.z<0 else 6) * min(1,(49-distance)/9)
            p += delta.normalized()*max(32.45-distance,-pull)
        # Tuck the open FBX wrist loop inside the existing sleeve.
        cuff = max(0,min(1,(37-rest.z)/22))
        p = p.lerp(Vector((49,-69,68))+(p-Vector((48,-59,54)))*0.70,cuff)
        v.co = p*0.001
    mesh.matrix_world = Matrix.Identity(4)
    mesh.data.update()


def export(lod):
    # Split on UV seams before Godot builds MikkTSpace tangents.
    import struct
    if not lod:
        decimate = mesh.modifiers.new('GPS distance', 'DECIMATE')
        decimate.ratio = 0.36
        decimate.use_collapse_triangulate = True
    obj = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data = obj.to_mesh()
    data.calc_loop_triangles()
    lookup, vertices, indices = {}, [], []
    for tri in data.loop_triangles:
        for loop in reversed(tri.loops):
            idx = data.loops[loop].vertex_index
            u,v = data.uv_layers.active.data[loop].uv
            key = (idx,u,v)
            if key not in lookup:
                lookup[key] = len(vertices)
                vertex = data.vertices[idx]
                vertices.append(struct.pack('<8f',*vertex.co,*vertex.normal,u,1-v))
            indices.append(lookup[key])
    assert len(vertices)<65536
    with (out/f'palm{lod}.bin').open('wb') as f:
        f.write(struct.pack('<II',len(vertices),len(indices)))
        f.writelines(vertices)
        f.write(struct.pack(f'<{len(indices)}H',*indices))
    print('Sh1',lod,len(vertices),len(indices)//3)
    obj.to_mesh_clear()


if '--source-views' in sys.argv:
    capture()
else:
    pose()
    export(1)
    export(0)
