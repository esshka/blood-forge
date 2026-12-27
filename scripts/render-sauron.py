# SPDX-License-Identifier: Apache-2.0
"""Render the sample OBJ in a dedicated, background Blender process."""

import math
import random
import sys

import bpy
from pathlib import Path
from mathutils import Vector

if not bpy.app.background or "--" not in sys.argv:
    raise RuntimeError("Run scripts/render-sample.ps1 -Cycles from PowerShell.")
args = sys.argv[sys.argv.index("--") + 1 :]
if not args:
    raise ValueError(
        "Expected an output directory containing Sauron.obj and Sauron.mtl"
    )
root = Path(args[0]).resolve(strict=True)
draft = "--draft" in args[1:]
for filename in ("Sauron.obj", "Sauron.mtl"):
    if not (root / filename).is_file():
        raise FileNotFoundError(root / filename)
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = "CYCLES"
s.cycles.samples = 16 if draft else 128
s.cycles.use_denoising = True
s.cycles.max_bounces = 6
s.cycles.adaptive_threshold = 0.012
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    if any(d.use for d in prefs.devices):
        s.cycles.device = "GPU"
except Exception as ex:
    print("No Optix", ex)
s.render.resolution_percentage = 100
s.render.image_settings.file_format = "PNG"
s.view_settings.view_transform = "AgX"
s.view_settings.look = "AgX - Medium High Contrast"
s.view_settings.exposure = -0.56
s.world = bpy.data.worlds.new("Overcast")
s.world.color = (0.072, 0.08, 0.115)
bpy.ops.wm.obj_import(
    filepath=str(root / "Sauron.obj"),
    forward_axis="NEGATIVE_Z",
    up_axis="Y",
    use_split_objects=False,
    use_split_groups=False,
)
actor = bpy.context.object
actor.name = "Sauron | Blood Forge"
print(actor.dimensions, len(actor.data.polygons))


def node(t, kind, x, y, **values):
    v = t.nodes.new("ShaderNode" + kind)
    v.location = (x, y)
    for k, f in values.items():
        v.inputs[k].default_value = f
    return v


def shader(mat, col, m, r, depth=0.0007, cloth=False):
    nt = mat.node_tree
    nt.nodes.clear()
    link = nt.links.new
    out = node(nt, "OutputMaterial", 820, 30)
    bs = node(nt, "BsdfPrincipled", 490, 30, Metallic=m)
    if cloth:
        bs.inputs["Sheen Weight"].default_value = 0.12
    link(bs.outputs[0], out.inputs[0])
    coord = node(nt, "TexCoord", -1100, 350)
    scale = 450 if cloth else 106
    patina = node(nt, "TexNoise", -800, 450, Scale=scale, Detail=5, Roughness=0.64)
    grit = node(nt, "TexNoise", -800, 50, Scale=720, Detail=2, Roughness=0.64)
    link(coord.outputs["Object"], patina.inputs[0])
    link(coord.outputs["Object"], grit.inputs[0])
    ramp = node(nt, "ValToRGB", -280, 450)
    for i, k in enumerate([0.38, 1.6]):
        ramp.color_ramp.elements[i].position = [0.235, 0.765][i]
        ramp.color_ramp.elements[i].color = tuple(c * k for c in col) + (1,)
    link(patina.outputs[0], ramp.inputs[0])
    link(ramp.outputs[0], bs.inputs["Base Color"])
    rough = node(nt, "MapRange", -245, 140)
    for k, val in [
        ("From Min", 0.28),
        ("From Max", 0.69),
        ("To Min", r - 0.12),
        ("To Max", r + 0.17),
    ]:
        rough.inputs[k].default_value = val
    link(patina.outputs[0], rough.inputs[0])
    link(rough.outputs[0], bs.inputs["Roughness"])
    chip = node(nt, "Bump", -238, -126, Strength=0.26, Distance=depth)
    link(patina.outputs[0], chip.inputs["Height"])
    scratch = node(nt, "Bump", 110, -140, Strength=0.21, Distance=depth * 0.16)
    link(grit.outputs[0], scratch.inputs["Height"])
    link(chip.outputs[0], scratch.inputs["Normal"])
    link(scratch.outputs[0], bs.inputs["Normal"])
    mat.diffuse_color = tuple(col) + (1,)
    return mat


