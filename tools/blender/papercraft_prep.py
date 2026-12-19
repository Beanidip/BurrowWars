"""One-click papercraft asset prep for Burrow Wars (Blender 3.6+ / 4.x).

Run it on the selected mesh objects, any of three ways:

  - Blender's Scripting tab: open this file, press Run Script. It adds
    Object > Papercraft Prep (also F3 > "Papercraft Prep").
  - From a shell, on a .blend, exporting to a folder:
        blender my_prop.blend --background --python tools/blender/papercraft_prep.py -- --all --export out/
  - Through a Blender MCP bridge: exec this file, then call
        papercraft_prep(bpy.context.selected_objects)

What it does to each mesh, in this order:

  1. Backup. An untouched copy goes into the hidden collection
     "papercraft_backup" before anything is changed.
  2. Scale applied, pivot moved to the middle of the base (so it sits on a
     block's floor at 0, 0, 0 in Godot).
  3. Cardboard edge bevel: every edge sharper than `sharp_angle` gets a thin
     one-segment bevel (`bevel_width`, 1.5% of a block by default), applied.
     That is the cut-card edge the light catches.
  4. Flat shading, so round things fold into facets like scored card.
  5. Corrugated edge mask in a vertex colour layer named "Col": red = 1 on
     the bevelled cut edges and open borders, 0 on the faces, green = a
     per-island random value (so a shader can vary the paper stock). The
     Shader Zoo's corrugated look and PaperKit read vertex colour.
  6. Triangle budget check against docs/ART_SPEC.md-sized props: a warning,
     never an automatic decimate (that is an artistic call).
  7. Optional export: one .glb per object, +Y up, vertex colours kept,
     no materials (the game's shaders supply the look).

Nothing here is run by the game or by tools/check.sh.
"""
import random
import sys

import bpy
import bmesh
from mathutils import Vector

BACKUP_COLLECTION = "papercraft_backup"
COLOR_LAYER = "Col"
DEFAULTS = {
    "bevel_width": 0.015,     # blocks (1 Blender unit = 1 block)
    "sharp_angle": 0.6,       # radians (about 35 degrees): edges sharper than this are cut edges
    "tri_budget": 1200,       # warn above this many triangles
}


def _backup(obj):
    """Keep an untouched copy in a hidden collection."""
    coll = bpy.data.collections.get(BACKUP_COLLECTION)
    if coll is None:
        coll = bpy.data.collections.new(BACKUP_COLLECTION)
        bpy.context.scene.collection.children.link(coll)
        coll.hide_viewport = True
        coll.hide_render = True
    copy = obj.copy()
    copy.data = obj.data.copy()
    copy.name = obj.name + "_backup"
    coll.objects.link(copy)
    return copy


