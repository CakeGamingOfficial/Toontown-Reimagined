"""A small picture of each doodle outfit for the closet.

  blender -b -P tools/doodles/icons.py -- FOLDER
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

folder = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
(folder / "icons").mkdir(exist_ok=True)
for path in sorted(folder.glob("*.glb")):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    things = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for thing in things:
        for slot in thing.material_slots:
            nodes, links = slot.material.node_tree.nodes, slot.material.node_tree.links
            glow = nodes.new("ShaderNodeEmission")
            links.new(next(n for n in nodes if n.type == "TEX_IMAGE").outputs[0], glow.inputs[0])
            links.new(glow.outputs[0], next(n for n in nodes if n.type == "OUTPUT_MATERIAL").inputs[0])
    spots = [o.matrix_world @ v.co for o in things for v in o.data.vertices]
    hub = sum((Vector(pick(s[a] for s in spots) for a in range(3)) for pick in (min, max)), Vector()) / 2
    # Blender turns the file so the doodle faces +Y here. A bow is seen from behind.
    turn, up = (2.75, 0.75) if path.stem.startswith("bow_") else (0.45, 0.28 if path.stem.startswith("hat_") else 0.5)
    way = Vector((math.sin(turn), math.cos(turn), up)).normalized()
    look = (-way).to_track_quat("-Z", "Y")
    side, high = look @ Vector((1, 0, 0)), look @ Vector((0, 1, 0))
    flat = [((s - hub).dot(side), (s - hub).dot(high)) for s in spots]
    mid = [(min(f[a] for f in flat) + max(f[a] for f in flat)) / 2 for a in (0, 1)]
    wide = max(max(f[a] for f in flat) - min(f[a] for f in flat) for a in (0, 1))
    lens = bpy.data.cameras.new("c")
    lens.type, lens.ortho_scale = "ORTHO", wide * 1.12
    eye = bpy.data.objects.new("c", lens)
    bpy.context.scene.collection.objects.link(eye)
    eye.location = hub + side * mid[0] + high * mid[1] + way * 5
    eye.rotation_euler = look.to_euler()
    scene = bpy.context.scene
    scene.camera = eye
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 192
    scene.render.filepath = str(folder / "icons" / (path.stem + ".png"))
    bpy.ops.render.render(write_still=True)
