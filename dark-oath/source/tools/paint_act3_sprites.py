"""Key Act III generated props and paint the two sheets the image pass refused.

Gray swordsmen and the snake spearman are drawn here so the walk is a real
four-frame exchange: near leg forward, passing, far leg forward, passing.
"""
import math
import os
import shutil
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SHEET = os.path.join(ROOT, "art", "sprites", "sheets", "act3")
ENV = os.path.join(ROOT, "dlc", "act3", "env")
SESSION = os.path.join(
    os.path.expanduser("~"),
    ".grok", "sessions",
    "D%3A%5CGitHub%5Cbanyapon.github.io%5Cdark-oath%5Csource",
    "01a2420a-d2a6-7bf0-9d47-87b765b3c75c", "images",
)
COLS, ROWS = 4, 5
CELL = (360, 250)
INK = (28, 24, 26, 255)


def is_checker(r, g, b):
    hi, lo = max(r, g, b), min(r, g, b)
    return lo >= 178 and hi - lo <= 30


def key_image(src):
    im = Image.open(src).convert("RGBA")
    pix = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = pix[x, y]
            if is_checker(r, g, b):
                pix[x, y] = (r, g, b, 0)
    return im


def limb(draw, a, b, width, fill):
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    nx, ny = math.sin(ang) * width, -math.cos(ang) * width
    pts = [(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)]
    draw.polygon(pts, fill=fill)
    draw.line(pts + [pts[0]], fill=INK, width=2)


def boot(draw, foot, color, facing=1):
    draw.ellipse((foot[0] - 11, foot[1] - 6, foot[0] + 14, foot[1] + 7), fill=color, outline=INK)
    draw.rectangle((foot[0] - 4, foot[1] - 2, foot[0] + 16 * facing, foot[1] + 6), fill=color, outline=INK)


def leg(draw, hip, angle, length, lift, cloth, boot_c):
    rad = math.radians(angle)
    bend = -14 if lift > 2 else 5
    krad = math.radians(angle * 0.45 + bend)
    knee = (hip[0] + math.sin(krad) * length * 0.52, hip[1] + math.cos(krad) * length * 0.52)
    foot = (hip[0] + math.sin(rad) * length, hip[1] + math.cos(rad) * length - lift)
    limb(draw, hip, knee, 7.5, cloth)
    limb(draw, knee, foot, 6.2, cloth)
    boot(draw, foot, boot_c)
    return foot


def walk_pose(index, breathe):
    table = (
        (32, -26, 0, 0),
        (6, -4, 11, 0),
        (-26, 32, 0, 0),
        (-4, 6, 0, 11),
    )
    near, far, near_lift, far_lift = table[index % 4]
    return {"near": near, "far": far, "near_lift": near_lift, "far_lift": far_lift, "bob": breathe, "arm": 48, "weapon": 128}


def poses(action, frame):
    breathe = (0, 2, 4, 2)[frame]
    if action == "idle":
        sway = (-4, 4, -2, 3)[frame]
        return {"near": sway, "far": -sway, "near_lift": 0, "far_lift": 0, "bob": breathe, "arm": 42, "weapon": 122}
    if action == "walk":
        pose = walk_pose(frame, breathe)
        return pose
    if action == "attack":
        arms = (-70, 36, 78, 12)
        weapons = (-40, 18, 70, 16)
        leans = (4, 10, 16, 6)
        return {"near": 18, "far": -8, "near_lift": 0, "far_lift": 0, "bob": leans[frame], "arm": arms[frame], "weapon": weapons[frame]}
    if action == "hurt":
        return {"near": -6, "far": 8, "near_lift": 0, "far_lift": 2, "bob": -6 - frame * 2, "arm": -30 - frame * 6, "weapon": -10, "lean": -8 - frame * 3}
    return {"near": 12, "far": -8, "near_lift": 0, "far_lift": 0, "bob": 8 + frame * 8, "arm": 36, "weapon": 20, "death": frame}


