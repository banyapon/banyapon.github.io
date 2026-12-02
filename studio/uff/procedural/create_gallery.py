"""Build a static selection page from the saved level catalog and artwork."""
from pathlib import Path
import html
import json

root = Path(__file__).resolve().parent.parent
levels = json.loads((root/'levels-catalog.json').read_text(encoding='utf-8'))
cards = []
for level in levels:
    folder, number = level['folder'], level['number']
    cards.append(f'''<article class="card">
      <a class="picture" href="{folder}/"><img src="{folder}/parallax/far.png" alt="{html.escape(level['title'])}" loading="lazy"><span class="number">{number:02d}</span></a>
      <div class="body"><p class="label">{level['label']}</p><h2>{level['title']}</h2><p class="meta">{level['module_count']} modules · {level['length']} m · 2 parallax layers</p>
      <div class="links"><a class="play" href="{folder}/">เล่นด่าน →</a><a href="{folder}/level-source.blend" download>Blender ↓</a><a href="{folder}/glb/level-{number:02d}.glb" download>GLB ↓</a><a href="{folder}/README.md">คู่มือ</a></div></div></article>''')
page = '''<!doctype html><html lang="th"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>UFF · Worlds 02—09</title><link rel="icon" href="data:,"><style>
*{box-sizing:border-box}body{margin:0;background:#f5f5ef;color:#203337;font:15px/1.6 system-ui,sans-serif}a{color:inherit}header,main,footer{max-width:1240px;margin:auto;padding:35px 35px}header{padding-top:55px}.eyebrow{font-size:12px;letter-spacing:3px;color:#68837a}h1{font-size:clamp(32px,5vw,64px);line-height:1.12;letter-spacing:-2px;margin:20px 0 16px;font-weight:650}header p{color:#71847d;max-width:650px}nav{display:flex;gap:12px;flex-wrap:wrap;margin-top:25px}nav a{padding:9px 16px;border:1px solid #c7d4ca;border-radius:30px;text-decoration:none;font-size:12px}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:28px}main{padding-top:8px}.card{background:#fff;border:1px solid #e2e8df;border-radius:18px;overflow:hidden;box-shadow:0 7px 22px #233a2a05}.picture{display:block;position:relative;aspect-ratio:2.65;overflow:hidden;background:#bedcda}.picture img{width:100%;height:100%;object-fit:cover;transition:transform .35s}.picture:hover img{transform:scale(1.035)}.number{position:absolute;left:18px;top:18px;background:#ffffffcf;backdrop-filter:blur(5px);border:1px solid #fff;padding:6px 13px;border-radius:12px;font-size:18px}.body{padding:22px 24px}.label{font-size:10px;letter-spacing:2px;color:#6e8b7f;margin:0}h2{font-size:23px;margin:4px 0 5px;font-weight:650}.meta{font-size:12px;color:#819188;margin:0}.links{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin-top:20px}.links a{font-size:12px;text-decoration:none;padding:8px 11px;border:1px solid #d5e1d8;border-radius:9px}.links .play{background:#234d41;color:#fff;border-color:#234d41}footer{font-size:12px;color:#819188;border-top:1px solid #dce5da;margin-top:15px}@media(max-width:700px){header,main,footer{padding-left:20px;padding-right:20px}.grid{grid-template-columns:1fr;gap:20px}header{padding-top:35px}h1{letter-spacing:-1px}.body{padding:19px}}
</style></head><body><header><div class="eyebrow">UFF / WORLD SELECT</div><h1>Eight zones.<br>One dangerous journey.</h1><p>จากเมืองเก่าอยุธยาไฮเทค ผ่านสวนสนุก ตลาด และป่า ไปถึงฐานทัพ ท่าเรือลับ แล็บทดลอง และป้อมองค์กรร้าย</p><nav><a href="scifi-kit/">01 · Sci-fi City</a><a href="README-LEVELS.md">คู่มือสร้างด่าน</a><a href="levels-catalog.json">รายการไฟล์</a></nav></header><main><div class="grid">CARDS</div></main><footer>Blender procedural source · Modular GLB · Handpainted toon palette · Parallax 2 layers / zone<br>เล่นด้วย A / D หรือ ← → · Space กระโดด · R เริ่มใหม่</footer></body></html>'''
(root/'levels.html').write_text(page.replace('CARDS','\n'.join(cards)),encoding='utf-8')
rows = '\n'.join(f"| {l['number']} | {l['title']} | [{l['folder']}]({l['folder']}/) | [Blender]({l['folder']}/level-source.blend) / [GLB]({l['folder']}/glb/level-{l['number']:02d}.glb) |" for l in levels)
readme = f'''# UFF ด่าน 2–9

[หน้าเลือกด่าน](levels.html)

| ด่าน | โซน | โฟลเดอร์ | Source / ด่าน |
|---|---|---|---|
{rows}

แต่ละโฟลเดอร์มี `level-source.blend`, `build_level.py`, `kit-config.json`, `manifest.json`, GLB terrain 12 ชิ้น, prop เฉพาะโซน 2–3 แบบ, GLB ด่านประกอบ, procedural atlas 1024², ภาพ render, Parallax `far.png` และ `near.png` (alpha โปร่งใส), หน้า preview, คู่มือ และผล QA รวม 126 GLB กับ Parallax 16 ภาพ

เปิด HTTP server จากราก repository: `python -m http.server 8765` แล้วไป `http://localhost:8765/studio/uff/levels.html` หน้า preview ใช้ตัวละคร `1-improved.glb` และ Three.js 0.180.0 จาก CDN

## เปลี่ยนและสร้างด่าน

แก้ seed, colors, surface_style, dimensions ใน modules, instances, spawn และ bounds ใน config ของด่าน จากนั้นรัน Blender เช่น:

```powershell
& 'C:/Program Files/Blender Foundation/Blender 5.1/blender.exe' -b --python studio/uff/level-02-neo-ayutthaya/build_level.py
```

เพิ่ม `-- --no-render` เพื่อข้าม render ชิ้นต้นแบบใช้ pivot กลางด้านบน ส่วน prop ใช้ pivot กลางฐาน ตาม metadata ของแต่ละชิ้น Blender ใช้ X วิ่ง/Z ขึ้น; GLB และ JSON ใช้ X วิ่ง/Y ขึ้น/Z ความลึก ตัว GLB ฝัง texture แล้ว terrain มี collider box/ramp ใน manifest สำหรับให้เอนจินสร้าง physics; prop ในด่านตั้ง `decor_only` จึงไม่ขวางแนววิ่ง

Source Blender มีวัสดุ procedural 16 แบบและ Geometry Nodes ที่ปรับ Count / Spacing X / Step Height / Module ได้ ต้อง bake shader ใหม่ก่อน export หากแก้สี node โดยตรง สคริปต์ rebuild สร้าง atlas ให้อัตโนมัติและจะเขียน output ของด่านนั้นใหม่ เก็บไฟล์ที่แก้ด้วยมือแยกชื่อก่อน

Builder ใช้ร่วมกันอยู่ใน [procedural/build_zone.py](procedural/build_zone.py) พร้อมสำเนาฝังใน Text Editor ของทุก `.blend` โปรแกรมเตรียม config [prepare_levels.py](procedural/prepare_levels.py) ใช้สำหรับ scaffold ด่านใหม่และจะเขียน config/README ใหม่ จึงไม่ควรรันทับ config ที่ปรับด้วยมือโดยไม่เก็บสำเนา

ภาพ Parallax สร้างด้วย built-in `image_gen.imagegen`; prompt ฉบับเต็มอยู่ใน `parallax/prompts.json` ของแต่ละด่าน ส่วน texture ของโมดูลสร้างด้วย node และ bake ใน Blender ใช้ mirrored repeat (กลับภาพสลับซ้าย/ขวา) และความเร็ว 0.12/0.30 เท่าของกล้อง ภาพไม่ได้รับประกัน seamless โดยตรง

## ตรวจสอบและ optimize

GLB ที่ส่งผ่าน glTF Transform 4.5.1 `dedup` + `prune` โดยไม่เพิ่ม decoder compression; ผล Khronos glTF Validator อยู่ใน `validation.json` ของแต่ละด่าน Source audit ตรวจ packed texture, จำนวนโมดูล, shader และ UV ของ Geometry Nodes ส่วนผลทดลองเล่นอยู่ใน `qa-results.json`

สคริปต์ [validate_levels.cjs](procedural/validate_levels.cjs) ใช้ npm packages `@gltf-transform/core`, `@gltf-transform/functions`, `gltf-validator` สามารถตั้ง `UFF_TOOLS_ROOT` ไปยัง node_modules ที่ติดตั้งไว้ สคริปต์ [verify_zone.py](procedural/verify_zone.py) ใช้กับ Blender ที่เปิด source ของด่านอยู่ ส่วน [verify_previews.cjs](procedural/verify_previews.cjs) ใช้ Playwright + Microsoft Edge เพื่อตรวจโหลดด่าน, input, ทางลาด และช่องว่างโดยใช้ตัวละครเดิม
'''
(root/'README-LEVELS.md').write_text(readme,encoding='utf-8')
print('Gallery and guide saved')
