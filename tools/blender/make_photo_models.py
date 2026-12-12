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
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hand_ref as H   # noqa: E402  (the first-person hand's landmarks, read off the reference photo)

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

HAND_POSES = {
    # How far each finger bends at its knuckle and its two joints (radians; flat
    # on a table = 0), and how far it swings sideways at the knuckle (+ = toward
    # the thumb's side). The held poses were solved against the tools
    # themselves: each joint closes until its bone touches the handle.
    "open": {"index": (0.16, 0.3, 0.2, 0.0), "middle": (0.2, 0.34, 0.22, 0.0), "ring": (0.22, 0.36, 0.24, 0.0), "pinky": (0.26, 0.4, 0.26, 0.0), "thumb": (0.1, 0.18, 0.12, 0.0)},
    # a fist round the pick's haft: the fingers wrap it, the thumb lies along it
    "grip": {"index": (0.78, 1.27, 1.3, 0.0), "middle": (1.22, 1.55, 0.95, 0.0), "ring": (1.05, 1.37, 0.87, 0.0), "pinky": (0.74, 0.96, 0.61, 0.0), "thumb": (0.18, 0.11, 0.07, -0.3)},
    # the same fist round the wrench's flat bar
    "gripw": {"index": (1.02, 1.33, 1.31, 0.0), "middle": (1.45, 1.55, 0.95, 0.0), "ring": (1.06, 1.38, 0.85, 0.0), "pinky": (0.78, 1.01, 0.66, 0.0), "thumb": (0.1, 0.06, 0.1, -0.3)},
    # the lighter: it lies along the index finger (its lid flips back over that
    # finger), the middle finger wraps its far edge, the ring and little finger
    # curl under its base, the thumb's pad rests on the flint wheel
    "hold": {"index": (0.09, 0.2, 0.15, 0.0), "middle": (0.16, 1.51, 1.3, 0.0), "ring": (0.5, 1.4, 1.1, 0.3), "pinky": (0.55, 1.3, 1.0, 0.3), "thumb": (0.33, 0.05, 0.05, -0.04)},
    # ...and the thumb lifted off the wheel, about to strike it
    "cock": {"index": (0.09, 0.2, 0.15, 0.0), "middle": (0.16, 1.51, 1.3, 0.0), "ring": (0.5, 1.4, 1.1, 0.3), "pinky": (0.55, 1.3, 1.0, 0.3), "thumb": (0.12, 0.0, 0.0, 0.22)},
}
# The hand's shape keys, in order: three steps on the way from the open hand to
# each held pose (a finger swings round its joints; a straight blend from open
# to shut would shrink it on the way), then the pose itself.
HAND_KEYS = [("g1", "grip", 0.25), ("g2", "grip", 0.5), ("g3", "grip", 0.75), ("grip", "grip", 1.0), ("gripw", "gripw", 1.0),
             ("h1", "hold", 0.25), ("h2", "hold", 0.5), ("h3", "hold", 0.75), ("hold", "hold", 1.0), ("cock", "cock", 1.0)]


def _finger(name):
    pts, r0, r1 = H.FINGERS[name]
    return [Vector((x, 0.0, z)) for (x, z) in (H.to_model(q) for q in pts)], r0 * H.SCALE, r1 * H.SCALE


