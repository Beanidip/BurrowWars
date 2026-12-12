"""Photo level: sculpt the hero models in headless Blender and export them as GLB.

Run (Blender's Python module, `pip install bpy`, or `blender -b -P` with the same arguments):

    python tools/blender/make_photo_models.py assets/photo/models [preview.png]

Writes rat.glb and props.glb. Everything is built from code (no downloaded
assets): blobs fused with a voxel remesh and smoothed for the organic shapes,
booleans for the cheese holes, displacement "brush strokes" for craters, pits
and faces. All coordinates below are the game's (x right, y up, -z forward,
1 unit = 1 block); gd() turns them into Blender's.

Vertex colour carries per-model data the game's shaders read:
  rat body / legs   r = fur length there (0 bare .. 1 full coat)
  cheese, moon      r = how deep in a hole or crater (0 rind .. 1 pit)
  hard props        rgb = the surface's own colour (wood, brass, card, ...)
"""
import math
import os
import random
import sys

import bpy  # (first: it puts bmesh and mathutils on the path)
import bmesh
from mathutils import Matrix, Vector, noise

OUT = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("-") else "assets/photo/models"
PREVIEW = sys.argv[2] if len(sys.argv) > 2 else ""


def gd(x, y, z):
    """Game coordinates -> Blender's (the glTF exporter turns them back)."""
    return Vector((x, -z, y))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def new_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def bake(ob):
    """Apply the modifier stack: the object's mesh becomes the evaluated one."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    me.name = ob.name
    bpy.data.meshes.remove(old)
    return ob


def ellipsoid(bm, c, r, rot_x=0.0, seg=24):
    """An ellipsoid blob (game coords: centre, radii; rot_x tips it nose-down)."""
    m = Matrix.Translation(gd(*c)) @ Matrix.Rotation(rot_x, 4, "X") @ Matrix.Diagonal((r[0], r[2], r[1], 1.0))
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1.0, matrix=m)


def capsule(bm, a, b, ra, rb, seg=14, rings=8):
    """A tapered limb from a to b (game coords) as a chain of balls."""
    a = Vector(a)
    b = Vector(b)
    for i in range(rings + 1):
        t = i / rings
        p = a.lerp(b, t)
        r = ra + (rb - ra) * t
        ellipsoid(bm, p, (r, r, r), seg=seg)


def fuse(ob, voxel, smooth=10, target=None, factor=0.6):
    """Voxel-remesh the overlapping blobs into one skin, smooth the joins, thin it out."""
    rm = ob.modifiers.new("remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = voxel
    rm.adaptivity = 0.0
    bake(ob)
    sm = ob.modifiers.new("smooth", "SMOOTH")
    sm.factor = factor
    sm.iterations = smooth
    bake(ob)
    if target:
        n = len(ob.data.polygons)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        if tris > target:
            dc = ob.modifiers.new("decimate", "DECIMATE")
            dc.ratio = target / tris
            bake(ob)
    tri = ob.modifiers.new("tri", "TRIANGULATE")
    bake(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def stroke(ob, centre, radius, depth, pinch=0.0):
    """One sculpt dab: push the skin in (or out, depth < 0) round `centre`
    (game coords) with a smooth falloff, like a Draw brush stroke."""
    c = gd(*centre)
    me = ob.data
    for v in me.vertices:
        d = (v.co - c).length
        if d < radius:
            k = (1.0 - (d / radius) ** 2) ** 2
            v.co -= v.normal * depth * k
            if pinch:
                v.co += (c - v.co) * pinch * k
    me.update()


def paint(ob, fn):
    """Vertex colour from fn(game position, game normal) -> (r, g, b)."""
    me = ob.data
    col = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in me.vertices:
        p = Vector((v.co.x, v.co.z, -v.co.y))
        n = Vector((v.normal.x, v.normal.z, -v.normal.y))
        r = fn(p, n)
        col.data[v.index].color = (r[0], r[1], r[2], 1.0)
    me.color_attributes.active_color = col
    me.color_attributes.render_color_index = me.color_attributes.find("Col")


def sharpen(ob, angle=35.0):
    """Hard-surface shading: smooth faces, split where the faces turn sharply."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    lim = math.radians(angle)
    for e in bm.edges:
        e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0.0) > lim)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(me)
    bm.free()


def material(name, color, rough=0.6, metal=0.0, emit=None):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = 3.0
    return m


