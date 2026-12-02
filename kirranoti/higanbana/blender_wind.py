# Stem-then-petal bloom loop of OsianOHM's
# "Spider Lily (Lycoris Radiata)" (CC-BY-4.0) for kirranoti.
# Color matches the Sketchfab posted render (deep crimson, soft glow),
# not the unprocessed albedo.
#   blender -b -P blender_wind.py
#   HIGANBANA_ONE=1 blender -b -P blender_wind.py
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
GLB = os.path.join(ROOT, "higanbana.glb")
OUT = os.path.join(HERE, "frames")
os.makedirs(OUT, exist_ok=True)

FRAMES = 48
BLOOM_LEN = 32
SHEET_COLS = 4
W, H = 800, 152
ONE = "--one" in sys.argv or os.environ.get("HIGANBANA_ONE") == "1"
ONE_FRAME = int(os.environ.get("HIGANBANA_FRAME", "14"))

LOOK = Vector((0.98, 0.10, 1.88))
CAM_LOC = LOOK + (Vector((2.08, -2.48, 1.40)) - LOOK) * 1.38

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def world_bbox(objs):
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mn.x, mn.y, mn.z = min(mn.x, w.x), min(mn.y, w.y), min(mn.z, w.z)
            mx.x, mx.y, mx.z = max(mx.x, w.x), max(mx.y, w.y), max(mx.z, w.z)
    return mn, mx


def mesh_islands(mesh):
    n = len(mesh.vertices)
    parent = list(range(n))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def uni(a, b):
        a, b = find(a), find(b)
        if a != b:
            parent[b] = a

    for p in mesh.polygons:
        vs = p.vertices
        for i in range(1, len(vs)):
            uni(vs[0], vs[i])
    islands = {}
    for i in range(n):
        islands.setdefault(find(i), []).append(i)
    return list(islands.values())


GRADED = set()


def lnk(nt, a, sa, b, sb):
    out = a.outputs[sa] if isinstance(sa, str) else a.outputs[sa]
    inn = b.inputs[sb]
    nt.links.new(out, inn)