def draw_tail(draw, hip, color):
    pts = []
    for i in range(8):
        t = i / 7
        pts.append((hip[0] - 18 - t * 46, hip[1] + 8 + math.sin(t * 2.4) * 10 + t * 18))
    draw.line(pts, fill=color, width=8)
    draw.line(pts, fill=INK, width=1)


def draw_person(draw, origin, kind, pose):
    cx, ground = origin
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)
    death = pose.get("death", -1)
    scale = 1.18 if kind == "wall_captain" else (1.12 if kind == "castellan" else 1.0)
    hip = (cx + lean, ground - 78 * scale + bob)
    shoulder = (hip[0] + 4 + lean * 0.3, hip[1] - 58 * scale)
    if death == 1:
        drop = death * 18
        hip = (cx - 10 + death * 16, ground - 58 + drop)
        shoulder = (hip[0] + 6 + death * 10, hip[1] - 46 + death * 8)
        if death >= 2:
            hip = (cx - 20, ground - 16)
            shoulder = (cx + 36, ground - 22)
    gray = (132, 138, 146, 255)
    gray_d = (78, 84, 92, 255)
    red = (154, 36, 34, 255)
    skin = (176, 132, 102, 255)
    scale_c = (58, 112, 74, 255)
    scale_d = (32, 72, 48, 255)
    belly = (168, 176, 132, 255)
    steel = (196, 202, 208, 255)
    wood = (92, 64, 40, 255)
    if kind == "naga_spear":
        cloth, boot_c, body = scale_c, scale_d, scale_d
    else:
        cloth, boot_c, body = gray_d, (54, 56, 62, 255), gray
    if death >= 2:
        y = ground - 20
        draw.ellipse((cx - 86, y - 24, cx + 64, y + 16), fill=body, outline=INK)
        draw.ellipse((cx + 46, y - 30, cx + 88, y + 6), fill=body, outline=INK)
        draw.line([(cx - 48, y + 2), (cx + 24, y - 10)], fill=wood if kind == "naga_spear" else steel, width=5)
        if kind == "naga_spear":
            draw.ellipse((cx + 62, y - 20, cx + 80, y - 4), fill=(220, 200, 80, 255))
        elif kind == "castellan":
            draw.polygon([(cx + 50, y - 8), (cx + 64, y + 12), (cx + 76, y - 6)], fill=(214, 214, 208, 255))
        return

    if kind == "naga_spear" and death < 2:
        draw_tail(draw, hip, scale_d)

    cape_len = 78 if kind in ("wall_captain", "castellan") else 46
    cape = [
        (shoulder[0] - 8, shoulder[1] + 4),
        (shoulder[0] - 20, shoulder[1] + cape_len),
        (shoulder[0] + 8, shoulder[1] + cape_len - 8),
        (shoulder[0] + 6, shoulder[1] + 8),
    ]
    if kind != "naga_spear":
        draw.polygon(cape, fill=red)

    leg(draw, (hip[0] - 4, hip[1]), pose["far"], 70 * scale, pose["far_lift"], cloth, boot_c)
    draw.polygon([
        (hip[0] - 16, hip[1]),
        (shoulder[0] - 16, shoulder[1]),
        (shoulder[0] + 16, shoulder[1] + 4),
        (hip[0] + 14, hip[1] + 4),
    ], fill=body, outline=INK)
    if kind == "castellan":
        draw.polygon([
            (hip[0] - 8, hip[1] - 6),
            (shoulder[0] - 6, shoulder[1] + 16),
            (shoulder[0] + 10, shoulder[1] + 18),
            (hip[0] + 12, hip[1]),
        ], fill=red)
    elif kind != "naga_spear":
        draw.polygon([
            (hip[0] - 4, shoulder[1] + 18),
            (hip[0] + 14, shoulder[1] + 16),
            (hip[0] + 10, hip[1] - 4),
        ], fill=red)
    else:
        draw.polygon([
            (hip[0] - 6, hip[1] - 8),
            (shoulder[0] - 4, shoulder[1] + 18),
            (shoulder[0] + 8, shoulder[1] + 20),
            (hip[0] + 8, hip[1]),
        ], fill=belly)

    near_cloth = tuple(min(255, c + 28) for c in cloth[:3]) + (255,)
    leg(draw, (hip[0] + 6, hip[1]), pose["near"], 70 * scale, pose["near_lift"], near_cloth, boot_c)

    hand_ang = math.radians(pose["arm"])
    hand = (shoulder[0] + 10 + math.cos(hand_ang) * 28, shoulder[1] + 12 + math.sin(hand_ang) * 26)
    limb(draw, (shoulder[0] + 8, shoulder[1] + 8), hand, 5.5, cloth if kind != "naga_spear" else scale_c)

    weapon = pose["weapon"]
    if kind == "naga_spear" and weapon > 90:
        weapon = 14
    weapon_ang = math.radians(weapon)
    if kind == "naga_spear":
        length = 92
        tip = (hand[0] + math.cos(weapon_ang) * length, hand[1] + math.sin(weapon_ang) * length * 0.35)
        butt = (hand[0] - math.cos(weapon_ang) * 28, hand[1] - math.sin(weapon_ang) * 10)
        limb(draw, butt, tip, 2.4, wood)
        draw.polygon([tip, (tip[0] - 14, tip[1] - 5), (tip[0] - 10, tip[1] + 6)], fill=steel, outline=INK)
    else:
        length = 74 if kind == "wall_captain" else 58
        tip = (hand[0] + math.cos(weapon_ang) * length, hand[1] + math.sin(weapon_ang) * length * 0.55)
        grip = (hand[0] - math.cos(weapon_ang) * 8, hand[1] - math.sin(weapon_ang) * 6)
        limb(draw, grip, tip, 3.2, steel)
        draw.line([(grip[0] - 8, grip[1]), (grip[0] + 8, grip[1] - 4)], fill=steel, width=3)
        if kind == "castellan":
            draw.ellipse((grip[0] - 7, grip[1] - 7, grip[0] + 7, grip[1] + 7), outline=steel, width=3)

    head = (shoulder[0] + 10, shoulder[1] - 16)
    if kind == "naga_spear":
        draw.ellipse((head[0] - 22, head[1] - 18, head[0] + 18, head[1] + 20), fill=scale_d, outline=INK)
        draw.polygon([
            (head[0] - 8, head[1] - 8),
            (head[0] + 28, head[1] - 2),
            (head[0] + 18, head[1] + 8),
        ], fill=scale_c, outline=INK)
        draw.ellipse((head[0] + 8, head[1] - 2, head[0] + 14, head[1] + 4), fill=(220, 200, 80, 255))
    else:
        draw.ellipse((head[0] - 13, head[1] - 14, head[0] + 13, head[1] + 12), fill=gray, outline=INK)
        draw.rectangle((head[0] - 8, head[1] - 2, head[0] + 14, head[1] + 6), fill=(20, 18, 22, 255))
        if kind == "castellan":
            draw.polygon([(head[0] - 6, head[1] + 8), (head[0] + 4, head[1] + 22), (head[0] + 12, head[1] + 8)], fill=(214, 214, 208, 255))
        if kind == "wall_captain":
            draw.polygon([(head[0] - 4, head[1] - 16), (head[0], head[1] - 26), (head[0] + 4, head[1] - 16)], fill=red)


