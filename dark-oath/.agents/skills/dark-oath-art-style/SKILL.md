---
name: dark-oath-art-style
description: >-
  Art direction, prompt templates, and sprite-processing rules derived directly
  from the Dark Oath Act I base game character set (hero1-hero4, enemy1, boss1)
  and Act I parallax environment. Use this skill whenever generating, redrawing,
  auditing, or slicing new characters, bosses, NPCs, or parallax background
  assets for Dark Oath so every new asset matches the base game's authentic
  semi-realistic dark gothic 2D painterly style, proportions, palette, and
  technical canvas/foot-anchor specs.
---

# Dark Oath — Act I Base Game Art Style Skill

This skill encodes the visual grammar of the **Dark Oath Act I Base Game** (`hero1`–`hero4`, `enemy1`, `boss1`, and Act I parallax scenery) so all future Acts, DLC packs, NPCs, bosses, and backgrounds look painted by the same lead artist.

For full per-character breakdowns, hex palettes, and measured pixel dimensions, read [act1-roster-breakdown.md](./references/act1-roster-breakdown.md).

## 1. Visual Inspection First (Mandatory Before Generating)

Before generating or redrawing any asset for Dark Oath:
1. Open at least two Act I base references with `read_file` to anchor visual style:
   - Hero reference: `source/art/sprites/hero1/hero1_idle_1.png` (Kael) or `hero2`–`hero4`
   - Enemy/Boss reference: `source/art/sprites/enemy1/enemy1_idle_1.png` and `source/art/sprites/boss1/boss1_idle_1.png`
   - Environment reference: `source/art/env/tree_1.png`, `ground_dirt_tile.png`, `sky_gothic_tile.png`
2. Never invent a different rendering style (no pre-pixelated retro pixel art, no chunky Western cartoon outlines, no 3D clay/plastic renders, no chibi proportions).

## 2. Core Act I Art Direction Rules

### Character Rendering & Proportions
- **Style**: Semi-realistic dark-fantasy 2D digital painting (inspired by *Castlevania: SotN*, *Valkyrie Profile*, and Korean dark-fantasy RPG art) — **fine, subtle dark ink outlines** paired with rich painterly metallic brushwork and micro-scratched armor highlights.
- **No Pre-Pixelation**: Source sprites are high-res painted PNGs; the engine's runtime `pixel_art.gdshader` handles pixelization cleanly.
- **Proportions**: Realistic-heroic **7.5–8 head** proportions, grounded athletic build, upright combat stance on both feet.
- **View & Facing**: Clean side-profile / 80° three-quarter view facing **strictly RIGHT (`+X`)**.
- **Signature Silhouette Element**: **Tattered/frayed flowing cloth** (scarves, cloaks, tabards, surcoats with jagged torn lower hems) on almost every warrior.
- **Lighting**: Cool overcast moonlight from upper-left with subtle rim highlights on pauldrons, greaves, and weapon edges; grounded dark shadows, zero neon/oversaturated bloom except controlled ember/magic accents on bosses.

### Faction Palette Discipline
- **Allies / Vardim Company**: Brushed weathered silver-steel plate + dark charcoal undersuit/leather + **one** muted signature cloth accent (deep cobalt navy, dried-blood burgundy, muted slate-teal, or faded royal blue & cream).
- **Enemies / Red Host**: Rusted blackened iron or charred obsidian plate + ragged crimson/oxblood cloth + horned/spiked dark helms; major bosses add restrained glowing magma/ember cracks (`boss1` Malrec style).
- **Environment**: Desaturated cool-indigo/charcoal values (ground mean luminance `~39/255`) so characters pop cleanly against the lane.

## 3. Prompt Template for New Characters & Bosses

Use this structure when invoking `image-generator` for a new Dark Oath actor:

```text
2D dark gothic fantasy game sprite sheet for Dark Oath.
Art style: semi-realistic hand-painted 2D dark-fantasy RPG illustration matching
Dark Oath Act I (fine crisp dark outlines, painterly brushed/scratched steel
armor, realistic 7.5-head anime-gothic proportions, tattered frayed cloak hems,
muted gothic palette). NOT pixel art, NOT thick cartoon comic lines, NOT 3D.
Character: <character description, armor, tattered cloth color, weapon>.
Layout: STRICT 4 columns x 5 rows uniform grid (20 frames total), facing RIGHT,
full body and weapon completely inside each cell with generous pure white
padding and empty gutters between every frame.
- Row 1 (4 frames): Upright idle breathing stance.
- Row 2 (4 frames): Clear WALK cycle with visibly alternating LEFT leg forward,
  passing, RIGHT leg forward, passing; torso steady.
- Row 3 (4 frames): Weapon ATTACK (windup, strike, follow-through, recovery).
- Row 4 (4 frames): Hurt recoil stagger frames.
- Row 5 (4 frames): Death collapse to fully prone lying horizontally.
Background: Solid flat pure white (#FFFFFF), NO grid lines, NO borders, NO text,
NO ground shadows. Landscape 3:2 aspect ratio.
```

## 4. Technical Slicing & Normalization Pipeline

When converting generated sheets into runtime frames (`source/dlc/actN/sprites/<id>/`):
1. **White-Background Keying**: Key near-white low-saturation background (`lum > 212`, `sat < 30`) to alpha `0` with smooth edge ramp + white-fringe un-premultiplication.
2. **Connected-Component Cleanup**: Remove stray fragments clinging to top/side cell borders so neighboring row boots or weapon tips never bleed into a frame.
3. **One Uniform Scale Per Character**: Compute one scale factor from the character's `idle` height (`target_h = 285 px`, clamped so `max_w <= canvas_w - 32` and `max_h <= 316`) and apply it to **all 20 frames** (including `death` corpses!).
4. **Canvas & Foot Anchor**:
   - Standard canvas: `520 x 360` RGBA (or `280 x 360` for compact humanoids without wide polearms).
   - Center horizontally; align bottom of feet to **`foot_y = 326`** (`oy = 326 - nh`).
5. **Naming**: `<id>_<anim>_<1..4>.png` for `idle`, `walk`, `attack`, `hurt`, `death`.

## 5. Parallax Environment Rules (Matching Act I)

Never ship a static full-screen background image. Every Act must provide:
- `sky_<theme>_tile.png` (`1280 x 420` RGB): Horizontally seamless (`overlap-blend` cross-fade so `fract()` wraps with zero vertical seam); upper 55% storm clouds, lower 45% distant silhouettes; **no moon** baked in.
- `<theme>_moon.png` (`240 x 240` RGBA): Centered moon + soft halo fading smoothly to `alpha = 0` before edges.
- `ground_<theme>_tile.png` (`512 x 512` RGB): 2D seamlessly tileable road texture normalized to Act I's mean luminance (`~39/255`) so heroes and enemies stay readable.
- 2–3 isolated transparent props/trees (`RGBA`, height `~460–500 px`, clean ink linework, zero white halo) placed across horizon (`z_index = -1`), roadside (`z_index = 0` with ground shadows), and foreground (`fg_layer`).

## 6. Verification Checklist

Before packing any new Act `.pck`:
- Visually inspect at least 1 `idle`, 2 `walk` (confirming alternating legs), 1 `attack`, and 1 `death` frame with `read_file` for zero white fringes, zero neighbor-cell bleed, and consistent foot alignment.
- Run the Act's Godot visual test (non-headless) and inspect an in-game screenshot to confirm characters match Act I heroes in line weight, contrast, scale, and ground grounding.
