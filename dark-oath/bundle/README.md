# Dark Oath: Act I base and Act II content bundle

No new Godot project is required. The existing base game supplies heroes, combat,
army management, save handling and the Act II runner. The Act II PCK contains only
new content under `res://dlc/act2/`: campaign JSON, a forest map and 140 sprite frames.
It does not replace base scripts or duplicate the original heroes.

## Files

- `act1-base.pck`: exported Web base pack including Act I and the patch loader.
- `act2-1.0.0.pck`: downloadable Act II content.
- `manifest.json`: release identifier, filename, byte length and SHA-256 checksum.
- `SHA256SUMS.txt`: checksums for uploading or mirroring these files.

## First deployment

The previously published game cannot gain an Update Patch button from a content
pack alone. Upload the updated base Web export **once**, then publish the bundle:

1. Upload everything in `../build/patch-ready-web/` to the site's `/dark-oath/`.
   Keep its filenames, including `index.pck`, JS, WASM and service-worker files.
2. Upload this directory to `/dark-oath/bundle/`.
3. The menu requests
   `https://banyapon.github.io/dark-oath/bundle/manifest.json`.
   Publish the PCK before the manifest so clients never see a partial release.
4. Open the updated game, press **Update Patch**, then **Continue** after finishing
   Act I. Existing gold, heroes, promoted party members and soldiers carry over.

`../build/dark-oath-patch-release.zip` contains that complete upload layout.
These files are prepared locally; this task does not publish or push them.

## Player flow

- Act I still ends with the village conversation and a fade to *To Be Continued*.
- Downloading before finishing Act I is allowed; the menu explains the unlock.
- A completed Act I save shows **Continue - New Map: Cursed Forest** after install.
- Act II opens with a recap and follows three chapters, each with three battles,
  a contact-triggered camp before wave three, and a boss confrontation.
- New enemies: Thorn Raider, Spore Acolyte, Root Stalker, Briar Archer, mixed with
  returning enemies. Bosses: Hollowroot (tree golem), Wendigo, Sir Viridian (green
  tree knight with a violet sword).
- Dialogue uses living party members. A boss encounter and army can be resumed.
- Interrupted or invalid downloads do not overwrite the save. Installed data is
  cached in `user://` (IndexedDB on Web). Clearing browser site storage removes
  the cached pack; use Update Patch to download it again.
- A later content version is staged separately and becomes active after restarting.

## Other hosts

Set `patch/manifest_url` in Project Settings to the mirror's HTTPS manifest URL,
then export the base. Put the PCK beside that manifest. Cross-origin mirrors must
return `Access-Control-Allow-Origin` for the game origin (or `*` for public files).
Serve PCK as `application/octet-stream` and JSON as `application/json`.
Keep the manifest lightly cached; versioned PCK files can be cached long term.
Never rename a PCK without updating the manifest filename and checksum.

## Rebuild with Godot 4.7

From `source/`:

```powershell
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/build_act2_pack.gd
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --editor --import --quit
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --export-release Web ../build/patch-ready-web/index.html
```

The base export excludes `dlc/`, source sprite sheets, tools and tests. The pack
builder includes raw PNG and JSON only. `PatchManager` mounts content without
overriding base resources and reads its PNGs directly, independent of importer IDs.
Do not export the entire project as the Act II patch: that would duplicate Act I.

Artwork was generated with built-in image_gen. Original sheets and exact prompts:
`../source/art/sprites/sheets/act2/PROMPTS.md`. Runtime assets and story data:
`../source/dlc/act2/`.

## Act III

`act3-1.0.0.pck` is the siege of Saint Orra by Malrec's red host. It is a second
content pack beside Act II, not a replacement. `act3-manifest.json` sits next to
`manifest.json`. Update Patch installs Act II first, then Act III when that
manifest is present. A missing Act III manifest leaves Act II installed.

The base game supplies `act_three.gd`, the save fields, and the menu line
**Continue - New Map: The Red Siege**. Rebuild the Web export after those
scripts change. The pack itself is only `res://dlc/act3/`: campaign JSON, the
siege parallax props, and sprite frames. It does not replace Act I or Act II.

From `source/`:

```powershell
& 'D:/Godot/Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/build_act3_pack.gd
```

Act III has four chapters on one road: the broken curtain, the tower stair,
the red ward, and the inner gate. The ground and sky stay world-locked in the
arena shader. Ruined walls, towers, the castle, banners, and rubble scroll at
different speeds. Waves mix the new host with enemies already in the Act I and
Act II packs. New soldiers, all on an alternating two-leg walk: a gray swordsman,
a man with a hammer, a woman with an axe, and a snake-spear with two legs.
Bosses are Borh the minotaur with a great hammer, the gray Four-Sword Saint,
Vorr the werewolf, and Makkar, a horned winged quadruped whose attack is fire.

After the inner gate is shut, the surviving company returns to Ashfen and
speaks with Nessa and every villager. Malrec walks in: white hair, gold and
red plate, a glaive. He is not a combatant. He kills the villagers. The other
heroes shatter. Kael falls and remains on the ground. The camera closes on
him, the lane fades to black, and the card reads To Be Continued. That death
does not open the game-over screen or the succession prompt.

The gray swordsman and the snake spearman were drawn in `tools/paint_act3_sprites.py`
after image generation rejected those sheets. Their walk is four authored poses:
rear leg forward, passing, front leg forward, passing.

Official Godot reference:
https://docs.godotengine.org/en/stable/tutorials/export/exporting_pcks.html
