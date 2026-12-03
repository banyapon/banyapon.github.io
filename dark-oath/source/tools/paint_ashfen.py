#!/usr/bin/env python3
"""Paint Ashfen villagers, Vael's levy, and the dragon-rider with planted feet.

Walk frames are a four-beat cycle: contact, passing, opposite contact, passing.
The near arm always swings opposite the near leg. Nothing touches the canvas edge.
"""
from __future__ import annotations

import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "art", "sprites"))
SCALE = 3
OUTLINE = (22, 16, 24, 255)


def canvas(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (w * SCALE, h * SCALE), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def finish(im: Image.Image, w: int, h: int) -> Image.Image:
    out = im.resize((w, h), Image.Resampling.LANCZOS)
    # Kill fringe alpha so filters do not leave a halo crop.
    px = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                px[x, y] = (0, 0, 0, 0)
            elif a < 255:
                px[x, y] = (r, g, b, 255 if a > 80 else 0)
    return out


def S(v: float) -> float:
    return v * SCALE


def darken(c, amt=28):
    return tuple(max(0, int(ch) - amt) for ch in c[:3]) + ((c[3] if len(c) > 3 else 255),)


def lighten(c, amt=28):
    return tuple(min(255, int(ch) + amt) for ch in c[:3]) + ((c[3] if len(c) > 3 else 255),)


def line(d, a, b, fill, width):
    d.line([S(a[0]), S(a[1]), S(b[0]), S(b[1])], fill=fill, width=max(1, int(width * SCALE)))


def ellipse(d, cx, cy, rx, ry, fill):
    d.ellipse([S(cx - rx), S(cy - ry), S(cx + rx), S(cy + ry)], fill=fill)


def poly(d, pts, fill):
    d.polygon([S(p[0]) for p in pts for p in [p]] and [(S(x), S(y)) for x, y in pts], fill=fill)


def capsule(d, a, b, radius, color):
    ax, ay = a
    bx, by = b
    ang = math.atan2(by - ay, bx - ax)
    px, py = -math.sin(ang), math.cos(ang)
    r = radius
    o = r + 2.2
    outline_pts = [
        (ax + px * o, ay + py * o),
        (bx + px * o, by + py * o),
        (bx - px * o, by - py * o),
        (ax - px * o, ay - py * o),
    ]
    poly(d, outline_pts, OUTLINE)
    ellipse(d, ax, ay, o, o, OUTLINE)
    ellipse(d, bx, by, o, o, OUTLINE)
    fill_pts = [
        (ax + px * r, ay + py * r),
        (bx + px * r, by + py * r),
        (bx - px * r, by - py * r),
        (ax - px * r, ay - py * r),
    ]
    poly(d, fill_pts, color)
    ellipse(d, ax, ay, r, r, color)
    ellipse(d, bx, by, r, r, lighten(color, 18))


def limb(d, a, b, thick, color):
    capsule(d, a, b, thick * 0.55, color)


def ik_knee(hip, foot, l1, l2, bend):
    hx, hy = hip
    fx, fy = foot
    dx, dy = fx - hx, fy - hy
    dist = max(1.0, math.hypot(dx, dy))
    dist = min(dist, l1 + l2 - 0.5)
    # Unit along hip->foot and perpendicular.
    ux, uy = dx / dist, dy / dist
    px, py = -uy, ux
    a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(0.0, l1 * l1 - a * a))
    kx = hx + ux * a + px * h * bend
    ky = hy + uy * a + py * h * bend
    return (kx, ky)