def curled(flat, pose):
    """Bend a flat hand's fingers at their joints. `flat`: the flat hand's
    vertex positions (Blender's axes); pose: finger -> (knuckle, joint, joint,
    sideways swing). Every vertex follows the finger it lies along; the palm
    stays. Returns the bent positions."""
    fingers = []
    for name in H.ORDER:
        m, r0, _r1 = _finger(name)
        seg = [m[i + 1] - m[i] for i in range(4)]
        ln = [q.length for q in seg]
        fingers.append((name, m, seg, ln, [0.0, ln[0], ln[0] + ln[1], ln[0] + ln[1] + ln[2]], r0))
    up = Vector((0, 1, 0))
    out = []
    for co in flat:
        p = Vector((co.x, co.z, -co.y))
        q = Vector((p.x, 0.0, p.z))
        best = None
        for (name, m, seg, ln, cum, r0) in fingers:
            for i in range(4):
                k = (q - m[i]).dot(seg[i]) / (ln[i] * ln[i])
                k = min(max(k, -1.0 if i == 0 else 0.0), 1.0 if i < 3 else 2.5)
                d = (q - (m[i] + seg[i] * k)).length
                if best is None or d < best[0]:
                    best = (d, name, cum[i] + k * ln[i], m, seg, cum, r0)
        d, name, t, m, seg, cum, r0 = best
        if d <= r0 * 1.7:
            ease = r0 * 0.9
            ang = pose[name]
            for j in (2, 1, 0):
                w = smoothstep(cum[j] - ease, cum[j] + ease, t)
                if w > 0.0:
                    p = m[j] + Matrix.Rotation(ang[j] * w, 3, up.cross(seg[j].normalized())) @ (p - m[j])
            if len(ang) > 3 and ang[3] != 0.0:
                w = smoothstep(-ease, ease, t)
                if w > 0.0:
                    p = m[0] + Matrix.Rotation(ang[3] * w, 3, up) @ (p - m[0])
        out.append(Vector((p.x, -p.z, p.y)))
    return out


def blend_pose(a, b, k):
    return {n: tuple(a[n][i] + (b[n][i] - a[n][i]) * k for i in range(4)) for n in a}


def hand_uv(ob, palm_too=True):
    """Wrap the photograph round the flat hand: looked at from above, every
    point takes the photo's pixel over it (hand_ref.to_uv); faces that look
    down take the palm half of the atlas instead. The two halves meet on the
    side walls, at the hand's outline, where the texture makes them the same
    colour (tools/make_photo_hand_tex.py): so a steep face on the underside
    counts as palm too, or it would wear the photo's fur stretched thin."""
    me = ob.data
    uv = me.uv_layers.new(name="UVMap")
    tree = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    for poly in me.polygons:
        # which side of the hand is this face on? Look straight up and down
        # from it: with the hand above and nothing below, it is underneath,
        # whichever way it happens to tilt (a hollow between two pads)
        start = poly.center + poly.normal * 0.0002
        above = tree.ray_cast(start, Vector((0, 0, 1)))[0] is not None
        below = tree.ray_cast(start, Vector((0, 0, -1)))[0] is not None
        if above != below:
            palm = palm_too and above
        else:
            palm = palm_too and (poly.normal.z < -0.3 or (poly.normal.z < 0.0 and poly.center.z < -0.002))
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            u, w = H.to_uv(co.x, -co.y, palm)
            uv.data[li].uv = (u, 1.0 - w)


def clone(ob, name):
    c = ob.copy()
    c.data = ob.data.copy()
    c.name = name
    c.data.name = name
    bpy.context.scene.collection.objects.link(c)
    return c