def give(ob, mat):
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    return ob


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def box(bm, lo, hi, bevel=0.0):
    """An axis box (game coords, min and max corners), its edges eased."""
    lo = Vector(lo)
    hi = Vector(hi)
    c = (lo + hi) * 0.5
    s = hi - lo
    m = Matrix.Translation(gd(*c)) @ Matrix.Diagonal((s.x, s.z, s.y, 1.0))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    if bevel > 0.0:
        edges = list({e for v in r["verts"] for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, profile=0.5, affect="EDGES")


def tube(bm, pts, radius, seg=10, cap=True):
    """A round wire swept along game-space points (radius: a number or one per point)."""
    rings = []
    n = len(pts)
    up0 = Vector((0, 0, 1))
    for i, p in enumerate(pts):
        p = gd(*p)
        a = gd(*pts[max(i - 1, 0)])
        b = gd(*pts[min(i + 1, n - 1)])
        t = (b - a).normalized()
        side = t.cross(up0)
        if side.length < 1e-4:
            side = t.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(t).normalized()
        r = radius[i] if isinstance(radius, (list, tuple)) else radius
        rings.append([bm.verts.new(p + (side * math.cos(k / seg * math.tau) + up * math.sin(k / seg * math.tau)) * r) for k in range(seg)])
    for i in range(n - 1):
        for k in range(seg):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]))
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])


# --------------------------------------------------------------------------- the rat

# where RatBody hangs the parts (game coords; the left side mirrors x)
FRONT_HIP = (0.075, 0.2, -0.1)
BACK_HIP = (0.105, 0.2, 0.25)
EAR_AT = (0.056, 0.312, -0.262)
EAR_TILT = (-0.2, -0.55, -0.5)   # radians about x, y, z (right ear)

def rat_body():
    """Torso, neck and head in one skin: a brown rat on all fours, back arched,
    head low, a long tapering muzzle, full cheeks, brows over the eyes."""
    bm = bmesh.new()
    ellipsoid(bm, (0, 0.232, 0.235), (0.118, 0.122, 0.185))            # hindquarters
    ellipsoid(bm, (0, 0.25, 0.07), (0.112, 0.12, 0.185))              # the arch of the back
    ellipsoid(bm, (0, 0.236, -0.09), (0.098, 0.104, 0.15))            # chest
    ellipsoid(bm, (0, 0.238, -0.215), (0.082, 0.086, 0.1))            # neck
    ellipsoid(bm, (0, 0.25, -0.305), (0.082, 0.08, 0.098))            # skull
    ellipsoid(bm, (0, 0.222, -0.395), (0.05, 0.047, 0.085))           # muzzle
    ellipsoid(bm, (0, 0.208, -0.46), (0.03, 0.03, 0.04))              # nose bridge
    for s in (-1.0, 1.0):
        ellipsoid(bm, (s * 0.098, 0.19, 0.235), (0.06, 0.115, 0.115))    # haunch
        ellipsoid(bm, (s * 0.076, 0.195, -0.1), (0.044, 0.085, 0.066))     # shoulder
        ellipsoid(bm, (s * 0.046, 0.212, -0.345), (0.042, 0.036, 0.055))  # cheek
        ellipsoid(bm, (s * 0.027, 0.2, -0.445), (0.021, 0.02, 0.03))      # whisker pad
        ellipsoid(bm, (s * 0.042, 0.298, -0.3), (0.027, 0.02, 0.04))      # brow
    ellipsoid(bm, (0, 0.175, 0.41), (0.04, 0.04, 0.06))                # tail root
    ob = fuse(new_obj("body", bm), 0.0085, smooth=14, target=2200)
    for s in (-1.0, 1.0):
        stroke(ob, (s * 0.07, 0.268, -0.345), 0.034, 0.009)             # eye sockets
        stroke(ob, (s * 0.062, 0.33, -0.255), 0.03, 0.006)              # where the ears root
        stroke(ob, (s * 0.022, 0.185, -0.42), 0.02, 0.004)              # the lip line under the pads
    stroke(ob, (0, 0.196, -0.47), 0.016, 0.003)                         # the cleft under the nose
    stroke(ob, (0, 0.33, -0.16), 0.07, 0.008)                           # the dip behind the skull
    stroke(ob, (0, 0.37, 0.08), 0.12, -0.006)                           # the hump of the back

    def fur(p, n):
        length = smoothstep(-0.47, -0.36, p.z) * 0.4 + smoothstep(-0.36, -0.2, p.z) * 0.6
        length *= 1.0 - 0.85 * smoothstep(0.36, 0.46, p.z)             # sleek at the tail root
        length *= 1.0 - 0.3 * smoothstep(-0.2, -0.8, n.y)              # shorter underneath
        return (max(length, 0.05), 0.0, 0.0)
    paint(ob, fur)
    return give(ob, material("fur", (0.42, 0.31, 0.2), 0.8))


