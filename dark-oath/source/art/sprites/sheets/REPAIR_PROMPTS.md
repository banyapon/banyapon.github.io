# Sprite repair and camp update

Generated with built-in image_gen, transparent output; no CLI fallback.

Final files:
- art/sprites/enemy3/enemy3_{idle,walk,attack,hurt,death}_{1..4}.png
- art/sprites/enemy4/enemy4_{idle,walk,attack,hurt,death}_{1..4}.png
- art/sprites/boss4/boss4_walk_{1..4}.png
- art/sprites/hero3/hero3_walk_{1..4}.png

Source sheets are in art/sprites/sheets/. Repack with tools/pack_repaired_sprites.gd. Transparent gutters are detected to avoid cutting through extended weapons; a single body scale is used across each enemy's animations, including death. The spear attacks use a separate spacious 2x2 source sheet. Empty margins are retained around every finished frame.

## enemy3

Production dark fantasy hand-painted game sprite sheet, transparent background. Preserve the female warrior in reference 1: dark braided hair, rust-black plate, ragged deep red cape. Reference 2 shows her distinctive weapon: a huge bronze church bell used as a maul. Repair the clipped artwork by recreating the COMPLETE figure and COMPLETE bell maul in each frame. EXACTLY 4 columns by 5 rows, equal square cells, generous transparent gutters and 12% margin inside EVERY cell, nothing crosses any cell edge. Facing RIGHT in every standing frame. Row 1: four idle poses holding bell maul. Row 2: four sequential walking poses: LEFT leg leading with right trailing, legs passing, RIGHT leg leading with left trailing, opposite passing. Maintain which leg is near camera; do not repeat the same forward leg. Row 3: four bell-maul attack poses windup, swing, ground impact, recovery. Row 4: four hurt recoil poses. Row 5: four death stages, falling, knees buckling, lying, fully lying flat from head at left through torso hips both legs to boots at right. Last two frames must show the WHOLE horizontal corpse and bell beside it, like the full-body layout of reference 3, absolutely no cropped feet or head, no curled-up torso-only crop. Same scale across all poses; allow lying figures to fit by reserving ample cell width, not stretching or enlarging them. Detailed painted style matches references. No text, no lines, no labels, no ground scenery.

## enemy4

Production dark fantasy hand-painted game sprite sheet on transparent background, repair all clipped body/weapon parts. Preserve character reference 1: bald pale male pike-saint, cream white torn tabard and cape, dark silver plate armor, long spear; reference 2 weapon/combat costume. EXACT 4 columns x 5 rows equal spacious square cells. Every sprite ENTIRELY inside its cell with 12% transparent margin. Character always facing RIGHT except horizontal death pose. Row 1 four idle poses. Row 2 FOUR-frame walk cycle LEFT leg forward/right back, passing, RIGHT leg forward/left back, opposite passing. Anatomically distinct near and far legs alternate support, no sliding/no same leading foot repetition. Row 3 spear attack anticipation, thrust, extension, recovery. Row 4 hurt recoil sequence. Row 5 death falling, kneeling, fully lying, fully lying flat corpse: COMPLETE head at left, torso, hips, both legs and boots extending right, spear beside body. Reference 3 demonstrates complete horizontal corpse framing. Never crop a head, boot, spear tip, or hand. Keep consistent head size and body proportions across rows; reserve extra cell space so horizontal corpse fits, don't enlarge corpse to fill cell. Detailed realistic painted dark fantasy style. No text, labels, grid lines, background scenery.

## boss4

Use this exact elderly white-haired dark fantasy choir mage as character reference, same face, black and gold embroidered robes, open book, glowing staff, painted game sprite style. Produce ONLY a 4-frame seamless walking sprite sheet, ONE horizontal row with 4 equal spacious cells, transparent background. Facing RIGHT. Full body including both feet and whole staff. Clear alternating leg poses under parted robe hem: frame1 LEFT leg extended forward, right leg behind; frame2 left leg supporting, right knee swinging past; frame3 RIGHT leg extended forward, left behind; frame4 right leg supporting, left knee swinging past. Maintain near/far leg identity; show visible boots and knee changes so this is walking, not hovering or a robe sliding. Arms keep book and staff stable with gentle natural swing. Same camera, body proportions, height, and foot baseline; all figure parts contained in each cell with transparent margins. No labels, scenery, borders, or extra characters.

## boss4_alpha

Background extraction only: remove ALL white/gray background and floor shadows from this four-frame mage sprite sheet. Output genuine fully transparent alpha (alpha zero in empty areas), not white, not checkerboard, not semitransparent white. Preserve all four characters, their exact walking poses, colors, layout, staff, boots, faces and gold embroidery unchanged. Keep all characters fully opaque and complete with clean edges. Preserve the 4-cell horizontal layout.

## hero3

Use the exact female archer in the reference: pale face, silver hair under dark teal hood, dark fitted leather and silver armor, tattered teal cape, bow held at right and quiver on back. Dark fantasy painted game sprite style. Create a seamless FOUR-frame WALK animation sheet, 4 columns ONE row equal spacious cells, transparent background. Every frame facing RIGHT and fully visible including head, whole bow, both boots and cape. Frame1 near LEFT leg forward, far RIGHT leg back; frame2 weight on LEFT foot, RIGHT knee passing forward; frame3 far RIGHT leg forward, near LEFT leg back; frame4 weight on RIGHT foot, LEFT knee passing forward. Actually swap the supporting and swinging leg, do not duplicate a leading-leg pose. Clear visible boot silhouettes. Same head size, same baseline, minimal upper-body bob, natural counter-motion, stable equipment and face. Entire figure inside each cell with transparent gutters. No text, no labels, no background, no white matte, no floor or cast shadows.

## enemy4_attack

Recreate this bald pale male pike-saint in cream torn tabard and dark silver armor as FOUR full-body spear attack animation frames in a TWO by TWO sprite sheet. Transparent background. Use same detailed painted dark fantasy costume and face. Top left anticipation holding spear diagonally, top right starting thrust, bottom left fully extended horizontal spear thrust to the RIGHT, bottom right recovery. EACH frame occupies its own spacious equal quadrant with a large transparent gutter. Make figure small enough to fit the COMPLETE spear from butt to sharp tip plus complete head cape both boots. NOTHING touches cell boundaries, reserve at least 15% empty margin. The long horizontal spear in bottom-left MUST fit fully inside that quadrant. Equal body/head size in all frames, no other characters, no cropping, no text or labels or background. True transparent alpha.

