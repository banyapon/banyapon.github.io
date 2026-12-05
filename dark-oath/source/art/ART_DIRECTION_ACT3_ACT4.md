# Act III / IV art revision — 2026-12-05

## Direction

Match the existing Act I / II dark fantasy palette and painted materials: weathered steel, leather, subdued cloth, realistic anatomy and readable silhouettes. Act I `hero1_idle_1.png` and `enemy1_idle_1.png` are the rendering references. Preserve each actor's identity, weapon and facing direction. No geometric placeholders, white outlines, baked checkerboards or rectangular backgrounds.

All twelve DLC characters were redrawn/repaired (232 exported frames). Gray Oath-Soldier is a menacing armored undead swordsman. Coil Spearman is a fanged bipedal reptilian warrior with alternating leg poses and a fully prone final corpse. The other Act III bosses now collapse instead of rotating a standing image. Act IV characters use painted shading; Gorgath has complete legs. Drazk's wide attack uses a separate 2×2 sheet to preserve the entire axe.

Act IV environment replaces all five assets: ruined gateway, lantern tree, storm panorama, cobblestone road and veiled blood moon. Runtime dimensions remain compatible with the existing parallax layout. Sky and road boundaries are matched for repeating sampling.

## Sources and packing

- Character sources: `sprites/sheets/act3/` and `sprites/sheets/act4/`.
- Environment sources: `environment/act4/`.
- Generated with the built-in imagegen tool, followed by Godot frame packing/resizing. Failed opaque generation attempts are not used.
- Sprite grid: four columns, rows idle / walk / attack / hurt / death. Selene has idle / walk / hurt only.
- Runtime frame: 520×360, sole baseline y=326, consistent character scale across animations. Packing finds horizontal and vertical gutters and removes small disconnected alpha debris; it does not globally erase white colors from armor/hair.
- `horned_general_attack.png`: 2×2 override, normalized against its final recovery pose before packing.

From the source directory (Godot 4.7):

```powershell
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/pack_act4_environment.gd
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/build_act3_pack.gd
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/build_act4_pack.gd
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --editor --import --quit
python tools/audit_art_revision.py
```

Both pack builders use the shared `tools/pack_art_revision.gd`. Manifest versions come from campaign JSON: Act III 1.2.0, Act IV 1.1.0. Legacy PCK filenames are retained for loader compatibility. Refresh the corresponding four entries in `../bundle/SHA256SUMS.txt` after rebuilding.

## Validation

- Reviewed all animation contact sheets on a dark background, including death poses, weapon tips and adjacent-frame contamination.
- Asset audit: 232 RGBA frames; transparent margins; four distinct walk images per character; horizontal final corpses; matching environment tile seams.
- Godot import: exit 0.
- `tests/act3_patch.gd`: PASS, exit 0. The test emits an object/resource cleanup warning at shutdown.
- `tests/act4_patch.gd`: PASS with the OpenGL renderer. Reviewed actual game captures of the intro and Drazk fight.
- Review images and logs: `../build/art-review/` (relative to source); actual gameplay: `act4-gameplay.png`, environment: `act4-environment.png`.

Walk-frame uniqueness and bounding-box checks do not prove animation quality; the visual review above complements them. This revision builds local DLC packs, not a website deployment.
