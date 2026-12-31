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


def carpus(rings):
    # Oblique sections across the hand. Tilt the knuckle row away from
    # the thumb and flatten the back, leaving a rounder heel on the palm.
    steps = 36
    start = len(verts)
    for x,y,z,w,h,lean in rings:
        base = len(verts)
        for j in range(steps):
            a = tau*j/steps
            t = sin(a)
            r = cos(a)
            verts.append(Vector((x+w*r*(1+.22*t*t),y+h*t,z+lean*t)))
            if base > start:
                k = (j+1)%steps
                faces.append((base-steps+j,base-steps+k,base+k,base+j))
    faces.extend([tuple(reversed(range(start,start+steps))),tuple(range(base,base+steps))])


def driver():
    # Palm continues into the gauntlet under the edge of the sleeve.
    carpus([(31,1,6,4,26,0),(31,1,14,9,39,2),(26,1,25,15,44,1),
            (18,0,35,23,45,-1),(18,-4,46,26,44,3),(19,-11,58,24,42,6),
            (22,-21,69,23,36,9),(23,-27,76,24,33,11),
            (24,-31,81,26,34,11),(24,-33,85,25,33,11),
            (25,-36,91,26,33,11),(26,-40,99,25,31,11),
            (26,-44,106,22,28,11),(27,-49,114,18,22,11)])
    # Four metacarpal heads, intermediate/distal joints and grip pads.
    for y,r,lift,reach in [(35,11.7,1,1),(11.5,12,4,6),(-12,11.3,1,4),(-33,10,-6,-4)]:
        x = -y*y/390
        k = 41+lift
        sweep([(21,y*.72-15,65,10),(x+28,y*.92-4,52,r*1.12),
               (x+36,y,k,r*1.22),(x+39,y,32,r*1.08),
               (x+38,y,23,r*.94),(x+35,y,12,r*.91),(x+33,y,3,r),
               (x+31,y,-6,r*.94),(x+25,y,-16,r*.84),(x+17,y,-24,r*.93),
               (x+8,y,-29,r*.89),(x-3,y,-29,r*.8),
               (x-11-reach*.6,y,-26,r*.79),(x-16-reach,y,-21,r*.7),
               (x-19-reach,y,-17,4),(x-20-reach,y,-16,1)])
    # Web, ball of thumb, bent proximal phalanx, tucked tip.
    sweep([(12,-32,65,13),(6,-24,52,19),(-5,-12,42,20),
           (-14,2,35,18),(-21,14,32,15),(-24,25,30,12.8),
           (-25,34,26,13.4),(-26,41,20,13),(-27,46,12,11.8),
           (-27,47,6,9),(-27,47,3,6),(-27,47,1,1)],(1,0,0))
    sweep([(19,6,35,13),(8,16,33,13),(-6,19,30,11),(-18,21,31,9)],(0,0,1))


# Centre of middle phalanx, half-width, reach and splay behind GPS.
digits = [(46,10.3,45,9),(17,10.5,57,5),(-9,9.8,51,-2),(-32,8.4,35,-6)]


def navigator():
    carpus([(15,0,-31,6,19,1),(17,-2,-21,13,35,4),
            (21,-7,-5,19,42,7),(25,-14,12,21,44,9),
            (30,-22,29,23,45,12),(36,-34,44,24,42,13),
            (42,-47,59,23,38,14),(47,-60,74,21,30,14),
            (50,-69,86,20,28,13),(53,-77,97,21,29,13),
            (56,-85,110,22,29,14),(59,-98,132,19,24,12),
            (61,-107,142,15,19,10)])
    for j,(y,r,length,s) in enumerate(digits):
        x = [21,26,26,21][j]
        sweep([(36,y*.53-30,54,r*.78),(x+13,y*.73-14,27,r*1.15),
               (x+10,y-10,9,r*1.24),(x+6,y-5,-4,r),
               (x,y,-18,r*.91),(x-2,y+1,-25,r*1.05),(x-6,y+1.7,-31,r*1.04),
               (x-12,y+2,-37,r*.93),(x-21,y+s*.35,-44,r*.89),
               (-length*.38,y+s*.62,-46,r*.87),(-length*.58,y+s*.8,-46,r*.83),
               (-length*.72,y+s*.92,-45,r*.74),(-length+8,y+s,-44,r*.8),
               (-length+4,y+s,-43,r*.65),(-length+1,y+s,-43,r*.4),
               (-length,y+s,-43,1)])
    # Web and thenar eminence join the base of the index to the thumb.
    sweep([(30,18,12,10),(23,18,28,13),(18,14,42,10),(16,9,53,10)],(1,0,0))
    sweep([(46,-61,78,12),(39,-46,64,19),(31,-31,57,21),
           (26,-15,57,18),(21,-6,58,15.5),(18,3,59,15.7),
           (14,12,57,12.6),(10,21,55,11.6),(7,27,53,12.4),
           (3,34,51,11.3),(0,41,49,11.7),(-2,46,47,10),
           (-3,50,46,7),(-3,52,45,4),(-3,53,45,1)],(1,0,0))
    sweep([(51,-66,78,6),(44,-47,69,9),(36,-22,62,8),(26,0,59,6)],(1,0,0))