def rat_leg(front):
    """A leg hanging from its hip (the origin): furred to the wrist or hock."""
    bm = bmesh.new()
    if front:
        capsule(bm, (0, 0.0, 0.0), (0, -0.085, 0.012), 0.044, 0.033)
        capsule(bm, (0, -0.085, 0.012), (0, -0.172, -0.012), 0.033, 0.02)
    else:
        capsule(bm, (0, 0.0, 0.0), (0, -0.075, -0.035), 0.056, 0.04)   # the shin runs forward
        capsule(bm, (0, -0.075, -0.035), (0, -0.165, 0.03), 0.04, 0.023)   # then back to the hock
    ob = fuse(new_obj("leg_f" if front else "leg_b", bm), 0.006, smooth=8, target=300)
    paint(ob, lambda p, n: (0.25 + 0.6 * smoothstep(-0.17, -0.04, p.y), 0.0, 0.0))
    return give(ob, material("fur", (0.42, 0.31, 0.2), 0.8))


def rat_foot(front):
    """A bare pink foot under the leg (origin = the hip): pads, long toes, and
    a nail on every toe (its own mesh, in keratin). Returns [foot, nails]."""
    bm = bmesh.new()
    nails = bmesh.new()
    if front:
        y = -0.188
        ellipsoid(bm, (0, y, -0.03), (0.02, 0.011, 0.024), seg=12)
        toes = [(-0.021, -0.3, 0.03), (-0.008, -0.07, 0.04), (0.008, 0.07, 0.04), (0.021, 0.3, 0.03)]
        z0 = -0.045
    else:
        y = -0.188
        ellipsoid(bm, (0, y, 0.0), (0.021, 0.012, 0.05), seg=12)        # the long hind foot
        toes = [(-0.024, -0.42, 0.03), (-0.012, -0.16, 0.046), (0.0, 0.0, 0.05), (0.012, 0.16, 0.046), (0.024, 0.42, 0.03)]
        z0 = -0.04
    for (x, splay, length) in toes:
        a = Vector((x * 0.7, y, z0))
        b = a + Vector((math.sin(splay) * length, -0.004, -math.cos(splay) * length))
        capsule(bm, a, b, 0.0062, 0.0042, seg=8, rings=5)
        ahead = Vector((math.sin(splay), 0.0, -math.cos(splay)))
        root = b - ahead * 0.004 + Vector((0, 0.0025, 0))               # the nail grows out of the top of the toe
        mid = root + (ahead + Vector((0, -0.12, 0))).normalized() * 0.009
        tip = mid + (ahead + Vector((0, -0.75, 0))).normalized() * 0.008   # and hooks down to a point
        capsule(nails, root, mid, 0.0036, 0.0028, seg=7, rings=3)
        capsule(nails, mid, tip, 0.0028, 0.0007, seg=7, rings=3)
    name = "foot_f" if front else "foot_b"
    ob = fuse(new_obj(name, bm), 0.0026, smooth=3, target=520, factor=0.5)
    give(ob, material("skin", (0.82, 0.6, 0.57), 0.5))
    nl = fuse(new_obj(name + "_nails", nails), 0.0011, smooth=2, target=300, factor=0.5)
    give(nl, material("claw", (0.9, 0.86, 0.78), 0.35))
    return [ob, nl]