def paint_sheet(kind):
    actions = ("idle", "walk", "attack", "hurt", "death")
    sheet = Image.new("RGBA", (CELL[0] * COLS, CELL[1] * ROWS), (0, 0, 0, 0))
    for row, action in enumerate(actions):
        for col in range(COLS):
            pose = poses(action, col)
            tile = Image.new("RGBA", CELL, (0, 0, 0, 0))
            draw = ImageDraw.Draw(tile)
            draw_person(draw, (CELL[0] // 2 - 10, CELL[1] - 16), kind, pose)
            sheet.alpha_composite(tile, (col * CELL[0], row * CELL[1]))
    path = os.path.join(SHEET, kind + ".png")
    sheet.save(path)
    return path


def foot_report(path):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    cell_w, cell_h = w // COLS, h // ROWS
    print(os.path.basename(path))
    for col in range(COLS):
        x0, y0 = col * cell_w, cell_h  # walk row
        crop = im.crop((x0, y0, x0 + cell_w, y0 + cell_h))
        pix = crop.load()
        xs = []
        for y in range(crop.size[1] - 1, int(crop.size[1] * 0.55), -1):
            for x in range(crop.size[0]):
                if pix[x, y][3] > 40:
                    xs.append(x)
            if len(xs) > 30:
                break
        if not xs:
            print("  frame", col + 1, "NO FEET")
            continue
        xs.sort()
        mid = (xs[0] + xs[-1]) * 0.5
        left = [v for v in xs if v < mid]
        right = [v for v in xs if v >= mid]
        print("  frame", col + 1, "back", round(sum(left) / max(len(left), 1)), "front", round(sum(right) / max(len(right), 1)))


def save_env():
    os.makedirs(ENV, exist_ok=True)
    os.makedirs(SHEET, exist_ok=True)
    mapping = {
        "sky_siege.jpg": ("sky_siege_tile.png", False),
        "ground_siege.jpg": ("ground_siege_tile.png", False),
        "ruined_wall.jpg": ("ruined_wall.png", True),
        "siege_tower.jpg": ("tower.png", True),
        "castle_keep.jpg": ("castle.png", True),
        "siege_banner.jpg": ("banner.png", True),
        "siege_rubble.jpg": ("rubble.png", True),
        "siege_moon.jpg": ("siege_moon.png", True),
        "barb_hammer_sheet.jpg": ("barb_hammer.png", True),
        "barb_axe_sheet.jpg": ("barb_axe.png", True),
    }
    for src_name, (dst_name, keyed) in mapping.items():
        src = os.path.join(SESSION, src_name)
        if not os.path.exists(src):
            src = os.path.join(SHEET, src_name)
        im = key_image(src) if keyed else Image.open(src).convert("RGBA")
        folder = SHEET if dst_name.endswith("hammer.png") or dst_name.endswith("axe.png") else ENV
        if dst_name in ("barb_hammer.png", "barb_axe.png"):
            folder = SHEET
        im.save(os.path.join(folder, dst_name))
        print("saved", dst_name, im.size)
    shutil.copyfile(os.path.join(SHEET, "barb_hammer.png"), os.path.join(SHEET, "tower_chief.png"))


def splice_axe_walk():
    src = os.path.join(SESSION, "1.jpg")
    if not os.path.exists(src):
        src = os.path.join(SHEET, "_preview", "axe_walk_edit.jpg")
    edited = key_image(src)
    sheet_path = os.path.join(SHEET, "barb_axe.png")
    sheet = Image.open(sheet_path).convert("RGBA")
    row_h = sheet.size[1] // 5
    edited = edited.resize((sheet.size[0], row_h), Image.Resampling.LANCZOS)
    clear = Image.new("RGBA", (sheet.size[0], row_h), (0, 0, 0, 0))
    sheet.paste(clear, (0, row_h))
    sheet.alpha_composite(edited, (0, row_h))
    sheet.save(sheet_path)
    print("spliced axe walk")


if __name__ == "__main__":
    save_env()
    for kind in ("gray_sword", "naga_spear", "wall_captain", "castellan"):
        print("painted", paint_sheet(kind))
    splice_axe_walk()
    for name in ("barb_hammer.png", "barb_axe.png", "gray_sword.png", "naga_spear.png", "wall_captain.png", "castellan.png"):
        foot_report(os.path.join(SHEET, name))
