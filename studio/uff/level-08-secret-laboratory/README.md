# ด่าน 8: แล็บลับองค์กรร้าย

- [Blender procedural](level-source.blend) · [ด่าน GLB](glb/level-08.glb)
- [ลองเล่น](index.html) · [ภาพด่าน](previews/level-overview.png) · [โมดูลแยกชิ้น](glb/)
- Parallax 2 ชั้น: [Far](parallax/far.png) / [Near โปร่งใส](parallax/near.png)
- [config](kit-config.json) · [manifest และ collision](manifest.json)

ธีม: the secret futuristic research campus of a fictional villain organization: white modular laboratory towers, immense translucent cyan reactor tubes, violet luminous conduits, rounded observatories, clean elevated glass connections and antenna arrays; elegant minimal science-fiction shapes with a mysterious mood

มี terrain 12 แบบและ prop เฉพาะโซน 3 แบบ: lab-tank, server, console ความยาวด่านประมาณ 88.6 เมตร เป็น visual asset พร้อม collider metadata เอนจินต้องสร้าง physics collider เอง

แก้ seed, colors, surface_style, modules และ instances ใน config แล้วรัน `blender -b --python build_level.py` จากโฟลเดอร์นี้ builder ที่ใช้ร่วมกันอยู่ใน `../procedural/build_zone.py` และฝังสำเนาไว้ใน Text Editor ของ `.blend` แต่ละด่าน จึงมี source ให้ตรวจหรือปรับต่อได้ ตัว builder สร้าง output ใหม่; บันทึกไฟล์ที่แก้ด้วยมือแยกชื่อก่อนรันซ้ำ

ใน Blender ใช้ collection `01_LEVEL_DEMO`, `02_MODULE_LIBRARY`, `03_PROCEDURAL_SHADER_SOURCES`, `04_LIVE_GEOMETRY_NODES_TOOL` เช่นเดียวกับด่านแรก ปรับ Count / Spacing X / Step Height / Module ใน Geometry Nodes ได้ Terrain pivot กลางด้านบน, prop pivot กลางฐาน แกน GLB/JSON: X วิ่ง, Y ขึ้น, Z ความลึก; Blender: X วิ่ง, Z ขึ้น, Y ความลึก ภาพใกล้/ไกลใช้ mirrored repeat ปัจจัย 0.30/0.12 ภาพสร้างด้วย built-in imagegen; [prompt ฉบับเต็ม](parallax/prompts.json)

เปิด preview ผ่าน HTTP server จากราก repository: `python -m http.server 8765` แล้วเปิด `/studio/uff/level-08-secret-laboratory/` ใช้ A/D, ลูกศร, Space และ R ตัวละครใช้ `../1-improved.glb` และ Three.js 0.180.0 จาก CDN ต้องมีอินเทอร์เน็ตในการโหลดไลบรารี

ผลตรวจ: [validation.json](validation.json) · [qa-results.json](qa-results.json)