def rat_ear():
    """A round, cupped ear on a narrow root (origin = where it joins the head;
    it stands up +y and its hollow faces -z)."""
    bm = bmesh.new()
    rings, seg = 5, 14
    rows = []
    for i in range(rings + 1):
        t = i / rings
        row = []
        for k in range(seg):
            a = k / seg * math.tau
            r = 0.043 * t
            x = math.cos(a) * r * 0.94
            y = 0.043 + math.sin(a) * r * 1.08
            y -= max(0.0, -math.sin(a)) * t * 0.012                     # it narrows toward the root
            x *= 1.0 - 0.3 * max(0.0, -math.sin(a)) * t
            dish = 0.015 * (1.0 - t * t) - 0.006 * t ** 6                # hollow, with a rolled rim
            row.append(bm.verts.new(gd(x, y, dish)))
        rows.append(row)
    for i in range(rings):
        for k in range(seg):
            if i == 0:
                continue
            bm.faces.new((rows[i][k], rows[i][(k + 1) % seg], rows[i + 1][(k + 1) % seg], rows[i + 1][k]))
    centre = bm.verts.new(gd(0, 0.043, 0.015))
    for k in range(seg):
        bm.faces.new((centre, rows[1][(k + 1) % seg], rows[1][k]))
    for v in rows[0]:
        bm.verts.remove(v)
    ob = new_obj("ear", bm)
    so = ob.modifiers.new("thick", "SOLIDIFY")
    so.thickness = 0.006
    so.offset = 0.0
    sb = ob.modifiers.new("sub", "SUBSURF")
    sb.levels = 1
    ob.modifiers.new("tri", "TRIANGULATE")
    bake(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return give(ob, material("skin", (0.82, 0.6, 0.57), 0.5))


def rat_tail():
    """The long bare tail: off the rump, down to the floor and away in a lazy
    S, tapering to a point, ringed with scales (UV.y runs 0 at the root to 1
    at the tip: rat_skin.gdshader sways and rings it by that)."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    n, seg = 44, 10
    rows = []
    for i in range(n + 1):
        t = i / n
        z = 0.4 + t * 0.62
        drop = smoothstep(0.0, 0.42, t)
        rad = 0.027 * (1.0 - t) ** 0.8 + 0.0035
        rad *= 1.0 + (0.07 if i % 2 else -0.03) * (1.0 - t)            # the scale rings
        y = 0.178 * (1.0 - drop) + (rad + 0.002) * drop + 0.03 * math.sin(t * math.pi) * (1.0 - drop)
        x = math.sin(t * 2.6 - 0.2) * 0.15 * t ** 0.8 + 0.03 * math.sin(t * 9.0) * t
        c = Vector((x, y, z))
        row = []
        for k in range(seg):
            a = k / seg * math.tau
            row.append(bm.verts.new(gd(c.x + math.cos(a) * rad, c.y + math.sin(a) * rad, c.z)))
        rows.append(row)
    for i in range(n):
        for k in range(seg):
            f = bm.faces.new((rows[i][k], rows[i + 1][k], rows[i + 1][(k + 1) % seg], rows[i][(k + 1) % seg]))
            for loop, (di, dk) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                loop[uv].uv = ((k + dk) / seg, 1.0 - (i + di) / n)       # (glTF flips v back)
    bm.faces.new(rows[0])
    bm.faces.new(list(reversed(rows[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = new_obj("tail", bm)
    ob.modifiers.new("tri", "TRIANGULATE")
    bake(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return give(ob, material("skin", (0.82, 0.6, 0.57), 0.5))


def rat_nose():
    bm = bmesh.new()
    ellipsoid(bm, (0, 0.207, -0.492), (0.016, 0.013, 0.013), seg=12)
    for s in (-1.0, 1.0):
        ellipsoid(bm, (s * 0.007, 0.204, -0.5), (0.008, 0.007, 0.007), seg=10)
    ob = fuse(new_obj("nose", bm), 0.0022, smooth=3, target=260)
    for s in (-1.0, 1.0):
        stroke(ob, (s * 0.008, 0.203, -0.506), 0.005, 0.003)             # nostrils
    return give(ob, material("skin", (0.82, 0.6, 0.57), 0.5))


def rat_eyes():
    bm = bmesh.new()
    for s in (-1.0, 1.0):
        ellipsoid(bm, (s * 0.064, 0.27, -0.35), (0.0185, 0.0185, 0.0185), seg=14)
    ob = new_obj("eyes", bm)
    ob.modifiers.new("tri", "TRIANGULATE")
    bake(ob)
    for p in ob.data.polygons:
        p.use_smooth = True
    return give(ob, material("eye", (0.01, 0.008, 0.008), 0.04))


# --------------------------------------------------------------------------- first-person hands

def rat_hand():
    """The player's own right hand, as the first-person view holds it (the
    paw's space: x across, y up, the fingers reach forward along -z; the left
    hand is this one mirrored). A rat's hand: a narrow pink palm with pads
    under it, four long knuckled fingers curled a little, a stub of a thumb
    on the inside, small pale claws; short fur over the back of the hand
    runs up into a furred forearm. Returns [hand, hand_claws, forearm]."""
    bm = bmesh.new()
    claws = bmesh.new()
    ellipsoid(bm, (0, 0.0, -0.012), (0.049, 0.021, 0.05))               # palm
    ellipsoid(bm, (0, -0.002, 0.04), (0.037, 0.025, 0.04))              # wrist
    ellipsoid(bm, (0.0, 0.012, -0.03), (0.04, 0.012, 0.026))            # the knuckle ridge
    for (x, z) in ((-0.026, -0.036), (0.0, -0.042), (0.026, -0.036), (-0.02, 0.012), (0.022, 0.014)):
        ellipsoid(bm, (x, -0.018, z), (0.014, 0.01, 0.015), seg=10)     # palm pads
    fingers = [(-0.034, -0.2, 0.07), (-0.0115, -0.06, 0.088), (0.0115, 0.06, 0.086), (0.034, 0.2, 0.068)]
    for (x, splay, length) in fingers:
        at = Vector((x, 0.004, -0.05))
        curl = 0.12
        rad = 0.0118
        for j, part in enumerate((0.42, 0.33, 0.25)):
            d = Vector((math.sin(splay) * math.cos(curl), -math.sin(curl), -math.cos(splay) * math.cos(curl)))
            nxt = at + d * length * part
            ellipsoid(bm, at, (rad * 1.08, rad * 1.08, rad * 1.08), seg=10)       # the knuckle
            capsule(bm, at, nxt, rad, rad * 0.86, seg=10, rings=5)
            at = nxt
            rad *= 0.86
            curl += 0.34 + 0.08 * j
        d = Vector((math.sin(splay) * math.cos(curl), -math.sin(curl), -math.cos(splay) * math.cos(curl)))
        ellipsoid(bm, at + Vector((0, -0.004, 0.002)), (rad * 1.1, rad * 0.9, rad * 1.25), seg=10)   # the fingertip pad
        root = at + Vector((0, 0.0045, 0)) - d * 0.005                             # the nail bed, on top of the fingertip
        mid = root + d * 0.017
        d2 = Vector((d.x, d.y - 0.7, d.z)).normalized()
        capsule(claws, root, mid, 0.0052, 0.0036, seg=8, rings=3)
        capsule(claws, mid, mid + d2 * 0.014, 0.0036, 0.0008, seg=8, rings=3)       # (it hooks down to a point)
    a = Vector((-0.046, -0.004, -0.008))
    b = a + Vector((-0.55, -0.25, -0.75)).normalized() * 0.03
    capsule(bm, a, b, 0.0115, 0.009, seg=10, rings=5)                    # the thumb: hardly more than a nub
    td = (b - a).normalized()
    capsule(claws, b + Vector((0, 0.003, 0)) - td * 0.003, b + Vector((0, 0.003, 0)) + td * 0.008, 0.0042, 0.0022, seg=8, rings=3)   # (with a flat little nail)
    hand = fuse(new_obj("hand", bm), 0.0026, smooth=4, target=3000, factor=0.5)
    for (x, splay, length) in fingers:                                   # the creases behind the knuckles
        stroke(hand, (x, 0.017, -0.048), 0.008, 0.0015)
    give(hand, material("skin", (0.82, 0.6, 0.57), 0.5))
    cl = new_obj("hand_claws", claws)
    cl = fuse(cl, 0.0012, smooth=2, target=520, factor=0.5)
    give(cl, material("claw", (0.9, 0.86, 0.78), 0.35))
    fm = bmesh.new()
    capsule(fm, (0, -0.004, 0.03), (0, -0.075, 0.42), 0.039, 0.062, seg=16, rings=10)
    ellipsoid(fm, (0.0, 0.009, 0.004), (0.041, 0.014, 0.036))           # short fur over the back of the hand
    arm = fuse(new_obj("forearm", fm), 0.006, smooth=8, target=520)
    paint(arm, lambda p, n: (0.2 + 0.7 * smoothstep(0.0, 0.2, p.z), 0.0, 0.0))
    give(arm, material("fur", (0.42, 0.31, 0.2), 0.8))
    return [hand, cl, arm]


# --------------------------------------------------------------------------- cheese

def cheese_wedge():
    """A cut wedge of Swiss cheese (0.5 x 0.34 x 0.44, centred): flat cut faces,
    a curved rind at the back, round holes bitten out of every face."""
    random.seed(7)
    bm = bmesh.new()
    h0, h1 = -0.17, 0.17
    tip = (0.0, -0.22)
    back = [(-0.25 + 0.5 * i / 8, 0.22 - 0.05 * (1.0 - (2.0 * i / 8 - 1.0) ** 2) * -1.0) for i in range(9)]
    outline = [tip] + [(x, z) for (x, z) in reversed(back)]
    lower = [bm.verts.new(gd(x, h0, z)) for (x, z) in outline]
    upper = [bm.verts.new(gd(x, h1 - 0.03 * smoothstep(0.1, -0.22, z), z)) for (x, z) in outline]   # the top slopes to the tip
    bm.faces.new(list(reversed(lower)))
    bm.faces.new(upper)
    n = len(outline)
    for i in range(n):
        bm.faces.new((lower[i], lower[(i + 1) % n], upper[(i + 1) % n], upper[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = new_obj("cheese", bm)
    bv = ob.modifiers.new("bevel", "BEVEL")
    bv.width = 0.014
    bv.segments = 3
    bv.limit_method = "ANGLE"
    bake(ob)
    # the holes: balls sunk into the faces
    hb = bmesh.new()
    holes = []
    spots = [(-0.02, 0.17, 0.08, 0.05), (0.1, 0.17, 0.13, 0.034), (-0.11, 0.17, 0.14, 0.028), (0.02, 0.16, -0.06, 0.03),
             (-0.085, 0.02, 0.0, 0.05), (-0.04, -0.07, -0.12, 0.03), (-0.15, 0.07, 0.12, 0.036), (-0.13, -0.09, 0.09, 0.025),
             (0.085, -0.02, 0.0, 0.055), (0.04, 0.08, -0.12, 0.028), (0.15, 0.05, 0.13, 0.03), (0.13, -0.1, 0.1, 0.034),
             (0.0, 0.03, 0.25, 0.05), (-0.14, -0.05, 0.24, 0.035), (0.13, 0.08, 0.24, 0.03), (0.05, -0.12, 0.245, 0.026)]
    for (x, y, z, r) in spots:
        holes.append((Vector((x, y, z)), r))
        ellipsoid(hb, (x, y, z), (r, r, r), seg=16)
    cutter = new_obj("cutter", hb)
    bo = ob.modifiers.new("holes", "BOOLEAN")
    bo.operation = "DIFFERENCE"
    bo.object = cutter
    bo.solver = "EXACT"
    ob.modifiers.new("tri", "TRIANGULATE")
    bake(ob)
    bpy.data.objects.remove(cutter)
    sharpen(ob, 40.0)

    def pit(p, n):
        deep = 0.0
        for (c, r) in holes:
            d = (p - c).length
            if d < r * 1.08:
                deep = max(deep, 1.0)
        return (deep, 0.0, 0.0)
    paint(ob, pit)
    return give(ob, material("cheese", (0.96, 0.74, 0.22), 0.42))


def moon_cheese():
    """The Celestial Moon Cheese (radius 1): a cheese moon, craters with raised
    rims and a few deep bores the heat glows through."""
    random.seed(11)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1.0)
    ob = new_obj("moon", bm)
    me = ob.data
    craters = []
    tries = 0
    while len(craters) < 30 and tries < 4000:
        tries += 1
        c = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
        r = random.choice([0.34, 0.27, 0.22, 0.18, 0.15, 0.12, 0.1, 0.1])
        if all(c.angle(o) > (r + q) * 0.92 for (o, q, _) in craters):
            craters.append((c, r, random.uniform(0.34, 0.5)))
    deep = [0.0] * len(me.vertices)
    for v in me.vertices:
        d0 = v.co.normalized()
        off = 0.022 * noise.noise(d0 * 2.3) + 0.008 * noise.noise(d0 * 7.0)      # not a perfect ball
        k = 0.0
        for (c, r, depth) in craters:
            a = d0.angle(c)
            if a < r * 1.5:
                t = a / r
                if t < 1.0:
                    bowl = (1.0 - t * t) ** 0.75
                    off -= r * depth * bowl
                    k = max(k, smoothstep(0.0, 0.85, bowl))
                off += r * 0.07 * math.exp(-((t - 1.0) / 0.16) ** 2)             # the rim
        v.co = d0 * (1.0 + off)
        deep[v.index] = k
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in me.vertices:
        col.data[v.index].color = (deep[v.index], 0.0, 0.0, 1.0)
    return give(ob, material("mooncheese", (1.0, 0.72, 0.2), 0.4))


def crumb(i):
    random.seed(40 + i)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    ob = new_obj("crumb%d" % i, bm)
    sq = Vector((random.uniform(0.7, 1.2), random.uniform(0.7, 1.2), random.uniform(0.5, 0.8)))
    for v in ob.data.vertices:
        d = v.co.normalized()
        k = 1.0 + 0.32 * noise.noise(d * 1.9 + Vector((i * 3.1, 0, 0))) + 0.1 * noise.noise(d * 5.0)
        v.co = Vector((d.x * sq.x, d.y * sq.y, d.z * sq.z)) * k * 0.06
    ob.data.update()
    dc = ob.modifiers.new("dec", "DECIMATE")
    dc.ratio = 0.45
    ob.modifiers.new("tri", "TRIANGULATE")
    bake(ob)
    sharpen(ob, 50.0)
    return give(ob, material("cheese", (0.96, 0.74, 0.22), 0.42))


# --------------------------------------------------------------------------- gizmos and tools

WOOD = (0.8, 0.62, 0.4)
WOOD_DARK = (0.55, 0.38, 0.22)
BRASS = (0.83, 0.62, 0.25)


def tint(ob, fn):
    paint(ob, fn)
    return ob


def spring():
    """The Spring in its cell (x, z 0..1, y 0..1): a plywood square with a
    brass coil standing on it, ground flat at both ends."""
    out = []
    bm = bmesh.new()
    box(bm, (0.1, 0.0, 0.1), (0.9, 0.13, 0.9), bevel=0.012)
    base = new_obj("spring_base", bm)
    base.modifiers.new("tri", "TRIANGULATE")
    bake(base)
    sharpen(base)

    def ply(p, n):
        if abs(n.y) > 0.6:
            return WOOD
        band = int(p.y / 0.026) % 2                                      # the plies show on the cut edge
        return WOOD if band == 0 else WOOD_DARK
    out.append(give(tint(base, ply), material("wood", WOOD, 0.7)))
    bm = bmesh.new()
    pts = []
    turns, steps = 4.6, 30
    y0, y1, rad = 0.165, 0.955, 0.235
    total = int(turns * steps)
    for i in range(total + 1):
        t = i / total
        a = t * turns * math.tau
        # closed ends: the first and last three quarters of a turn lie flat
        e = 0.75 / turns
        rise = smoothstep(e * 0.4, 1.0 - e * 0.4, t)
        pts.append((0.5 + math.cos(a) * rad, y0 + (y1 - y0) * rise, 0.5 + math.sin(a) * rad))
    tube(bm, pts, 0.033, seg=10)
    coil = new_obj("spring_coil", bm)
    coil.modifiers.new("tri", "TRIANGULATE")
    bake(coil)
    for p in coil.data.polygons:
        p.use_smooth = True
    out.append(give(tint(coil, lambda p, n: BRASS), material("brass", BRASS, 0.28, 1.0)))
    return out


def pickaxe():
    """The digging pick for a first-person paw (origin = the grip, the handle
    runs up +y, the head's points lie along x): a worn wooden haft, a brass
    head with two curved points, a twine lashing under it."""
    out = []
    bm = bmesh.new()
    pts, rad = [], []
    for i in range(15):
        t = i / 14
        y = -0.1 + 0.5 * t
        pts.append((0.012 * math.sin(t * 2.6), y, 0.006 * math.sin(t * 4.0)))    # a hand-cut stick is never straight
        rad.append(0.016 + 0.004 * math.sin(t * 3.0) + (0.004 if t < 0.12 else 0.0))
    tube(bm, pts, rad, seg=9)
    haft = new_obj("pick_haft", bm)
    haft.modifiers.new("tri", "TRIANGULATE")
    bake(haft)
    for p in haft.data.polygons:
        p.use_smooth = True
    out.append(give(tint(haft, lambda p, n: (0.5 + 0.12 * noise.noise(p * 40.0), 0.34 + 0.08 * noise.noise(p * 40.0), 0.2)), material("wood_dark", WOOD_DARK, 0.75)))
    bm = bmesh.new()
    top = 0.385
    pts, rad = [], []
    for i in range(25):
        t = i / 24 * 2.0 - 1.0
        pts.append((t * 0.2, top - 0.06 * t * t, 0.0))                           # both points curve down
        rad.append(0.004 + 0.02 * (1.0 - abs(t) ** 1.6))
    tube(bm, pts, rad, seg=8)
    box(bm, (-0.03, top - 0.028, -0.028), (0.03, top + 0.028, 0.028), bevel=0.006)   # the eye the haft goes through
    head = new_obj("pick_head", bm)
    head.modifiers.new("tri", "TRIANGULATE")
    bake(head)
    sharpen(head, 45.0)
    out.append(give(tint(head, lambda p, n: BRASS), material("brass", BRASS, 0.28, 1.0)))
    bm = bmesh.new()
    pts = []
    for i in range(61):
        t = i / 60
        a = t * 5.0 * math.tau
        pts.append((0.011 + math.cos(a) * 0.021, 0.325 + 0.03 * t, math.sin(a) * 0.021))
    tube(bm, pts, 0.004, seg=5)
    lash = new_obj("pick_lash", bm)
    lash.modifiers.new("tri", "TRIANGULATE")
    bake(lash)
    for p in lash.data.polygons:
        p.use_smooth = True
    out.append(give(tint(lash, lambda p, n: (0.76, 0.66, 0.46)), material("twine", (0.76, 0.66, 0.46), 0.9)))
    return out


# --------------------------------------------------------------------------- export

def export(path, objects):
    for o in bpy.context.scene.objects:
        o.select_set(o in objects)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
        export_yup=True, export_normals=True, export_tangents=False, export_materials="EXPORT",
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
        export_animations=False, export_cameras=False, export_lights=False)
    tris = sum(len(o.data.polygons) for o in objects)
    print("wrote %s: %d objects, %d triangles, %d bytes" % (path, len(objects), tris, os.path.getsize(path)))
    for o in objects:
        print("   %-12s %5d verts %5d tris" % (o.name, len(o.data.vertices), len(o.data.polygons)))


def preview(path, groups):
    """Quick Cycles renders to check shapes without the game: `path` is a
    contact sheet of every group side by side, `path` + _rat a close look at
    the first group (the rat, put together)."""
    sc = bpy.context.scene
    x = 0.0
    for obs in groups:
        for o in obs:
            o.location = Vector((x, 0, 0)) + o.location
        x += 1.5
    for m in bpy.data.materials:
        b = m.node_tree.nodes["Principled BSDF"]
        at = m.node_tree.nodes.new("ShaderNodeAttribute")
        at.attribute_name = "Col"
        if m.name in ("wood", "wood_dark", "brass", "twine"):
            m.node_tree.links.new(at.outputs["Color"], b.inputs["Base Color"])
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 4.0
    sun.data.angle = 0.2
    sun.rotation_euler = (math.radians(55), 0, math.radians(35))
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.52, 0.56, 1)
    sc.world = world
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=20.0)
    give(new_obj("floor", bm), material("floor", (0.25, 0.4, 0.38), 0.8))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 32
    sc.cycles.use_denoising = False

    def shoot(file, mid, offset, width, res):
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = width
        cam.location = mid + offset
        cam.rotation_euler = (mid - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = file
        bpy.ops.render.render(write_still=True)

    shoot(path, Vector((x * 0.5 - 0.75, 0, 0.4)), Vector((2.0, -6.0, 3.0)), x + 0.2, (1800, 620))
    root = os.path.splitext(path)[0]
    shoot(root + "_rat.png", Vector((0, 0.0, 0.22)), Vector((2.6, -3.4, 1.3)), 1.35, (1200, 800))
    shoot(root + "_rat_side.png", Vector((0, 0.0, 0.22)), Vector((-5.0, 0.0, 0.3)), 1.35, (1200, 700))
    shoot(root + "_hand.png", Vector((1.5, 0.3, 0.5)), Vector((1.2, 2.2, 3.0)), 1.6, (1000, 800))
    shoot(root + "_hand_under.png", Vector((1.5, 0.3, 0.5)), Vector((-1.0, 2.0, -2.6)), 1.6, (1000, 800))


def main():
    os.makedirs(OUT, exist_ok=True)
    reset()
    rat = [rat_body(), rat_leg(True), rat_leg(False)] + rat_foot(True) + rat_foot(False) + [rat_ear(), rat_nose(), rat_eyes(), rat_tail()] + rat_hand()
    export(os.path.join(OUT, "rat.glb"), rat)
    props = [cheese_wedge(), moon_cheese()] + [crumb(i) for i in range(3)] + spring() + pickaxe()
    export(os.path.join(OUT, "props.glb"), props)
    if PREVIEW:
        by = {o.name: o for o in rat + props}
        # the rat put together the way RatBody does it (the other side mirrored)
        extra = []
        for name, at in (("leg_f", FRONT_HIP), ("foot_f", FRONT_HIP), ("foot_f_nails", FRONT_HIP), ("leg_b", BACK_HIP), ("foot_b", BACK_HIP),
                ("foot_b_nails", BACK_HIP), ("ear", EAR_AT)):
            by[name].location = gd(*at)
            if name == "ear":
                by[name].rotation_euler = (EAR_TILT[0], EAR_TILT[2], -EAR_TILT[1])
            twin = by[name].copy()
            twin.location = gd(-at[0], at[1], at[2])
            twin.scale = (-1, 1, 1)
            if name == "ear":
                twin.rotation_euler = (EAR_TILT[0], -EAR_TILT[2], EAR_TILT[1])
            bpy.context.scene.collection.objects.link(twin)
            extra.append(twin)
        by["cheese"].location = gd(0, 0.17, 0)
        by["moon"].scale = (0.5, 0.5, 0.5)
        by["moon"].location = gd(0, 0.5, 0)
        for i in range(3):
            by["crumb%d" % i].location = gd(-0.2 + 0.2 * i, 0.04, -0.4)
        for n in ("spring_base", "spring_coil"):
            by[n].location = gd(-0.5, 0, -0.5)
        for n in ("pick_haft", "pick_head", "pick_lash"):
            by[n].location = gd(0, 0.1, 0)
        hands = [by["hand"], by["hand_claws"], by["forearm"]]
        for o in hands:
            o.scale = (3, 3, 3)
            o.location = gd(0, 0.5, 0)
        preview(PREVIEW, [[o for o in rat if o not in hands] + extra, hands, [by["cheese"]] + [by["crumb%d" % i] for i in range(3)], [by["moon"]],
            [by["spring_base"], by["spring_coil"]], [by["pick_haft"], by["pick_head"], by["pick_lash"]]])

main()
