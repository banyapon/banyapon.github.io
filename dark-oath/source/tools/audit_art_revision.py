"""Read-only asset validation and contact sheets; does not modify game artwork."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT.parent / "build" / "art-review"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    count = 0
    for act in (3, 4):
        for folder in sorted((ROOT / f"dlc/act{act}/sprites").iterdir()):
            if not folder.is_dir():
                continue
            anims = ["idle", "walk", "hurt"] if folder.name == "witch_selene" else ["idle", "walk", "attack", "hurt", "death"]
            paths = [folder / f"{folder.name}_{anim}_{i}.png" for anim in anims for i in range(1, 5)]
            preview = Image.new("RGB", (1040, len(anims) * 200), (37, 42, 52))
            draw = ImageDraw.Draw(preview)
            walk_bytes = []
            for index, path in enumerate(paths):
                with Image.open(path) as source:
                    assert source.mode == "RGBA" and source.size == (520, 360), path
                    frame = source.copy()
                alpha = frame.getchannel("A")
                box = alpha.point(lambda a: 255 if a > 32 else 0).getbbox()
                assert box and box[0] >= 4 and box[1] >= 4 and box[2] <= 516 and box[3] <= 330, (path, box)
                assert alpha.getextrema() == (0, 255), path
                if path.stem.endswith("death_4"):
                    assert (box[2] - box[0]) / (box[3] - box[1]) >= 1.8, (path, "corpse must lie horizontally")
                if "_walk_" in path.name:
                    walk_bytes.append(frame.tobytes())
                frame.thumbnail((260, 180))
                x, y = index % 4 * 260, index // 4 * 200
                preview.paste(frame, (x, y), frame)
                draw.text((x + 5, y + 182), path.stem, fill="white")
                count += 1
            assert len(set(walk_bytes)) == 4, (folder, "walk frames must differ")
            preview.save(OUT / f"{folder.name}.jpg", quality=92)
    for name in ("prop_arch", "prop_tree", "reclaim_moon"):
        with Image.open(ROOT / f"dlc/act4/env/{name}.png") as image:
            assert image.getchannel("A").getextrema() == (0, 255), name
    for name in ("sky_reclaim_tile", "ground_reclaim_tile"):
        with Image.open(ROOT / f"dlc/act4/env/{name}.png") as image:
            w, h = image.size
            assert image.crop((0, 0, 1, h)).tobytes() == image.crop((w - 1, 0, w, h)).tobytes(), name
            if name == "ground_reclaim_tile":
                assert image.crop((0, 0, w, 1)).tobytes() == image.crop((0, h - 1, w, h)).tobytes(), name
    assert count == 232, count
    print(f"ART_AUDIT PASS: {count} frames, alpha, margins, distinct walks, prone corpses, environment seams")
    print(f"Contact sheets: {OUT}")


if __name__ == "__main__":
    main()
