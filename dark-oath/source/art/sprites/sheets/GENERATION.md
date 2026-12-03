# Generated game assets

Mode: built-in image_gen, transparent background. No CLI fallback.

Final assets:
- `../skel1/skel1_walk_1.png` through `skel1_walk_4.png`
- `../ally1/ally1_walk_1.png` through `ally1_walk_4.png`
- `../boss5/boss5_{idle,walk,attack,hurt,death}_{1,2,3,4}.png`
- `../camp/war_camp.png`

Source sheets are retained here. `tools/pack_generated_sprites.gd` crops the equal-grid sheets, scales each sequence consistently, and places the visible soles on y=320. Walk heights match the existing idle artwork (265 pixels skeleton, 293 pixels knight). Boss frames use one standing reference scale, including the collapsed death pose.

## Walk prompt
Create a production game sprite sheet on transparent background. Use the two supplied character references exactly: skeleton warrior and blue tabard knight. 4 columns by 2 rows of equal cells, no labels. Top row skeleton, bottom row knight. Each row is a seamless FOUR-frame walk cycle facing RIGHT: left foot forward/right foot back, passing legs, right foot forward/left foot back, opposite passing legs. Clearly different alternating leg silhouettes, natural knee bending, grounded feet, slight counter-swing arms with sword and shield held consistently. Preserve reference costume, anatomy and detailed dark fantasy painted style. Full body in every cell with ample separation, identical scale and baseline, no clipping, no scenery.

References: skel1_idle_1.png and ally1_idle_1.png.

## Boss prompt
Production transparent sprite sheet for a terrifying imposing dark fantasy final boss, Crimson Visor, armored mounted warlord on massive black armored horse. Hand painted detailed realistic fantasy game style, NOT geometric/cartoon. Jagged black steel plate, red glowing visor, horned crown, tattered crimson cape, enormous runeblade, armored nightmare horse with red eyes. All face RIGHT full body side view. EXACT grid 4 columns x 5 rows, equal cells with generous transparent gaps. Row 1 four idle breathing poses. Row 2 four WALK cycle poses with clearly alternating horse leg pairs: left fore and right hind forward; passing; opposite pair forward; passing. Row 3 sword attack windup, overhead slash, extended strike, recovery. Row 4 four recoiling hurt poses. Row 5 four death frames progressively collapsing, final horse and rider lying fallen. Consistent character equipment, body size, camera and ground baseline per cell. No labels, no borders, no background or floor. Keep all weapons fully inside their cells.

## Camp prompt
Large transparent background game sprite of a medieval military command camp for Dark Oath, detailed hand painted dark fantasy matching realistic painted RPG sprites. Wide 3/4 side view, entire camp isolated: impressive central blue canvas command pavilion with open warm lit entrance and tactical map table visible, two smaller soldier tents, blue pennants, shield racks, supply crates, spears and two braziers. Ground contact subtly indicated but no landscape, no sky, no text, no people, no UI, no border. Clear strong silhouette suitable for a large war-camp recruitment screen. Muted blue cloth, weathered steel, warm amber lanterns. All objects fully visible with transparent margins.

## Fire
All 25 original fire textures are used by bone_dragon.gd with shaders/fire_mask.gdshader. The black-key alpha mask is applied at rendering time, retaining the source PNGs and soft flame edges.
