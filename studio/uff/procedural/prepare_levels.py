"""Create editable zone configs and preview pages. Does not generate raster artwork."""
import copy
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / 'scifi-kit'
THEMES = [
    {'number': 2, 'slug': 'neo-ayutthaya', 'title': 'อยุธยาไฮเทค', 'en': 'NEO AYUTTHAYA', 'style': 'brick', 'props': ['prang', 'thai-gate'],
     'scene': 'an imagined high-tech Ayutthaya old city in Thailand: recognizable Thai prang towers, weathered terracotta brick temple ruins, layered Thai roofs with upturned finials, golden cornices, peaceful riverfront, elegant cyan holographic rings and small futuristic additions integrated respectfully into the ancient architecture',
     'palette': 'warm terracotta brick, sandstone cream, antique gold, jade green and luminous cyan, bright warm morning',
     'base': [0.70,0.55,0.34], 'gray': [0.37,0.31,0.23], 'dark': [0.10,0.075,0.055], 'panel': [0.51,0.20,0.10], 'accent': [0.035,0.60,0.65], 'green': [0.10,0.40,0.22]},
    {'number': 3, 'slug': 'amusement-park', 'title': 'สวนสนุกแห่งอนาคต', 'en': 'NEON FUNFAIR', 'style': 'panel', 'props': ['ferris', 'carousel'],
     'scene': 'a beautiful futuristic amusement park with a giant ferris wheel, looping roller coaster silhouettes, playful carousel pavilions, rounded candy-colored towers, colorful pennants and softly glowing decorative rings',
     'palette': 'cream white, candy pink, turquoise, sunny yellow and mint green, bright cheerful afternoon',
     'base': [0.87,0.82,0.74], 'gray': [0.32,0.38,0.48], 'dark': [0.075,0.10,0.19], 'panel': [0.72,0.87,0.83], 'accent': [0.85,0.14,0.38], 'green': [0.13,0.64,0.46]},
    {'number': 4, 'slug': 'street-foods', 'title': 'ตลาด Street Foods', 'en': 'STREET FOOD DISTRICT', 'style': 'brick', 'props': ['stall', 'cart', 'lantern'],
     'scene': 'a welcoming Thai street food market district in a near-future city: colorful striped food stall awnings, small tiled shophouses, cooking cart silhouettes, hanging paper lanterns, overhead cable strings, rounded rooftop ventilation, a few clean futuristic kiosks; all signs are blank graphic color blocks',
     'palette': 'warm cream, terracotta, chili coral, golden yellow, teal and mint, bright golden-hour atmosphere',
     'base': [0.85,0.73,0.49], 'gray': [0.39,0.31,0.22], 'dark': [0.10,0.075,0.07], 'panel': [0.56,0.37,0.23], 'accent': [0.90,0.19,0.09], 'green': [0.12,0.53,0.35]},
    {'number': 5, 'slug': 'bio-forest', 'title': 'ป่าไบโอเทค', 'en': 'BIO FOREST', 'style': 'wood', 'props': ['tree', 'vine', 'bio-pod'],
     'scene': 'a lush minimal-toon tropical forest with tiered rounded tree canopies, tall stylized trunks, distant forested hills, vines and fern silhouettes; tiny elegant abandoned biotech research pods and restrained luminous cyan plants blend into the wilderness',
     'palette': 'leaf green, mint, moss olive, warm wood brown, pale cyan and cream, bright sunlit morning with gentle mist',
     'base': [0.56,0.63,0.36], 'gray': [0.22,0.30,0.12], 'dark': [0.045,0.11,0.035], 'panel': [0.32,0.16,0.055], 'accent': [0.035,0.52,0.60], 'green': [0.075,0.39,0.12]},
    {'number': 6, 'slug': 'military-base', 'title': 'ฐานทัพ', 'en': 'SECURITY BASE', 'style': 'panel', 'props': ['radar', 'watchtower', 'crates'],
     'scene': 'a stylized high-tech military security base with modular olive-and-white hangars, radar dishes, watchtowers, communication antennae, concrete blast walls and supply crates; clean graphic silhouettes, entirely fictional architecture, no soldiers or combat',
     'palette': 'olive green, warm gray concrete, pale steel, caution yellow and restrained turquoise, clear bright daylight',
     'base': [0.42,0.49,0.32], 'gray': [0.22,0.28,0.17], 'dark': [0.05,0.075,0.045], 'panel': [0.38,0.44,0.29], 'accent': [0.18,0.54,0.61], 'green': [0.25,0.37,0.10]},
    {'number': 7, 'slug': 'industrial-docks', 'title': 'ท่าเรืออุตสาหกรรมลับ', 'en': 'SHADOW DOCKS', 'style': 'panel', 'props': ['crane', 'container', 'pipes'],
     'scene': 'a science-fiction industrial harbor used by a secret villain organization: enormous cargo crane silhouettes, neatly stacked shipping containers, elevated pipelines, modular warehouses, distant docked cargo ship silhouettes and a calm coastal skyline; subtle mysterious atmosphere but clear beautiful readable toon art',
     'palette': 'steel blue gray, sea turquoise, desaturated rust orange, caution yellow and cream, pale bright hazy coastal afternoon',
     'base': [0.57,0.65,0.68], 'gray': [0.24,0.33,0.38], 'dark': [0.045,0.085,0.12], 'panel': [0.30,0.43,0.48], 'accent': [0.79,0.24,0.075], 'green': [0.08,0.49,0.41]},
    {'number': 8, 'slug': 'secret-laboratory', 'title': 'แล็บลับองค์กรร้าย', 'en': 'COVERT LAB', 'style': 'panel', 'props': ['lab-tank', 'server', 'console'],
     'scene': 'the secret futuristic research campus of a fictional villain organization: white modular laboratory towers, immense translucent cyan reactor tubes, violet luminous conduits, rounded observatories, clean elevated glass connections and antenna arrays; elegant minimal science-fiction shapes with a mysterious mood',
     'palette': 'cool laboratory white, light gray, lavender violet, cyan glass, pale mint and warm amber, luminous blue-hour sky yet bright readable structures',
     'base': [0.74,0.79,0.85], 'gray': [0.30,0.34,0.45], 'dark': [0.045,0.045,0.11], 'panel': [0.57,0.66,0.76], 'accent': [0.40,0.13,0.75], 'green': [0.14,0.60,0.42]},
    {'number': 9, 'slug': 'villain-core', 'title': 'ป้อมแกนกลางองค์กรร้าย', 'en': 'SYNDICATE CORE', 'style': 'panel', 'props': ['core', 'fortress-gate', 'obelisk'],
     'scene': 'the grand final headquarters fortress of a fictional villain syndicate: imposing tiered charcoal sci-fi towers, an enormous ring-shaped central energy reactor, angular fortified gates, vertical crimson light channels, golden warning trims and a few toxic-lime energy conduits; abstract chevron architecture instead of any real symbols',
     'palette': 'charcoal graphite, cool slate, crimson red, glowing amber, toxic lime and pale lavender sky, cinematic twilight but clear minimal toon readability',
     'base': [0.20,0.25,0.32], 'gray': [0.09,0.12,0.18], 'dark': [0.018,0.022,0.042], 'panel': [0.10,0.15,0.22], 'accent': [0.86,0.025,0.045], 'green': [0.28,0.66,0.075]},
]

