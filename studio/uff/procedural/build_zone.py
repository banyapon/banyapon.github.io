"""Run with Blender: blender -b --python build_zone.py -- --config /path/to/kit-config.json.

No external Python modules. Rebuilds only this kit's generated outputs.
The JSON positions use glTF coordinates (X run, Y up, Z depth).
"""
import argparse
import json
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

BUILDER_DIR = Path(__file__).resolve().parent
argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
parser = argparse.ArgumentParser()
parser.add_argument('--config', required=True)
parser.add_argument('--no-render', action='store_true')
args = parser.parse_args(argv)
CONFIG = json.loads(Path(args.config).read_text(encoding='utf-8'))
BASE = Path(args.config).resolve().parent
random.seed(CONFIG['seed'])
for folder in ('glb', 'textures', 'previews'):
    (BASE / folder).mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 1
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'

COLORS = {
    'white': (0.80, 0.85, 0.86, 1),
    'gray': (0.38, 0.46, 0.50, 1),
    'dark': (0.065, 0.105, 0.14, 1),
    'cyan': (0.025, 0.56, 0.80, 1),
    'yellow': (0.96, 0.63, 0.085, 1),
    'green': (0.18, 0.65, 0.34, 1),
    'highlight': (0.95, 0.98, 0.98, 1),
    'steel': (0.22, 0.30, 0.34, 1),
    'panel': (0.73, 0.81, 0.83, 1),
    'road': (0.12, 0.17, 0.21, 1),
    'grate': (0.14, 0.22, 0.25, 1),
    'hazard': (0.94, 0.62, 0.09, 1),
    'glass': (0.10, 0.72, 0.85, 1),
    'mint': (0.47, 0.81, 0.64, 1),
    'warm': (0.91, 0.85, 0.72, 1),
    'shadow': (0.18, 0.25, 0.29, 1),
}
COLORS.update({name: tuple(value) for name, value in CONFIG.get('colors', {}).items()})
CELLS = {name: i for i, name in enumerate(COLORS)}
SIZE = CONFIG['atlas_size']
atlas = bpy.data.images.new('SciFi handpainted procedural atlas', width=SIZE, height=SIZE, alpha=False)
atlas.colorspace_settings.name = 'sRGB'


def math_node(nodes, operation, a=None, b=None):
    node = nodes.new('ShaderNodeMath')
    node.operation = operation
    if a is not None:
        node.inputs[0].default_value = a
    if b is not None:
        node.inputs[1].default_value = b
    return node