def save(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


# ---------------------------------------------------------------------------
# Humans
# ---------------------------------------------------------------------------

FOOT_Y = 332.0


def walk_feet(phase: int):
    """Near foot x, far foot x, near lift, far lift. +x is forward."""
    table = {
        0: (34, -30, 0, 0),
        1: (6, 2, 0, 16),
        2: (-30, 34, 0, 0),
        3: (2, 6, 16, 0),
    }
    return table[phase]


def arm_angles(phase: int):
    """Near upper-arm angle and far upper-arm angle. 0 is down, + is forward."""
    table = {
        0: (-0.85, 0.75),
        1: (-0.15, 0.15),
        2: (0.85, -0.75),
        3: (0.15, -0.15),
    }
    return table[phase]


def draw_boot(d, foot, color, facing_forward):
    ellipse(d, foot[0] + (4 if facing_forward else -2), foot[1] - 4, 11, 6, OUTLINE)
    ellipse(d, foot[0] + (4 if facing_forward else -2), foot[1] - 5, 9, 4.5, color)
    # Sole planted exactly on FOOT_Y when lift is 0. The caller passes the foot point.


def draw_tool(d, hand, angle, kind, wood):
    length = 78
    end = (hand[0] + math.sin(angle) * length, hand[1] + math.cos(angle) * length)
    line(d, hand, end, OUTLINE, 7)
    line(d, hand, end, wood, 4)
    metal = (168, 162, 150, 255)
    # Keep every tool inside the frame so a thrust cannot leave a cropped tip.
    end = (min(262, max(18, end[0])), min(346, max(18, end[1])))
    if kind == "staff":
        ellipse(d, end[0], end[1], 4, 4, darken(wood, 20))
    elif kind == "rake":
        for i in range(-1, 3):
            t0 = (end[0] + i * 5, end[1])
            t1 = (t0[0] + math.sin(angle + 1.2) * 14, t0[1] + math.cos(angle + 1.2) * 14)
            line(d, t0, t1, OUTLINE, 4)
            line(d, t0, t1, metal, 2)
    elif kind == "broom":
        for i in range(-3, 4):
            t0 = (end[0] + i * 3.2, end[1])
            t1 = (t0[0] + math.sin(angle) * 16, t0[1] + math.cos(angle) * 16)
            line(d, t0, t1, (92, 64, 40, 255), 3)
    elif kind == "hoe":
        blade0 = (end[0] - 12, end[1] - 2)
        blade1 = (end[0] + 14, end[1] + 4)
        line(d, blade0, blade1, OUTLINE, 8)
        line(d, blade0, blade1, metal, 5)
    elif kind == "pitchfork":
        for i in (-6, 0, 6):
            t0 = (end[0] + i, end[1])
            t1 = (t0[0] + math.sin(angle) * 18, t0[1] + math.cos(angle) * 18)
            line(d, t0, t1, OUTLINE, 4)
            line(d, t0, t1, metal, 2)
    elif kind == "spear":
        tip = (end[0] + math.sin(angle) * 16, end[1] + math.cos(angle) * 16)
        tip = (min(262, max(18, tip[0])), min(346, max(18, tip[1])))
        line(d, end, tip, OUTLINE, 6)
        line(d, end, tip, (196, 186, 160, 255), 3)


def paint_human(spec: dict, phase: int, pose: str, w=280, h=360) -> Image.Image:
    im, d = canvas(w, h)
    skin = spec["skin"] + (255,)
    hair = spec["hair"] + (255,)
    cloth = spec["cloth"] + (255,)
    cloth2 = spec["cloth2"] + (255,)
    cloak = spec.get("cloak", spec["cloth2"]) + (255,)
    boot = spec.get("boot", (62, 48, 40)) + (255,)
    wood = (112, 78, 48, 255)
    female = spec["gender"] == "f"
    hip_x = 132.0
    hip_y = 214.0
    shoulder_y = 132.0
    if pose == "walk":
        nx, fx, nl, fl = walk_feet(phase)
        na, fa = arm_angles(phase)
    elif pose == "attack":
        nx, fx, nl, fl = (18, -18, 0, 0)
        na, fa = (1.15 - phase * 0.15, 0.4)
    elif pose == "hurt":
        nx, fx, nl, fl = (10, -16, 0, 0)
        na, fa = (-0.4, 0.2)
        hip_x -= 6
    elif pose == "death":
        return paint_human_death(spec, phase, w, h)
    else:
        nx, fx, nl, fl = (12, -12, 0, 0)
        na, fa = (0.15, -0.1)

    near_foot = (hip_x + 6 + nx, FOOT_Y - nl)
    far_foot = (hip_x - 4 + fx, FOOT_Y - fl)
    far_hip = (hip_x - 8, hip_y)
    near_hip = (hip_x + 8, hip_y)
    far_knee = ik_knee(far_hip, far_foot, 36, 38, 1)
    near_knee = ik_knee(near_hip, near_foot, 36, 38, 1)

    # Far leg first.
    limb(d, far_hip, far_knee, 9, darken(cloth2, 10))
    limb(d, far_knee, far_foot, 8, darken(cloth2, 18))
    draw_boot(d, far_foot, darken(boot, 12), fx > 0)

    # Torso
    shoulder = (hip_x + (4 if pose == "hurt" else 0), shoulder_y)
    top_w = 22 if female else 26
    bot_w = 16 if female else 18
    poly(d, [
        (shoulder[0] - top_w, shoulder[1]),
        (shoulder[0] + top_w - 4, shoulder[1] + 4),
        (hip_x + bot_w, hip_y),
        (hip_x - bot_w, hip_y + 4),
    ], OUTLINE)
    poly(d, [
        (shoulder[0] - top_w + 3, shoulder[1] + 3),
        (shoulder[0] + top_w - 8, shoulder[1] + 6),
        (hip_x + bot_w - 4, hip_y - 2),
        (hip_x - bot_w + 3, hip_y + 1),
    ], cloth)
    # Skirt or tunic hem
    if female and spec.get("skirt", True):
        poly(d, [
            (hip_x - 18, hip_y - 2),
            (hip_x + 16, hip_y),
            (hip_x + 22, hip_y + 46),
            (hip_x - 24, hip_y + 48),
        ], cloth2)
    # Cloak behind the near shoulder, kept inside the body width.
    if spec.get("cloak_on", True):
        poly(d, [
            (shoulder[0] - 8, shoulder[1] + 2),
            (shoulder[0] + 10, shoulder[1] + 8),
            (hip_x + 8, hip_y + 36),
            (hip_x - 20, hip_y + 28),
        ], cloak)

    # Far arm and tool (behind)
    far_sh = (shoulder[0] - 14, shoulder[1] + 8)
    fa_len = 30
    far_el = (far_sh[0] + math.sin(fa) * fa_len, far_sh[1] + math.cos(fa) * fa_len)
    far_hand = (far_el[0] + math.sin(fa * 0.8) * 26, far_el[1] + math.cos(fa * 0.8) * 26)
    limb(d, far_sh, far_el, 7, darken(cloth, 8))
    limb(d, far_el, far_hand, 6, darken(skin, 20))

    # Head
    head = (shoulder[0] + 6, shoulder[1] - 28)
    ellipse(d, head[0], head[1], 18, 20, OUTLINE)
    ellipse(d, head[0], head[1], 15, 17, skin)
    # Hair
    if spec.get("hat"):
        ellipse(d, head[0] - 2, head[1] - 16, 24, 8, (176, 146, 78, 255))
        ellipse(d, head[0] + 2, head[1] - 6, 20, 8, (150, 112, 62, 255))
    elif spec.get("hood"):
        poly(d, [
            (head[0] - 18, head[1] - 8),
            (head[0] + 16, head[1] - 16),
            (head[0] + 14, head[1] + 18),
            (head[0] - 20, head[1] + 16),
        ], hair)
        ellipse(d, head[0] + 4, head[1] + 2, 10, 12, skin)
    else:
        ellipse(d, head[0] - 2, head[1] - 8, 16, 12, hair)
        if spec.get("braid"):
            line(d, (head[0] - 14, head[1] + 4), (head[0] - 22, head[1] + 48), OUTLINE, 8)
            line(d, (head[0] - 14, head[1] + 4), (head[0] - 22, head[1] + 48), hair, 5)
        elif spec.get("short_hair"):
            ellipse(d, head[0] - 6, head[1] + 2, 14, 10, hair)
    # Beard
    if spec.get("beard"):
        poly(d, [
            (head[0] + 6, head[1] + 6),
            (head[0] + 16, head[1] + 4),
            (head[0] + 12, head[1] + 22),
            (head[0] + 2, head[1] + 16),
        ], hair)
    # Profile eye
    eye = (head[0] + 7, head[1] - 2)
    ellipse(d, eye[0], eye[1], 3.6, 3.6, (28, 22, 24, 255))
    ellipse(d, eye[0] + 0.8, eye[1] - 0.8, 1.3, 1.3, (240, 236, 230, 255))
    line(d, (eye[0] - 4, eye[1] - 6), (eye[0] + 5, eye[1] - 4), darken(hair, 20), 2)
    # Profile nose and mouth so the face is not a blank disc.
    poly(d, [
        (head[0] + 12, head[1] - 1),
        (head[0] + 18, head[1] + 3),
        (head[0] + 12, head[1] + 6),
    ], skin)
    line(d, (head[0] + 8, head[1] + 10), (head[0] + 13, head[1] + 9), darken(skin, 40), 2)

    # Near leg over the skirt hem so the stride reads.
    limb(d, near_hip, near_knee, 10, cloth2)
    limb(d, near_knee, near_foot, 8, darken(cloth2, 8))
    draw_boot(d, near_foot, boot, nx > 0)

    # Near arm, opposite the near leg, holding the tool.
    near_sh = (shoulder[0] + 10, shoulder[1] + 10)
    near_el = (near_sh[0] + math.sin(na) * 32, near_sh[1] + math.cos(na) * 32)
    near_hand = (near_el[0] + math.sin(na * 0.85) * 26, near_el[1] + math.cos(na * 0.85) * 26)
    limb(d, near_sh, near_el, 8, cloth)
    limb(d, near_el, near_hand, 6, skin)
    tool_angle = na * 0.65 + (0.35 if spec["tool"] != "spear" else 1.05)
    if pose == "attack":
        tool_angle = 1.35 - phase * 0.15
    draw_tool(d, near_hand, tool_angle, spec["tool"], wood)
    return finish(im, w, h)


def paint_human_death(spec, phase, w, h) -> Image.Image:
    im, d = canvas(w, h)
    skin = spec["skin"] + (255,)
    hair = spec["hair"] + (255,)
    cloth = spec["cloth"] + (255,)
    cloth2 = spec["cloth2"] + (255,)
    boot = spec.get("boot", (62, 48, 40)) + (255,)
    # Collapse toward a full side-lying body. Phase 3 is the corpse.
    drop = [0, 48, 96, 128][phase]
    lean = [0.2, 0.7, 1.15, 1.45][phase]
    ground = FOOT_Y
    hip = (150 - phase * 8, ground - 118 + drop * 0.55)
    if phase == 3:
        # Full body, head at the left, boots at the right, belly on the ground.
        hip = (150, ground - 28)
        head = (78, ground - 36)
        shoulder = (112, ground - 34)
        far_foot = (232, ground - 10)
        near_foot = (248, ground - 6)
        poly(d, [
            (shoulder[0], shoulder[1] - 16),
            (hip[0] + 20, hip[1] - 18),
            (hip[0] + 24, ground - 2),
            (shoulder[0] - 8, ground - 2),
        ], cloth)
        limb(d, (shoulder[0] - 4, shoulder[1]), head, 8, skin)
        ellipse(d, head[0], head[1], 16, 14, skin)
        ellipse(d, head[0] - 2, head[1] - 4, 14, 10, hair)
        ellipse(d, head[0] + 6, head[1] - 2, 2.4, 2.4, (28, 22, 24, 255))
        limb(d, (hip[0] - 4, hip[1]), (200, ground - 16), 8, cloth2)
        limb(d, (200, ground - 16), far_foot, 7, cloth2)
        limb(d, (hip[0] + 6, hip[1] + 4), (214, ground - 12), 9, cloth2)
        limb(d, (214, ground - 12), near_foot, 8, cloth2)
        ellipse(d, far_foot[0], far_foot[1], 10, 5, darken(boot, 10))
        ellipse(d, near_foot[0], near_foot[1], 11, 6, boot)
        # Spear lying with the body, fully inside the frame.
        line(d, (60, ground - 8), (250, ground - 14), OUTLINE, 6)
        line(d, (60, ground - 8), (250, ground - 14), (120, 86, 52, 255), 3)
        line(d, (246, ground - 16), (262, ground - 18), (190, 180, 156, 255), 3)
        return finish(im, w, h)
    shoulder = (hip[0] + math.sin(lean) * 10, hip[1] - 70 + drop * 0.15)
    head = (shoulder[0] + 16, shoulder[1] - 24)
    ellipse(d, head[0], head[1], 16, 18, skin)
    ellipse(d, head[0] - 2, head[1] - 6, 14, 10, hair)
    poly(d, [
        (shoulder[0] - 18, shoulder[1]),
        (shoulder[0] + 16, shoulder[1] + 6),
        (hip[0] + 14, hip[1]),
        (hip[0] - 16, hip[1]),
    ], cloth)
    near_foot = (hip[0] + 36 - phase * 6, ground)
    far_foot = (hip[0] - 10, ground)
    near_knee = ik_knee((hip[0] + 6, hip[1]), near_foot, 34, 36, 1)
    far_knee = ik_knee((hip[0] - 6, hip[1]), far_foot, 34, 36, 1)
    limb(d, (hip[0] - 6, hip[1]), far_knee, 8, darken(cloth2))
    limb(d, far_knee, far_foot, 7, darken(cloth2))
    limb(d, (hip[0] + 6, hip[1]), near_knee, 9, cloth2)
    limb(d, near_knee, near_foot, 8, cloth2)
    ellipse(d, near_foot[0], near_foot[1] - 4, 10, 5, boot)
    ellipse(d, far_foot[0], far_foot[1] - 4, 9, 5, darken(boot))
    return finish(im, w, h)


VILLAGERS = [
    {"id": "nessa", "folder": "villager_nessa", "gender": "f", "skin": (206, 170, 148), "hair": (176, 172, 164),
     "cloth": (96, 62, 78), "cloth2": (72, 48, 58), "cloak": (54, 36, 48), "tool": "staff", "braid": True, "skirt": True},
    {"id": "bram", "folder": "villager_bram", "gender": "m", "skin": (198, 158, 128), "hair": (150, 140, 120),
     "cloth": (112, 78, 52), "cloth2": (78, 58, 42), "cloak": (86, 64, 44), "tool": "rake", "hat": True, "beard": True, "skirt": False},
    {"id": "mera", "folder": "villager_mera", "gender": "f", "skin": (214, 176, 154), "hair": (92, 58, 48),
     "cloth": (128, 96, 78), "cloth2": (96, 72, 58), "cloak": (120, 108, 92), "tool": "broom", "hood": True, "skirt": True},
    {"id": "torv", "folder": "villager_torv", "gender": "m", "skin": (196, 150, 120), "hair": (62, 46, 38),
     "cloth": (78, 86, 62), "cloth2": (58, 62, 46), "cloak": (70, 78, 56), "tool": "staff", "short_hair": True, "skirt": False},
    {"id": "lira", "folder": "villager_lira", "gender": "f", "skin": (208, 164, 140), "hair": (70, 52, 40),
     "cloth": (110, 84, 62), "cloth2": (82, 62, 48), "cloak": (86, 96, 64), "tool": "hoe", "hood": True, "skirt": True},
    {"id": "edrick", "folder": "villager_edrick", "gender": "m", "skin": (188, 146, 116), "hair": (90, 70, 52),
     "cloth": (98, 90, 78), "cloth2": (70, 64, 54), "cloak": (150, 146, 136), "tool": "pitchfork", "beard": True, "short_hair": True, "skirt": False},
]

SOLDIER = {
    "id": "enemy6", "folder": "enemy6", "gender": "m", "skin": (186, 150, 124), "hair": (40, 36, 40),
    "cloth": (92, 28, 32), "cloth2": (70, 72, 78), "cloak": (120, 32, 36), "boot": (48, 42, 46),
    "tool": "spear", "hood": True, "skirt": False, "cloak_on": True,
}


def dump_human(spec):
    folder = os.path.join(ROOT, spec["folder"])
    for pose, count_name in (("idle", "idle"), ("walk", "walk")):
        for i in range(4):
            phase = 0 if pose == "idle" else i
            img = paint_human(spec, phase, "walk" if pose == "walk" else "idle")
            save(img, os.path.join(folder, f"{spec['id']}_{count_name}_{i+1}.png"))
    if spec["id"] == "enemy6":
        for pose in ("attack", "hurt", "death"):
            for i in range(4):
                img = paint_human(spec, i, pose)
                save(img, os.path.join(folder, f"enemy6_{pose}_{i+1}.png"))


# ---------------------------------------------------------------------------
# Dragon rider
# ---------------------------------------------------------------------------

HOOF_Y = 338.0


def dragon_leg_targets(phase: int):
    """Diagonal walk. Each entry is (x offset from hip, lift)."""
    # near fore, far fore, near hind, far hind
    cycle = {
        # contact: near-fore + far-hind forward
        0: ((32, 0), (-26, 0), (-28, 0), (30, 0)),
        # passing: the rear diagonal swings through, lifted
        1: ((6, 0), (4, 14), (4, 14), (4, 0)),
        # opposite contact
        2: ((-28, 0), (32, 0), (30, 0), (-26, 0)),
        3: ((4, 14), (6, 0), (6, 0), (4, 14)),
    }
    return cycle[phase]


def paint_dragon(phase: int, pose: str) -> Image.Image:
    w, h = 400, 360
    im, d = canvas(w, h)
    scale_body = (46, 34, 52, 255)
    scale_lit = (72, 52, 70, 255)
    gold = (196, 156, 62, 255)
    wing = (36, 28, 44, 255)
    rider_red = (150, 42, 40, 255)
    rider_dark = (70, 24, 28, 255)
    skin = (196, 160, 132, 255)
    if pose == "death":
        return paint_dragon_death(phase)
    body_y = 196
    if pose == "attack":
        body_y = 190 - phase * 2
    elif pose == "hurt":
        body_y = 204
    # Wings behind
    poly(d, [(210, body_y - 10), (150, body_y - 78), (250, body_y - 20), (230, body_y + 10)], wing)
    poly(d, [(200, body_y - 6), (168, body_y - 60), (236, body_y - 8)], darken(wing, 10))
    # Tail
    poly(d, [(150, body_y + 6), (70, body_y + 28), (86, body_y + 48), (160, body_y + 24)], scale_body)
    line(d, (120, body_y + 16), (78, body_y + 30), gold, 2)
    # Legs
    hips = {
        "nf": (236, body_y + 18),
        "ff": (250, body_y + 16),
        "nh": (156, body_y + 20),
        "fh": (140, body_y + 18),
    }
    if pose == "walk":
        offs = dragon_leg_targets(phase)
    elif pose == "attack":
        offs = ((18 + phase * 4, 0), (-10, 0), (-16, 0), (8, 0))
    else:
        offs = ((16, 0), (-14, 0), (-14, 0), (12, 0))
    order = ["fh", "ff", "nh", "nf"]
    keys = ["nf", "ff", "nh", "fh"]
    off_map = dict(zip(keys, offs))
    for key in ("fh", "ff"):
        ox, lift = off_map[key]
        hip = hips[key]
        foot = (hip[0] + ox, HOOF_Y - lift)
        knee = ik_knee(hip, foot, 34, 36, 1 if "f" in key else -1)
        limb(d, hip, knee, 11, darken(scale_body, 8))
        limb(d, knee, foot, 9, darken(scale_body, 16))
        ellipse(d, foot[0], foot[1] - 3, 8, 4, (28, 22, 30, 255))
    # Body
    ellipse(d, 196, body_y, 78, 32, OUTLINE)
    ellipse(d, 196, body_y, 74, 28, scale_body)
    ellipse(d, 210, body_y - 6, 40, 14, scale_lit)
    for gx in (150, 176, 202, 228):
        line(d, (gx, body_y - 16), (gx + 8, body_y + 16), gold, 2)
    # Neck and head, overlapping so the snout is part of the body.
    neck0 = (246, body_y - 6)
    neck1 = (292, body_y - 28)
    limb(d, neck0, neck1, 18, scale_body)
    head = (318, body_y - 34)
    if pose == "attack":
        head = (332, body_y - 24)
    ellipse(d, head[0], head[1], 28, 18, OUTLINE)
    ellipse(d, head[0], head[1], 25, 15, scale_lit)
    # Snout grown out of the skull, not a separate dash.
    poly(d, [
        (head[0] + 4, head[1] - 6),
        (head[0] + 46, head[1] + 2),
        (head[0] + 44, head[1] + 12),
        (head[0] + 6, head[1] + 10),
    ], OUTLINE)
    poly(d, [
        (head[0] + 8, head[1] - 2),
        (head[0] + 40, head[1] + 4),
        (head[0] + 38, head[1] + 10),
        (head[0] + 8, head[1] + 8),
    ], scale_lit)
    # Horns and jaw
    line(d, (head[0] - 4, head[1] - 10), (head[0] - 18, head[1] - 32), gold, 5)
    line(d, (head[0] + 8, head[1] - 12), (head[0] + 16, head[1] - 30), gold, 4)
    ellipse(d, head[0] + 10, head[1] - 2, 3.4, 3.4, (180, 40, 36, 255))
    ellipse(d, head[0] + 11, head[1] - 3, 1.2, 1.2, (255, 220, 180, 255))
    # Near legs in front of the body
    for key in ("nh", "nf"):
        ox, lift = off_map[key]
        hip = hips[key]
        foot = (hip[0] + ox, HOOF_Y - lift)
        knee = ik_knee(hip, foot, 36, 38, 1 if key == "nf" else -1)
        limb(d, hip, knee, 12, scale_body)
        limb(d, knee, foot, 10, darken(scale_body, 6))
        ellipse(d, foot[0] + 2, foot[1] - 3, 9, 5, (24, 18, 26, 255))
        ellipse(d, foot[0] + 2, foot[1] - 4, 7, 3.5, gold)
    # Rider. His near leg swings a short seated stride opposite the near foreleg,
    # so the two of them share one gait.
    saddle = (198, body_y - 30)
    ellipse(d, saddle[0], saddle[1] + 8, 16, 8, rider_dark)
    # Rider legs
    if pose == "walk":
        rider_phase_x = [14, 2, -12, 0][phase]
        rider_lift = [0, 0, 0, 6][phase]
    else:
        rider_phase_x, rider_lift = 6, 0
    r_hip = (saddle[0] + 2, saddle[1] + 6)
    r_foot = (r_hip[0] + rider_phase_x, saddle[1] + 42 - rider_lift)
    r_knee = ik_knee(r_hip, r_foot, 20, 22, 1)
    limb(d, r_hip, r_knee, 8, rider_dark)
    limb(d, r_knee, r_foot, 7, rider_red)
    ellipse(d, r_foot[0], r_foot[1], 7, 4, (40, 28, 24, 255))
    # Far leg, opposite
    f_foot = (r_hip[0] - rider_phase_x, saddle[1] + 40)
    f_knee = ik_knee((r_hip[0] - 4, r_hip[1]), f_foot, 18, 20, 1)
    limb(d, (r_hip[0] - 4, r_hip[1]), f_knee, 7, darken(rider_dark))
    limb(d, f_knee, f_foot, 6, darken(rider_red))
    # Torso and head
    torso = (saddle[0] - 2, saddle[1] - 28)
    poly(d, [
        (torso[0] - 12, torso[1]),
        (torso[0] + 12, torso[1] + 2),
        (saddle[0] + 10, saddle[1]),
        (saddle[0] - 12, saddle[1]),
    ], rider_red)
    ellipse(d, torso[0] + 4, torso[1] - 16, 11, 12, OUTLINE)
    ellipse(d, torso[0] + 4, torso[1] - 16, 9, 10, skin)
    # Helm
    poly(d, [
        (torso[0] - 8, torso[1] - 18),
        (torso[0] + 14, torso[1] - 28),
        (torso[0] + 16, torso[1] - 8),
        (torso[0] - 6, torso[1] - 6),
    ], rider_dark)
    ellipse(d, torso[0] + 8, torso[1] - 14, 2.4, 2.4, (230, 210, 170, 255))
    # Lance in the near hand, tilting with the gait so the arm matches the legs.
    if pose == "walk":
        # Stay above the snout. Positive sine points down the screen.
        lance_ang = [-0.55, -0.40, -0.22, -0.38][phase]
    elif pose == "attack":
        lance_ang = [-0.15, -0.05, 0.02, 0.08][phase]
    else:
        lance_ang = -0.42
    hand = (torso[0] + 14, torso[1] + 8)
    lance_len = 150
    tip = (hand[0] + math.cos(lance_ang) * lance_len, hand[1] + math.sin(lance_ang) * lance_len)
    # Keep the lance inside the frame.
    tip = (min(w - 18, max(18, tip[0])), min(h - 18, max(18, tip[1])))
    line(d, hand, tip, OUTLINE, 6)
    line(d, hand, tip, gold, 3)
    return finish(im, w, h)


def paint_dragon_death(phase: int) -> Image.Image:
    w, h = 460, 360
    im, d = canvas(w, h)
    scale_body = (46, 34, 52, 255)
    gold = (196, 156, 62, 255)
    rider_red = (150, 42, 40, 255)
    ground = 332
    # Progressive collapse. Every frame keeps head, torso, four legs, tail, and rider.
    sink = [0, 36, 78, 108][phase]
    body_c = (230, 188 + sink * 0.35)
    if phase < 3:
        ellipse(d, body_c[0], body_c[1], 90, 30, scale_body)
        # neck
        head = (body_c[0] + 110, body_c[1] - 40 + sink * 0.4)
        limb(d, (body_c[0] + 60, body_c[1] - 8), head, 14, scale_body)
        ellipse(d, head[0], head[1], 22, 12, (72, 52, 70, 255))
        # tail
        poly(d, [
            (body_c[0] - 70, body_c[1]),
            (70, body_c[1] + 20),
            (90, ground - 8),
            (body_c[0] - 40, body_c[1] + 20),
        ], scale_body)
        # four legs still attached
        for i, hx in enumerate((150, 180, 270, 300)):
            foot = (hx + (10 if i % 2 == 0 else -8), ground)
            knee = (hx, (body_c[1] + ground) * 0.5)
            limb(d, (hx, body_c[1] + 16), knee, 9, scale_body)
            limb(d, knee, foot, 8, darken(scale_body))
            ellipse(d, foot[0], foot[1] - 3, 8, 4, gold)
        # rider pitching forward
        rider = (body_c[0] - 10, body_c[1] - 36 + sink * 0.45)
        ellipse(d, rider[0], rider[1], 12, 14, rider_red)
        ellipse(d, rider[0] + 6, rider[1] - 16, 8, 8, (196, 160, 132, 255))
        return finish(im, w, h)
    # Frame 4: full side-lying body. Belly is the lowest pixel. Head, horns,
    # four legs, tail, wings, rider, and lance all sit inside the margins.
    belly = ground - 4
    back = belly - 46
    poly(d, [
        (96, back + 10),
        (360, back + 6),
        (372, belly),
        (88, belly),
    ], scale_body)
    # Gold cracks along the flank
    for gx in (140, 190, 250, 310):
        line(d, (gx, back + 12), (gx + 16, belly - 6), gold, 2)
    # Head
    ellipse(d, 78, back + 8, 28, 16, (72, 52, 70, 255))
    line(d, (70, back - 2), (52, back - 22), gold, 4)
    line(d, (86, back), (96, back - 20), gold, 3)
    ellipse(d, 92, back + 6, 3, 3, (180, 40, 36, 255))
    line(d, (96, back + 12), (124, back + 18), darken(scale_body), 4)
    # Tail
    poly(d, [(340, back + 16), (420, back + 28), (424, belly - 4), (348, belly - 8)], scale_body)
    # Four legs folded but fully drawn under the belly line, soles on the ground.
    for hx, fx in ((130, 118), (168, 186), (250, 236), (300, 322)):
        limb(d, (hx, back + 20), (fx, belly - 8), 8, darken(scale_body, 6))
        ellipse(d, fx, belly - 2, 9, 5, (24, 18, 26, 255))
    # Wing folded on the back
    poly(d, [(180, back + 4), (240, back - 18), (280, back + 8), (200, back + 12)], (36, 28, 44, 255))
    # Rider lying along the ribs
    ellipse(d, 200, back - 2, 22, 12, rider_red)
    ellipse(d, 176, back - 4, 10, 9, (196, 160, 132, 255))
    line(d, (168, back - 10), (156, back - 18), (40, 28, 32, 255), 3)
    # Lance on the ground in front of the body
    line(d, (48, belly - 2), (200, belly - 6), OUTLINE, 5)
    line(d, (48, belly - 2), (200, belly - 6), gold, 2)
    return finish(im, w, h)


def dump_dragon():
    folder = os.path.join(ROOT, "boss7")
    for pose in ("idle", "walk", "attack", "hurt", "death"):
        for i in range(4):
            img = paint_dragon(0 if pose == "idle" else i, "walk" if pose == "walk" else pose if pose != "idle" else "idle")
            if pose == "idle":
                img = paint_dragon(0, "idle")
            save(img, os.path.join(folder, f"boss7_{pose}_{i+1}.png"))


def assert_clean(path: str):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    a = im.getchannel("A")
    bbox = a.getbbox()
    if bbox is None:
        raise SystemExit(f"empty {path}")
    l, t, r, b = bbox
    if l < 2 or t < 2 or r > w - 2 or b > h - 2:
        raise SystemExit(f"cropped {path} bbox={bbox} size={w}x{h}")


def assert_walk(folder, prefix, h=360):
    """The forward-most planted hoof must swap sides across the four frames."""
    xs = []
    for i in range(1, 5):
        im = Image.open(os.path.join(folder, f"{prefix}_{i}.png")).convert("RGBA")
        px = im.load()
        lowest = 0
        for y in range(h - 1, 0, -1):
            if any(px[x, y][3] > 40 for x in range(im.size[0])):
                lowest = y
                break
        cols = []
        for y in range(max(0, lowest - 8), lowest + 1):
            for x in range(im.size[0]):
                if px[x, y][3] > 40:
                    cols.append(x)
        if not cols:
            raise SystemExit(f"no feet {prefix} {i}")
        xs.append((min(cols), max(cols), lowest))
    # Contact frames 1 and 3 must not share the same leading foot.
    lead1 = xs[0][1]
    lead3 = xs[2][1]
    if abs(lead1 - lead3) < 8:
        raise SystemExit(f"walk does not alternate {prefix}: {xs}")
    print(prefix, "feet", xs)


def main():
    for spec in VILLAGERS:
        dump_human(spec)
        folder = os.path.join(ROOT, spec["folder"])
        for name in os.listdir(folder):
            if name.endswith(".png"):
                assert_clean(os.path.join(folder, name))
        assert_walk(folder, f"{spec['id']}_walk")
    dump_human(SOLDIER)
    folder = os.path.join(ROOT, "enemy6")
    for name in os.listdir(folder):
        if name.endswith(".png"):
            assert_clean(os.path.join(folder, name))
    assert_walk(folder, "enemy6_walk")
    dump_dragon()
    folder = os.path.join(ROOT, "boss7")
    for name in os.listdir(folder):
        if name.endswith(".png"):
            assert_clean(os.path.join(folder, name))
    assert_walk(folder, "boss7_walk", 360)
    # Death 4 must be a wide body, not a mound.
    death = Image.open(os.path.join(folder, "boss7_death_4.png")).convert("RGBA")
    box = death.getchannel("A").getbbox()
    if box[2] - box[0] < 280 or box[3] - box[1] < 40:
        raise SystemExit(f"dragon corpse is cropped {box}")
    ed = Image.open(os.path.join(ROOT, "enemy6", "enemy6_death_4.png")).convert("RGBA")
    ebox = ed.getchannel("A").getbbox()
    if ebox[2] - ebox[0] < 140:
        raise SystemExit(f"soldier corpse is cropped {ebox}")
    print("ashfen sprites ok", box, ebox)


if __name__ == "__main__":
    main()
