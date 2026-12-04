# Boss, revival and presentation update

Generated with the built-in imagegen tool (transparent PNG).

Final assets:
- `art/sprites/boss7/boss7_{idle,walk,attack,hurt,death}_{1..4}.png`
- `art/sprites/giant/morv_{emerge,crawl_2,crawl_3,crawl_4,windup,slam,hurt,death}.png`
- Source sheets: `boss7_complete_redraw.png`, `giant_crawl_redraw.png` in this directory.
- Offline packers: `tools/pack_wyrmlance.gd` and `tools/pack_morv.gd`.

## Prompts

### Wyrmlance
Create a production game sprite sheet, transparent background, exactly 4 columns by 5 rows = 20 isolated frames with generous transparent gutters. Detailed dark gothic fantasy painted pixel-art style, grim realistic anatomy, not cartoon. One terrifying black-armored knight with closed horned helmet and red cape riding a muscular black scaled winged dragon with red eyes, sharp teeth, folded wings and clawed legs. Knight holds long iron lance. All frames SIDE VIEW FACING RIGHT. Whole rider and dragon and lance fit in every cell, same size consistent identity. Row1 idle breathing 4 frames. Row2 walking dragon with alternating legs visibly stepping 4 frames. Row3 knight lance thrust and dragon lunge attack 4 frames. Row4 hit recoil 4 frames. Row5 death progression collapse then rider and dragon lying flat dead full body visible in final frame. No labels no text no borders no scenery no floor no shadows. True alpha zero background. Wide landscape cells, sheet landscape overall.

### Morv
Use reference only for character identity and dark detailed painted pixel-art style. Create transparent game sprite sheet exactly 4 columns and 2 rows, 8 distinct poses of this terrifying huge gold skull mask monster, ragged purple cloak, heavy stone-like arms holding a large golden cross as a weapon. IMPORTANT every pose is ONLY UPPER HALF TORSO LYING PRONE ON GROUND, crawling on elbows, no legs, never standing or kneeling, low horizontal silhouette like reference death pose. Side view FACING LEFT as enemy attacks leftward. Top row four crawling poses with alternating elbows pulling torso forward, cross gripped by hand. Bottom row: 1 windup cross raised by one hand while torso remains flat, 2 forceful cross slam forward on ground, 3 wounded recoil low to ground, 4 dead flat collapsed mask and cross on ground. Same size in all cells, complete silhouette fits with generous transparent gutters. No text, no scenery, no floor, no shadows or haze. Genuine transparent alpha background.

### Wyrmlance alpha cleanup
Precisely remove ALL background from this sprite sheet. Preserve every one of the 20 knight-riding-dragon figures exactly at same positions and sizes, 4 columns 5 rows. Remove all gray and reddish haze, glow, background shading, floor shadow. Everything outside the actual silhouettes must be fully alpha zero transparent, not gray semitransparency. Clean precise silhouette edges. No other changes.

## Behavior

Revivable party members get 120 seconds of active gameplay, saved in checkpoints. Pause, cutscenes and permanent-death cinematics freeze the clock. Expiry closes revival; Kael retains the explicit carry-on choice and never automatically shatters.

Music: Title.mp3 for menus, camp and village; battle1 for stages 1–3, battle2 for 4–6, battle3 for 7–10; boss1 for boss encounters. Track transitions fade out/in, dialogue and pause duck volume. Compressed WAV loop lengths use decoded duration.

Morv warns three randomized lanes for 1.25 seconds, then sends a 0.8-second wave. Each allied actor can be hit once per slam; gaps between lanes are safe.

Validation: tests/revive_boss_update.gd exercises countdown/pause/save/expiry/Kael, defection message, music selection and looping, three-lane telegraph and damage deduplication. Windowed captures verify title, revival indicator and both bosses. tests/campaign_update.gd covers prior party/camp progression.

