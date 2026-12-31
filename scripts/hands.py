"""Blender --background --factory-startup --python scripts/hands.py
Right hand studies in millimetres. X outboard, Y up, Z towards occupant.
Reconstruct one closed surface per grip, then bake cavity shading and LODs.
"""
from math import cos, sin, tau, exp
from pathlib import Path
from struct import pack

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

out = Path(__file__).resolve().parents[1] / "build"
out.mkdir(exist_ok=True)
verts, faces = [], []


def sweep(rows, up=(0, 1, 0), steps=20):
    """Elliptical cross-sections perpendicular to the centreline."""
    start = len(verts)
    points = [Vector(r[:3]) for r in rows]
    for i, (p, r) in enumerate(zip(points, rows)):
        tangent = (points[min(i+1,len(rows)-1)] - points[max(0,i-1)]).normalized()
        u = Vector(up).cross(tangent).normalized()
        v = tangent.cross(u)
        base = len(verts)
        for j in range(steps):
            a = tau*j/steps
            verts.append(p + u*(r[3]*cos(a)) + v*(r[-1]*sin(a)))
            if i:
                k = (j+1)%steps
                faces.append((base-steps+j, base-steps+k, base+k, base+j))
    faces.extend([tuple(reversed(range(start,start+steps))), tuple(range(base,base+steps))])


def driver():
    # Carpal heel, thenar and metacarpal fan. Inner edge floats just
    # above the leather until it meets the inside of the thumb web.
    sweep([(13,-19,113,23,31),(13,-18,92,24,32),(13,-15,76,23,33),
           (11,-10,62,25,38),(10,-5,51,27,42),(13,0,41,26,44),
           (23,0,33,16,43),(29,2,22,11,40),(31,2,13,7,34)])
    for j, (y, r, reach) in enumerate([(34,10.8,1),(12,11.2,5),(-10,10.6,3),(-31,9.3,-6)]):
        x = -y*y/390
        sweep([(x+20,y-4,46,r*1.18),(x+33,y,34+reach*.4,r*1.07),
               (x+33,y,21,r),(x+32,y,6,r*.92),(x+29,y,-7,r),
               (x+22,y,-19,r*.9),(x+10,y,-28,r*.9),(x-3,y,-29,r*.82),
               (x-13-reach,y,-24,r*.79),(x-20-reach,y,-18,r*.62),
               (x-22-reach,y,-16,2)])
    sweep([(8,-23,63,17),(-5,-15,51,19),(-15,-5,41,18),
           (-24,8,34,15),(-28,21,29,13),(-29,32,22,13),
           (-30,41,13,11),(-29,45,7,8),(-28,46,5,3)], (1,0,0))


def navigator():
    # Origin is the outer edge at the centre of the 71 mm deep unit.
    sweep([(55,-100,144,24,31),(54,-84,116,24,33),(50,-69,95,23,32),
           (44,-53,74,24,34),(34,-36,52,25,41),(26,-23,31,24,45),
           (21,-16,12,21,45),(19,-13,-9,18,42),(14,-11,-24,14,37)])
    for j,(y,r,length) in enumerate([(30,10,60),(2,10.4,69),(-21,9.6,62),(-41,8.3,45)]):
        sweep([(24,y-13,17,r*1.18),(24,y-4,-8,r),(20,y,-22,r*1.05),
               (11,y+2,-35,r*.88),(1,y+4,-44,r*.97),(-15,y+5,-47,r*.82),
               (-length*.58,y+4,-46,r*.85),(-length+9,y+2,-44,r*.72),
               (-length+3,y+1,-43,r*.58),(-length,y,-42,2)])
    # Thumb sits along bezel. Nail is laid on the distal phalanx below.
    sweep([(40,-53,64,17),(28,-37,57,20),(18,-22,54,17),
           (9,-6,53,14),(5,9,53,12),(3,20,52,12.1),
           (0,32,50,11),(-2,39,49,9),(-2,43,49,5),(-2,44,49,2)], (1,0,0))


def sculpt(name):
    verts.clear()
    faces.clear()
    (driver if name == "glove" else navigator)()
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mesh.remesh_voxel_size = 1.32
    bpy.ops.object.voxel_remesh()
    smooth = obj.modifiers.new("Relax","SMOOTH")
    smooth.factor = 0.7
    smooth.iterations = 7
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    for lod, budget in [(1,4900),(0,1900)]:
        dec = obj.modifiers.new("LOD","DECIMATE")
        dec.ratio = min(1,budget/sum(len(p.vertices)-2 for p in obj.data.polygons))
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)
        bake(obj, name, lod)
    obj.select_set(False)


def bake(obj,name,lod):
    mesh = obj.data
    pts = list(mesh.vertices)
    # Fit the soft pads to the 19 mm wheel cross-section or tablet shell.
    for p in pts:
        x,y,z = p.co
        if name == "glove":
            axis = Vector((193+x,y,0)).normalized()
            centre = axis*193 - Vector((193,0,0))
            radial = p.co-centre
            if radial.length < 19.6:
                p.co = centre + radial.normalized()*19.6
        elif x < .4 and abs(z) < 36:
            if x > abs(z)-35.6:
                p.co.x = .4
            else:
                p.co.z = 36 if z > 0 else -36
    mesh.update()
    tris = list(mesh.loop_triangles)
    tree = BVHTree.FromPolygons([p.co for p in pts],[t.vertices[:] for t in tris],all_triangles=True)
    rays = [Vector((cos(i*2.4)*0.84,sin(i*2.4)*0.84,0.54)) for i in range(16)]
    with (out/f"{name}{lod}.bin").open("wb") as f:
        f.write(pack("<II",len(pts),len(tris)))
        for p in pts:
            q = p.normal.to_track_quat("Z","Y")
            cavity = 0
            for ray in rays:
                hit = tree.ray_cast(p.co+p.normal*.3,q@ray,24)[3]
                if hit is not None:
                    cavity += (1-hit/24)/16
            x,y,z = p.co
            tone = (1-.65*cavity)*(1-.18*exp(-((z-16)/20)**2))
            if name == "glove":
                color = (45,49,56) if z>18 else (29,32,36)
                if x>26 and z>19: color = (65,69,76)
                if z>79: color = (24,27,32)
            else:
                blush = exp(-((y-19)/5)**2) if z>38 else .32
                color = (223,159-blush*21,121-blush*15)
            f.write(pack("<6f3B",*(p.co*.001),*p.normal,*(int(v*tone) for v in color)))
        for t in tris:
            f.write(pack("<3H",*reversed(t.vertices)))
    print(name,lod,len(pts),len(tris))


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
for part in ("glove","palm"):
    sculpt(part)
