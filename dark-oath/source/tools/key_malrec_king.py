"""Key Malrec's gray backdrop without eating white hair. Hair is bright but not connected to the border through the mid-gray field."""
from collections import deque
from pathlib import Path

from PIL import Image

SESSION = Path(
    r"C:\Users\banya\.grok\sessions\D%3A%5CGitHub%5Cbanyapon.github.io%5Cdark-oath%5Csource\01a2420a-d2a6-7bf0-9d47-87b765b3c75c\images"
)
OUT = Path(r"D:\GitHub\banyapon.github.io\dark-oath\source\art\sprites\malrec_king")
JOBS = {
    "idle.png": SESSION / "malrec_king_idle.jpg",
    "walk_a.png": SESSION / "21.jpg",
    "walk_b.png": SESSION / "23.jpg",
    "attack.png": SESSION / "22.jpg",
}


def key_image(path: Path) -> Image.Image:
    image = Image.open(path).convert("RGBA")
    width, height = image.size
    pix = image.load()
    corners = [pix[2, 2][:3], pix[width - 3, 2][:3], pix[2, height - 3][:3], pix[width - 3, height - 3][:3]]
    bg = tuple(sum(sample[channel] for sample in corners) // 4 for channel in range(3))

    def is_backdrop(red: int, green: int, blue: int) -> bool:
        dist = max(abs(red - bg[0]), abs(green - bg[1]), abs(blue - bg[2]))
        sat = max(red, green, blue) - min(red, green, blue)
        return dist < 46 and sat < 38

    seen = bytearray(width * height)
    queue = deque()

    def push(x: int, y: int) -> None:
        index = y * width + x
        if seen[index]:
            return
        red, green, blue, _alpha = pix[x, y]
        if not is_backdrop(red, green, blue):
            return
        seen[index] = 1
        queue.append((x, y))

    for x in range(width):
        push(x, 0)
        push(x, height - 1)
    for y in range(height):
        push(0, y)
        push(width - 1, y)
    while queue:
        x, y = queue.popleft()
        pix[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < width and 0 <= ny < height:
                push(nx, ny)
    # Enclosed gray patches sit behind the legs. The glaive is the same color but stays in the top of the frame.
    seen = bytearray(width * height)
    for y in range(height):
        for x in range(width):
            index = y * width + x
            if seen[index]:
                continue
            red, green, blue, alpha = pix[x, y]
            if alpha < 10:
                seen[index] = 1
                continue
            sat = max(red, green, blue) - min(red, green, blue)
            if not (sat < 30 and 95 < min(red, green, blue) < 195):
                continue
            patch = deque([(x, y)])
            seen[index] = 1
            points = []
            min_y = y
            max_y = y
            while patch:
                px, py = patch.popleft()
                points.append((px, py))
                min_y = min(min_y, py)
                max_y = max(max_y, py)
                for nx, ny in ((px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)):
                    if 0 <= nx < width and 0 <= ny < height:
                        nindex = ny * width + nx
                        if seen[nindex]:
                            continue
                        nr, ng, nb, na = pix[nx, ny]
                        if na < 10:
                            continue
                        nsat = max(nr, ng, nb) - min(nr, ng, nb)
                        if nsat < 30 and 95 < min(nr, ng, nb) < 195:
                            seen[nindex] = 1
                            patch.append((nx, ny))
            center_y = (min_y + max_y) * 0.5 / height
            if len(points) > 1200 and center_y > 0.45:
                for px, py in points:
                    pix[px, py] = (0, 0, 0, 0)
    box = image.getbbox()
    cropped = image.crop(box)
    pad = 12
    canvas = Image.new("RGBA", (cropped.width + pad * 2, cropped.height + pad * 2), (0, 0, 0, 0))
    canvas.paste(cropped, (pad, pad), cropped)
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    preview = Image.new("RGB", (1600, 420), (18, 16, 22))
    x = 16
    for name, src in JOBS.items():
        framed = key_image(src)
        framed.save(OUT / name)
        scale = 380 / framed.height
        shown = framed.resize((max(1, int(framed.width * scale)), 380), Image.Resampling.LANCZOS)
        plate = Image.new("RGB", shown.size, (18, 16, 22))
        plate.paste(shown, mask=shown.getchannel("A"))
        preview.paste(plate, (x, 20))
        x += plate.width + 16
        print(name, framed.size, "bg-keyed")
    preview_path = Path(r"D:\AppDataRelocated\Local\Temp\malrec_preview.jpg")
    preview.save(preview_path, quality=90)
    print(preview_path)


if __name__ == "__main__":
    main()