def grade_higanbana(mat):
    if mat is None or mat.name in GRADED or not mat.use_nodes:
        return
    GRADED.add(mat.name)
    nt = mat.node_tree
    princ = next(n for n in nt.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled")
    base = princ.inputs["Base Color"]
    incoming = next(l for l in nt.links if l.to_socket == base)
    tex = incoming.from_socket
    nt.links.remove(incoming)

    sep = nt.nodes.new("ShaderNodeSeparateColor")
    sep.location = (-720, 80)
    nt.links.new(tex, sep.inputs["Color"])

    rmg = nt.nodes.new("ShaderNodeMath")
    rmg.operation = "SUBTRACT"
    rmg.location = (-540, 220)
    lnk(nt, sep, "Red", rmg, 0)
    lnk(nt, sep, "Green", rmg, 1)
    petal_m = nt.nodes.new("ShaderNodeMath")
    petal_m.operation = "MULTIPLY"
    petal_m.inputs[1].default_value = 3.4
    petal_m.location = (-360, 220)
    lnk(nt, rmg, "Value", petal_m, 0)
    petal = nt.nodes.new("ShaderNodeClamp")
    petal.location = (-180, 220)
    lnk(nt, petal_m, "Value", petal, 0)

    gmb = nt.nodes.new("ShaderNodeMath")
    gmb.operation = "SUBTRACT"
    gmb.location = (-540, 40)
    lnk(nt, sep, "Green", gmb, 0)
    lnk(nt, sep, "Blue", gmb, 1)
    yel_m = nt.nodes.new("ShaderNodeMath")
    yel_m.operation = "MULTIPLY"
    yel_m.inputs[1].default_value = 2.2
    yel_m.location = (-360, 40)
    lnk(nt, gmb, "Value", yel_m, 0)
    yel_c = nt.nodes.new("ShaderNodeClamp")
    yel_c.location = (-180, 40)
    lnk(nt, yel_m, "Value", yel_c, 0)
    inv_p = nt.nodes.new("ShaderNodeMath")
    inv_p.operation = "SUBTRACT"
    inv_p.inputs[0].default_value = 1.0
    inv_p.location = (-180, 140)
    lnk(nt, petal, "Result", inv_p, 1)
    yellow = nt.nodes.new("ShaderNodeMath")
    yellow.operation = "MULTIPLY"
    yellow.location = (0, 80)
    lnk(nt, yel_c, "Result", yellow, 0)
    lnk(nt, inv_p, "Value", yellow, 1)

    # Sketchfab thumbnail petals sit around (114, 32, 30), not blown salmon.
    petal_hsv = nt.nodes.new("ShaderNodeHueSaturation")
    petal_hsv.inputs["Hue"].default_value = 0.492
    petal_hsv.inputs["Saturation"].default_value = 1.62
    petal_hsv.inputs["Value"].default_value = 0.72
    petal_hsv.location = (-360, -160)
    nt.links.new(tex, petal_hsv.inputs["Color"])
    glow = nt.nodes.new("ShaderNodeMix")
    glow.data_type = "RGBA"
    glow.blend_type = "ADD"
    glow.inputs["Factor"].default_value = 0.16
    glow.inputs["B"].default_value = (0.55, 0.015, 0.04, 1)
    glow.location = (-160, -160)
    lnk(nt, petal_hsv, "Color", glow, "A")

    stem_hsv = nt.nodes.new("ShaderNodeHueSaturation")
    stem_hsv.inputs["Saturation"].default_value = 0.55
    stem_hsv.inputs["Value"].default_value = 0.48
    stem_hsv.location = (-360, -340)
    nt.links.new(tex, stem_hsv.inputs["Color"])

    anther_hsv = nt.nodes.new("ShaderNodeHueSaturation")
    anther_hsv.inputs["Saturation"].default_value = 0.85
    anther_hsv.inputs["Value"].default_value = 0.62
    anther_hsv.location = (-360, -500)
    nt.links.new(tex, anther_hsv.inputs["Color"])

    body = nt.nodes.new("ShaderNodeMix")
    body.data_type = "RGBA"
    body.blend_type = "MIX"
    body.location = (40, -300)
    lnk(nt, yellow, "Value", body, "Factor")
    lnk(nt, stem_hsv, "Color", body, "A")
    lnk(nt, anther_hsv, "Color", body, "B")

    col = nt.nodes.new("ShaderNodeMix")
    col.data_type = "RGBA"
    col.blend_type = "MIX"
    col.location = (240, -40)
    lnk(nt, petal, "Result", col, "Factor")
    lnk(nt, body, "Result", col, "A")
    lnk(nt, glow, "Result", col, "B")

    nt.links.new(col.outputs["Result"], princ.inputs["Base Color"])
    lnk(nt, glow, "Result", princ, "Emission Color")
    em = nt.nodes.new("ShaderNodeMath")
    em.operation = "MULTIPLY"
    em.inputs[1].default_value = 0.42
    em.location = (240, 160)
    lnk(nt, petal, "Result", em, 0)
    nt.links.new(em.outputs["Value"], princ.inputs["Emission Strength"])


def clamp01(x):
    return max(0.0, min(1.0, x))


def smoothstep(a, b, x):
    if b <= a:
        return 1.0 if x >= b else 0.0
    t = clamp01((x - a) / (b - a))
    return t * t * (3.0 - 2.0 * t)


def bake_plant_local(mesh_obj):
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    mw = mesh_obj.evaluated_get(dg).matrix_world.copy()
    print("eval scale", tuple(mw.to_scale()), "loc", tuple(mw.to_translation()))
    mesh_obj.parent = None
    mesh_obj.matrix_parent_inverse = Matrix.Identity(4)
    mesh_obj.matrix_world = Matrix.Identity(4)
    mesh_obj.data.transform(mw)
    mesh = mesh_obj.data
    mesh.update()
    bpy.context.view_layer.update()
    mn, mx = world_bbox([mesh_obj])
    height = max(mx.z - mn.z, 0.001)
    center = (mn + mx) * 0.5
    off = Vector((center.x, center.y, mn.z))
    scale = 2.15 / height
    for v in mesh.vertices:
        v.co = (v.co - off) * scale
    mesh.update()
    print("baked height", round(height, 4), "unit", round(scale, 4), "z", round(mn.z, 4), round(mx.z, 4))


def make_bloom_keys(mesh_obj):
    mesh = mesh_obj.data
    mesh_obj.shape_key_add(name="Basis")
    stem_key = mesh_obj.shape_key_add(name="stem_gone")
    bud_key = mesh_obj.shape_key_add(name="closed")
    islands = mesh_islands(mesh)
    zmax = max(v.co.z for v in mesh.vertices)
    attach = Vector((0.0, 0.0, zmax * 0.74))
    n_stem = 0
    n_petal = 0
    for ids in islands:
        c = Vector((0.0, 0.0, 0.0))
        zmin = 1e9
        for i in ids:
            c += mesh.vertices[i].co
            zmin = min(zmin, mesh.vertices[i].co.z)
        c /= max(len(ids), 1)
        radial = Vector((c.x, c.y, 0.0))
        extent = max((mesh.vertices[i].co.z for i in ids)) - zmin
        is_stem = (
            zmin < zmax * 0.08 and extent > zmax * 0.35
        ) or c.z < zmax * 0.22
        if is_stem:
            n_stem += 1
            for i in ids:
                p = mesh.vertices[i].co
                stem_key.data[i].co = Vector((p.x * 0.08, p.y * 0.08, p.z * 0.03))
            continue
        n_petal += 1
        if radial.length < 1e-5:
            axis = Vector((1.0, 0.0, 0.0))
        else:
            axis = radial.normalized().cross(Vector((0.0, 0.0, 1.0)))
            if axis.length < 1e-6:
                axis = Vector((1.0, 0.0, 0.0))
            else:
                axis.normalize()
        hinge = Vector((c.x * 0.25, c.y * 0.25, min(zmin, attach.z)))
        ang = 1.65
        Rpos = Matrix.Rotation(ang, 3, axis)
        Rneg = Matrix.Rotation(-ang, 3, axis)

        def rlen(R):
            q = hinge + R @ (c - hinge)
            return q.x * q.x + q.y * q.y

        R = Rneg if rlen(Rneg) < rlen(Rpos) else Rpos
        for i in ids:
            p = mesh.vertices[i].co
            bud_key.data[i].co = hinge + R @ (p - hinge)
    print("islands stem", n_stem, "petal", n_petal)
    mesh.update()


def set_bloom(mesh_obj, t):
    sk = mesh_obj.data.shape_keys.key_blocks
    t = clamp01(t)
    sk["stem_gone"].value = 1.0 - smoothstep(0.0, 0.36, t)
    sk["closed"].value = 1.0 - smoothstep(0.28, 0.92, t)


def import_plant(name, loc, scale, yaw, tilt_x, tilt_y):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=GLB)
    new_objs = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new_objs if o.type == "MESH"]
    for o in meshes:
        bake_plant_local(o)
        make_bloom_keys(o)
        for slot in o.material_slots:
            grade_higanbana(slot.material)
    holder = bpy.data.objects.new(name, None)
    scene.collection.objects.link(holder)
    tops = [o for o in new_objs if o.parent is None]
    for o in tops:
        o.parent = holder
    holder.scale = (scale, scale, scale)
    holder.rotation_euler = (tilt_x, tilt_y, yaw)
    holder.location = loc
    bpy.context.view_layer.update()
    return holder, meshes