def make_paint(name, color):
    """Editable procedural source shaders: layered brush noise and graphic motifs."""
    mat = bpy.data.materials.new('PROC_' + name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    coord = nodes.new('ShaderNodeTexCoord')
    coord.location = (-950, 50)
    noise = nodes.new('ShaderNodeTexNoise')
    noise.noise_dimensions = '4D'
    noise.inputs['W'].default_value = random.uniform(0, 100)
    noise.label = 'Broad handpainted pigment variation'
    noise.inputs['Scale'].default_value = 5
    noise.inputs['Detail'].default_value = 2
    noise.inputs['Roughness'].default_value = 0.65
    noise.location = (-700, 220)
    links.new(coord.outputs['Generated'], noise.inputs['Vector'])
    mapping = nodes.new('ShaderNodeVectorMath')
    mapping.operation = 'MULTIPLY'
    mapping.inputs[1].default_value = (2, 45, 1)
    links.new(coord.outputs['Generated'], mapping.inputs[0])
    grain = nodes.new('ShaderNodeTexNoise')
    grain.noise_dimensions = '4D'
    grain.inputs['W'].default_value = random.uniform(0, 100)
    grain.label = 'Fine directional brush grain'
    grain.inputs['Scale'].default_value = 3
    grain.inputs['Detail'].default_value = 1
    links.new(mapping.outputs[0], grain.inputs['Vector'])
    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.location = (-420, 200)
    ramp.color_ramp.elements[0].position = 0.18
    ramp.color_ramp.elements[0].color = tuple(c * 0.92 for c in color[:3]) + (1,)
    ramp.color_ramp.elements[1].position = 0.83
    ramp.color_ramp.elements[1].color = tuple(min(1, c * 1.04 + 0.01) for c in color[:3]) + (1,)
    links.new(noise.outputs['Fac'], ramp.inputs[0])
    mix = nodes.new('ShaderNodeMixRGB')
    mix.blend_type = 'MULTIPLY'
    mix.inputs[0].default_value = 0.075
    links.new(ramp.outputs[0], mix.inputs[1])
    links.new(grain.outputs['Fac'], mix.inputs[2])
    color_out = mix.outputs[0]
    if name in ('grate', 'hazard', 'panel'):
        separate = nodes.new('ShaderNodeSeparateXYZ')
        links.new(coord.outputs['Generated'], separate.inputs[0])
        masks = []
        for axis in ('X', 'Y'):
            multiply = math_node(nodes, 'MULTIPLY', b=12 if name == 'grate' else 4)
            links.new(separate.outputs[axis], multiply.inputs[0])
            fraction = math_node(nodes, 'FRACT')
            links.new(multiply.outputs[0], fraction.inputs[0])
            threshold = math_node(nodes, 'LESS_THAN', b=0.20 if name == 'grate' else 0.028)
            links.new(fraction.outputs[0], threshold.inputs[0])
            masks.append(threshold.outputs[0])
        union = math_node(nodes, 'MAXIMUM')
        links.new(masks[0], union.inputs[0])
        links.new(masks[1], union.inputs[1])
        graphic = nodes.new('ShaderNodeMixRGB')
        links.new(union.outputs[0], graphic.inputs[0])
        graphic.inputs[1].default_value = COLORS['dark'] if name == 'grate' else color
        graphic.inputs[2].default_value = COLORS['steel'] if name == 'grate' else COLORS['gray']
        color_out = graphic.outputs[0]
        if name == 'hazard':
            add = math_node(nodes, 'ADD')
            links.new(separate.outputs['X'], add.inputs[0])
            links.new(separate.outputs['Y'], add.inputs[1])
            mult = math_node(nodes, 'MULTIPLY', b=6)
            links.new(add.outputs[0], mult.inputs[0])
            frac = math_node(nodes, 'FRACT')
            links.new(mult.outputs[0], frac.inputs[0])
            cut = math_node(nodes, 'LESS_THAN', b=0.5)
            links.new(frac.outputs[0], cut.inputs[0])
            links.new(cut.outputs[0], graphic.inputs[0])
            graphic.inputs[1].default_value = COLORS['yellow']
            graphic.inputs[2].default_value = COLORS['dark']
    if name == 'panel' and CONFIG.get('surface_style') in ('brick', 'wood'):
        if CONFIG['surface_style'] == 'brick':
            pattern = nodes.new('ShaderNodeTexBrick')
            links.new(coord.outputs['Generated'], pattern.inputs['Vector'])
            pattern.inputs['Color1'].default_value = color
            pattern.inputs['Color2'].default_value = tuple(c * 0.82 for c in color[:3]) + (1,)
            pattern.inputs['Mortar'].default_value = COLORS['gray']
            pattern.inputs['Mortar Size'].default_value = 0.018
            pattern.inputs['Scale'].default_value = 4
            pattern.inputs['Brick Width'].default_value = 0.55
            pattern.inputs['Row Height'].default_value = 0.22
            color_out = pattern.outputs['Color']
        else:
            pattern = nodes.new('ShaderNodeTexWave')
            pattern.wave_type = 'BANDS'
            pattern.bands_direction = 'X'
            pattern.inputs['Scale'].default_value = 5
            pattern.inputs['Distortion'].default_value = 1.4
            links.new(coord.outputs['Generated'], pattern.inputs['Vector'])
            pigment = nodes.new('ShaderNodeValToRGB')
            pigment.color_ramp.elements[0].color = tuple(c * 0.68 for c in color[:3]) + (1,)
            pigment.color_ramp.elements[1].color = color
            links.new(pattern.outputs['Fac'], pigment.inputs[0])
            color_out = pigment.outputs[0]
    emission = nodes.new('ShaderNodeEmission')
    links.new(color_out, emission.inputs['Color'])
    output = nodes.new('ShaderNodeOutputMaterial')
    links.new(emission.outputs[0], output.inputs['Surface'])
    emission.location, output.location = (260, 150), (460, 150)
    target = nodes.new('ShaderNodeTexImage')
    target.image = atlas
    target.label = 'Bake target: shared exported atlas'
    target.location = (50, -250)
    nodes.active = target
    mat['source'] = 'Procedural pigment + brush grain; baked to shared atlas for glTF'
    return mat


source_materials = {name: make_paint(name, color) for name, color in COLORS.items()}
swatches = bpy.data.collections.new('03_PROCEDURAL_SHADER_SOURCES')
scene.collection.children.link(swatches)
for name, index in CELLS.items():
    bpy.ops.mesh.primitive_plane_add(size=1, location=(index % 4, index // 4, 0))
    ob = bpy.context.object
    ob.name = 'SOURCE_' + name
    for coll in list(ob.users_collection):
        coll.objects.unlink(ob)
    swatches.objects.link(ob)
    ob.data.materials.append(source_materials[name])
    for item in ob.data.uv_layers.active.data:
        u, v = item.uv
        item.uv = ((index % 4 + u) / 4, (index // 4 + v) / 4)
bpy.ops.object.select_all(action='DESELECT')
for ob in swatches.objects:
    ob.select_set(True)
bpy.context.view_layer.objects.active = list(swatches.objects)[0]
scene.render.bake.margin = 0
bpy.ops.object.bake(type='EMIT')
atlas.filepath_raw = str(BASE / 'textures/zone-atlas.png')
atlas.file_format = 'PNG'
atlas.save()
atlas.pack()
swatches.hide_render = True
swatches.hide_viewport = True

material = bpy.data.materials.new('SciFi_shared_baked_paint')
material.use_nodes = True
nodes, links = material.node_tree.nodes, material.node_tree.links
shader = nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value = 0.82
shader.inputs['Metallic'].default_value = 0
texture = nodes.new('ShaderNodeTexImage')
texture.image = atlas
texture.interpolation = 'Linear'
texture.extension = 'EXTEND'
links.new(texture.outputs['Color'], shader.inputs['Base Color'])
links.new(texture.outputs['Color'], shader.inputs['Emission Color'])
shader.inputs['Emission Strength'].default_value = 0.08

library = bpy.data.collections.new('02_MODULE_LIBRARY')
scene.collection.children.link(library)
modules = {}
manifest = {'theme': CONFIG['theme'], 'units': 'meters', 'coordinates': 'glTF: X run, Y up, Z depth', 'pivot': 'top center for terrain; bottom center for props', 'modules': {}, 'parallax': CONFIG['parallax']}
pieces = []


def assign_atlas(ob, name):
    ob.data.materials.clear()
    ob.data.materials.append(material)
    layer = ob.data.uv_layers.active or ob.data.uv_layers.new(name='UVMap')
    index = CELLS[name]
    # Insets keep filtering in the chosen palette cell, including mip levels.
    border = 0.025
    for face in ob.data.polygons:
        if abs(face.normal.z) > 0.6:
            axes = (0, 1)
        elif abs(face.normal.y) > 0.6:
            axes = (0, 2)
        else:
            axes = (1, 2)
        coords = [ob.data.vertices[ob.data.loops[i].vertex_index].co for i in face.loop_indices]
        low = [min(v[a] for v in coords) for a in axes]
        high = [max(v[a] for v in coords) for a in axes]
        for li, co in zip(face.loop_indices, coords):
            u, v = [(co[a] - lo) / max(hi - lo, 1e-6) for a, lo, hi in zip(axes, low, high)]
            layer.data[li].uv = ((index % 4 + border + u * (1 - 2 * border)) / 4, (index // 4 + border + v * (1 - 2 * border)) / 4)


def box(name, center, dims, paint='white', bevel=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    ob = bpy.context.object
    ob.name = name
    ob.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    amount = CONFIG['bevel'] if bevel is None else bevel
    if amount > 0:
        modifier = ob.modifiers.new('Painted edge bevel', 'BEVEL')
        modifier.width = min(amount, min(dims) * 0.22)
        modifier.segments = 1
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    assign_atlas(ob, paint)
    pieces.append(ob)
    return ob


def cylinder(name, center, radius, depth, paint, top_radius=None, vertices=12):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius if top_radius is None else top_radius, depth=depth, location=center)
    ob = bpy.context.object
    ob.name = name
    assign_atlas(ob, paint)
    pieces.append(ob)
    return ob


def orb(name, center, size, paint):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=center)
    ob = bpy.context.object
    ob.name, ob.scale = name, size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign_atlas(ob, paint)
    pieces.append(ob)
    return ob


def ring(name, center, radius, thickness, paint, vertical=False):
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=6, location=center, major_radius=radius, minor_radius=thickness)
    ob = bpy.context.object
    ob.name = name
    if vertical:
        ob.rotation_euler.x = math.pi / 2
    assign_atlas(ob, paint)
    pieces.append(ob)
    return ob


def beam(name, a, b, width, paint):
    a, b = Vector(a), Vector(b)
    ob = box(name, (a + b) / 2, (width, width, (b - a).length), paint, 0.008)
    ob.rotation_euler = (b - a).to_track_quat('Z', 'Y').to_euler()
    return ob


def build_prop(spec):
    style, accent = spec['style'], spec['accent']
    if style == 'prang':
        for i in range(5):
            width = 2.2 - i * 0.33
            box('Terraced brick plinth', (0, 0, 0.16 + i * 0.24), (width, width, 0.28), 'panel')
        cylinder('Ancient prang body', (0, 0, 2.0), 0.68, 1.6, 'panel', top_radius=0.47, vertices=8)
        for z, radius in [(1.3, 0.75), (1.9, 0.65), (2.5, 0.56), (2.9, 0.44)]:
            cylinder('Golden stepped cornice', (0, 0, z), radius, 0.15, 'yellow', vertices=8)
        cylinder('Prang pointed crown', (0, 0, 3.3), 0.4, 0.9, 'panel', top_radius=0.045, vertices=8)
        box('Embedded luminous door', (0, -0.57, 1.6), (0.32, 0.08, 0.7), accent)
        ring('Holographic crown orbit', (0, 0, 3.0), 0.63, 0.035, 'glass')
    elif style in ('thai-gate', 'fortress-gate'):
        for x in (-1.2, 1.2):
            box('Gate pillar', (x, 0, 1.5), (0.35, 0.65, 3), 'panel' if style == 'thai-gate' else 'dark')
            box('Vertical light strip', (x, -0.34, 1.6), (0.075, 0.05, 2.5), accent)
        box('Gate cross beam', (0, 0, 3.1), (2.9, 0.8, 0.34), 'white')
        if style == 'thai-gate':
            for z, length in [(3.35, 3.15), (3.55, 2.4), (3.73, 1.65)]:
                box('Layered Thai roof', (0, 0, z), (length, 1.0, 0.18), 'yellow')
            for x in (-1.55, 1.55):
                beam('Upturned finial', (x, 0, 3.35), (x * 1.07, 0, 3.8), 0.1, 'yellow')
        else:
            box('Gate armored crown', (0, 0, 3.5), (2.3, 0.8, 0.48), 'steel')
            for x in (-0.5, 0, 0.5):
                box('Warning signal', (x, -0.44, 3.5), (0.14, 0.05, 0.22), 'yellow')
    elif style == 'ferris':
        for x in (-0.8, 0.8):
            beam('Wheel support', (x, 0, 0), (0, 0, 2.3), 0.16, 'white')
        ring('Ferris neon rim', (0, 0, 2.3), 1.85, 0.09, accent, True)
        ring('Ferris inner rim', (0, 0, 2.3), 1.6, 0.055, 'yellow', True)
        for i in range(8):
            angle = i * math.tau / 8
            x, z = math.cos(angle) * 1.8, 2.3 + math.sin(angle) * 1.8
            beam('Wheel spoke', (0, 0, 2.3), (x, 0, z), 0.06, 'white')
            box('Pastel gondola', (x, -0.05, z - 0.2), (0.42, 0.42, 0.4), ['cyan', 'yellow', 'green'][i % 3])
            box('Gondola window', (x, -0.27, z - 0.15), (0.25, 0.03, 0.2), 'glass', 0.005)
    elif style == 'carousel':
        cylinder('Ride pedestal', (0, 0, 0.2), 1.3, 0.4, 'white', vertices=16)
        cylinder('Central pole', (0, 0, 1.45), 0.15, 2.5, 'yellow')
        cylinder('Carousel canopy', (0, 0, 2.8), 1.5, 0.65, accent, top_radius=0.2, vertices=12)
        ring('Canopy golden trim', (0, 0, 2.5), 1.46, 0.07, 'yellow')
        for i in range(6):
            x, y = math.cos(i * math.tau / 6), math.sin(i * math.tau / 6)
            cylinder('Ride pole', (x, y, 1.4), 0.035, 2.2, 'yellow', vertices=6)
            orb('Stylized ride seat', (x, y, 0.85), (0.35, 0.18, 0.25), 'mint')
    elif style in ('stall', 'cart'):
        width = 2.3 if style == 'stall' else 1.6
        box('Food counter', (0, 0, 0.65), (width, 1.0, 1.05), 'panel')
        box('Countertop', (0, 0, 1.22), (width + 0.12, 1.12, 0.12), 'white')
        for x in (-width / 2 + 0.1, width / 2 - 0.1):
            cylinder('Awning pole', (x, 0.25, 1.75), 0.05, 1.4, 'steel', vertices=8)
        for i in range(8):
            box('Awning cloth stripe', (-width / 2 + (i + 0.5) * width / 8, 0, 2.38), (width / 8, 1.5, 0.13), accent if i % 2 else 'white', 0.008)
        box('Blank menu lightbox', (0, -0.54, 0.75), (width * 0.65, 0.03, 0.36), 'glass', 0.01)
        for x in (-0.4, 0.35):
            cylinder('Steaming cooking pot', (x, 0, 1.42), 0.2, 0.28, 'gray', vertices=12)
            ring('Pot rim', (x, 0, 1.57), 0.2, 0.028, 'steel')
        if style == 'cart':
            for x in (-0.52, 0.52):
                wheel = cylinder('Cart wheel', (x, -0.5, 0.22), 0.24, 0.12, 'dark')
                wheel.rotation_euler.x = math.pi / 2
    elif style == 'lantern':
        cylinder('Lantern pole', (0, 0, 1.7), 0.06, 3.4, 'steel', vertices=8)
        box('Lantern crossbar', (0, 0, 3.3), (2, 0.1, 0.1), 'steel')
        for x in (-0.75, 0, 0.75):
            cylinder('Paper lantern', (x, 0, 2.94), 0.23, 0.46, accent, top_radius=0.19, vertices=12)
            cylinder('Lantern base trim', (x, 0, 2.68), 0.1, 0.06, 'yellow')
    elif style in ('tree', 'vine'):
        cylinder('Toon trunk', (0, 0, 1.6), 0.25, 3.2, 'panel', top_radius=0.13, vertices=7)
        for i in range(5):
            angle = i * math.tau / 5
            x, y = math.cos(angle), math.sin(angle) * 0.6
            beam('Branch', (0, 0, 1.4 + i * 0.2), (x, y, 2.6 + i * 0.12), 0.11, 'panel')
            orb('Polygon canopy', (x * 0.8, y, 3.05 + i * 0.12), (1.0, 0.75, 0.9), 'green' if i % 2 else 'mint')
        if style == 'vine':
            for z in (0.6, 1.2, 1.8, 2.4):
                ring('Bioluminescent vine loop', (0, 0, z), 0.35, 0.065, 'glass')
    elif style in ('bio-pod', 'lab-tank', 'core'):
        radius = 0.65 if style != 'core' else 1.0
        cylinder('Reactor base', (0, 0, 0.2), radius + 0.2, 0.4, 'steel')
        cylinder('Luminous reactor tube', (0, 0, 1.6), radius, 2.4, 'glass')
        for z in (0.5, 1.25, 2.0, 2.75):
            ring('Tube reinforcement ring', (0, 0, z), radius + 0.025, 0.085, 'white')
        cylinder('Reactor cap', (0, 0, 2.95), radius + 0.15, 0.3, 'steel')
        for angle in (0, math.pi / 2, math.pi, math.pi * 1.5):
            x, y = math.cos(angle) * (radius + 0.08), math.sin(angle) * (radius + 0.08)
            box('Reactor spine', (x, y, 1.6), (0.1, 0.1, 2.65), accent)
        if style == 'core':
            ring('Core orbital ring', (0, 0, 2.1), 1.65, 0.12, 'yellow', True)
            ring('Core floor halo', (0, 0, 0.6), 1.45, 0.06, accent)
    elif style in ('watchtower', 'radar', 'crane'):
        if style == 'crane':
            for x in (-1, 1):
                box('Crane upright', (x, 0, 2), (0.28, 0.45, 4), 'yellow')
            box('Crane top beam', (0, 0, 4), (4.3, 0.55, 0.36), 'yellow')
            beam('Crane cable', (1.4, 0, 3.8), (1.4, 0, 1.8), 0.035, 'dark')
            ring('Crane hook', (1.4, 0, 1.65), 0.18, 0.045, 'steel', True)
        else:
            for x in (-0.7, 0.7):
                box('Tower leg', (x, 0, 1.3), (0.18, 0.6, 2.6), 'steel')
            beam('Tower diagonal brace', (-0.7, 0, 0.3), (0.7, 0, 2.5), 0.1, 'gray')
            box('Tower cabin', (0, 0, 3.0), (1.8, 1.35, 1), 'white')
            box('Cabin window', (0, -0.69, 3.05), (1.4, 0.04, 0.45), 'glass')
            box('Cabin roof', (0, 0, 3.65), (2.0, 1.6, 0.18), accent)
            if style == 'radar':
                ring('Radar dish rim', (0, 0, 4.3), 0.65, 0.13, 'gray', True)
                for angle in range(0, 180, 45):
                    a = math.radians(angle)
                    beam('Radar grid', (-math.cos(a) * .63, 0, 4.3 - math.sin(a) * .63), (math.cos(a) * .63, 0, 4.3 + math.sin(a) * .63), 0.04, 'steel')
    elif style in ('container', 'crates', 'server', 'obelisk'):
        if style == 'container':
            box('Cargo container', (0, 0, 1), (3, 1.6, 2), accent)
            for x in [i * .25 - 1.35 for i in range(12)]:
                box('Container corrugation', (x, -0.82, 1), (0.045, 0.035, 1.85), 'gray', 0.004)
        elif style == 'crates':
            for x, z in [(-.6, .55), (.6, .55), (0, 1.65)]:
                box('Supply crate', (x, 0, z), (1.0, 1, 1), 'panel')
                box('Supply crate stripe', (x, -.52, z), (.16, .04, .9), accent)
        else:
            box('Server monolith', (0, 0, 1.6), (1.0, .75, 3.2), 'dark')
            for i in range(7):
                box('Server status slot', (0, -.39, .3 + i * .4), (.72, .03, .1), 'glass' if i % 2 else accent, .005)
            if style == 'obelisk':
                beam('Abstract faction chevron left', (-.38, -.43, 2.7), (0, -.43, 2.2), .10, accent)
                beam('Abstract faction chevron right', (.38, -.43, 2.7), (0, -.43, 2.2), .10, accent)
    elif style == 'pipes':
        for x in (-.65, 0, .65):
            cylinder('Industrial riser', (x, 0, 1.3), .22, 2.6, 'gray')
            for z in (.35, 1.4, 2.5):
                ring('Pipe coupling', (x, 0, z), .23, .05, 'yellow')
        box('Pipe manifold base', (0, 0, .15), (2.2, 1.2, .3), 'steel')
    elif style == 'console':
        box('Console base', (0, 0, .6), (1.5, .8, 1.2), 'white')
        screen = box('Console luminous screen', (0, -.1, 1.42), (1.35, .08, .65), 'glass')
        screen.rotation_euler.x = math.radians(-25)
        for x in (-.35, 0, .35):
            cylinder('Control button', (x, -.35, 1.25), .07, .06, accent, vertices=8)
    else:
        raise ValueError('Unknown prop style: ' + style)


def build_module(spec):
    pieces.clear()
    length, depth, thick = spec['length'], spec.get('depth', CONFIG['module_depth']), spec['thickness']
    accent, surface, kind = spec['accent'], spec['surface'], spec['kind']
    if kind == 'prop':
        build_prop(spec)
    elif kind in ('pillar', 'wall'):
        box('Armored white chassis', (0, 0, -thick / 2), (length, depth, thick), 'white')
    else:
        box('Armored white chassis', (0, 0, -(thick + 0.06) / 2), (length, depth, thick - 0.06), 'white')
    if kind == 'prop':
        pass
    elif kind in ('pillar', 'wall'):
        for sign in (-1, 1):
            box('Inset painted side', (0, sign * (depth / 2 + 0.006), -thick / 2), (length * 0.72, 0.025, thick * 0.76), 'gray')
            box('Colored vertical identifier', (-length * 0.24, sign * (depth / 2 + 0.024), -thick / 2), (0.11, 0.016, thick * 0.70), accent, 0.006)
            for z in (-0.26, -thick + 0.26):
                box('Edge inset', (0, sign * (depth / 2 + 0.024), z), (length * 0.65, 0.016, 0.07), 'dark', 0.005)
    else:
        # Chassis top is z=0. Insets and lane decals sit below the collision top.
        box('Deck recess', (0, 0, -0.043), (length - 0.12, depth - 0.18, 0.020), 'dark', 0.005)
        for sign in (-1, 1):
            box('Raised perimeter edge', (0, sign * (depth / 2 - 0.055), -0.025), (length, 0.11, 0.05), 'white', 0.008)
            box('Raised end frame', (sign * (length / 2 - 0.055), 0, -0.025), (0.11, depth - 0.16, 0.05), 'white', 0.008)
        segment_count = max(1, math.ceil(length / 1.0))
        seg = (length - 0.26) / segment_count
        for i in range(segment_count):
            x = -(length - 0.26) / 2 + seg * (i + 0.5)
            box('Inset deck tile', (x, 0, -0.014), (seg - 0.025, depth - 0.35, 0.024), surface, 0.009)
        for sign in (-1, 1):
            y = sign * (depth / 2 - 0.09)
            box('Top edge stripe', (0, y, -0.009), (length - 0.16, 0.075, 0.014), accent, 0.004)
            side_y = sign * (depth / 2 + 0.012)
            box('Side chassis inset', (0, side_y, -thick * 0.55), (length - 0.16, 0.035, thick * 0.46), 'gray', 0.01)
            box('Long color band', (0, side_y + sign * 0.020, -thick * 0.35), (length - 0.18, 0.02, 0.08), accent, 0.005)
            box('Bright painted edge', (0, side_y + sign * 0.021, -0.05), (length - 0.14, 0.02, 0.025), 'highlight', 0.003)
            for i in range(segment_count):
                x = -length / 2 + (i + 0.5) * length / segment_count
                box('Vent recess', (x, side_y + sign * 0.026, -thick * 0.70), (0.30, 0.025, 0.10), 'dark', 0.007)
                for k in range(3):
                    box('Vent fin', (x - 0.095 + k * 0.095, side_y + sign * 0.042, -thick * 0.70), (0.025, 0.012, 0.075), 'steel', 0.003)
        for sign in (-1, 1):
            x = sign * (length / 2 - 0.10)
            box('Join end cap', (x, 0, -0.05), (0.08, depth - 0.15, 0.085), 'gray', 0.01)
            box('End safety paint', (x, 0, -0.012), (0.085, 0.52, 0.02), 'hazard', 0.002)
        if surface == 'road':
            for i in range(segment_count):
                x = -length / 2 + (i + 0.5) * length / segment_count
                box('Road center dash', (x, 0, -0.0008), (0.48, 0.075, 0.003), 'yellow', 0)
            for sign in (-1, 1):
                box('Road shoulder line', (0, sign * (depth / 2 - 0.36), -0.0008), (length - 0.30, 0.035, 0.003), 'highlight', 0)
        if kind in ('platform', 'bridge'):
            box('Underside spine', (0, 0, -thick - 0.07), (length * 0.70, depth * 0.44, 0.15), 'dark', 0.018)
            for sign in (-1, 1):
                box('Underside accent', (sign * length * 0.27, 0, -thick - 0.14), (0.24, depth * 0.46, 0.035), accent, 0.006)
    if kind == 'ramp':
        # Shear all vertices together, preserving exactly matching UVs and lane details.
        rise = spec.get('rise', 1)
        for ob in pieces:
            for vertex in ob.data.vertices:
                x = vertex.co.x + ob.location.x
                vertex.co.z += (x / length + 0.5) * rise
            ob.data.update()
    bpy.ops.object.select_all(action='DESELECT')
    for ob in pieces:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = spec['id']
    # Uniform pivots at top center, regardless of chassis dimensions.
    scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for coll in list(ob.users_collection):
        coll.objects.unlink(ob)
    library.objects.link(ob)
    ob['module_id'] = spec['id']
    ob['walkable'] = kind not in ('wall', 'pillar', 'prop')
    ob['length_m'] = length
    ob['depth_m'] = depth
    ob['surface'] = surface
    ob['collision_top'] = 0.0
    collider = {'shape': 'ramp' if kind == 'ramp' else 'box', 'min': [-length / 2, -thick, -depth / 2], 'max': [length / 2, 0, depth / 2], 'walkable': ob['walkable']}
    if kind == 'prop':
        bounds = [vertex.co for vertex in ob.data.vertices]
        collider['min'] = [min(v.x for v in bounds), min(v.z for v in bounds), -max(v.y for v in bounds)]
        collider['max'] = [max(v.x for v in bounds), max(v.z for v in bounds), -min(v.y for v in bounds)]
    if kind == 'ramp':
        collider['rise'] = spec.get('rise', 1)
        collider['max'][1] = collider['rise']
        collider['vertices'] = [[x, y + (x / length + 0.5) * collider['rise'], z] for x in (-length / 2, length / 2) for z in (-depth / 2, depth / 2) for y in (-thick, 0)]
    manifest['modules'][spec['id']] = {'file': 'glb/' + spec['id'] + '.glb', 'kind': kind, 'length': length, 'depth': depth, 'thickness': thick, 'accent': accent, 'surface': surface, 'pivot': 'bottom center' if kind == 'prop' else 'top center', 'collider': collider, 'triangles': sum(len(f.vertices) - 2 for f in ob.data.polygons)}
    modules[spec['id']] = ob
    export_selection(BASE / 'glb' / (spec['id'] + '.glb'))
    print('EXPORTED', spec['id'], flush=True)


def export_selection(path):
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_animations=False, export_extras=True, export_materials='EXPORT', export_texcoords=True)


for spec in CONFIG['modules']:
    build_module(spec)

level_collection = bpy.data.collections.new('01_LEVEL_DEMO')
scene.collection.children.link(level_collection)
instance_manifest = []
for index, item in enumerate(CONFIG['level']['instances']):
    source = modules[item['module']]
    ob = bpy.data.objects.new(f'{index:02d}_' + source.name, source.data)
    level_collection.objects.link(ob)
    x, y, z = item['position']
    ob.location = (x, -z, y)
    ob['module_id'] = item['module']
    ob['decor_only'] = item.get('decor_only', False)
    instance_manifest.append({'id': ob.name, **item})
bpy.ops.object.select_all(action='DESELECT')
for ob in level_collection.objects:
    ob.select_set(True)
bpy.context.view_layer.objects.active = list(level_collection.objects)[0]
export_selection(BASE / 'glb' / (CONFIG['level']['id'] + '.glb'))
manifest['level'] = {**CONFIG['level'], 'file': 'glb/' + CONFIG['level']['id'] + '.glb', 'instances': instance_manifest}

# A live Geometry Nodes tool for authoring repeated platforms without rerunning Python.
generator_collection = bpy.data.collections.new('04_LIVE_GEOMETRY_NODES_TOOL')
scene.collection.children.link(generator_collection)
generator = bpy.data.objects.new('LIVE_Platform_Array_EDIT_MODIFIER', bpy.data.meshes.new('Generator carrier'))
generator_collection.objects.link(generator)
generator.location = (0, 8, 0)
group = bpy.data.node_groups.new('SciFi Platform Array | count spacing rise', 'GeometryNodeTree')
group.interface.new_socket(name='Geometry', in_out='OUTPUT', socket_type='NodeSocketGeometry')
for name, socket_type, default, low, high in [('Count', 'NodeSocketInt', 6, 1, 64), ('Spacing X', 'NodeSocketFloat', 3.8, 1, 12), ('Step Height', 'NodeSocketFloat', 0.45, -2, 2)]:
    socket = group.interface.new_socket(name=name, in_out='INPUT', socket_type=socket_type)
    socket.default_value, socket.min_value, socket.max_value = default, low, high
object_socket = group.interface.new_socket(name='Module', in_out='INPUT', socket_type='NodeSocketObject')
object_socket.default_value = modules['platform-blue-3m']
nodes, links = group.nodes, group.links
inputs = nodes.new('NodeGroupInput')
inputs.location = (-600, 0)
vector = nodes.new('ShaderNodeCombineXYZ')
vector.location = (-380, 0)
links.new(inputs.outputs['Spacing X'], vector.inputs['X'])
links.new(inputs.outputs['Step Height'], vector.inputs['Z'])
line = nodes.new('GeometryNodeMeshLine')
line.mode = 'OFFSET'
line.location = (-150, 80)
links.new(inputs.outputs['Count'], line.inputs['Count'])
links.new(vector.outputs[0], line.inputs['Offset'])
info = nodes.new('GeometryNodeObjectInfo')
info.transform_space = 'ORIGINAL'
info.inputs['As Instance'].default_value = True
info.location = (-150, -160)
links.new(inputs.outputs['Module'], info.inputs['Object'])
instances = nodes.new('GeometryNodeInstanceOnPoints')
instances.location = (100, 80)
links.new(line.outputs['Mesh'], instances.inputs['Points'])
links.new(info.outputs['Geometry'], instances.inputs['Instance'])
realize = nodes.new('GeometryNodeRealizeInstances')
realize.location = (310, 80)
links.new(instances.outputs[0], realize.inputs[0])
out = nodes.new('NodeGroupOutput')
out.location = (520, 80)
links.new(realize.outputs[0], out.inputs['Geometry'])
modifier = generator.modifiers.new('Change Count / Spacing / Height / Module', 'NODES')
modifier.node_group = group
generator_collection.hide_render = True
generator['instructions'] = 'Choose any library module; edit Count, Spacing X and Step Height. Apply modifier before manual GLB export.'

library.hide_render = True
library.hide_viewport = True
world = bpy.data.worlds.new('Bright pale studio')
world.use_nodes = True
world.node_tree.nodes['Background'].inputs[0].default_value = (0.60, 0.75, 0.82, 1)
world.node_tree.nodes['Background'].inputs[1].default_value = 0.65
scene.world = world
bpy.ops.object.light_add(type='AREA', location=(10, -10, 14))
light = bpy.context.object
light.name = 'Soft daylight'
light.data.energy, light.data.size = 1800, 12
light.rotation_euler = (Vector((10, 0, 0)) - light.location).to_track_quat('-Z', 'Y').to_euler()
bpy.ops.object.camera_add(location=(17, -36, 17))
camera = bpy.context.object
camera.name = 'Level overview camera'
camera.data.type = 'ORTHO'
level_length = CONFIG['level']['bounds'][1] - CONFIG['level']['bounds'][0]
level_center = sum(CONFIG['level']['bounds']) / 2
camera.data.ortho_scale = level_length + 6
camera.location = (level_center, -42, 20)
camera.rotation_euler = (Vector((level_center, 0, 1.0)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
scene.camera = camera
scene.cycles.samples = 16
scene.render.resolution_x, scene.render.resolution_y = 1600, 720
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.film_transparent = False
scene.render.filepath = str(BASE / 'previews/level-overview.png')
manifest['atlas'] = {'file': 'textures/zone-atlas.png', 'size': [SIZE, SIZE], 'cells': CELLS, 'inset_per_cell': 0.025, 'source': 'Blender procedural brush shaders, emission-baked'}
(BASE / 'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
# Store this script and its editable configuration inside the blend as well.
for filename in ('build_level.py', 'kit-config.json'):
    text = bpy.data.texts.new(filename)
    text.write((BASE / filename).read_text(encoding='utf-8'))
bpy.ops.object.select_all(action='DESELECT')
for ob in level_collection.objects:
    ob.select_set(True)
bpy.context.view_layer.objects.active = list(level_collection.objects)[0]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            area.spaces.active.region_3d.view_distance = level_length
            area.spaces.active.region_3d.view_location = (level_center, 0, 1)
            area.spaces.active.region_3d.view_rotation = camera.rotation_euler.to_quaternion()
            area.spaces.active.shading.type = 'MATERIAL'
builder_text = bpy.data.texts.new('shared_build_zone.py')
builder_text.write(Path(__file__).read_text(encoding='utf-8'))
bpy.ops.wm.save_as_mainfile(filepath=str(BASE / 'level-source.blend'))
if not args.no_render:
    bpy.ops.render.render(write_still=True)
    # Individual module contact sheet, each displayed at a consistent scale.
    level_collection.hide_render = True
    library.hide_render = False
    library.hide_viewport = False
    for i, ob in enumerate(modules.values()):
        ob.location = ((i % 4) * 7, (i // 4) * 5.0, 0)
    camera.location = (10, -25, 30)
    camera.rotation_euler = (Vector((10, 7.5, 0.4)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
    camera.data.ortho_scale = 31
    light.location = (10, -5, 18)
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1100
    scene.render.filepath = str(BASE / 'previews/module-catalog.png')
    bpy.ops.render.render(write_still=True)
print('KIT COMPLETE', BASE, flush=True)