def rat_hand():
    """The player's own right hand, built over the reference photograph
    (hand_ref.py: the same landmarks cut the texture, so the photo wraps it).
    The paw's space: x across, y up, the fingers reach forward along -z, the
    wrist at z = hand_ref.WRIST_Z; the left hand is this one mirrored.
    Sculpted flat like the photo and given its UVs there; the nails are part
    of the same mesh (its second material). `hand` rests open; its shape keys
    (HAND_KEYS) close it round the pick, the wrench and the lighter, so the
    game moves the fingers by blending them. `forearm` carries on up the arm
    under shell fur."""
    bm = bmesh.new()
    wx, wz = H.to_model(H.WRIST[0])
    wr = H.WRIST[1] * H.SCALE
    for name in H.ORDER:
        m, r0, r1 = _finger(name)
        for i in range(3):
            ra = r0 + (r1 - r0) * i / 3.0
            rb = r0 + (r1 - r0) * (i + 1) / 3.0
            capsule(bm, m[i], m[i + 1], ra * 0.95, rb * 0.95, seg=12, rings=6)
            if i > 0:
                ellipsoid(bm, m[i] + Vector((0, ra * 0.14, 0)), (ra * 1.03, ra * 0.98, ra * 1.06), seg=12)   # a knuckle
        back = (m[2] - m[3]).normalized()
        ellipsoid(bm, m[3] + back * r1 * 0.5 + Vector((0, -r1 * 0.32, 0)), (r1 * 0.97, r1 * 0.8, r1 * 1.25), seg=12)   # the fingertip's pad
        to = Vector(((m[0].x + 2.0 * wx) / 3.0, -0.003, (m[0].z + 2.0 * wz) / 3.0))
        capsule(bm, m[0] + Vector((0, 0.002, 0)), to, r0 * 1.08, wr * 0.55, seg=12, rings=6)                  # its bone back to the wrist
        ellipsoid(bm, m[0] + Vector((0, 0.004, 0)), (r0 * 1.15, r0 * 1.0, r0 * 1.22), seg=12)                # the big knuckle
        if name != "thumb":
            ellipsoid(bm, m[0] + Vector((0, -r0 * 1.0, 0.006)), (r0 * 1.0, r0 * 0.62, r0 * 1.15), seg=10)     # the pad under it
    for (c, r) in H.PALM:
        x, z = H.to_model(c)
        ellipsoid(bm, (x, -0.003, z), (r * H.SCALE * 0.97, 0.017, r * H.SCALE * 0.97))
    ax, az = H.to_model(H.ARM[1][0])
    arm = (Vector((ax, 0.0, az)) - Vector((wx, 0.0, wz))).normalized()      # which way the arm leaves the wrist
    a0 = Vector((wx, -0.004, wz))
    capsule(bm, a0, a0 + arm * 0.075 + Vector((0, -0.01, 0)), wr * 0.95, wr * 1.04, seg=16, rings=6)
    for (x, z) in ((wx - 0.018, wz - 0.012), (wx + 0.02, wz - 0.014)):
        ellipsoid(bm, (x, -0.02, z), (0.017, 0.011, 0.02), seg=10)                                        # the heel pads
    hand = fuse(new_obj("hand", bm), 0.0019, smooth=4, target=5600, factor=0.5)
    for v in hand.data.vertices:                 # (a hand is flatter than it is wide; the fingers stay round)
        z = -v.co.y
        v.co.z *= 1.0 - 0.3 * smoothstep(-0.075, -0.035, z)
    hand.data.update()
    pads = [Vector((m.x, 0.0, m.z)) for m in (_finger(n)[0][3] for n in H.ORDER)] + [_finger(n)[0][0] + Vector((0, 0, 0.006)) for n in H.ORDER[:4]]
    pads += [Vector((wx - 0.018, 0.0, wz - 0.012)), Vector((wx + 0.02, 0.0, wz - 0.014))]

    def skin(p, n):
        if n.y > -0.3:
            return (1.0, 1.0, 1.0)
        near = min((Vector((p.x, 0.0, p.z)) - q).length for q in pads)
        k = 1.0 - smoothstep(0.004, 0.012, near)
        return (1.0, 1.0 - 0.16 * k, 1.0 - 0.14 * k)      # (the pads: a deeper pink)

    paint(hand, skin)
    hand_uv(hand)
    give(hand, material("skin", (0.82, 0.6, 0.57), 0.5))
    nb = bmesh.new()
    for (name, bed, tip, half) in H.nails():
        m, r0, r1 = _finger(name)
        b = H.to_model(bed)
        t = H.to_model(tip)
        n0 = len(nb.verts)
        y0 = r1 * 0.5
        capsule(nb, (b[0], y0, b[1]), (t[0], y0, t[1]), half * H.SCALE, half * H.SCALE * 0.42, seg=10, rings=6)
        for v in list(nb.verts)[n0:]:            # (a nail is a curved plate, not a rod)
            v.co.z = y0 + (v.co.z - y0) * 0.5
    nails = new_obj("hand_claws", nb)
    nails.modifiers.new("tri", "TRIANGULATE")
    bake(nails)
    for poly in nails.data.polygons:
        poly.use_smooth = True
    paint(nails, lambda p, n: (1.0, 1.0, 1.0))
    hand_uv(nails, False)
    give(nails, material("claw", (0.9, 0.86, 0.78), 0.35))
    fm = bmesh.new()
    # a touch wider than the hand's own wrist, and leaving it the same way
    # before it turns for the elbow: the hand's stub of an arm stays inside
    # the coat, which covers the join
    turn = a0 + arm * 0.1 + Vector((0, -0.013, 0))
    capsule(fm, a0 + arm * 0.004, turn, wr * 1.1, wr * 1.2, seg=16, rings=6)
    capsule(fm, turn, Vector((wx + arm.x * 0.3, -0.07, wz + 0.4)), wr * 1.2, 0.054, seg=16, rings=10)
    forearm = fuse(new_obj("forearm", fm), 0.006, smooth=8, target=640)
    paint(forearm, lambda p, n: (0.22 + 0.68 * smoothstep(wz + 0.01, wz + 0.2, p.z), 0.0, 0.0))
    give(forearm, material("fur", (0.6, 0.52, 0.45), 0.8))
    # one mesh: the skin, then the nails as its second material
    with bpy.context.temp_override(active_object=hand, object=hand, selected_objects=[hand, nails], selected_editable_objects=[hand, nails]):
        bpy.ops.object.join()
    me = hand.data
    assert len(me.materials) == 2 and me.uv_layers.get("UVMap") and me.color_attributes.get("Col"), "the nails did not join the hand cleanly"
    for poly in me.polygons:
        poly.use_smooth = True
    flat = [v.co.copy() for v in me.vertices]
    for v, co in zip(me.vertices, curled(flat, HAND_POSES["open"])):
        v.co = co
    me.update()
    hand.shape_key_add(name="Basis")
    for (key, pose, k) in HAND_KEYS:
        sk = hand.shape_key_add(name=key)
        for i, co in enumerate(curled(flat, blend_pose(HAND_POSES["open"], HAND_POSES[pose], k))):
            sk.data[i].co = co
    return [hand, forearm]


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


