# Act I Base Game Art Reference Breakdown

Measured directly from `source/art/sprites/` and `source/art/env/` in Dark Oath Act I.

## Base Character Measurements

| ID | Role | Canvas (RGBA) | Idle Body Height | Foot Anchor (`y`) | Visual Signature |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `hero1` | Kael (Oathblade) | `280 x 360` | `313 px` | `333 px` | Spiky dark hair, brushed silver plate, tattered deep cobalt-navy scarf/cloak, straight steel longsword |
| `hero2` | Brynn (Ironbreaker) | `280 x 360` | `309 px` | `328 px` | High auburn ponytail, scarred steel breastplate & greaves, ragged burgundy cloak, carved stone/iron warhammer |
| `hero3` | Sera (Duskbow) | `280 x 360` | `321 px` | `336 px` | Silver hair under dark slate-teal hood & tattered cape, dark leather/steel bracers, tall laced boots, recurved bow |
| `hero4` | Doran (Vardim Lance) | `280 x 360` | `318 px` | `325 px` | Short brown hair, gold-trimmed silver plate, frayed royal-blue & cream heraldic surcoat, long wooden spear |
| `enemy1` | Ashblade Soldier | `280 x 360` | `285 px` | `317 px` | Horned rusted iron helm, dark weathered brown-iron plate, torn crimson cloth, bearded battle axe |
| `boss1` | Warlord Malrec | `280 x 360` | `321 px` | `332 px` | Towering obsidian-black spiked armor with glowing molten-red fissures, twin curved horns, tattered crimson cloak, jagged magma greataxe |
| `ally1` | Vardim Levy | `280 x 360` | `294 px` | `317 px` | Standard blue-company footman |
| `ally2` | Silver Lancer | `420 x 360` | `291 px` | `326 px` | Wider canvas to avoid clipping spear tip |

## Base Act I Parallax Environment Specs

| Asset | File | Dimensions | Mode | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| Sky Tile | `source/art/env/sky_gothic_tile.png` | `1280 x 420` | RGB | Horizontally seamless clouds (parallax `0.09`) + distant cathedral spires (parallax `0.24`) |
| Moon | `source/art/env/gothic_moon.png` | `240 x 240` | RGBA | Veiled pale moon (ultra-slow parallax across `stage_len`) |
| Ground Tile | `source/art/env/ground_dirt_tile.png` | `512 x 512` | RGB | World-locked 2D seamless ink-outlined dirt/pebble/leaf road (`mean luminance ~39.2/255`) |
| Trees | `tree_1.png`, `tree_2.png`, `tree_3.png` | `303x460`, `218x500`, `367x470` | RGBA | Crisp black-ink outlined gothic trees placed on horizon, y-sorted roadside, and `fg_layer` |

## Key Style Takeaways (Why Act I Looks Cohesive)

1. **Painterly Realism vs. Comic Lineart**: Characters (`hero1`–`hero4`, `enemy1`, `boss1`) use **thin, refined outlines** with rich metallic shading and realistic folds, while environment props (`tree_1`–`tree_3`, `ground_dirt_tile`) use slightly crisper dark ink linework that frames the characters without competing with them.
2. **Value Separation**: Ground road stays dark (`mean ~39/255`), horizon trees sit in mid-dark shadow (`0.46–0.62` shade), and characters carry crisp upper-left steel specular highlights so silhouettes read instantly even in 30-unit battles.
3. **Consistent Grounding**: Every sprite's heels/boots align around `y = 326` on a `360 px` tall canvas, paired with an elliptical ground shadow polygon (`Color(0.02, 0.015, 0.03, 0.42)`).