for mat in actor.data.materials:
    n = int(mat.name[5:])
    r, m = 0.34, 0.93
    light = {
        13: 0.17,
        14: 0.28,
        18: 0.28,
        21: 0.14,
        23: 0.186,
        24: 0.087,
        25: 0.42,
        27: 0.125,
        28: 0.11,
    }.get(n, 0.042) * (0.84 if n == 25 else 0.51)
    if n in (0, 1, 2, 3, 5, 8, 9, 12, 15, 16, 17, 29):
        m, r, light = 0, 0.74, 0.012
    if n in (4, 20, 26):
        m, r, light = 0.19, 0.68, 0.003
    col = (light * 0.94, light * 0.96, light)
    if n == 31:
        col, m, r = (0.96, 0.51, 0.085), 1, 0.23
    if n == 25:
        r = 0.25
    shader(mat, col, m, r, 0.00066 if n != 31 else 0.00005, n == 29)
    mat.name = {
        29: "Mantle | anthracite",
        31: "The One Ring",
        25: "Worn edge",
        24: "Blackened steel",
        26: "Visor shadow",
        18: "Burnished steel",
        23: "Ash steel",
        28: "Mail lining",
    }.get(n, "Forge %02d" % n)
stone = shader(
    bpy.data.materials.new("Obsidian"), (0.006, 0.006, 0.009), 0.12, 0.66, 0.008
)
iron = shader(bpy.data.materials.new("Turned iron"), (0.09, 0.087, 0.084), 0.84, 0.32)
for i, (radius, z, h) in enumerate(
    [
        (0.86, -0.077, 0.061),
        (0.84, -0.046, 0.012),
        (0.828, -0.036, 0.014),
        (0.817, -0.019, 0.034),
    ]
):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=180, radius=radius, depth=h, location=(0, 0.076, z)
    )
    ob = bpy.context.object
    ob.name = "Dais %02d" % i
    ob.data.materials.append(iron if i % 2 == 1 and i != 3 else stone)
    mod = ob.modifiers.new("Edge", "BEVEL")
    mod.width = 0.0025 if i != 3 else 0.006
    mod.segments = 3
    ob.modifiers.new("Normals", "WEIGHTED_NORMAL")
bpy.ops.mesh.primitive_plane_add(size=65, location=(0, 0, -0.101))
floor = bpy.context.object
floor.data.materials.append(stone)
floor.name = "Basalt floor"


def coll(name):
    c = bpy.data.collections.new(name)
    s.collection.children.link(c)
    return c


cams = coll("COL_Cameras")
lights = coll("COL_Lights")


def aim(o, p):
    o.rotation_euler = (Vector(p) - o.location).to_track_quat("-Z", "Y").to_euler()


def area(name, p, f, w, h, power, c):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.shape = "RECTANGLE"
    data.size = w
    data.size_y = h
    data.color = c
    light = bpy.data.objects.new(name, data)
    lights.objects.link(light)
    light.location = p
    aim(light, f)


area("Sky", (-2.2, -2.2, 3.9), (0, 0, 1.23), 1.02, 1.95, 230, (0.81, 0.88, 1))
area("Strip", (-1.98, 0.87, 2.36), (0, 0, 1.23), 0.26, 2.1, 310, (0.63, 0.78, 1))
area("Fire", (1.61, 0.99, 2.27), (0, 0, 1.3), 0.53, 2.6, 410, (1, 0.42, 0.16))
area("Crown", (0.15, 0.27, 3.25), (0, 0, 1.77), 0.98, 0.24, 128, (1, 0.84, 0.66))
area("Glint", (1.82, -2.6, 2.7), (0, 0, 1.43), 0.26, 2.5, 130, (1, 0.89, 0.76))
area("Foot", (-0.73, -1.54, 0.22), (0, 0, 0.57), 1.4, 0.09, 18, (0.57, 0.65, 0.82))


def cam(name, x, y, z, f, lens):
    data = bpy.data.cameras.new(name)
    o = bpy.data.objects.new(name, data)
    cams.objects.link(o)
    o.location = (x, y, z)
    data.lens = lens
    aim(o, f)
    return o