# x, y, scale, yaw, tilt_x, tilt_y, delay
FIELD = [
    (0.78, -0.10, 1.12, 0.42, 0.10, -0.14, 0),
    (1.32, 0.16, 0.86, 2.15, -0.16, 0.08, 6),
    (0.28, 0.20, 0.94, -0.95, 0.12, 0.18, 10),
    (1.58, -0.08, 0.70, 1.48, 0.06, -0.22, 4),
    (1.02, 0.38, 0.78, -1.70, -0.08, 0.12, 14),
    (0.52, 0.42, 0.66, 0.88, 0.18, -0.06, 8),
    (1.48, 0.32, 0.62, -0.35, -0.12, 0.16, 16),
    (0.18, 0.08, 0.74, 2.70, 0.05, 0.10, 12),
    (0.92, 0.62, 0.58, 1.10, 0.14, -0.10, 18),
    (1.22, -0.22, 0.82, -2.20, -0.10, -0.18, 2),
]

# Same locked poses; raise both heads in the right-hand pair.
# Keep umbels in the strip, stems below the crop.
LIFT_Z = {1: 0.14, 3: 0.22}

plants = []
for i, (x, y, scale, yaw, tx, ty, delay) in enumerate(FIELD):
    z = LIFT_Z.get(i, 0.0)
    h, meshes = import_plant("P%d" % i, (x, y, z), scale, yaw, tx, ty)
    plants.append((meshes, delay))
    print("plant", i, "delay", delay, "z", z)