def _apply_scale_and_pivot(obj):
    """Bake the object's scale into the mesh and put the pivot at the base centre."""
    mesh = obj.data
    scale = obj.scale.copy()
    for v in mesh.vertices:
        v.co = Vector((v.co.x * scale.x, v.co.y * scale.y, v.co.z * scale.z))
    obj.scale = (1.0, 1.0, 1.0)
    if not mesh.vertices:
        return
    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    zs = [v.co.z for v in mesh.vertices]
    base = Vector(((min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5, min(zs)))
    for v in mesh.vertices:
        v.co -= base
    obj.location += obj.matrix_world.to_3x3() @ base
    mesh.update()


def _bevel_and_mask(obj, bevel_width, sharp_angle):
    """Bevel the cut edges and paint the corrugated edge mask. Returns the triangle count."""
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.edges.ensure_lookup_table()
    cut = [e for e in bm.edges
           if e.is_boundary or (len(e.link_faces) == 2 and e.calc_face_angle(0.0) > sharp_angle)]
    cut_faces = set()
    if cut and bevel_width > 0.0:
        before = set(bm.faces)
        bmesh.ops.bevel(bm, geom=cut, offset=bevel_width, offset_type="OFFSET",
                        segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
        cut_faces = set(bm.faces) - before          # the new strips are the cut edges
    bm.faces.ensure_lookup_table()
    for f in bm.faces:
        f.smooth = False
    layer = bm.loops.layers.color.get(COLOR_LAYER) or bm.loops.layers.color.new(COLOR_LAYER)
    # one random stock value per connected island
    island_of = {}
    for start in bm.faces:
        if start in island_of:
            continue
        value = random.random()
        stack = [start]
        while stack:
            f = stack.pop()
            if f in island_of:
                continue
            island_of[f] = value
            for e in f.edges:
                stack.extend(n for n in e.link_faces if n not in island_of)
    for f in bm.faces:
        on_cut = 1.0 if f in cut_faces else 0.0
        for loop in f.loops:
            border = 1.0 if any(e.is_boundary for e in loop.vert.link_edges) else 0.0
            loop[layer] = (max(on_cut, border), island_of[f], 0.0, 1.0)
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    return tris


def papercraft_prep(objects, bevel_width=DEFAULTS["bevel_width"], sharp_angle=DEFAULTS["sharp_angle"],
                    tri_budget=DEFAULTS["tri_budget"], export_dir=""):
    """Prep every mesh in `objects`. Returns a list of (name, triangles, over_budget)."""
    report = []
    if bpy.context.object is not None and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for obj in [o for o in objects if o.type == "MESH"]:
        _backup(obj)
        if obj.data.users > 1:
            obj.data = obj.data.copy()      # (never edit a mesh another object shares)
        _apply_scale_and_pivot(obj)
        tris = _bevel_and_mask(obj, bevel_width, sharp_angle)
        over = tris > tri_budget
        report.append((obj.name, tris, over))
        print("papercraft_prep: %s  %d triangles%s" % (
            obj.name, tris, "  OVER the %d budget: retopologise or decimate by hand" % tri_budget if over else ""))
        if export_dir:
            _export(obj, export_dir)
    return report


def _export(obj, export_dir):
    """One .glb per object: +Y up, vertex colours, no materials."""
    import os
    os.makedirs(export_dir, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    kwargs = dict(filepath=os.path.join(export_dir, obj.name + ".glb"), export_format="GLB",
                  use_selection=True, export_yup=True, export_apply=True, export_materials="NONE")
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kwargs)   # Blender 4.2+
    except TypeError:
        bpy.ops.export_scene.gltf(export_colors=True, **kwargs)             # Blender 3.6 - 4.1


class OBJECT_OT_papercraft_prep(bpy.types.Operator):
    """Bevel the cut edges, paint the corrugated edge mask and set the pivot of the selected meshes"""
    bl_idname = "object.papercraft_prep"
    bl_label = "Papercraft Prep"
    bl_options = {"REGISTER", "UNDO"}

    bevel_width: bpy.props.FloatProperty(name="Edge bevel", default=DEFAULTS["bevel_width"], min=0.0, max=0.2)
    sharp_angle: bpy.props.FloatProperty(name="Cut-edge angle", default=DEFAULTS["sharp_angle"], min=0.0, max=3.14159, subtype="ANGLE")
    tri_budget: bpy.props.IntProperty(name="Triangle budget", default=DEFAULTS["tri_budget"], min=1)
    export_dir: bpy.props.StringProperty(name="Export folder (.glb)", default="", subtype="DIR_PATH")

    def execute(self, context):
        report = papercraft_prep(context.selected_objects, self.bevel_width, self.sharp_angle, self.tri_budget,
                                 bpy.path.abspath(self.export_dir) if self.export_dir else "")
        if not report:
            self.report({"WARNING"}, "Select at least one mesh")
            return {"CANCELLED"}
        over = [name for name, _tris, is_over in report if is_over]
        self.report({"WARNING"} if over else {"INFO"},
                    "Prepped %d mesh(es)%s" % (len(report), "; over budget: " + ", ".join(over) if over else ""))
        return {"FINISHED"}


def _menu(self, _context):
    self.layout.operator(OBJECT_OT_papercraft_prep.bl_idname)


def register():
    bpy.utils.register_class(OBJECT_OT_papercraft_prep)
    bpy.types.VIEW3D_MT_object.append(_menu)


def unregister():
    bpy.types.VIEW3D_MT_object.remove(_menu)
    bpy.utils.unregister_class(OBJECT_OT_papercraft_prep)


def _from_shell(argv):
    """blender file.blend --background --python papercraft_prep.py -- [--all] [--export DIR]"""
    export_dir = argv[argv.index("--export") + 1] if "--export" in argv and argv.index("--export") + 1 < len(argv) else ""
    objects = bpy.context.scene.objects if "--all" in argv else bpy.context.selected_objects
    papercraft_prep(list(objects), export_dir=export_dir)


if __name__ == "__main__":
    if bpy.app.background and "--" in sys.argv:
        _from_shell(sys.argv[sys.argv.index("--") + 1:])
    else:
        register()