base_config = json.loads((TEMPLATE / 'kit-config.json').read_text())
all_levels = []
for theme in THEMES:
    number = theme['number']
    folder = ROOT / f"level-{number:02d}-{theme['slug']}"
    folder.mkdir(exist_ok=True)
    for sub in ('parallax', 'glb', 'previews', 'textures'):
        (folder / sub).mkdir(exist_ok=True)
    cfg = copy.deepcopy(base_config)
    cfg['seed'] = 13000 + number * 127
    cfg['atlas_size'] = 1024
    cfg['surface_style'] = theme['style']
    cfg['theme'] = {'number': number, 'name': theme['title'], 'slug': theme['slug'], 'label': theme['en']}
    cfg['colors'] = {key: theme[src] + [1] for key, src in [('white','base'),('gray','gray'),('dark','dark'),('panel','panel'),('cyan','accent'),('green','green')]}
    cfg['colors']['road'] = [c * 0.75 for c in theme['gray']] + [1]
    cfg['colors']['steel'] = [c * 0.85 for c in theme['gray']] + [1]
    cfg['colors']['grate'] = [c * 0.80 for c in theme['gray']] + [1]
    cfg['colors']['mint'] = [min(1, c * 1.2 + 0.07) for c in theme['green']] + [1]
    cfg['props'] = theme['props']
    for style in theme['props']:
        cfg['modules'].append({'id': 'prop-' + style, 'kind': 'prop', 'style': style, 'length': 3.2, 'depth': 1.8, 'thickness': 4.5, 'accent': 'cyan', 'surface': 'panel'})
    rng = random.Random(cfg['seed'])
    instances, gaps, ramps = [], [], []
    x, height = 0, 0
    count = 13 + number
    for i in range(count):
        if i in (4, 10):
            module = 'ramp-road-4m'
            ramps.append({'x': x, 'low': height, 'high': height + 1})
        else:
            module = rng.choice(['ground-panel-4m', 'ground-road-4m', 'ground-grate-4m'])
        instances.append({'module': module, 'position': [round(x, 2), height, 0]})
        if module == 'ramp-road-4m':
            height += 1
        if i in (7, 13, 18) and i < count - 1:
            gap = round(1.25 + (number - 2) * 0.05, 2)
            gaps.append({'left': round(x + 2,2), 'right': round(x + 2 + gap,2), 'height': height})
            x += gap
        x += 4
    # Optional upper route; all ground-gap launch points have clear headroom.
    for i in range(0, 3):
        px = 5 + i * 4 + (number % 3) * .25
        instances.append({'module': ['platform-blue-3m','platform-yellow-3m','platform-green-3m'][i], 'position': [px, [1.3,2.45,3.4][i], 0]})
    instances.append({'module': 'bridge-grate-6m', 'position': [17.5, 3.4, 0]})
    instances.append({'module': 'platform-grate-3m', 'position': [25, 2.4, 0]})
    # Place props behind the run lane; alternate silhouettes rather than reusing a flat wall.
    for i in range(1, count, 3):
        ground = instances[i]
        style = theme['props'][(i // 3) % len(theme['props'])]
        instances.append({'module': 'prop-' + style, 'position': [ground['position'][0], ground['position'][1], -2.0 - (i % 2) * .45], 'decor_only': True})
    cfg['level'] = {'id': f'level-{number:02d}', 'spawn': [-1,0,0], 'run_speed': 5, 'jump_speed': 8, 'gravity': 18, 'bounds': [-2, round(x-2,2)], 'gaps': gaps, 'ramps': ramps, 'instances': instances}
    cfg['parallax'] = {'far': {'image':'parallax/far.png','factor':.12,'alpha':False}, 'near': {'image':'parallax/near.png','factor':.30,'alpha':True}, 'repeat':'mirrored'}
    (folder / 'kit-config.json').write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding='utf-8')
    launcher = '''"""Run with Blender: blender -b --python build_level.py."""
import runpy
import sys
from pathlib import Path
base = Path(__file__).resolve().parent
extra = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
sys.argv = ['build_zone.py', '--', '--config', str(base/'kit-config.json'), *extra]
runpy.run_path(str(base.parent/'procedural/build_zone.py'), run_name='__main__')
'''
    (folder / 'build_level.py').write_text(launcher, encoding='utf-8')
    html = (TEMPLATE/'index.html').read_text(encoding='utf-8')
    html = html.replace('UFF / SCI-FI CITY', f"{number:02d} / {theme['en']}")
    html = html.replace('UFF · Sci-fi Platform Kit', theme['title'] + ' · UFF')
    html = html.replace('Modular 2.5D platform kit · White / Cyan / Yellow / Green', theme['title'] + ' · Procedural 2.5D level')
    html = html.replace('12 modules · 2 parallax layers', f"{len(cfg['modules'])} modules · 2 parallax layers")
    html = html.replace('parallax/city-far.png', 'parallax/far.png').replace('parallax/city-near.png','parallax/near.png')
    html = html.replace('scifi-platform-kit.blend','level-source.blend').replace('glb/level-demo.glb',f'glb/level-{number:02d}.glb')
    html = html.replace('src="preview.js"','src="../procedural/zone-preview.js"')
    html = html.replace('พื้นถนน · พื้นตะแกรง · ทางลาด · แพลตฟอร์มแยกชิ้น',theme['title'] + ' · <a href="../levels.html">เลือกด่านอื่น</a>')
    (folder/'index.html').write_text(html, encoding='utf-8')
    (folder/'.gitignore').write_text('*.blend1\n*.blend2\n', encoding='utf-8')
    prompt_base = f"Use case: stylized-concept. Production game background sprite, 3:1 ultra-wide horizontal panorama. Theme: {theme['scene']}. Color and mood: {theme['palette']}. Style: beautiful handpainted minimal toon, clean simplified cel-shaded shapes, polished game art, side-on composition for a 2.5D side-scrolling platformer. Architecture or vegetation occupies lower half, varied silhouette heights, every base aligned to one flat horizontal baseline at the image bottom. No characters, no vehicles in foreground, no gameplay platforms, no text, no lettering, no logo, no watermark, no frame. Left and right edges end at similar low silhouette heights. "
    prompts = {'tool':'built-in image_gen.imagegen', 'far': {'transparent_background':False,'file':'far.png','prompt':prompt_base+'This is the FAR distant background layer only: pale atmospheric silhouettes, softly colored matching sky with a few simple clouds above, generous empty sky in upper half, low detail and soft contrast. No near structures.'}, 'near': {'transparent_background':True,'file':'near.png','prompt':prompt_base+'This is the NEAR skyline sprite layer only: stronger contrast than the far layer but still bright clean readable minimal toon. TRUE transparent alpha background above and around all silhouettes; no sky, no clouds, no colored backdrop, no ground plane, no water plane. Empty transparent upper half. Keep silhouettes crisp with no isolated speckles or stray pixels.'}}
    (folder/'parallax/prompts.json').write_text(json.dumps(prompts,ensure_ascii=False,indent=2),encoding='utf-8')
    (folder/'README.md').write_text(f'''# ด่าน {number}: {theme['title']}

- [Blender procedural](level-source.blend) · [ด่าน GLB](glb/level-{number:02d}.glb)
- [ลองเล่น](index.html) · [ภาพด่าน](previews/level-overview.png) · [โมดูลแยกชิ้น](glb/)
- Parallax 2 ชั้น: [Far](parallax/far.png) / [Near โปร่งใส](parallax/near.png)
- [config](kit-config.json) · [manifest และ collision](manifest.json)

ธีม: {theme['scene']}

มี terrain 12 แบบและ prop เฉพาะโซน {len(theme['props'])} แบบ: {', '.join(theme['props'])} ความยาวด่านประมาณ {round(x,1)} เมตร เป็น visual asset พร้อม collider metadata เอนจินต้องสร้าง physics collider เอง

แก้ seed, colors, surface_style, modules และ instances ใน config แล้วรัน `blender -b --python build_level.py` จากโฟลเดอร์นี้ builder ที่ใช้ร่วมกันอยู่ใน `../procedural/build_zone.py` และฝังสำเนาไว้ใน Text Editor ของ `.blend` แต่ละด่าน จึงมี source ให้ตรวจหรือปรับต่อได้ ตัว builder สร้าง output ใหม่; บันทึกไฟล์ที่แก้ด้วยมือแยกชื่อก่อนรันซ้ำ

ใน Blender ใช้ collection `01_LEVEL_DEMO`, `02_MODULE_LIBRARY`, `03_PROCEDURAL_SHADER_SOURCES`, `04_LIVE_GEOMETRY_NODES_TOOL` เช่นเดียวกับด่านแรก ปรับ Count / Spacing X / Step Height / Module ใน Geometry Nodes ได้ Terrain pivot กลางด้านบน, prop pivot กลางฐาน แกน GLB/JSON: X วิ่ง, Y ขึ้น, Z ความลึก; Blender: X วิ่ง, Z ขึ้น, Y ความลึก ภาพใกล้/ไกลใช้ mirrored repeat ปัจจัย 0.30/0.12 ภาพสร้างด้วย built-in imagegen; [prompt ฉบับเต็ม](parallax/prompts.json)

เปิด preview ผ่าน HTTP server จากราก repository: `python -m http.server 8765` แล้วเปิด `/studio/uff/{folder.name}/` ใช้ A/D, ลูกศร, Space และ R ตัวละครใช้ `../1-improved.glb` และ Three.js 0.180.0 จาก CDN ต้องมีอินเทอร์เน็ตในการโหลดไลบรารี

ผลตรวจ: [validation.json](validation.json) · [qa-results.json](qa-results.json)
''',encoding='utf-8')
    all_levels.append({'number':number,'folder':folder.name,'title':theme['title'],'label':theme['en'],'module_count':len(cfg['modules']),'length':round(x,1)})
(ROOT/'levels-catalog.json').write_text(json.dumps(all_levels,ensure_ascii=False,indent=2),encoding='utf-8')
print('PREPARED',len(all_levels),'levels')