scene.frame_start = 1
scene.frame_end = 1 if ONE else FRAMES

cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 52
cam_data.shift_x = -0.22
cam_data.shift_y = 0.02
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = CAM_LOC
cam.rotation_euler = (LOOK - cam.location).to_track_quat("-Z", "Y").to_euler()

key = bpy.data.lights.new("Key", "AREA")
key.energy = 95
key.size = 2.2
key.color = (1.0, 0.82, 0.78)
key_obj = bpy.data.objects.new("Key", key)
scene.collection.objects.link(key_obj)
key_obj.location = (2.0, -1.5, 2.9)
key_obj.rotation_euler = (math.radians(48), 0.0, math.radians(22))

rim = bpy.data.lights.new("Rim", "AREA")
rim.energy = 160
rim.size = 1.4
rim.color = (1.0, 0.22, 0.12)
rim_obj = bpy.data.objects.new("Rim", rim)
scene.collection.objects.link(rim_obj)
rim_obj.location = (-0.6, 1.6, 2.2)
rim_obj.rotation_euler = (math.radians(70), 0.0, math.radians(-40))

fill = bpy.data.lights.new("Fill", "AREA")
fill.energy = 22
fill.size = 3.2
fill.color = (0.55, 0.62, 0.75)
fill_obj = bpy.data.objects.new("Fill", fill)
scene.collection.objects.link(fill_obj)
fill_obj.location = (0.2, -2.6, 0.9)

world = bpy.data.worlds.new("World")
scene.world = world
if hasattr(world, "use_nodes"):
    try:
        world.use_nodes = True
    except Exception:
        pass
nt = getattr(world, "node_tree", None)
if nt and "Background" in nt.nodes:
    bg = nt.nodes["Background"]
    bg.inputs[0].default_value = (0.02, 0.02, 0.025, 1)
    bg.inputs[1].default_value = 0.15

scene.render.film_transparent = True
scene.render.resolution_x = W
scene.render.resolution_y = H
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.filepath = os.path.join(OUT, "f")
scene.render.use_file_extension = True
scene.render.fps = 30
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.view_settings.exposure = -0.35
scene.view_settings.gamma = 1.05

try:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
except Exception:
    scene.render.engine = "BLENDER_EEVEE"

print("engine", scene.render.engine, "one" if ONE else "anim")
eevee = getattr(scene, "eevee", None)
if eevee and hasattr(eevee, "taa_render_samples"):
    eevee.taa_render_samples = 24 if ONE else 48


def apply_frame(f):
    for meshes, delay in plants:
        t = (f - 1 - delay) / float(BLOOM_LEN)
        for m in meshes:
            set_bloom(m, t)
    bpy.context.view_layer.update()


if ONE:
    apply_frame(ONE_FRAME)
    scene.frame_set(ONE_FRAME)
    bpy.context.view_layer.update()
    vis = [o for o in bpy.data.objects if o.type == "MESH"]
    mn, mx = world_bbox(vis)
    print("view bbox", tuple(mn), tuple(mx))
    scene.render.filepath = os.path.join(OUT, "f0001")
    bpy.ops.render.render(write_still=True)
    print("preview frame", ONE_FRAME)
else:
    for f in range(1, FRAMES + 1):
        apply_frame(f)
        scene.frame_set(f)
        scene.render.filepath = os.path.join(OUT, "f%04d" % f)
        bpy.ops.render.render(write_still=True)
        print("frame", f)
print("rendered", "1" if ONE else FRAMES, "->", OUT)

if not ONE:
    try:
        from PIL import Image
    except ImportError:
        Image = None
    if Image is not None:
        frames = [
            Image.open(os.path.join(OUT, "f%04d.png" % i)).convert("RGBA")
            for i in range(1, FRAMES + 1)
        ]
        cols = SHEET_COLS
        rows = (FRAMES + cols - 1) // cols
        sheet = Image.new("RGBA", (W * cols, H * rows))
        for i, im in enumerate(frames):
            sheet.paste(im, ((i % cols) * W, (i // cols) * H))
        dest = os.path.join(HERE, "higan-sheet.png")
        sheet.save(dest, "PNG", optimize=True)
        print("sheet", dest, sheet.size, "grid", cols, rows, os.path.getsize(dest))
    else:
        print("skip sheet: pillow not in blender python")