OLD_BRASS = (0.7, 0.54, 0.25)
STEEL = (0.66, 0.66, 0.64)


def wrench():
    """An adjustable wrench in old cast brass (origin = the grip, the handle
    runs up +y, the broad face looks along z): a flanged handle with a hanging
    ring, a head with a fixed hooked jaw, a sliding jaw and its worm screw."""
    bm = bmesh.new()
    t = 0.0062
    box(bm, (-0.012, -0.105, -t * 0.55), (0.012, 0.125, t * 0.55), bevel=0.002)                               # the web
    for sx in (-1.0, 1.0):                                                                                   # its two flanges, wider at the head
        tube(bm, [(sx * (0.012 + 0.005 * k), -0.105 + 0.235 * k, 0.0) for k in (0.0, 0.25, 0.5, 0.75, 1.0)], t, seg=8)
    tube(bm, [(0.019 * math.cos(i / 20 * math.tau), -0.123 + 0.019 * math.sin(i / 20 * math.tau), 0.0) for i in range(21)], t * 1.05, seg=8)   # the ring
    box(bm, (-0.03, 0.116, -t), (0.036, 0.134, t), bevel=0.003)                                              # the head: under the worm
    box(bm, (-0.03, 0.116, -t), (-0.018, 0.178, t), bevel=0.003)                                             # its left post
    box(bm, (0.013, 0.116, -t * 1.12), (0.037, 0.25, t * 1.12), bevel=0.004)                                 # the fixed jaw's spine
    box(bm, (-0.03, 0.166, -t), (0.036, 0.18, t), bevel=0.003)                                               # the slide the jaw rides on
    tube(bm, [(0.027, 0.238, 0.0), (0.023, 0.262, 0.0), (0.009, 0.276, 0.0), (-0.004, 0.273, 0.0)], [0.0115, 0.0105, 0.0085, 0.0058], seg=8)   # the hook
    box(bm, (-0.03, 0.178, -t * 0.9), (-0.008, 0.236, t * 0.9), bevel=0.003)                                 # the sliding jaw
    tube(bm, [(-0.029, 0.192, 0.0), (-0.04, 0.192, 0.0)], 0.0042, seg=8)                                      # its pin
    tube(bm, [(-0.002, 0.136 + 0.003 * i, 0.0) for i in range(11)], [0.0108 if i % 2 == 0 else 0.0074 for i in range(11)], seg=12)   # the worm
    ob = fuse(new_obj("wrench", bm), 0.0015, smooth=2, target=5200, factor=0.4)

    def patina(p, n):
        k = 0.5 + 0.5 * noise.noise(p * 70.0)
        worn = smoothstep(0.35, 0.8, k) * 0.5 + 0.5 * abs(n.z)       # the faces polish, the pits and edges stay dark
        return tuple(OLD_BRASS[i] * (0.55 + 0.5 * worn) * (1.0, 0.98, 0.9)[i] for i in range(3))

    return give(tint(ob, patina), material("brass_old", OLD_BRASS, 0.42, 1.0))