def nails(tree):
    # Cast the curved nail plates onto each distal phalanx. Concentric
    # loops define the cuticle, lateral folds, bed and narrow free edge.
    parts = [(Vector((0.6,40,50)),Vector((-.36,.93,-.18)),Vector((-.22,.14,1)),7.6,9.1)]
    for y,r,length,s in digits:
        parts.append((Vector((-length+10,y+s*.96,-43)),Vector((-1,.035*s/10,.09)),
                      Vector((0,0,-1)),r*.52,r*.63))
    for centre,v,n,w,h in parts:
        u = v.cross(n).normalized()
        v = n.cross(u).normalized()
        n.normalize()
        base = len(verts)
        steps = 24
        for i,(size,raise_mm) in enumerate([(.05,.99),(.68,.92),(.86,.78),(.99,.42),(1.07,-.6)]):
            for j in range(steps):
                a = tau*j/steps
                dx = cos(a)*(1+.34*sin(a)**2)
                dy = sin(a)*(1+.28*cos(a)**2)
                pos = centre + size*(u*w*dx*(1+.08*dy)+v*h*dy)
                surface = tree.ray_cast(pos+25*n,-n,40)[0]
                if surface is None: raise ValueError(pos)
                verts.append((surface+n*raise_mm,dy*size,size))
                if i:
                    b = base+i*steps
                    k = (j+1)%steps
                    faces.extend([(b-steps+j,b+j,b+k),(b-steps+j,b+k,b-steps+k)])
        for k in range(1,steps-1): faces.append((base,base+k,base+k+1))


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
    mesh.remesh_voxel_size = 1.02
    bpy.ops.object.voxel_remesh()
    smooth = obj.modifiers.new("Relax","SMOOTH")
    smooth.factor = 0.7
    smooth.iterations = 10
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    for lod, budget in [(1,5800),(0,2150)]:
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
    rays = [Vector((cos(i*2.4)*0.84,sin(i*2.4)*0.84,0.54)) for i in range(32)]
    verts.clear()
    faces.clear()
    if name == 'palm':
        nails(tree)
    normals = [Vector((0,0,0)) for _ in verts]
    for a,b,c in faces:
        normal = (verts[b][0]-verts[a][0]).cross(verts[c][0]-verts[a][0])
        for j in (a,b,c): normals[j] += normal
    with (out/f"{name}{lod}.bin").open("wb") as f:
        f.write(pack("<II",len(pts)+len(verts),len(tris)+len(faces)))
        for p in pts:
            q = p.normal.to_track_quat("Z","Y")
            cavity = 0
            for ray in rays:
                hit = tree.ray_cast(p.co+p.normal*.3,q@ray,30)[3]
                if hit is not None:
                    cavity += (1-hit/30)/len(rays)
            x,y,z = p.co
            if name == 'glove':
                color = (49,53,61)
                gap = (((193+x)**2+y*y)**.5-193)**2+z*z
                contact = 1-.58*exp(-max(0,gap**.5-19)/8)
            else:
                contact = 1-.45*exp(-max(0,x,abs(z)-36)/9)
                joint = max(exp(-((y-26)/6)**2) if z>40 else 0,
                            exp(-((z+27)/8)**2),exp(-((z-7)/9)**2)*.55)
                flush = joint+.13*sin(x*.47+z*.18)*sin(.26*y)
                color = (206+5*flush,148-23*flush,126-17*flush)
            tone = contact*(1-.79*cavity)
            f.write(pack("<6f4B",*(p.co*.001),*p.normal,*(int(v*tone) for v in color),255))
        for (co,y,size),n in zip(verts,normals):
            color = (235,205,181) if y>.74 else (216,154,140)
            shade = .69 if size>1 else (1.02 if size<.8 else .91)
            f.write(pack("<6f4B",*(co*.001),*n.normalized(),*(int(v*shade) for v in color),0))
        for t in tris:
            f.write(pack("<3H",*reversed(t.vertices)))
        for t in faces:
            f.write(pack("<3H",*(len(pts)+j for j in reversed(t))))
    print(name,lod,len(pts)+len(verts),len(tris)+len(faces))


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
# Never overwrite the licensed navigator mesh intermediates.
sculpt("glove")
