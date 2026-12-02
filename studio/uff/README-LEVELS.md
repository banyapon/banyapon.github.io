# UFF ด่าน 2–9

[หน้าเลือกด่าน](levels.html)

| ด่าน | โซน | โฟลเดอร์ | Source / ด่าน |
|---|---|---|---|
| 2 | อยุธยาไฮเทค | [level-02-neo-ayutthaya](level-02-neo-ayutthaya/) | [Blender](level-02-neo-ayutthaya/level-source.blend) / [GLB](level-02-neo-ayutthaya/glb/level-02.glb) |
| 3 | สวนสนุกแห่งอนาคต | [level-03-amusement-park](level-03-amusement-park/) | [Blender](level-03-amusement-park/level-source.blend) / [GLB](level-03-amusement-park/glb/level-03.glb) |
| 4 | ตลาด Street Foods | [level-04-street-foods](level-04-street-foods/) | [Blender](level-04-street-foods/level-source.blend) / [GLB](level-04-street-foods/glb/level-04.glb) |
| 5 | ป่าไบโอเทค | [level-05-bio-forest](level-05-bio-forest/) | [Blender](level-05-bio-forest/level-source.blend) / [GLB](level-05-bio-forest/glb/level-05.glb) |
| 6 | ฐานทัพ | [level-06-military-base](level-06-military-base/) | [Blender](level-06-military-base/level-source.blend) / [GLB](level-06-military-base/glb/level-06.glb) |
| 7 | ท่าเรืออุตสาหกรรมลับ | [level-07-industrial-docks](level-07-industrial-docks/) | [Blender](level-07-industrial-docks/level-source.blend) / [GLB](level-07-industrial-docks/glb/level-07.glb) |
| 8 | แล็บลับองค์กรร้าย | [level-08-secret-laboratory](level-08-secret-laboratory/) | [Blender](level-08-secret-laboratory/level-source.blend) / [GLB](level-08-secret-laboratory/glb/level-08.glb) |
| 9 | ป้อมแกนกลางองค์กรร้าย | [level-09-villain-core](level-09-villain-core/) | [Blender](level-09-villain-core/level-source.blend) / [GLB](level-09-villain-core/glb/level-09.glb) |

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