LIGHTER_W = 0.0265      # half the lighter's width
LIGHTER_D = 0.009       # half its depth
LIGHTER_HINGE = (-LIGHTER_W, 0.021, 0.0)
LIGHTER_WICK = (-0.003, 0.05, 0.0)


def lighter():
    """A flip-top lighter in brushed steel (origin = the middle of the grip, y
    up, x across, the front looks along z): `lighter_body` the case,
    `lighter_insert` the chimney with its holes, the flint wheel and the wick,
    `lighter_lid` the cap (its origin is the hinge: turn it about z to open)."""
    w, d = LIGHTER_W, LIGHTER_D
    out = []
    bm = bmesh.new()
    box(bm, (-w, -0.038, -d), (w, 0.02, d), bevel=0.0035)
    body = new_obj("lighter_body", bm)
    bm = bmesh.new()
    box(bm, (-w + 0.002, 0.012, -d + 0.0015), (w - 0.002, 0.0215, d - 0.0015), bevel=0.001)               # the insert, just proud of the case
    box(bm, (-0.017, 0.02, -0.0062), (0.009, 0.045, 0.0062), bevel=0.0025)                                 # the chimney
    for (x, y) in ((-0.012, 0.027), (-0.004, 0.027), (0.004, 0.027), (-0.008, 0.034), (0.0, 0.034), (-0.012, 0.041), (-0.004, 0.041), (0.004, 0.041)):
        for sz in (-1.0, 1.0):
            tube(bm, [(x, y, sz * 0.006), (x, y, sz * 0.00648)], 0.002, seg=8)                               # its holes
    box(bm, (0.0105, 0.02, -0.0058), (0.021, 0.031, 0.0058), bevel=0.001)                                  # the wheel's bracket
    tube(bm, [(0.0165, 0.035, -0.005), (0.0165, 0.035, 0.005)], 0.0068, seg=16)                             # the flint wheel
    tube(bm, [(0.0165, 0.035, -0.0056), (0.0165, 0.035, 0.0056)], 0.0025, seg=8)                            # its rivet
    tube(bm, [(LIGHTER_WICK[0], 0.04, 0.0), LIGHTER_WICK], 0.0022, seg=6)                                   # the wick
    insert = new_obj("lighter_insert", bm)
    bm = bmesh.new()
    box(bm, (0.0, 0.0, -d), (2.0 * w, 0.03, d), bevel=0.0035)
    tube(bm, [(-0.0012, 0.0, -0.0045), (-0.0012, 0.0, 0.0045)], 0.003, seg=8)                               # the hinge's barrel
    lid = new_obj("lighter_lid", bm)

    def steel(p, n):
        return STEEL

    def works(p, n):
        if abs(p.z) > 0.00625 and p.y > 0.022 and p.x < 0.01:
            return (0.03, 0.03, 0.03)                 # a hole
        if p.y > 0.0455:
            return (0.72, 0.62, 0.42)                 # the wick
        if p.x > 0.0095 and p.y > 0.0275:
            return (0.3, 0.3, 0.3)                    # the wheel: dark knurled steel
        return (0.74, 0.74, 0.72)

    for ob, fn in ((body, steel), (insert, works), (lid, steel)):
        ob.modifiers.new("tri", "TRIANGULATE")
        bake(ob)
        sharpen(ob, 50.0)
        out.append(give(tint(ob, fn), material("steel", STEEL, 0.38, 1.0)))
    return out


# --------------------------------------------------------------------------- export