hero = cam("CAM_Hero_01", -1.26, -5.45, 1.21, (0.074, 0, 0.978), 73)
close = cam("CAM_Helm_01", 0.73, -2.33, 1.73, (0, 0, 1.735), 91)
# Suspended ash and luminous banks of smoke behind the figure
bpy.ops.mesh.primitive_plane_add(
    size=33, location=(0, 3.9, 2), rotation=(math.pi / 2, 0, 0)
)
cloud = bpy.context.object
cloud.name = "Cloud bank"
# Dissolve the junction between the ash floor and the horizon.
# Fade the distant ground plane into the background
nt = stone.node_tree
floor_mat = stone.copy()
floor_mat.name = "Distant basalt"
floor.data.materials[0] = floor_mat
nt = floor_mat.node_tree
geom = node(nt, "NewGeometry", -380, -610)
sep = node(nt, "SeparateXYZ", -150, -610)
fade = node(nt, "MapRange", 80, -610)
fade.inputs["From Min"].default_value = 0.9
fade.inputs["From Max"].default_value = 3.68
nt.links.new(geom.outputs["Position"], sep.inputs[0])
nt.links.new(sep.outputs["Y"], fade.inputs[0])
black = node(nt, "Emission", 480, -685, Strength=0.04)
black.inputs[0].default_value = (0.06, 0.04, 0.04, 1)
mix = node(nt, "MixShader", 850, -50)
nt.links.new(fade.outputs[0], mix.inputs[0])
nt.links.new(
    next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").outputs[0], mix.inputs[1]
)
nt.links.new(black.outputs[0], mix.inputs[2])
nt.links.new(
    mix.outputs[0], next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs[0]
)
# A dark film of atmospheric haze at the base of the sky.
cloud.visible_shadow = False
cloud.visible_glossy = False
cloud.visible_diffuse = False
mat = bpy.data.materials.new("Ember haze")
cloud.data.materials.append(mat)
nt = mat.node_tree
nt.nodes.clear()
link = nt.links.new
out = node(nt, "OutputMaterial", 830, 30)
em = node(nt, "Emission", 580, 30, Strength=0.58)
link(em.outputs[0], out.inputs[0])
co = node(nt, "TexCoord", -1170, 300)
fog = node(
    nt, "TexNoise", -910, 50, Scale=1.2, Detail=7, Roughness=0.65, Distortion=0.46
)
link(co.outputs["Object"], fog.inputs[0])
dist = node(nt, "VectorMath", -930, 320)
dist.operation = "DISTANCE"
link(co.outputs["Object"], dist.inputs[0])
dist.inputs[1].default_value = (1.8, -1.19, 0)
ramp = node(nt, "ValToRGB", 10, 140)
ramp.color_ramp.elements.remove(ramp.color_ramp.elements[1])
for i, (a, c) in enumerate(
    [
        (0, (1.88, 0.63, 0.2)),
        (0.16, (0.65, 0.225, 0.088)),
        (0.36, (0.31, 0.218, 0.167)),
        (0.54, (0.171, 0.177, 0.187)),
        (0.77, (0.061, 0.077, 0.11)),
        (1, (0.014, 0.019, 0.032)),
    ]
):
    e = ramp.color_ramp.elements.new(a) if i else ramp.color_ramp.elements[0]
    e.position = a
    e.color = (*c, 1)
add = node(nt, "Math", -390, 280)
add.operation = "MULTIPLY_ADD"
link(dist.outputs["Value"], add.inputs[0])
add.inputs[1].default_value = 0.224
link(fog.outputs[0], add.inputs[2])
sub = node(nt, "Math", -182, 200)
sub.operation = "SUBTRACT"
link(add.outputs[0], sub.inputs[0])
sub.inputs[1].default_value = 0.45
link(sub.outputs[0], ramp.inputs[0])
link(ramp.outputs[0], em.inputs[0])
split = node(nt, "SeparateXYZ", -620, -370)
link(co.outputs["Object"], split.inputs[0])
fade = node(nt, "MapRange", 45, -365)
for k, val in [
    ("From Min", -2.13),
    ("From Max", -1.06),
    ("To Min", 0.013),
    ("To Max", 0.56),
]:
    fade.inputs[k].default_value = val
link(split.outputs["Y"], fade.inputs[0])
link(fade.outputs[0], em.inputs[1])
embers = bpy.data.materials.new("Sparks")
b = embers.node_tree.nodes.get("Principled BSDF")
b.inputs["Emission Color"].default_value = (1, 0.14, 0.018, 1)
b.inputs["Emission Strength"].default_value = 6
rng = random.Random(23)
pts = []
faces = []
for k in range(400):
    x, y, z = rng.uniform(-2.4, 2.9), rng.uniform(0.86, 2.9), rng.random() ** 2.4 * 2.94
    r = rng.uniform(0.00035, 0.0026)
    dz = r * rng.uniform(1, 4.2)
    j = len(pts)
    pts.extend(
        [
            (x - r, y, z),
            (x + dz * 0.55, y, z + dz),
            (x + r, y, z),
            (x - dz * 0.59, y, z - dz),
        ]
    )
    faces.append((j, j + 1, j + 2, j + 3))
mesh = bpy.data.meshes.new("Ash")
mesh.from_pydata(pts, [], faces)
sparks = bpy.data.objects.new("Ash", mesh)
s.collection.objects.link(sparks)
mesh.materials.append(embers)


def snap(camera, name, w, h):
    s.camera = camera
    s.render.resolution_x = w // 2 if draft else w
    s.render.resolution_y = h // 2 if draft else h
    s.render.filepath = str(root / name)
    bpy.ops.render.render(write_still=True)


snap(close, "Sauron-helm.png", 1600, 1600)
snap(hero, "Sauron-hero.png", 1600, 2000)
if not draft:
    s.render.filepath = "//Sauron-hero.png"
    s.cycles.device = "CPU"
    bpy.ops.wm.save_as_mainfile(filepath=str(root / "Sauron.blend"), compress=True)
