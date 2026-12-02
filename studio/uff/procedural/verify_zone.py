"""Blender source audit; run with a generated level-source.blend loaded."""
import json
from pathlib import Path
import bpy

base = Path(bpy.data.filepath).parent
config = json.loads((base/'kit-config.json').read_text(encoding='utf-8'))
report = {'blender': bpy.app.version_string, 'checks': {}}
checks = report['checks']
atlas = bpy.data.images.get('SciFi handpainted procedural atlas')
checks['packedAtlas'] = bool(atlas and atlas.packed_file)
checks['proceduralMaterials'] = len([m for m in bpy.data.materials if m.name.startswith('PROC_')]) == 16
checks['moduleCount'] = len(bpy.data.collections['02_MODULE_LIBRARY'].objects) == len(config['modules'])
checks['embeddedSource'] = bpy.data.texts.get('shared_build_zone.py') is not None
generator = bpy.data.objects['LIVE_Platform_Array_EDIT_MODIFIER']
modifier = generator.modifiers[0]
socket = next(s for s in modifier.node_group.interface.items_tree if s.name == 'Count')
samples = []
for count in (2, 7):
    modifier[socket.identifier] = count
    generator.update_tag()
    bpy.context.view_layer.update()
    evaluated = generator.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    samples.append({'count': count, 'vertices': len(mesh.vertices), 'uv_layers': len(mesh.uv_layers)})
    evaluated.to_mesh_clear()
checks['liveGeometryNodes'] = samples[0]['vertices'] > 0 and samples[1]['vertices'] * 2 == samples[0]['vertices'] * 7
checks['geometryNodesUV'] = all(s['uv_layers'] > 0 for s in samples)
report['samples'] = samples
(base/'qa-source.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
print(json.dumps(report), flush=True)
if not all(checks.values()):
    raise RuntimeError('Source audit failed')