def export(path, objects):
    for o in objects:                       # (the exporter drops shape keys if it applies modifiers itself)
        if len(o.modifiers) > 0:
            assert o.data.shape_keys is None, o.name
            bake(o)
    for o in bpy.context.scene.objects:
        o.select_set(o in objects)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=False,
        export_morph=True, export_morph_normal=True, export_morph_tangent=True,   # (the hand wears a normal map: its tangents must bend with its fingers)
        export_yup=True, export_normals=True, export_tangents=True, export_materials="EXPORT",
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
        export_animations=False, export_cameras=False, export_lights=False)
    tris = sum(len(o.data.polygons) for o in objects)
    print("wrote %s: %d objects, %d triangles, %d bytes" % (path, len(objects), tris, os.path.getsize(path)))
    for o in objects:
        keys = len(o.data.shape_keys.key_blocks) - 1 if o.data.shape_keys else 0
        print("   %-12s %5d verts %5d tris%s" % (o.name, len(o.data.vertices), len(o.data.polygons), "  %d shape keys" % keys if keys else ""))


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
        if m.name in ("wood", "wood_dark", "brass", "twine", "brass_old", "steel"):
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
    for i, pose in enumerate(("open", "grip", "hold")):       # each hand pose: from above and behind, from the thumb's side, from below
        mid = Vector((1.5 * (i + 1) - 0.03, 0.2, 0.47))
        shoot("%s_hand_%s_top.png" % (root, pose), mid, Vector((0.0, -1.6, 3.0)), 0.85, (560, 560))
        shoot("%s_hand_%s_side.png" % (root, pose), mid, Vector((-3.0, 0.6, 0.5)), 0.85, (560, 560))
        shoot("%s_hand_%s_under.png" % (root, pose), mid, Vector((0.3, 1.2, -3.0)), 0.85, (560, 560))
    shoot(root + "_tools.png", Vector((12.75, 0.0, 0.75)), Vector((1.0, -5.0, 1.2)), 3.2, (1600, 900))


def main():
    os.makedirs(OUT, exist_ok=True)
    reset()
    rat = [rat_body(), rat_leg(True), rat_leg(False)] + rat_foot(True) + rat_foot(False) + [rat_ear(), rat_nose(), rat_eyes(), rat_tail()] + rat_hand()
    export(os.path.join(OUT, "rat.glb"), rat)
    props = [cheese_wedge(), moon_cheese()] + [crumb(i) for i in range(3)] + spring() + pickaxe() + [wrench()] + lighter()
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
        # the hand in its three poses, wearing the photograph (the exported file carries no texture: the game adds it)
        tex = bpy.data.materials.new("skin_photo")
        tex.use_nodes = True
        img = tex.node_tree.nodes.new("ShaderNodeTexImage")
        img.image = bpy.data.images.load(os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "photo", "hand", "rat_hand_albedo.png")))
        tex.node_tree.links.new(img.outputs["Color"], tex.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
        tex.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.5
        poses = []
        by["hand"].data.materials[0] = tex
        by["hand"].data.materials[1] = tex
        for pose in ("open", "grip", "hold"):
            h2 = by["hand"] if pose == "open" else clone(by["hand"], "hand_" + pose)
            arm = by["forearm"] if pose == "open" else clone(by["forearm"], "forearm_" + pose)
            if pose != "open":
                h2.data.shape_keys.key_blocks[pose].value = 1.0
            group = [h2, arm]
            for o in group:
                o.scale = (3, 3, 3)
                o.location = gd(0, 0.5, 0)
            poses.append(group)
        by["wrench"].scale = (3, 3, 3)
        by["wrench"].location = gd(0, 0.5, 0)
        for n in ("lighter_body", "lighter_insert", "lighter_lid"):
            by[n].scale = (5, 5, 5)
            by[n].location = gd(0, 0.5, 0)
        by["lighter_lid"].location = gd(LIGHTER_HINGE[0] * 5, 0.5 + LIGHTER_HINGE[1] * 5, 0)
        by["lighter_lid"].rotation_euler = (0, -2.2, 0)      # (flipped open)
        hands = [o for g in poses for o in g]
        tools = [by["wrench"], by["lighter_body"], by["lighter_insert"], by["lighter_lid"]]
        preview(PREVIEW, [[o for o in rat if o not in hands] + extra] + poses + [[by["cheese"]] + [by["crumb%d" % i] for i in range(3)], [by["moon"]],
            [by["spring_base"], by["spring_coil"]], [by["pick_haft"], by["pick_head"], by["pick_lash"]], [by["wrench"]],
            [by["lighter_body"], by["lighter_insert"], by["lighter_lid"]]])

main()
