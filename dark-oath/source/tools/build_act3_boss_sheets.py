"""Key boss frames and pack 4x5 sheets: idle, walk, attack, hurt, death."""
from collections import deque
from PIL import Image, ImageEnhance

IMG = r"C:\Users\banya\.grok\sessions\D%3A%5CGitHub%5Cbanyapon.github.io%5Cdark-oath%5Csource\01a2420a-d2a6-7bf0-9d47-87b765b3c75c\images"
REF = r"art\sprites\sheets\act3\ref"
OUT = r"art\sprites\sheets\act3"
CELL = (700, 900)
COLS, ROWS = 4, 5


def key_image(src: Image.Image) -> Image.Image:
    im = src.convert("RGBA")
    w, h = im.size
    px = im.load()
    corners = [px[2, 2], px[w - 3, 2], px[2, h - 3], px[w - 3, h - 3]]
    bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))

    def near(x, y):
        r, g, b, a = px[x, y]
        if a < 12:
            return True
        dist = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
        sat = max(r, g, b) - min(r, g, b)
        if dist < 54 and sat < 42:
            return True
        return min(r, g, b) > 214 and sat < 30

    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0))
        q.append((x, h - 1))
    for y in range(h):
        q.append((0, y))
        q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h:
            continue
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        if not near(x, y):
            continue
        r, g, b, _a = px[x, y]
        px[x, y] = (r, g, b, 0)
        q.append((x + 1, y))
        q.append((x - 1, y))
        q.append((x, y + 1))
        q.append((x, y - 1))
    return im


def load_key(path: str, mirror=False, fade_right=0.0) -> Image.Image:
    im = key_image(Image.open(path))
    if mirror:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    im = im.crop(im.getbbox())
    if fade_right > 0:
        px = im.load()
        w, h = im.size
        start = int(w * (1.0 - fade_right))
        span = max(1, w - start)
        for x in range(start, w):
            fade = 1.0 - (x - start) / span
            for y in range(h):
                r, g, b, a = px[x, y]
                px[x, y] = (r, g, b, int(a * fade))
        im = im.crop(im.getbbox())
    return im


def fit(im: Image.Image, max_w: int, max_h: int) -> Image.Image:
    scale = min(max_w / im.width, max_h / im.height)
    return im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.Resampling.LANCZOS)


def place(canvas: Image.Image, im: Image.Image, col: int, row: int, bob=0, dx=0, rot=0, tint=None) -> None:
    sprite = im
    if tint is not None:
        sprite = ImageEnhance.Color(sprite).enhance(0.55)
        red = Image.new("RGBA", sprite.size, tint)
        sprite = Image.blend(sprite, Image.composite(red, sprite, sprite.split()[-1]), 0.35)
    if rot:
        sprite = sprite.rotate(rot, expand=True, resample=Image.Resampling.BICUBIC)
    sprite = fit(sprite, CELL[0] - 36, CELL[1] - 48)
    x = col * CELL[0] + (CELL[0] - sprite.width) // 2 + dx
    y = row * CELL[1] + (CELL[1] - 18 - sprite.height) + bob
    canvas.alpha_composite(sprite, (x, y))


def sheet(name: str, walk, attack, base: Image.Image) -> None:
    canvas = Image.new("RGBA", (CELL[0] * COLS, CELL[1] * ROWS), (0, 0, 0, 0))
    for col, bob in enumerate((0, -10, -2, -8)):
        place(canvas, base, col, 0, bob=bob)
    for col, frame in enumerate(walk):
        place(canvas, frame, col, 1)
    for col, frame in enumerate(attack):
        place(canvas, frame, col, 2)
    for col, dx in enumerate((-28, -16, -36, -8)):
        place(canvas, base, col, 3, dx=dx, tint=(180, 40, 36, 255))
    for col, rot in enumerate((18, 48, 78, 88)):
        place(canvas, base, col, 4, rot=rot, bob=40)
    path = f"{OUT}\\{name}.png"
    canvas.save(path)
    print("wrote", path, canvas.size)


def main() -> None:
    mino = load_key(f"{REF}\\minotaur_base.jpg")
    wolf = load_key(f"{REF}\\werewolf_base.jpg")
    mak = load_key(f"{REF}\\makkar_base.jpg")
    saint = load_key(f"{REF}\\statue_base.jpg")
    saint_left = load_key(f"{IMG}\\15.jpg")
    saint_step = load_key(f"{IMG}\\17.jpg")
    saint_right = load_key(f"{IMG}\\15.jpg", mirror=True)
    sheet(
        "minotaur",
        [mino, load_key(f"{IMG}\\14.jpg"), load_key(f"{IMG}\\3.jpg"), load_key(f"{IMG}\\8.jpg")],
        [mino, load_key(f"{IMG}\\18.jpg"), load_key(f"{IMG}\\18.jpg"), mino],
        mino,
    )
    sheet(
        "werewolf",
        [wolf, load_key(f"{IMG}\\16.jpg"), load_key(f"{IMG}\\5.jpg"), load_key(f"{IMG}\\16.jpg")],
        [wolf, load_key(f"{IMG}\\13.jpg"), load_key(f"{IMG}\\13.jpg"), wolf],
        wolf,
    )
    sheet(
        "makkar",
        [mak, load_key(f"{IMG}\\12.jpg"), mak, load_key(f"{IMG}\\12.jpg")],
        [mak, load_key(f"{IMG}\\11.jpg", fade_right=0.18), load_key(f"{IMG}\\11.jpg", fade_right=0.18), mak],
        mak,
    )
    sheet(
        "stone_saint",
        [saint_left, saint_step, saint_right, saint],
        [saint, load_key(f"{IMG}\\19.jpg"), load_key(f"{IMG}\\19.jpg"), saint],
        saint,
    )


if __name__ == "__main__":
    main()
