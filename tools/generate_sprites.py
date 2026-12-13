#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Phase 7.2 第一批像素精靈圖生成器（確定性、可重跑）。

產出：
  assets/sprites/characters/taoist_aoxuan.png    32x32 x6  [idle0 idle1 run0..3]
  assets/sprites/characters/sword_zixiao.png     32x32 x6
  assets/sprites/characters/talisman_danqing.png 32x32 x6
  assets/sprites/enemies/cyber_zombie.png        32x32 x4  [idle0 idle1 run0 run1]
  assets/sprites/enemies/glitch_doll.png         32x32 x4
  assets/sprites/enemies/wraith_server.png       32x32 x4
  assets/sprites/bosses/boss_cuijue.png          64x64 x4  [idle 0..3]
  tools/preview_batch1.png                       6x NEAREST 總覽（棋盤背景）

像素品質護欄：
  - 每個材質 3 階明暗（暗面往紫藍偏、亮面往青白／暖黃偏）
  - 1px 深紫黑外輪廓 #090710
  - 點狀霓虹高光，不做大面積平塗
  - 1:1.2 Q 版大頭身比；idle 呼吸 1px、run 四幀雙腳交替

用法：python tools/generate_sprites.py
"""

import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUTLINE = (9, 7, 16, 255)
HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
SPRITES = os.path.join(PROJECT, "assets", "sprites")
UI_DIR = os.path.join(PROJECT, "assets", "ui")

# ---------------------------------------------------------------------------
# 調色盤：每個材質三階，暗面偏紫藍、亮面偏青白／暖黃（Hue Shifting）
# ---------------------------------------------------------------------------
PALETTES = {
    "aoxuan": {
        "robe_dark": (8, 52, 84, 255),
        "robe": (0, 150, 194, 255),
        "robe_light": (128, 244, 255, 255),
        "hat_dark": (128, 96, 0, 255),
        "hat": (255, 226, 0, 255),
        "hat_light": (255, 250, 186, 255),
        "skin": (24, 26, 40, 255),
        "accent": (0, 240, 255, 255),
        "glow": (255, 240, 150, 255),
        "boot": (40, 28, 70, 255),
    },
    "zixiao": {
        "robe_dark": (44, 6, 78, 255),
        "robe": (157, 0, 255, 255),
        "robe_light": (214, 150, 255, 255),
        "hat_dark": (16, 30, 54, 255),
        "hat": (44, 92, 132, 255),
        "hat_light": (150, 240, 255, 255),
        "skin": (18, 16, 34, 255),
        "accent": (0, 240, 255, 255),
        "glow": (190, 250, 255, 255),
        "boot": (32, 16, 54, 255),
    },
    "danqing": {
        "robe_dark": (92, 18, 6, 255),
        "robe": (255, 69, 0, 255),
        "robe_light": (255, 186, 120, 255),
        "hat_dark": (110, 76, 0, 255),
        "hat": (255, 215, 0, 255),
        "hat_light": (255, 246, 170, 255),
        "skin": (36, 18, 20, 255),
        "accent": (255, 215, 0, 255),
        "glow": (255, 240, 170, 255),
        "boot": (60, 26, 20, 255),
    },
    "zombie": {
        "robe_dark": (30, 40, 44, 255),
        "robe": (58, 78, 78, 255),
        "robe_light": (120, 150, 146, 255),
        "hat_dark": (26, 20, 16, 255),
        "hat": (54, 42, 30, 255),
        "hat_light": (110, 92, 66, 255),
        "skin": (96, 140, 120, 255),
        "accent": (255, 0, 85, 255),
        "glow": (255, 120, 170, 255),
        "boot": (24, 30, 34, 255),
    },
    "doll": {
        "robe_dark": (150, 150, 168, 255),
        "robe": (226, 226, 236, 255),
        "robe_light": (255, 255, 255, 255),
        "hat_dark": (110, 110, 130, 255),
        "hat": (180, 180, 200, 255),
        "hat_light": (240, 240, 255, 255),
        "skin": (200, 196, 210, 255),
        "accent": (255, 0, 85, 255),
        "glow": (255, 90, 150, 255),
        "boot": (120, 120, 140, 255),
    },
    "server": {
        "robe_dark": (18, 20, 24, 255),
        "robe": (44, 50, 60, 255),
        "robe_light": (120, 134, 150, 255),
        "hat_dark": (10, 10, 14, 255),
        "hat": (30, 34, 42, 255),
        "hat_light": (90, 100, 116, 255),
        "skin": (60, 70, 84, 255),
        "accent": (255, 0, 85, 255),
        "glow": (255, 90, 120, 255),
        "boot": (14, 16, 20, 255),
    },
    "boss": {
        "robe_dark": (66, 44, 6, 255),
        "robe": (212, 175, 55, 255),
        "robe_light": (255, 232, 150, 255),
        "hat_dark": (40, 6, 10, 255),
        "hat": (255, 0, 51, 255),
        "hat_light": (255, 130, 150, 255),
        "skin": (32, 26, 20, 255),
        "accent": (255, 0, 51, 255),
        "glow": (255, 210, 120, 255),
        "boot": (28, 20, 14, 255),
    },
}


# ---------------------------------------------------------------------------
# 共用色票（契約色；批次一細節用）
# ---------------------------------------------------------------------------
GOLD = (212, 175, 55, 255)
GOLD_LIGHT = (255, 232, 150, 255)
GOLD_DARK = (110, 78, 18, 255)
JADE = (74, 222, 178, 255)
STEEL = (124, 142, 162, 255)
STEEL_LIGHT = (206, 224, 236, 255)
RUST = (138, 74, 40, 255)
TALISMAN = (255, 72, 72, 255)
SILK_RED = (196, 12, 34, 255)
HALO_RED = (92, 8, 20, 255)


# ---------------------------------------------------------------------------
# 基本繪圖工具
# ---------------------------------------------------------------------------
def new_frame(size):
    return Image.new("RGBA", (size, size), (0, 0, 0, 0))


def px(draw, x, y, color):
    draw.point((int(x), int(y)), fill=color)


def box(draw, x0, y0, x1, y1, color):
    draw.rectangle([int(min(x0, x1)), int(min(y0, y1)), int(max(x0, x1)), int(max(y0, y1))], fill=color)


def poly(draw, points, color):
    draw.polygon([(int(p[0]), int(p[1])) for p in points], fill=color)


def add_outline(image):
    """在剪影外緣補 1px 深紫黑外輪廓（不改動內部像素）。"""
    alpha = image.split()[3]
    grown = alpha.filter(ImageFilter.MaxFilter(3))
    border = ImageChops.subtract(grown, alpha)
    out = image.copy()
    dark = Image.new("RGBA", image.size, OUTLINE)
    out.paste(dark, (0, 0), border)
    return out


def neon_dots(draw, points, color):
    for point in points:
        px(draw, point[0], point[1], color)


# ---------------------------------------------------------------------------
# 三位主角（32x32，6 幀：idle0-1 + run0-3）
# ---------------------------------------------------------------------------
def octagon_ring(draw, cx, cy, radius, color, phase=0.0):
    """八邊形環（八卦外框），phase 為旋轉角（度）。"""
    points = [
        (int(round(cx + math.cos(math.radians(22.5 + phase + index * 45)) * radius)),
         int(round(cy + math.sin(math.radians(22.5 + phase + index * 45)) * radius)))
        for index in range(8)
    ]
    for index in range(8):
        draw.line([points[index], points[(index + 1) % 8]], fill=color, width=1)


def ground_shadow(image, cx, y, half_width, alpha=72):
    """貼地半透明暗紫投影；在外輪廓之後疊加，不參與描邊。"""
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(layer)
    shadow_draw.ellipse([cx - half_width, y - 1, cx + half_width, y],
                        fill=(48, 20, 68, alpha))
    return Image.alpha_composite(image, layer)


def draw_taoist(palette, frame_index, variant):
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    idle = frame_index < 2
    step = frame_index - 2

    # --- 動作參數：idle 呼吸；run 四幀手腳前後交替 + 衣襬擺動
    if idle:
        bob = frame_index
        swing = 0
        hem = 0
        hat_shift = 0
        fdx_l = fdx_r = 0
        lift_l = lift_r = 0
        sleeve = 0
    else:
        bob = 1 if step % 2 == 0 else 0
        swing = (2, 0, -2, 0)[step]
        hem = (1, 0, -1, 0)[step]
        hat_shift = (0, 1, 0, -1)[step]
        fdx_l = (0, 1, 1, 0)[step]
        fdx_r = (0, -1, -1, 0)[step]
        lift_l = (1, 0, 0, 0)[step]
        lift_r = (0, 0, 1, 0)[step]
        sleeve = (1, 0, 1, 0)[step]

    head_top = 9 + bob
    head_bottom = head_top + 7
    robe_top = head_bottom + 1
    hem_y = 25 + bob
    foot_y = 26 + bob
    hs = hat_shift
    sway = hem

    # --- 道袍：窄肩外擴下擺，左暗／中亮／右亮三階
    poly(draw, [(11, robe_top), (20, robe_top),
                (22 + sway, hem_y), (9 + sway, hem_y)], palette["robe"])
    poly(draw, [(11, robe_top), (13, robe_top),
                (11 + sway, hem_y), (9 + sway, hem_y)], palette["robe_dark"])
    poly(draw, [(19, robe_top + 1), (20, robe_top),
                (22 + sway, hem_y), (20 + sway, hem_y)], palette["robe_light"])
    box(draw, 9 + sway, hem_y - 1, 22 + sway, hem_y - 1, palette["robe_dark"])
    px(draw, 14 + sway, hem_y - 3, palette["robe_dark"])
    px(draw, 17 + sway, hem_y - 3, palette["robe_dark"])

    # --- 交領右衽衣襟（Y 字，破除方塊感）
    poly(draw, [(13, robe_top), (14, robe_top),
                (17, robe_top + 3), (16, robe_top + 3)], palette["robe_light"])
    poly(draw, [(14, robe_top + 1), (15, robe_top + 1),
                (17, robe_top + 3), (16, robe_top + 3)], palette["robe_dark"])

    # --- 腰帶（金線 + 玉扣）
    sash_y = robe_top + 4
    box(draw, 10, sash_y, 21, sash_y + 1, GOLD_DARK)
    box(draw, 10, sash_y, 21, sash_y, GOLD)
    px(draw, 15, sash_y + 1, palette["glow"])
    px(draw, 16, sash_y + 1, palette["glow"])

    # --- 頭（Q 版大頭 + 上下暗邊）
    box(draw, 12, head_top, 19, head_bottom, palette["skin"])
    box(draw, 12, head_top, 19, head_top, palette["robe_dark"])
    box(draw, 13, head_bottom, 18, head_bottom, palette["robe_dark"])

    # --- 護目鏡（idle 奇幀會閃高光）
    visor_y = head_top + 3
    box(draw, 12, visor_y, 19, visor_y + 1, palette["robe_dark"])
    neon_dots(draw, [(13, visor_y), (18, visor_y)], palette["accent"])
    if frame_index % 2 == 1:
        px(draw, 14, visor_y, palette["glow"])
        px(draw, 17, visor_y, palette["glow"])

    # --- 冠帽（三人剪影辨識度來源）
    if variant == "aoxuan":
        # 竹編斗笠：錐形帽體 + 寬帽簷 + 編織交錯紋
        poly(draw, [(15 + hs, head_top - 6), (21 + hs, head_top - 1),
                    (10 + hs, head_top - 1)], palette["hat"])
        poly(draw, [(15 + hs, head_top - 6), (16 + hs, head_top - 3),
                    (12 + hs, head_top - 1), (10 + hs, head_top - 1)],
             palette["hat_dark"])
        poly(draw, [(16 + hs, head_top - 3), (21 + hs, head_top - 1),
                    (18 + hs, head_top - 1)], palette["hat_light"])
        box(draw, 6 + hs, head_top - 1, 25 + hs, head_top, palette["hat"])
        box(draw, 6 + hs, head_top + 1, 25 + hs, head_top + 1, palette["hat_dark"])
        neon_dots(draw, [(11 + hs, head_top - 2), (15 + hs, head_top - 4),
                         (19 + hs, head_top - 2), (9 + hs, head_top + 1),
                         (22 + hs, head_top + 1)], palette["hat_dark"])
        # 帽側兩道隨步伐飄動的黃符帶
        for side, base in ((-1, 7 + hs), (1, 24 + hs)):
            box(draw, base, head_top + 2, base, head_top + 4, palette["hat"])
            px(draw, base + side * (1 + (sway > 0)), head_top + 5, palette["hat"])
            px(draw, base - side, head_top + 6, palette["accent"])
    elif variant == "zixiao":
        # 劍冠：束髮劍形冠 + 出鞘利刃尖
        box(draw, 11 + hs, head_top - 2, 20 + hs, head_top - 1, palette["hat_dark"])
        box(draw, 12 + hs, head_top - 4, 19 + hs, head_top - 2, palette["hat"])
        box(draw, 15 + hs, head_top - 6, 16 + hs, head_top - 4, STEEL)
        px(draw, 15 + hs, head_top - 6, STEEL_LIGHT)
        px(draw, 16 + hs, head_top - 5, STEEL_LIGHT)
        box(draw, 14 + hs, head_top - 4, 17 + hs, head_top - 4, palette["hat_light"])
        neon_dots(draw, [(13 + hs, head_top - 2), (18 + hs, head_top - 2)],
                  palette["accent"])
        # 紫雷肩甲
        neon_dots(draw, [(20, robe_top + 1), (21, robe_top + 2),
                         (22, robe_top + 1)], palette["glow"])
    else:
        # 丹青：高冠 + 橫插玉簪
        box(draw, 11 + hs, head_top - 2, 20 + hs, head_top - 1, palette["hat_dark"])
        box(draw, 12 + hs, head_top - 4, 19 + hs, head_top - 2, palette["hat"])
        box(draw, 13 + hs, head_top - 5, 18 + hs, head_top - 4, palette["hat_dark"])
        box(draw, 9 + hs, head_top - 3, 22 + hs, head_top - 3, JADE)
        px(draw, 23 + hs, head_top - 3, palette["glow"])
        neon_dots(draw, [(15 + hs, head_top - 1), (16 + hs, head_top - 1)],
                  palette["accent"])

    # --- 雙臂寬袖（隨步伐前後擺動）
    arm_y = robe_top + 1
    box(draw, 9, arm_y - sleeve, 11, arm_y + 3, palette["robe_dark"])
    poly(draw, [(9, arm_y + 3), (11, arm_y + 3),
                (11 + swing // 2, arm_y + 6), (9 + swing // 2, arm_y + 6)],
         palette["robe_dark"])
    box(draw, 20, arm_y + sleeve, 22, arm_y + 4, palette["robe"])
    poly(draw, [(20, arm_y + 4), (22, arm_y + 4),
                (22 + swing // 2, arm_y + 7), (20 + swing // 2, arm_y + 7)],
         palette["robe_light"])
    neon_dots(draw, [(10 + swing // 2, arm_y + 6),
                     (21 + swing // 2, arm_y + 7)], palette["accent"])

    # --- 角色專屬背掛配件
    if variant == "aoxuan":
        # 背後斜揹符筒
        for offset in range(6):
            px(draw, 21 + offset // 2, robe_top - 1 + offset, palette["robe_dark"])
        neon_dots(draw, [(23, robe_top + 1), (24, robe_top + 3)], palette["accent"])
    elif variant == "zixiao":
        # 斜揹長劍：鞘尾探出右下、劍柄探出右上
        for offset in range(8):
            px(draw, 22 + offset // 3, hem_y - 1 - offset, STEEL)
        neon_dots(draw, [(24, hem_y - 4), (25, hem_y - 7)], palette["glow"])
        box(draw, 23, robe_top, 26, robe_top, GOLD_DARK)
        px(draw, 25, robe_top - 1, STEEL_LIGHT)
    else:
        # 側邊懸浮旋轉八卦印（逐幀轉 45 度）
        seal_cx, seal_cy = 25, robe_top + 2
        octagon_ring(draw, seal_cx, seal_cy, 3, palette["hat"],
                     phase=frame_index * 45)
        px(draw, seal_cx, seal_cy, palette["glow"])
        angle = math.radians(frame_index * 90)
        px(draw, seal_cx + int(round(math.cos(angle) * 4)),
           seal_cy + int(round(math.sin(angle) * 4)), palette["accent"])

    # --- 雙腳（跑步四幀交替抬腳）
    box(draw, 12 + fdx_l, foot_y - lift_l, 14 + fdx_l, foot_y + 1 - lift_l,
        palette["boot"])
    box(draw, 17 + fdx_r, foot_y - lift_r, 19 + fdx_r, foot_y + 1 - lift_r,
        palette["boot"])
    neon_dots(draw, [(12 + fdx_l, foot_y + 1 - lift_l),
                     (19 + fdx_r, foot_y + 1 - lift_r)], palette["accent"])

    outlined = add_outline(image)
    return ground_shadow(outlined, 15, foot_y + 3, 6, 70)


# ---------------------------------------------------------------------------
# 賽博殭屍（32x32，4 幀）
# ---------------------------------------------------------------------------
def draw_zombie(palette, frame_index):
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    bob = 1 if frame_index % 2 else 0
    sway = (0, 1, 0, -1)[frame_index]
    arm = (1, 0, -1, 0)[frame_index]

    body_top = 11 + bob
    hem_y = 25 + bob
    head_top = body_top - 8
    foot_y = 26 + bob

    # --- 清朝官服：窄肩外擴下擺，左暗／右亮
    poly(draw, [(11, body_top), (20, body_top),
                (22 + sway, hem_y), (9 + sway, hem_y)], palette["robe"])
    poly(draw, [(11, body_top), (14, body_top),
                (11 + sway, hem_y), (9 + sway, hem_y)], palette["robe_dark"])
    poly(draw, [(19, body_top + 1), (20, body_top),
                (22 + sway, hem_y), (20 + sway, hem_y)], palette["robe_light"])
    box(draw, 9 + sway, hem_y - 1, 22 + sway, hem_y, palette["robe_dark"])
    px(draw, 15 + sway, hem_y - 3, palette["robe_dark"])
    px(draw, 12 + sway, hem_y - 4, palette["robe_dark"])

    # --- 胸前補子（金框官階徽章＋雲紋）
    box(draw, 13, body_top + 2, 18, body_top + 7, GOLD_DARK)
    box(draw, 14, body_top + 3, 17, body_top + 6, palette["robe_dark"])
    neon_dots(draw, [(15, body_top + 3), (16, body_top + 3),
                     (15, body_top + 5), (16, body_top + 5)], GOLD)
    px(draw, 16, body_top + 4, palette["accent"])

    # --- 頭（青綠皮膚＋上下暗邊）
    box(draw, 12, head_top, 19, head_top + 6, palette["skin"])
    box(draw, 12, head_top, 19, head_top, palette["robe_dark"])
    box(draw, 13, head_top + 6, 18, head_top + 6, palette["robe_dark"])
    box(draw, 11, head_top + 2, 11, head_top + 4, palette["robe_dark"])
    box(draw, 20, head_top + 2, 20, head_top + 4, palette["robe_light"])

    # --- 額前故障符咒（逐幀閃爍＋符紋翻轉）
    talisman = palette["accent"] if frame_index % 2 == 0 else TALISMAN
    box(draw, 14, head_top + 1, 17, head_top + 3, talisman)
    if frame_index % 2 == 0:
        neon_dots(draw, [(15, head_top + 1), (16, head_top + 3)],
                  palette["hat_dark"])
    else:
        neon_dots(draw, [(16, head_top + 1), (15, head_top + 3)],
                  palette["hat_dark"])
    # 紅眼與縫線嘴
    neon_dots(draw, [(13, head_top + 4), (18, head_top + 4)], palette["glow"])
    px(draw, 13, head_top + 5, palette["accent"])
    px(draw, 18, head_top + 5, palette["accent"])
    px(draw, 15, head_top + 6, palette["hat_dark"])
    px(draw, 16, head_top + 6, palette["hat_dark"])

    # --- 官帽：分層帽簷＋金頂珠
    box(draw, 10, head_top - 2, 21, head_top - 1, palette["hat_dark"])
    box(draw, 12, head_top - 4, 19, head_top - 2, palette["hat"])
    box(draw, 13, head_top - 5, 18, head_top - 4, palette["hat_light"])
    box(draw, 15, head_top - 7, 16, head_top - 5, GOLD_DARK)
    px(draw, 15, head_top - 7, palette["glow"])
    px(draw, 16, head_top - 6, GOLD)
    # 帽翼外伸（左右不對稱下垂）
    box(draw, 7, head_top - 3, 10, head_top - 2, palette["hat_dark"])
    box(draw, 21, head_top - 2, 24, head_top - 1, palette["hat_dark"])
    neon_dots(draw, [(7, head_top - 3), (24, head_top - 1)], GOLD)

    # --- 雙臂：左布袖後擺、右鏽蝕機械臂前伸（肘關節＋電弧）
    arm_y = body_top + 2
    box(draw, 9, arm_y + arm, 11, arm_y + 3 + arm, palette["robe_dark"])
    box(draw, 9, arm_y + 3 + arm, 11, arm_y + 3 + arm, palette["robe_light"])
    box(draw, 20, arm_y - arm, 24, arm_y + 1 - arm, palette["robe"])
    box(draw, 23, arm_y - arm, 24, arm_y + 2 - arm, RUST)
    box(draw, 24, arm_y - 1 - arm, 27, arm_y + 1 - arm, palette["hat_light"])
    box(draw, 27, arm_y - 1 - arm, 28, arm_y - arm, STEEL_LIGHT)
    neon_dots(draw, [(24, arm_y - 1 - arm), (27, arm_y + 1 - arm)],
              palette["accent"])
    px(draw, 29, arm_y - 2 - arm, palette["glow"])

    # --- 腳（左右微錯位）
    box(draw, 11, foot_y, 14, foot_y + 2, palette["boot"])
    box(draw, 17, foot_y + (1 if frame_index == 2 else 0), 20,
        foot_y + 2 + (1 if frame_index == 2 else 0), palette["boot"])
    neon_dots(draw, [(11, foot_y + 2), (20, foot_y + 2)], palette["accent"])

    outlined = add_outline(image)
    return ground_shadow(outlined, 15, foot_y + 3, 7, 65)


# ---------------------------------------------------------------------------
# 故障紙人（32x32，4 幀，懸浮＋1px 錯位雜訊）
# ---------------------------------------------------------------------------
def draw_doll(palette, frame_index):
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    hover = (0, 1, 2, 1)[frame_index]
    glitch = (0, 1, 0, -1)[frame_index]
    tilt = (0, 1, 0, -1)[frame_index]

    base = 12
    body_top = base - hover
    hem_y = body_top + 14

    # --- 紙紮身軀：細長＋紙裙外擴
    poly(draw, [(13, body_top + 5), (19, body_top + 5),
                (21 + tilt, hem_y), (11 + tilt, hem_y)], palette["robe"])
    poly(draw, [(13, body_top + 5), (15, body_top + 5),
                (12 + tilt, hem_y), (11 + tilt, hem_y)], palette["robe_dark"])
    poly(draw, [(18, body_top + 6), (19, body_top + 5),
                (21 + tilt, hem_y), (19 + tilt, hem_y)], palette["robe_light"])
    # --- 紙裙鋸齒剪裁下擺（每 2px 一齒）
    for x in range(11 + tilt, 22 + tilt, 2):
        px(draw, x, hem_y + 1, palette["robe"])
        px(draw, x + 1, hem_y + 2, palette["robe_light"])
    # 摺線
    for offset in (14, 16, 18):
        px(draw, offset, body_top + 11, palette["hat_dark"])

    # --- 頭（慘白紙面＋紅縫線）
    box(draw, 13, body_top, 19, body_top + 5, palette["robe_light"])
    box(draw, 13, body_top, 19, body_top, palette["hat_dark"])
    box(draw, 14, body_top + 5, 18, body_top + 5, palette["hat_dark"])
    # 腮紅兩道縫線
    for x in (14, 17):
        px(draw, x, body_top + 3, palette["accent"])
        px(draw, x, body_top + 4, palette["accent"])
    # 故障錯位眼
    px(draw, 14 + glitch, body_top + 2, palette["accent"])
    px(draw, 18 + glitch, body_top + 2, palette["accent"])
    px(draw, 15 + glitch, body_top + 2, palette["glow"])
    box(draw, 15, body_top + 4, 17, body_top + 4, palette["hat_dark"])

    # --- 肩部紅線縫合
    neon_dots(draw, [(13, body_top + 6), (14, body_top + 6),
                     (18, body_top + 6), (19, body_top + 6)], palette["accent"])

    # --- 水平掃描線撕裂（逐幀 1px 錯位切片）
    for row in (body_top + 8, body_top + 12):
        box(draw, 10 + glitch, row, 22 + glitch, row, palette["robe_light"])
        px(draw, 9 + glitch, row, palette["accent"])
        px(draw, 23 + glitch, row + 1, palette["accent"])

    # --- 紙手
    box(draw, 10 + glitch, body_top + 7, 12 + glitch, body_top + 9,
        palette["robe_light"])
    box(draw, 20 - glitch, body_top + 7, 22 - glitch, body_top + 9,
        palette["robe_light"])

    # --- 漂浮故障碎屑
    for index, point in enumerate([(9, body_top + 2), (24, body_top + 5),
                                   (8, body_top + 12), (25, body_top + 9)]):
        if (index + frame_index) % 2 == 0:
            px(draw, point[0] + glitch, point[1], palette["accent"])
        else:
            px(draw, point[0] - glitch, point[1] + 1, palette["robe_light"])

    # --- 足下靈氣
    neon_dots(draw, [(14, hem_y + 3), (16, hem_y + 2), (18, hem_y + 3)],
              palette["glow"])
    px(draw, 16, hem_y + 4, palette["accent"])

    outlined = add_outline(image)
    return ground_shadow(outlined, 16, 28, 5, 45)


# ---------------------------------------------------------------------------
# 怨靈伺服器（32x32，4 幀）
# ---------------------------------------------------------------------------
def draw_server(palette, frame_index):
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    bob = (0, 1, 1, 0)[frame_index]
    flick = frame_index % 2 == 0
    shift = (0, 1, 0, -1)[frame_index]

    top = 8 + bob
    base_y = top + 17

    # --- 機櫃本體（三階明暗＋上下暗邊）
    box(draw, 9, top, 22, base_y, palette["robe"])
    box(draw, 9, top, 11, base_y, palette["robe_dark"])
    box(draw, 20, top, 22, base_y, palette["robe_light"])
    box(draw, 9, top, 22, top, palette["robe_dark"])
    box(draw, 9, base_y, 22, base_y, palette["robe_dark"])

    # --- 斷裂天線＋垂掛電纜
    box(draw, 12, top - 5, 12, top - 1, palette["hat_light"])
    box(draw, 11, top - 6, 12, top - 5, palette["hat_light"])
    px(draw, 11, top - 6, palette["accent"])
    box(draw, 19, top - 4, 19, top - 1, palette["hat_dark"])
    for point in ((10, top - 3), (9, top - 2), (9, top - 1), (9, top),
                  (20, top - 2), (21, top - 1), (21, top)):
        px(draw, point[0], point[1], palette["hat_light"])

    # --- 小螢幕（CRT）＋閃爍鬼臉
    box(draw, 12, top + 2, 19, top + 9, palette["hat_dark"])
    box(draw, 13, top + 3, 18, top + 8, palette["hat"])
    if flick:
        px(draw, 14, top + 4, palette["accent"])
        px(draw, 17, top + 4, palette["accent"])
        box(draw, 14, top + 7, 17, top + 7, palette["accent"])
        px(draw, 15, top + 6, palette["glow"])
        px(draw, 16, top + 6, palette["glow"])
    else:
        box(draw, 14, top + 4, 17, top + 4, palette["hat_light"])
        box(draw, 14, top + 7, 17, top + 7, palette["accent"])

    # --- 錯誤波形（逐幀左右流動）
    box(draw, 12, top + 10, 19, top + 12, palette["hat_dark"])
    wave = [(13, top + 11), (14, top + 10), (15, top + 11),
            (16, top + 12), (17, top + 11), (18, top + 10)]
    for index, point in enumerate(wave):
        px(draw, point[0], point[1],
           palette["accent"] if (index + frame_index) % 2 == 0 else palette["glow"])

    # --- 散熱柵格＋呼吸狀態燈
    for row in range(top + 14, base_y - 1, 2):
        box(draw, 12, row, 17, row, palette["robe_dark"])
    for index, row in enumerate(range(top + 13, base_y - 1, 2)):
        lit = (index + frame_index) % 3 != 1
        px(draw, 19, row, palette["accent"] if lit else palette["hat_dark"])

    # --- 鬼火自兩側升起
    neon_dots(draw, [(8, top), (8, top - 2), (23, top - 1), (23, top + 1)],
              palette["glow"])
    px(draw, 7, top - 3, palette["accent"])
    px(draw, 24, top - 2, palette["accent"])

    # --- 底部電磁光暈＋電纜
    for point in ((11, base_y + 1), (13, base_y + 2), (15, base_y + 1),
                  (17, base_y + 2), (19, base_y + 1)):
        px(draw, point[0], point[1], palette["hat_light"])
    box(draw, 10, base_y + 2, 21, base_y + 2, palette["hat_dark"])
    neon_dots(draw, [(11, base_y + 2), (15, base_y + 2), (20, base_y + 2)],
              palette["glow"])
    px(draw, 12 + shift, base_y + 3, palette["accent"])

    outlined = add_outline(image)
    return ground_shadow(outlined, 15, 30, 7, 60)


# ---------------------------------------------------------------------------
# 機械判官・崔珏（64x64，4 幀 idle）
# ---------------------------------------------------------------------------
def draw_boss(palette, frame_index):
    image = new_frame(64)
    draw = ImageDraw.Draw(image)
    bob = 1 if frame_index % 2 else 0
    spin = frame_index * 11
    cx, cy = 32, 28 + bob

    # --- 背後八卦法輪：雙環＋八向卦爻＋霓虹節點＋輪輻（逐幀旋轉）
    for radius, color in ((23, palette["hat_dark"]), (19, palette["hat"])):
        octagon_ring(draw, cx, cy, radius, color, phase=spin * 0.5)
    for index in range(8):
        angle = math.radians(spin + index * 45)
        ca, sa = math.cos(angle), math.sin(angle)
        for level in range(3):
            radius = 20 + level
            px(draw, round(cx + ca * radius), round(cy + sa * radius),
               palette["hat"] if (index + level + frame_index) % 2 == 0
               else GOLD_DARK)
    for index in range(8):
        angle = math.radians(spin + index * 45 + 22.5)
        px(draw, round(cx + math.cos(angle) * 24),
           round(cy + math.sin(angle) * 24),
           palette["hat"] if index % 2 == 0 else palette["hat_light"])
    for index in range(8):
        angle = math.radians(spin + index * 45)
        for radius in range(6, 19):
            if radius % 3 == 0 and (index + frame_index) % 2:
                continue
            px(draw, round(cx + math.cos(angle) * radius),
               round(cy + math.sin(angle) * radius), palette["hat_dark"])

    top = 12 + bob

    # --- 重裝甲身軀（寬肩收腰，甲片橫向分割）
    poly(draw, [(21, top + 12), (43, top + 12), (48, 55), (16, 55)],
         palette["robe"])
    poly(draw, [(21, top + 12), (27, top + 12), (23, 55), (16, 55)],
         palette["robe_dark"])
    poly(draw, [(41, top + 12), (43, top + 12), (48, 55), (43, 55)],
         palette["robe_light"])
    for row in (top + 20, top + 26, top + 33):
        box(draw, 18, row, 46, row, palette["robe_dark"])

    # --- 胸前太極法鏡
    box(draw, 25, top + 15, 39, top + 28, palette["robe_dark"])
    box(draw, 26, top + 16, 38, top + 27, GOLD_DARK)
    box(draw, 27, top + 17, 37, top + 26, palette["robe"])
    box(draw, 28, top + 18, 36, top + 25, palette["robe_dark"])
    box(draw, 30, top + 20, 33, top + 23, GOLD_LIGHT)
    box(draw, 30, top + 22, 33, top + 23, palette["robe_dark"])
    px(draw, 31, top + 21, palette["robe_dark"])
    px(draw, 32, top + 22, GOLD_LIGHT)
    neon_dots(draw, [(30, top + 20), (33, top + 23)], palette["hat_light"])

    # --- 判官紅腰帶＋金扣
    box(draw, 17, top + 36, 47, top + 39, palette["hat"])
    box(draw, 17, top + 36, 47, top + 36, palette["hat_light"])
    box(draw, 28, top + 35, 36, top + 40, GOLD_DARK)
    box(draw, 29, top + 36, 35, top + 39, GOLD)
    px(draw, 32, top + 37, palette["glow"])

    # --- 雙層肩甲（外黑甲、內金線、紅絨底）
    for side in (-1, 1):
        x0 = 14 if side < 0 else 42
        box(draw, x0, top + 8, x0 + 8, top + 15, palette["hat_dark"])
        box(draw, x0 + 1, top + 9, x0 + 7, top + 14, palette["hat"])
        box(draw, x0 + 2, top + 10, x0 + 6, top + 12, palette["robe"])
        px(draw, x0 + 4, top + 16, palette["glow"])

    # --- 烏紗帽（帽體＋雙翼金紅浮雕）
    box(draw, 25, top - 3, 39, top + 2, palette["hat_dark"])
    box(draw, 27, top - 7, 37, top - 3, palette["hat_dark"])
    box(draw, 28, top - 6, 36, top - 4, palette["hat"])
    box(draw, 15, top - 2, 25, top, palette["hat_dark"])
    box(draw, 39, top - 2, 49, top, palette["hat_dark"])
    box(draw, 16, top - 1, 24, top - 1, palette["hat"])
    box(draw, 40, top - 1, 48, top - 1, palette["hat"])
    neon_dots(draw, [(15, top - 2), (49, top - 2), (16, top), (48, top)], GOLD)

    # --- 鬼面面具（尖下巴面甲＋單眼紅光＋面甲金紋）
    box(draw, 26, top + 3, 38, top + 11, palette["skin"])
    poly(draw, [(26, top + 9), (38, top + 9), (35, top + 13), (29, top + 13)],
         palette["skin"])
    box(draw, 26, top + 3, 38, top + 3, palette["hat_dark"])
    box(draw, 29, top + 6, 31, top + 7, palette["hat"])
    px(draw, 30, top + 6, palette["hat_light"])
    neon_dots(draw, [(27, top + 5), (37, top + 5),
                     (28, top + 11), (36, top + 11)], palette["hat"])
    px(draw, 33, top + 8, GOLD)

    # --- 判官筆（左）：金環筆桿＋發光硃砂筆尖＋滴墨
    box(draw, 9, top + 20, 10, top + 40, palette["robe_dark"])
    box(draw, 9, top + 20, 10, top + 21, GOLD_DARK)
    box(draw, 9, top + 26, 10, top + 27, GOLD)
    box(draw, 9, top + 32, 10, top + 33, GOLD)
    neon_dots(draw, [(9, top + 19), (10, top + 19)], palette["glow"])
    box(draw, 8, top + 41, 11, top + 44, palette["hat"])
    px(draw, 9, top + 44, palette["hat_light"])
    px(draw, 8, top + 45 + (frame_index % 2), palette["hat"])

    # --- 生死簿（右）：展開雙頁＋跳動金符文
    box(draw, 47, top + 18, 61, top + 30, palette["robe_dark"])
    box(draw, 48, top + 19, 54, top + 29, palette["robe_light"])
    box(draw, 55, top + 19, 60, top + 29, palette["robe_light"])
    box(draw, 54, top + 18, 55, top + 30, palette["robe_dark"])
    box(draw, 47, top + 18, 61, top + 18, GOLD)
    box(draw, 47, top + 30, 61, top + 30, GOLD)
    for row in range(top + 21, top + 29, 2):
        px(draw, 49, row, GOLD_DARK)
        px(draw, 51, row, GOLD_DARK)
        px(draw, 57, row, GOLD_DARK)
        px(draw, 59, row, GOLD_DARK)
    rune_y = top + 20 + (frame_index % 3)
    neon_dots(draw, [(50, rune_y), (58, rune_y + 1)], palette["hat"])

    # --- 足
    box(draw, 20, 56, 29, 59, palette["boot"])
    box(draw, 35, 56, 44, 59, palette["boot"])
    neon_dots(draw, [(20, 59), (44, 59)], palette["hat"])

    outlined = add_outline(image)
    return ground_shadow(outlined, 32, 61, 14, 60)


# ---------------------------------------------------------------------------
# 條帶組裝與輸出
# ---------------------------------------------------------------------------
def build_sheet(frames):
    width = 32 * len(frames)
    height = frames[0].height
    sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for index, frame_image in enumerate(frames):
        sheet.paste(frame_image, (index * 32, 0), frame_image)
    return sheet


def save_sheet(frames, relative_path):
    path = os.path.join(SPRITES, relative_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sheet = build_sheet(frames)
    sheet.save(path)
    print("  %-46s %dx%d (%d 幀)" % (relative_path, sheet.width, sheet.height, len(frames)))
    return sheet


def make_preview(entries, scale=6):
    pad = 12
    label_height = 16
    tiles = []
    for name, sheet in entries:
        big = sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST)
        tiles.append((name, big))

    width = max(tile[1].width for tile in tiles) + pad * 2
    height = sum(tile[1].height + label_height + pad for tile in tiles) + pad
    canvas = Image.new("RGBA", (width, height), (24, 24, 32, 255))

    checker = ImageDraw.Draw(canvas)
    tile_size = 12
    for y in range(0, height, tile_size):
        for x in range(0, width, tile_size):
            if (x // tile_size + y // tile_size) % 2 == 0:
                checker.rectangle([x, y, x + tile_size - 1, y + tile_size - 1],
                                  fill=(40, 40, 52, 255))

    draw = ImageDraw.Draw(canvas)
    y_cursor = pad
    for name, big in tiles:
        draw.text((pad, y_cursor), name, fill=(150, 220, 255, 255))
        canvas.paste(big, (pad, y_cursor + label_height), big)
        y_cursor += label_height + big.height + pad
    return canvas


# ===========================================================================
# 第二批：武器／彈體／掉落物／場景互動物件
# ===========================================================================
WEAPON_ART = {
    "talisman_gun": ((10, 48, 80, 255), (0, 150, 194, 255), (128, 244, 255, 255), (255, 226, 0, 255)),
    "peach_sword": ((74, 46, 18, 255), (176, 120, 60, 255), (240, 212, 160, 255), (0, 240, 255, 255)),
    "thunder_shotgun": ((30, 20, 60, 255), (92, 66, 140, 255), (206, 188, 255, 255), (255, 196, 64, 255)),
    "lotus_flamer": ((110, 20, 10, 255), (255, 96, 24, 255), (255, 208, 132, 255), (255, 224, 64, 255)),
    "wind_fan": ((48, 72, 96, 255), (150, 214, 232, 255), (240, 255, 255, 255), (255, 200, 48, 255)),
    "bagua_pod": ((8, 36, 56, 255), (30, 110, 150, 255), (140, 245, 255, 255), (0, 240, 255, 255)),
}


def tone(color, factor):
    """以倍率微調色階（保留 alpha），用於三段明暗與漸層。"""
    r, g, b, a = color
    return (max(0, min(255, int(r * factor))),
            max(0, min(255, int(g * factor))),
            max(0, min(255, int(b * factor))), a)


def ellipse_px(draw, cx, cy, rx, ry, color):
    """以像素中心判定填滿橢圓，供銅錢與法盤等圓形輪廓使用。"""
    for yy in range(int(cy - ry), int(cy + ry) + 1):
        for xx in range(int(cx - rx), int(cx + rx) + 1):
            nx = (xx - cx) / max(rx, 1e-6)
            ny = (yy - cy) / max(ry, 1e-6)
            if nx * nx + ny * ny <= 1.0:
                px(draw, xx, yy, color)


def draw_weapon(kind):
    """32x32、統一朝右、握把基準點約在 (7, 16)。"""
    dark, base, light, accent = WEAPON_ART[kind]
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    y = 16

    if kind == "talisman_gun":
        # 後照門與準星
        box(draw, 10, 11, 11, 12, light)
        px(draw, 10, 12, tone(light, 0.75))
        box(draw, 24, 11, 25, 11, base)
        px(draw, 24, 11, light)
        # 握把（基準點 7,16）與扳機
        box(draw, 6, 16, 9, 22, dark)
        box(draw, 6, 16, 7, 21, base)
        px(draw, 8, 18, tone(base, 0.8))
        px(draw, 7, 22, tone(dark, 0.7))
        px(draw, 10, 19, dark)
        px(draw, 11, 20, dark)
        # 機匣（倒角 + 三段明暗）
        box(draw, 8, 13, 20, 19, base)
        box(draw, 8, 13, 20, 13, light)
        box(draw, 8, 18, 20, 19, dark)
        box(draw, 8, 14, 8, 17, tone(base, 0.78))
        px(draw, 19, 18, tone(dark, 0.7))
        # 發光符紋
        neon_dots(draw, [(13, 16), (15, 15), (17, 17)], light)
        neon_dots(draw, [(14, 17), (16, 16)], tone(light, 0.65))
        # 槍管、散熱孔與槍口
        box(draw, 20, 14, 27, 17, base)
        box(draw, 20, 14, 27, 14, light)
        box(draw, 20, 17, 27, 17, dark)
        for vent in (22, 24, 26):
            px(draw, vent, 15, tone(dark, 0.72))
            px(draw, vent, 16, tone(dark, 0.72))
        box(draw, 27, 15, 27, 16, accent)
        # 下掛微縮黃符與符文
        box(draw, 11, 20, 16, 24, accent)
        box(draw, 12, 21, 15, 23, tone(accent, 0.82))
        neon_dots(draw, [(12, 22), (14, 21), (15, 23)], light)
    elif kind == "peach_sword":
        # 劍身：上緣亮線、木紋脈絡、下緣暗面
        box(draw, 10, 14, 27, 17, base)
        box(draw, 10, 14, 27, 14, light)
        box(draw, 10, 17, 27, 17, dark)
        for gx in (13, 17, 21, 25):
            px(draw, gx, 15, tone(dark, 0.8))
            px(draw, gx + 1, 16, tone(base, 0.78))
        # 劍尖收束
        poly(draw, [(27, 13), (30, 15), (30, 16), (27, 18)], base)
        px(draw, 30, 15, light)
        px(draw, 29, 16, dark)
        # 銅錢／金紋護手
        box(draw, 9, 11, 10, 21, accent)
        box(draw, 8, 12, 8, 20, tone(accent, 0.7))
        px(draw, 9, 13, light)
        px(draw, 10, 16, tone(accent, 0.55))
        px(draw, 9, 19, tone(accent, 0.6))
        # 握柄與纏繩
        box(draw, 3, 15, 8, 17, dark)
        box(draw, 4, 15, 7, 15, base)
        for wx in (4, 6):
            px(draw, wx, 16, tone(dark, 0.68))
        px(draw, 3, 15, tone(dark, 1.4))
        # 劍脊與劍尖的青色電弧
        neon_dots(draw, [(12, 13), (13, 13), (14, 12)], accent)
        neon_dots(draw, [(18, 18), (19, 19), (20, 19)], accent)
        px(draw, 26, 13, accent)
    elif kind == "thunder_shotgun":
        # 厚實尾托
        box(draw, 3, 12, 7, 20, dark)
        box(draw, 3, 12, 3, 20, tone(dark, 1.5))
        box(draw, 4, 13, 6, 19, base)
        px(draw, 5, 15, tone(dark, 0.7))
        px(draw, 5, 17, tone(dark, 0.7))
        # 機匣與紫金高壓電容線圈
        box(draw, 7, 12, 18, 20, base)
        box(draw, 7, 12, 18, 12, light)
        box(draw, 7, 19, 18, 20, dark)
        for coil in (10, 12, 14):
            box(draw, coil, 13, coil, 18, accent)
            px(draw, coil, 13, light)
            px(draw, coil, 18, tone(accent, 0.6))
        px(draw, 16, 15, tone(dark, 0.75))
        px(draw, 16, 17, tone(dark, 0.75))
        # 雙槍管與膛線
        for top in (13, 17):
            box(draw, 18, top, 28, top + 2, base)
            box(draw, 18, top, 28, top, light)
            box(draw, 18, top + 2, 28, top + 2, dark)
            box(draw, 19, top + 1, 27, top + 1, tone(dark, 0.82))
            px(draw, 28, top + 1, accent)
        # 電弧節點
        neon_dots(draw, [(19, 11), (21, 11), (26, 21), (29, 11)], accent)
        px(draw, 20, 20, tone(accent, 0.8))
    elif kind == "lotus_flamer":
        # 燃料罐曲面高光
        box(draw, 5, 13, 14, 21, base)
        box(draw, 6, 13, 7, 20, tone(base, 1.18))
        box(draw, 5, 13, 5, 20, dark)
        box(draw, 5, 21, 14, 21, dark)
        px(draw, 9, 14, light)
        px(draw, 10, 15, tone(light, 0.8))
        # 加壓機身
        box(draw, 14, 14, 20, 19, tone(base, 0.82))
        box(draw, 14, 14, 20, 14, base)
        px(draw, 17, 16, light)
        # 三瓣蓮花展開噴口
        poly(draw, [(20, 13), (25, 10), (26, 16), (20, 16)], accent)
        poly(draw, [(20, 16), (26, 16), (25, 22), (20, 19)], accent)
        poly(draw, [(21, 12), (27, 16), (21, 20)], base)
        neon_dots(draw, [(22, 13), (23, 14)], tone(accent, 0.55))
        neon_dots(draw, [(22, 19), (23, 18)], tone(accent, 0.55))
        # 橘金火口內核
        box(draw, 24, 15, 26, 17, light)
        px(draw, 26, 16, (255, 255, 236, 255))
        px(draw, 25, 15, (255, 240, 190, 255))
        # 握把與扳機護弓
        px(draw, 7, 22, dark)
        box(draw, 8, 22, 11, 22, dark)
        px(draw, 11, 21, dark)
    elif kind == "wind_fan":
        apex_x, apex_y = 10, 16
        outer = []
        for step in range(5):
            angle = math.radians(-45 + step * 22.5)
            outer.append((apex_x + math.cos(angle) * 16, apex_y + math.sin(angle) * 16))
        # 扇面：青白雲紋漸層
        shades = (tone(light, 0.82), light, tone(light, 0.9), tone(base, 1.08))
        for index in range(4):
            poly(draw, [(apex_x, apex_y), outer[index], outer[index + 1]], shades[index])
        # 放射狀金邊扇骨
        for index in range(5):
            draw.line([(apex_x, apex_y), (int(outer[index][0]), int(outer[index][1]))],
                      fill=accent, width=1)
        # 雲紋點綴
        neon_dots(draw, [(17, 12), (18, 13), (19, 13), (16, 19), (17, 20)], light)
        # 握柄與末端金色流蘇
        box(draw, 5, 15, 10, 17, dark)
        box(draw, 6, 15, 10, 15, base)
        px(draw, 8, 16, tone(dark, 0.7))
        px(draw, 5, 16, accent)
        neon_dots(draw, [(4, 18), (5, 19), (4, 20), (5, 21), (3, 22)], accent)
    elif kind == "bagua_pod":
        cx, cy = 20, 16
        octa = [(cx + 9, cy), (cx + 6, cy + 6), (cx, cy + 9), (cx - 6, cy + 6),
                (cx - 9, cy), (cx - 6, cy - 6), (cx, cy - 9), (cx + 6, cy - 6)]
        inner = [(cx + 6, cy), (cx + 4, cy + 4), (cx, cy + 6), (cx - 4, cy + 4),
                 (cx - 6, cy), (cx - 4, cy - 4), (cx, cy - 6), (cx + 4, cy - 4)]
        # 八角懸浮法盤與刻線
        poly(draw, octa, base)
        poly(draw, inner, dark)
        for index in range(8):
            draw.line([octa[index], inner[index]], fill=light, width=1)
        neon_dots(draw, [octa[0], octa[2], octa[4], octa[6]], tone(light, 0.7))
        # 太極發光能量核
        ellipse_px(draw, cx, cy, 5, 5, tone(accent, 0.75))
        for yy in range(cy - 4, cy + 5):
            for xx in range(cx - 4, cx + 5):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= 16:
                    px(draw, xx, yy, (255, 255, 255, 255) if xx <= cx else (0, 96, 128, 255))
        px(draw, cx - 2, cy - 2, (0, 60, 90, 255))
        px(draw, cx + 2, cy + 2, (255, 255, 255, 255))
        # 握柄與前導能量導管
        box(draw, 7, 15, 12, 17, dark)
        box(draw, 8, 15, 11, 15, base)
        px(draw, 9, 16, tone(dark, 0.65))
        box(draw, 28, 15, 30, 17, light)
        px(draw, 29, 16, accent)
        px(draw, 30, 15, tone(light, 0.8))

    return add_outline(image)


def draw_player_bullet():
    image = new_frame(16)
    draw = ImageDraw.Draw(image)
    # 符籙外金內白熱
    box(draw, 6, 3, 9, 11, (255, 226, 0, 255))
    box(draw, 7, 4, 8, 10, (255, 250, 190, 255))
    box(draw, 6, 3, 9, 3, (255, 246, 160, 255))
    px(draw, 7, 4, (255, 255, 255, 255))
    # 符頭與朱紅符文
    box(draw, 6, 5, 9, 5, (255, 140, 20, 255))
    px(draw, 6, 7, (255, 140, 20, 255))
    px(draw, 9, 7, (255, 140, 20, 255))
    px(draw, 8, 9, (255, 120, 0, 255))
    # 尾部橙紅曳光火焰
    box(draw, 6, 12, 9, 12, (255, 96, 24, 255))
    box(draw, 7, 13, 8, 13, (255, 60, 10, 255))
    px(draw, 7, 14, (255, 30, 0, 255))
    px(draw, 8, 14, (255, 150, 40, 255))
    return add_outline(image)


def draw_enemy_bullet():
    image = new_frame(16)
    draw = ImageDraw.Draw(image)
    # 尖銳菱形赤紅核心
    poly(draw, [(8, 2), (13, 8), (8, 13), (3, 8)], (255, 0, 85, 255))
    poly(draw, [(8, 4), (11, 8), (8, 11), (5, 8)], (255, 120, 170, 255))
    poly(draw, [(8, 6), (9, 8), (8, 10), (7, 8)], (255, 235, 245, 255))
    # 粉白高光與 1px 故障閃點
    neon_dots(draw, [(7, 5), (9, 11)], (255, 210, 230, 255))
    neon_dots(draw, [(2, 6), (13, 10), (6, 2)], (255, 60, 120, 255))
    px(draw, 12, 5, (255, 255, 255, 255))
    return add_outline(image)


def draw_mp_orb(frame_index):
    radius = 4 if frame_index == 0 else 5
    image = new_frame(16)
    draw = ImageDraw.Draw(image)
    cx = cy = 8
    # 晶體切面明暗
    poly(draw, [(cx, cy - radius), (cx + radius, cy), (cx, cy + radius), (cx - radius, cy)],
         (0, 170, 230, 255))
    poly(draw, [(cx, cy - radius), (cx, cy), (cx - radius, cy)], (120, 240, 255, 255))
    poly(draw, [(cx, cy + radius), (cx, cy), (cx + radius, cy)], (0, 118, 188, 255))
    # 白熱內核
    r2 = radius - 2
    poly(draw, [(cx, cy - r2), (cx + r2, cy), (cx, cy + r2), (cx - r2, cy)],
         (235, 255, 255, 255))
    px(draw, cx, cy, (255, 255, 255, 255))
    # 亮點脈動
    px(draw, cx - 1, cy - radius + 2, (255, 255, 255, 255))
    if frame_index == 1:
        px(draw, cx - 2, cy - radius + 3, (255, 255, 255, 255))
        px(draw, cx + 1, cy - radius + 1, (200, 250, 255, 255))
    return add_outline(image)


def draw_coin(frame_index):
    half = [6, 4, 2, 4][frame_index]
    image = new_frame(16)
    draw = ImageDraw.Draw(image)
    cx, cy = 8, 8
    # 金屬外圈（厚邊）與內圈金面
    ellipse_px(draw, cx, cy, half, 5, (188, 138, 12, 255))
    ellipse_px(draw, cx, cy, half - 1, 4, (255, 215, 0, 255))
    # 邊緣厚薄與高光
    px(draw, cx - half + 1, cy - 3, (255, 246, 170, 255))
    px(draw, cx - half + 2, cy - 4, (255, 246, 170, 255))
    px(draw, cx + half - 1, cy + 3, (150, 100, 0, 255))
    if half >= 3:
        # 外圓內方：方孔與上方暗影
        box(draw, cx - 1, cy - 1, cx, cy, (90, 58, 0, 255))
        px(draw, cx - 1, cy - 2, (120, 78, 0, 255))
        px(draw, cx, cy - 2, (120, 78, 0, 255))
        px(draw, cx - 2, cy - 1, (150, 100, 0, 255))
    else:
        box(draw, cx, cy - 1, cx, cy + 1, (90, 58, 0, 255))
    px(draw, cx, cy - 5, (255, 255, 220, 255))
    return add_outline(image)


def draw_data_pillar():
    """32x48：3/4 俯視數據石柱；頂面全息八卦方陣，側面金屬斜角＋霓虹導流。"""
    image = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    steel_dark = (14, 20, 40, 255)
    steel = (30, 40, 68, 255)
    steel_mid = (58, 76, 112, 255)
    steel_edge = (108, 148, 196, 255)
    steel_light = (172, 210, 240, 255)
    rim = (0, 240, 255, 255)
    rim_dim = (0, 118, 144, 255)
    holo = (128, 244, 255, 255)

    # --- 柱身：左側入暗、中央板面、右側受光
    box(draw, 7, 12, 24, 40, steel)
    box(draw, 7, 12, 9, 40, steel_dark)
    box(draw, 10, 12, 11, 40, steel_mid)
    box(draw, 21, 12, 22, 40, steel_mid)
    box(draw, 23, 12, 24, 40, steel_light)

    # --- 斜角邊緣高光（左右棱斷點反光，模擬倒角金屬）
    for y in (14, 18, 22, 26, 30, 34, 38):
        px(draw, 10, y, steel_light)
        px(draw, 22, y + 2, steel_edge)
        px(draw, 24, y, steel_light)
    box(draw, 7, 39, 24, 40, steel_dark)

    # --- 水平電路刻線與流動節點
    for y, node_x in ((17, 20), (23, 13), (29, 21), (35, 14)):
        box(draw, 12, y, 20, y, steel_dark)
        box(draw, 12, y - 1, 20, y - 1, steel_mid)
        neon_dots(draw, [(node_x, y)], rim)
        px(draw, node_x + 1, y, rim_dim)

    # --- 垂直霓虹導管（中央偏右，斷點明滅流動）
    box(draw, 16, 20, 17, 38, steel_dark)
    for index, y in enumerate(range(21, 39, 2)):
        px(draw, 16, y, rim if index % 3 == 1 else rim_dim)
        px(draw, 17, y, rim_dim)

    # --- 金屬底座（兩階外擴＋地腳燈）
    box(draw, 6, 38, 25, 39, steel_mid)
    box(draw, 5, 40, 26, 42, steel)
    box(draw, 5, 40, 26, 40, steel_light)
    box(draw, 5, 42, 26, 42, steel_dark)
    box(draw, 5, 40, 6, 42, steel_dark)
    box(draw, 25, 40, 26, 42, steel_mid)
    neon_dots(draw, [(9, 41), (23, 41)], rim_dim)
    px(draw, 16, 41, rim)

    # --- 頂面菱形（上半受光、下半轉暗）與全息八卦方陣
    poly(draw, [(7, 12), (16, 5), (25, 12), (16, 19)], steel_mid)
    poly(draw, [(7, 12), (16, 5), (25, 12), (16, 12)], steel_edge)
    poly(draw, [(7, 12), (16, 12), (16, 17), (8, 13)], steel)
    octagon_ring(draw, 16, 12, 5, rim_dim)
    box(draw, 13, 10, 19, 14, steel_dark)
    box(draw, 13, 12, 19, 12, rim_dim)
    for gx in (13, 16, 19):
        px(draw, gx, 10, rim_dim)
        px(draw, gx, 14, rim_dim)
    neon_dots(draw, [(13, 10), (19, 10), (13, 14), (19, 14)], rim)
    neon_dots(draw, [(16, 11), (14, 12), (18, 12), (16, 13)], holo)

    image = add_outline(image)
    return ground_shadow(image, 16, 44, 9, 68)


def draw_overload_barrel(frame_index):
    """32x32 x2：圓柱曲面明暗、雙金屬加強筋、黑黃斜紋警示帶；第 2 幀藍白電弧。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    dark = (96, 30, 0, 255)
    mid_dark = (156, 50, 0, 255)
    base = (226, 72, 4, 255)
    glow_band = (255, 150, 64, 255)
    base_light = (255, 112, 32, 255)
    rim_light = (255, 188, 116, 255)
    hazard_yellow = (255, 226, 0, 255)
    hazard_dark = (26, 22, 22, 255)

    # --- 圓柱曲面：左暗右亮，中央另有一道鏡面亮帶
    bands = ((6, 8, dark), (9, 11, mid_dark), (12, 14, base),
             (15, 17, glow_band), (18, 20, base_light), (21, 23, rim_light),
             (24, 24, mid_dark))
    for x0, x1, colour in bands:
        box(draw, x0, 10, x1, 26, colour)

    # --- 頂蓋橢圓（受光面偏右上）
    ellipse_px(draw, 15.5, 9, 9, 4, mid_dark)
    ellipse_px(draw, 15.5, 9, 8, 3, rim_light)
    ellipse_px(draw, 15.5, 8, 6, 2, (255, 226, 180, 255))
    box(draw, 8, 12, 23, 12, (146, 58, 10, 255))
    for x in range(7, 15):
        px(draw, x, 12, (122, 44, 6, 255))

    # --- 兩道金屬加強筋（厚度＋鉚釘）
    for y0 in (14, 21):
        box(draw, 6, y0, 24, y0 + 1, STEEL)
        box(draw, 6, y0, 24, y0, STEEL_LIGHT)
        box(draw, 6, y0 + 2, 24, y0 + 2, (44, 52, 66, 255))
        for rx in (8, 15, 22):
            px(draw, rx, y0 + 1, (232, 244, 255, 255))
            px(draw, rx, y0 + 2, (30, 36, 48, 255))

    # --- 黑黃斜紋危險警示帶
    box(draw, 6, 17, 24, 20, hazard_yellow)
    for x in range(6, 25):
        for y in range(17, 21):
            if (x + y) % 6 < 3:
                px(draw, x, y, hazard_dark)
    box(draw, 6, 17, 6, 20, (176, 138, 10, 255))
    box(draw, 24, 17, 24, 20, (255, 246, 150, 255))

    # --- 底部收邊與接地暗部
    box(draw, 7, 25, 23, 26, (130, 42, 0, 255))
    box(draw, 7, 26, 23, 26, (74, 24, 0, 255))

    # --- 第 2 幀：頂部藍白分叉電弧
    if frame_index == 1:
        bolt = (188, 244, 255, 255)
        bolt_dim = (96, 186, 236, 255)
        draw.line([(16, 8), (13, 5), (17, 4), (15, 2)], fill=bolt, width=1)
        draw.line([(17, 6), (21, 5), (20, 3)], fill=bolt_dim, width=1)
        draw.line([(14, 6), (10, 6), (11, 4)], fill=bolt_dim, width=1)
        neon_dots(draw, [(15, 2), (17, 4)], (255, 255, 255, 255))

    image = add_outline(image)
    if frame_index == 1:
        sparks = ImageDraw.Draw(image)
        neon_dots(sparks, [(12, 4), (22, 4), (19, 2)], (255, 250, 210, 255))
        neon_dots(sparks, [(9, 7), (24, 8), (8, 9)], (255, 214, 110, 255))
    return ground_shadow(image, 16, 28, 9, 70)


def draw_cyber_chest(frame_index):
    """32x32 x2：深棕木紋＋銅角包邊箱體；第 1 幀金青數據寶光與浮動光點。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    wood_dark = (40, 24, 16, 255)
    wood = (72, 44, 28, 255)
    wood_light = (114, 74, 44, 255)
    copper = (176, 104, 52, 255)
    copper_light = (232, 166, 100, 255)
    copper_dark = (100, 54, 26, 255)
    iron_dark = (44, 50, 62, 255)

    def draw_body(top_y, bottom_y):
        box(draw, 5, top_y, 26, bottom_y, wood)
        box(draw, 5, top_y, 26, top_y, wood_light)
        box(draw, 5, bottom_y, 26, bottom_y, wood_dark)
        for y in range(top_y + 3, bottom_y - 1, 3):
            box(draw, 9, y, 22, y, wood_dark)
            px(draw, 10 + (y % 4), y, wood_light)
        # 銅角包邊與鉚釘
        box(draw, 5, top_y, 7, bottom_y, copper)
        box(draw, 5, top_y, 5, bottom_y, copper_light)
        box(draw, 24, top_y, 26, bottom_y, copper)
        box(draw, 26, top_y, 26, bottom_y, copper_dark)
        for cy_ in (top_y + 2, bottom_y - 2):
            neon_dots(draw, [(6, cy_), (25, cy_)], copper_dark)

    if frame_index == 0:
        draw_body(16, 27)
        # 弧頂蓋＋金帶＋銅角
        poly(draw, [(4, 16), (7, 8), (24, 8), (27, 16)], wood)
        poly(draw, [(4, 16), (7, 8), (12, 8), (9, 16)], wood_light)
        poly(draw, [(20, 8), (24, 8), (27, 16), (23, 16)], wood_dark)
        box(draw, 6, 12, 25, 13, GOLD)
        box(draw, 6, 12, 25, 12, GOLD_LIGHT)
        box(draw, 6, 14, 25, 14, GOLD_DARK)
        poly(draw, [(4, 16), (7, 16), (9, 12), (6, 12)], copper)
        poly(draw, [(27, 16), (24, 16), (22, 12), (25, 12)], copper)
        # 中央電子鎖扣與指示燈
        box(draw, 14, 14, 18, 20, STEEL)
        box(draw, 14, 14, 18, 14, STEEL_LIGHT)
        box(draw, 14, 20, 18, 20, iron_dark)
        box(draw, 15, 16, 17, 18, iron_dark)
        px(draw, 16, 17, JADE)
        px(draw, 15, 17, (214, 255, 244, 255))
    else:
        # 向後掀起的蓋與暗色內襯
        poly(draw, [(5, 15), (7, 4), (25, 4), (27, 15)], copper_dark)
        poly(draw, [(7, 14), (9, 6), (23, 6), (25, 14)], wood_dark)
        box(draw, 7, 4, 25, 5, copper)
        box(draw, 7, 4, 25, 4, copper_light)
        box(draw, 9, 12, 23, 12, (24, 15, 9, 255))
        draw_body(16, 27)
        box(draw, 8, 15, 23, 16, (20, 12, 8, 255))

    image = add_outline(image)
    if frame_index == 1:
        # 開口湧出的金→青分層數據寶光（先鋪暗底再上純色，避免與木色混成灰綠）
        glow = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        gdraw = ImageDraw.Draw(glow)
        poly(gdraw, [(9, 16), (22, 16), (19, 4), (12, 4)], (255, 196, 64, 120))
        poly(gdraw, [(11, 16), (20, 16), (18, 6), (13, 6)], (255, 232, 140, 150))
        poly(gdraw, [(13, 16), (18, 16), (17, 9), (14, 9)], (255, 252, 224, 200))
        image = Image.alpha_composite(image, glow)
        beams = ImageDraw.Draw(image)
        # 三束純金光柱（實色，確保在深木色上仍明亮）
        for bx in (11, 16, 20):
            beams.line([(bx, 15), (16 + (bx - 16) // 2, 5)],
                       fill=(255, 226, 120, 255), width=1)
        beams.line([(16, 15), (16, 4)], fill=(255, 250, 208, 255), width=1)
        # 青光上緣（數據溢出）
        for gy in (5, 6, 7):
            inset = (gy - 4) // 1
            beams.line([(13 + inset, gy), (18 - inset, gy)],
                       fill=(150, 250, 255, 220))
        beams.line([(12, 8), (20, 8)], fill=(112, 240, 255, 180))
        motes = ImageDraw.Draw(image)
        neon_dots(motes, [(11, 3), (20, 3), (16, 2), (23, 9), (8, 10)],
                  (255, 248, 210, 255))
        neon_dots(motes, [(13, 6), (19, 5)], (208, 255, 248, 255))
    else:
        lock_glow = ImageDraw.Draw(image)
        neon_dots(lock_glow, [(16, 17)], (255, 255, 224, 255))
    return ground_shadow(image, 16, 29, 10, 72)


def draw_portal(frame_index):
    """64x64 x4：八卦傳送陣；八角石板暗環＋八向卦爻刻度、雙色反向符文環、
    中心多層漩渦能量核與浮游光塵。"""
    import math

    image = new_frame(64)
    draw = ImageDraw.Draw(image)
    cx = cy = 32
    tau = 6.283185
    plate_outer = (12, 16, 28, 255)
    plate = (18, 28, 46, 255)
    plate_inner = (10, 16, 30, 255)
    rim_teal = (10, 96, 124, 255)
    rim_teal_light = (52, 200, 224, 255)
    rim_purple = (62, 30, 92, 255)
    rim_purple_light = (150, 96, 214, 255)
    glyph = (108, 244, 255, 255)
    glyph_dim = (0, 128, 156, 255)

    def octagon(radius, phase=22.5):
        points = []
        for step in range(8):
            angle = math.radians(phase + step * 45.0)
            points.append((cx + int(round(radius * math.cos(angle))),
                           cy + int(round(radius * math.sin(angle)))))
        return points

    # --- 八角石板層（外暗影 → 石面 → 內凹）
    poly(draw, octagon(29), plate_outer)
    poly(draw, octagon(28), plate)
    poly(draw, octagon(23), plate_inner)
    poly(draw, octagon(21), plate)
    for index in range(8):
        angle = math.radians(22.5 + index * 45.0)
        vx = cx + int(round(28 * math.cos(angle)))
        vy = cy + int(round(28 * math.sin(angle)))
        px(draw, vx, vy, rim_teal_light)

    # --- 外圈雙色暗環（八角石板分界）
    octagon_ring(draw, cx, cy, 27, rim_teal)
    octagon_ring(draw, cx, cy, 21, rim_purple)

    # --- 八向卦象牌（軸對齊 5x5 小牌，三爻實／斷隨幀輪替，斜向亦保持清晰）
    for index in range(8):
        angle = math.radians(index * 45.0)
        tile_x = int(round(cx + 24 * math.cos(angle)))
        tile_y = int(round(cy + 24 * math.sin(angle)))
        broken_row = 1 if (index + frame_index) % 2 == 0 else 2
        for row, offset_y in enumerate((-2, 0, 2)):
            solid = row != broken_row
            for offset_x in range(-2, 3):
                if not solid and offset_x == 0:
                    continue
                px(draw, tile_x + offset_x, tile_y + offset_y,
                   (150, 250, 255, 255) if solid else (0, 112, 140, 255))

    # --- 中層雙色反向符文環（虛線圓，兩環反向旋轉）
    for step in range(28):
        angle = step / 28.0 * tau + frame_index * (tau / 28.0)
        px(draw, cx + int(round(19 * math.cos(angle))),
           cy + int(round(19 * math.sin(angle))),
           rim_teal_light if step % 2 else rim_teal)
    for step in range(20):
        angle = -step / 20.0 * tau - frame_index * (tau / 20.0)
        px(draw, cx + int(round(15 * math.cos(angle))),
           cy + int(round(15 * math.sin(angle))),
           rim_purple_light if step % 2 else rim_purple)

    # --- 中心多層漩渦能量核
    for radius, colour in ((13, (30, 16, 58, 255)), (11, (12, 62, 98, 255)),
                           (8, (0, 128, 172, 255)), (5, (86, 232, 255, 255))):
        ellipse_px(draw, cx, cy, radius, radius, colour)
    for arm in range(3):
        for step in range(8):
            ratio = step / 7.0
            angle = arm * (tau / 3.0) + ratio * 2.4 + frame_index * 0.55
            radius = 13.0 - ratio * 9.5
            px(draw, cx + int(round(radius * math.cos(angle))),
               cy + int(round(radius * math.sin(angle))),
               (196, 252, 255, 255) if ratio < 0.5 else (60, 216, 240, 255))
    neon_dots(draw, [(cx, cy)], (255, 255, 255, 255))
    neon_dots(draw, [(cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)],
              (224, 255, 255, 255))

    # --- 浮游光塵（環繞核心緩慢轉動）
    for index in range(8):
        angle = index * (tau / 8.0) + frame_index * 0.4
        radius = 17.0 + (index % 3)
        dot_x = cx + int(round(radius * math.cos(angle)))
        dot_y = cy + int(round(radius * math.sin(angle)))
        neon_dots(draw, [(dot_x, dot_y)],
                  (255, 246, 198, 255) if index % 2 else (168, 250, 255, 255))
    return image


def draw_test_dummy():
    """32x32：圓柱木樁靶；曲面明暗、三環靶心、金屬底座與頂端警示紅燈。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    wood_dark = (44, 24, 14, 255)
    wood_mid = (78, 46, 26, 255)
    wood = (108, 68, 38, 255)
    wood_light = (152, 104, 62, 255)
    wood_spec = (196, 148, 96, 255)
    iron = (58, 64, 78, 255)
    iron_light = (126, 138, 158, 255)
    iron_dark = (30, 32, 42, 255)
    alert = (255, 0, 85, 255)

    # --- 圓柱樁身：左暗、中亮、右轉暗外緣
    columns = ((8, wood_dark), (9, wood_mid), (10, wood_mid), (11, wood),
               (12, wood), (13, wood_light), (14, wood_spec), (15, wood_spec),
               (16, wood_light), (17, wood_light), (18, wood),
               (19, wood), (20, wood_mid), (21, wood_mid), (22, wood_dark))
    for x, colour in columns:
        box(draw, x, 9, x, 25, colour)

    # --- 木紋（橫向細紋，左右錯位）
    for y, x0, x1 in ((12, 10, 18), (16, 12, 21), (20, 9, 16), (23, 13, 22)):
        box(draw, x0, y, x1, y, wood_dark)
        px(draw, x1 - 1, y, wood_light)

    # --- 樁頂蓋（微俯視橢圓）
    ellipse_px(draw, 15, 9, 8, 3, wood)
    ellipse_px(draw, 15, 8, 7, 2, wood_light)
    ellipse_px(draw, 15, 8, 4, 1, wood_spec)

    # --- 金屬環箍與鉚釘
    for y0 in (10, 24):
        box(draw, 8, y0, 22, y0, iron)
        box(draw, 8, y0, 22, y0, iron_light)
        box(draw, 8, y0 + 1, 22, y0 + 1, iron_dark)
        for rx in (9, 15, 21):
            neon_dots(draw, [(rx, y0)], (226, 238, 252, 255))

    # --- 三環細靶心（1px 描邊，避免粗線）
    ring_paths = ((7, alert), (5, (255, 240, 196, 255)), (3, alert))
    for radius, colour in ring_paths:
        for step in range(64):
            angle = step / 64.0 * 6.283185
            dot_x = 15 + int(round(radius * 1.0 * __import__("math").cos(angle)))
            dot_y = 17 + int(round(radius * 1.0 * __import__("math").sin(angle)))
            px(draw, dot_x, dot_y, colour)
    neon_dots(draw, [(15, 17)], (255, 255, 255, 255))
    neon_dots(draw, [(15, 16), (14, 17)], (255, 190, 210, 255))

    # --- 金屬底座（兩階外擴＋倒角）
    box(draw, 7, 25, 23, 26, iron)
    box(draw, 7, 25, 23, 25, iron_light)
    box(draw, 5, 27, 26, 28, iron)
    box(draw, 5, 27, 26, 27, iron_light)
    box(draw, 5, 28, 26, 28, iron_dark)
    box(draw, 5, 27, 6, 28, iron_dark)
    box(draw, 25, 27, 26, 28, iron_light)
    neon_dots(draw, [(9, 28), (15, 28), (21, 28)], iron_light)

    # --- 頂端警示紅燈（燈罩＋高光＋溢光）
    box(draw, 14, 5, 17, 7, iron_dark)
    box(draw, 14, 6, 17, 7, alert)
    px(draw, 14, 5, (255, 150, 180, 255))
    px(draw, 15, 5, (255, 220, 230, 255))

    image = add_outline(image)
    lamp = ImageDraw.Draw(image)
    neon_dots(lamp, [(13, 4), (18, 4), (16, 3), (15, 3)], (255, 92, 140, 255))
    neon_dots(lamp, [(18, 2)], (255, 180, 200, 255))
    return ground_shadow(image, 15, 30, 10, 74)


def draw_shop_pedestal():
    """32x32：倒角科技金屬台＋指示燈，向上發散的全像光錐（含掃描線）
    與中央懸浮發光菱晶核心。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    steel_dark = (22, 24, 36, 255)
    steel = (48, 54, 74, 255)
    steel_mid = (76, 86, 112, 255)
    steel_light = (146, 160, 190, 255)
    steel_edge = (206, 222, 246, 255)
    accent = (0, 240, 255, 255)
    accent_dim = (0, 132, 158, 255)
    warm = (255, 226, 120, 255)

    # --- 底座：上窄下寬兩階，倒角高光在右
    box(draw, 6, 21, 25, 24, steel)
    box(draw, 6, 21, 25, 21, steel_mid)
    box(draw, 6, 21, 6, 24, steel_dark)
    box(draw, 25, 21, 25, 24, steel_edge)
    box(draw, 5, 24, 26, 26, steel)
    box(draw, 5, 24, 26, 24, steel_light)
    box(draw, 5, 24, 5, 26, steel_dark)
    box(draw, 26, 24, 26, 26, steel_edge)
    box(draw, 4, 27, 27, 28, steel)
    box(draw, 4, 27, 27, 27, steel_mid)
    box(draw, 4, 28, 27, 28, steel_dark)
    box(draw, 4, 27, 4, 28, steel_dark)
    box(draw, 27, 27, 27, 28, steel_light)

    # --- 台面指示燈與投光口
    for x in (8, 12, 19, 23):
        px(draw, x, 25, accent)
        px(draw, x, 26, accent_dim)
    box(draw, 11, 21, 20, 21, steel_dark)
    box(draw, 13, 20, 18, 20, accent_dim)
    neon_dots(draw, [(13, 20), (18, 20)], accent)
    px(draw, 16, 20, (224, 255, 255, 255))

    image = add_outline(image)

    # --- 全像光錐（半透明疊加，不參與描邊）
    glow = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    poly(gdraw, [(10, 20), (16, 3), (22, 20)], (0, 240, 255, 52))
    poly(gdraw, [(12, 20), (16, 7), (20, 20)], (120, 255, 255, 74))
    for y in range(6, 21, 3):
        inset = max(0, (y - 6) // 2)
        gdraw.line([(10 + inset, y), (21 - inset, y)],
                   fill=(0, 240, 255, 108))
    poly(gdraw, [(9, 20), (16, 15), (23, 20)], (0, 240, 255, 40))
    image = Image.alpha_composite(image, glow)

    # --- 中央懸浮菱形晶核（亮面／暗面切分＋外溢光）
    draw = ImageDraw.Draw(image)
    poly(draw, [(16, 8), (21, 13), (16, 18), (11, 13)], (44, 156, 190, 240))
    poly(draw, [(16, 8), (21, 13), (16, 13)], (188, 252, 255, 255))
    poly(draw, [(16, 8), (16, 13), (11, 13)], (120, 232, 255, 255))
    poly(draw, [(16, 13), (21, 13), (16, 18)], (12, 104, 136, 255))
    neon_dots(draw, [(16, 9), (16, 10), (15, 12), (17, 12), (16, 16)],
              (250, 255, 255, 255))
    neon_dots(draw, [(14, 10), (18, 11), (16, 14)], (196, 250, 255, 255))

    # --- 晶核浮塵與底部溢光
    neon_dots(draw, [(12, 16), (20, 15), (18, 6), (13, 7)], warm)
    neon_dots(draw, [(10, 19), (22, 19), (16, 2)], (168, 250, 255, 255))
    return ground_shadow(image, 16, 30, 11, 78)


def save_frames(frames, relative_path):
    width = sum(frame.width for frame in frames)
    height = frames[0].height
    sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x_cursor = 0
    for frame_image in frames:
        sheet.paste(frame_image, (x_cursor, 0), frame_image)
        x_cursor += frame_image.width
    path = os.path.join(SPRITES, relative_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sheet.save(path)
    print("  %-46s %dx%d (%d 幀)" % (relative_path, sheet.width, sheet.height, len(frames)))
    return sheet


def build_batch2():
    print("第二批：武器／彈體／掉落物／場景物件…")
    sheets = []

    for kind, filename in (("talisman_gun", "weapon_talisman_gun"),
                           ("peach_sword", "weapon_peach_sword"),
                           ("thunder_shotgun", "weapon_thunder_shotgun"),
                           ("lotus_flamer", "weapon_lotus_flamer"),
                           ("wind_fan", "weapon_wind_fan"),
                           ("bagua_pod", "weapon_bagua_pod")):
        sheet = save_frames([draw_weapon(kind)], "weapons/" + filename + ".png")
        sheets.append(("weapons/" + filename, sheet))

    sheets.append(("projectiles/player_talisman",
                   save_frames([draw_player_bullet()], "projectiles/player_talisman.png")))
    sheets.append(("projectiles/enemy_glitch",
                   save_frames([draw_enemy_bullet()], "projectiles/enemy_glitch.png")))
    sheets.append(("pickups/mp_orb",
                   save_frames([draw_mp_orb(index) for index in range(2)], "pickups/mp_orb.png")))
    sheets.append(("pickups/coin",
                   save_frames([draw_coin(index) for index in range(4)], "pickups/coin.png")))

    sheets.append(("props/data_pillar", save_frames([draw_data_pillar()], "props/data_pillar.png")))
    sheets.append(("props/overload_barrel",
                   save_frames([draw_overload_barrel(index) for index in range(2)],
                               "props/overload_barrel.png")))
    sheets.append(("props/cyber_chest",
                   save_frames([draw_cyber_chest(index) for index in range(2)],
                               "props/cyber_chest.png")))
    sheets.append(("props/portal",
                   save_frames([draw_portal(index) for index in range(4)], "props/portal.png")))
    sheets.append(("props/test_dummy", save_frames([draw_test_dummy()], "props/test_dummy.png")))
    sheets.append(("props/shop_pedestal",
                   save_frames([draw_shop_pedestal()], "props/shop_pedestal.png")))

    return sheets


# ===========================================================================
# 第三批：地磚集（深色低對比，彈幕可讀性優先）與雷射柵欄
# ===========================================================================
FLOOR_BASE = (13, 11, 20, 255)        # #0D0B14 深紫底，彈幕可讀性基準
FLOOR_DARK = (9, 8, 14, 255)          # 刻痕／收邊（比底色更暗）
FLOOR_EDGE = (18, 16, 26, 255)        # 石板受光邊（僅亮一階）
FLOOR_INNER = (15, 13, 22, 255)       # 石板內面（亮不到一階）
FLOOR_LINE = (26, 22, 36, 255)        # 微弱裝甲刻線
FLOOR_CYAN = (22, 48, 56, 255)        # 低飽和暗青蝕刻
FLOOR_CYAN_DIM = (16, 34, 42, 255)    # 更暗的暗青導線
WALL_FRONT = (30, 36, 59, 255)
WALL_FRONT_DARK = (20, 24, 40, 255)
WALL_FRONT_LIGHT = (44, 52, 78, 255)
WALL_TOP = (16, 14, 24, 255)
WALL_TOP_LINE = (12, 64, 76, 255)     # 牆頂微暗青厚度線
WALL_SHAFT = (6, 5, 9, 255)           # 牆腳深黑陰影


def _floor_grid(draw):
    """所有地板變體共用的格縫：左／上收暗、右／下微亮，拼貼後成整齊石板網。"""
    box(draw, 0, 0, 31, 0, FLOOR_DARK)
    box(draw, 0, 1, 0, 31, FLOOR_DARK)
    box(draw, 1, 31, 31, 31, FLOOR_EDGE)
    box(draw, 31, 1, 31, 31, FLOOR_EDGE)


def tile_floor(variant):
    """32x32 可無縫拼接的深色地板（細節僅亮 1–2 階，嚴禁亮霓虹）。"""
    image = Image.new("RGBA", (32, 32), FLOOR_BASE)
    draw = ImageDraw.Draw(image)
    _floor_grid(draw)
    box(draw, 3, 3, 28, 28, FLOOR_INNER)
    if variant == 0:
        # 大石板微暗倒角（左上受光、右下收暗）＋ 四角小暗十字刻痕
        box(draw, 3, 3, 28, 3, FLOOR_EDGE)
        box(draw, 3, 3, 3, 28, FLOOR_EDGE)
        box(draw, 3, 28, 28, 28, FLOOR_DARK)
        box(draw, 28, 3, 28, 28, FLOOR_DARK)
        px(draw, 8, 8, FLOOR_LINE)
        px(draw, 23, 23, FLOOR_LINE)
        for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            cx = 0 if sx > 0 else 31
            cy = 0 if sy > 0 else 31
            for step in range(3):
                px(draw, cx + sx * step, cy, FLOOR_DARK)
                px(draw, cx, cy + sy * step, FLOOR_DARK)
    elif variant == 1:
        # 斜切轉角石磚 ＋ 細微暗色裂隙
        cut = 6
        for step in range(cut + 1):
            box(draw, 31 - (cut - step), step, 31, step, FLOOR_DARK)
            if step < cut:
                px(draw, 31 - (cut - step) - 1, step, FLOOR_EDGE)
        for x, y in ((5, 20), (6, 20), (7, 21), (8, 21), (9, 22), (10, 22),
                     (11, 23), (13, 24), (14, 24), (15, 25), (16, 25), (17, 26)):
            px(draw, x, y, FLOOR_DARK)
        for x, y in ((11, 23), (12, 22), (13, 21), (14, 20)):
            px(draw, x, y, FLOOR_DARK)
    elif variant == 2:
        # 極低對比暗青電路蝕刻 ＋ 中軸微弱八卦八角框
        octagon_ring(draw, 16, 16, 10, FLOOR_CYAN_DIM)
        octagon_ring(draw, 16, 16, 6, (18, 38, 46, 255))
        for offset in range(7):
            px(draw, offset, 16, FLOOR_CYAN_DIM)
            px(draw, 31 - offset, 16, FLOOR_CYAN_DIM)
            px(draw, 16, offset, FLOOR_CYAN_DIM)
            px(draw, 16, 31 - offset, FLOOR_CYAN_DIM)
        neon_dots(draw, [(3, 16), (28, 16), (16, 3), (16, 28)], FLOOR_CYAN)
        neon_dots(draw, [(16, 13), (16, 18)], FLOOR_CYAN_DIM)
    else:
        # 四隅裝甲鉚釘 ＋ 交叉暗溝槽（拼貼後成連續菱形暗格）
        for step in range(32):
            px(draw, step, step, FLOOR_DARK)
            px(draw, 31 - step, step, FLOOR_DARK)
        for cx, cy in ((4, 4), (27, 4), (4, 27), (27, 27)):
            px(draw, cx, cy, FLOOR_LINE)
            px(draw, cx + 1, cy, FLOOR_EDGE)
            px(draw, cx, cy + 1, FLOOR_DARK)
            px(draw, cx + 1, cy + 1, FLOOR_DARK)
    return image


def tile_corridor():
    """深色通道石板：中央走道帶 ＋ 中軸左右雙線暗青導引與節點（左右可續接）。"""
    image = Image.new("RGBA", (32, 32), FLOOR_BASE)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 3, (11, 10, 16, 255))
    box(draw, 0, 28, 31, 31, (11, 10, 16, 255))
    box(draw, 0, 4, 31, 27, (15, 13, 22, 255))
    box(draw, 0, 4, 31, 4, FLOOR_DARK)
    box(draw, 0, 27, 31, 27, FLOOR_DARK)
    # 中軸左右雙線導引刻線（水平貫通，左右無縫）
    box(draw, 0, 14, 31, 14, FLOOR_CYAN_DIM)
    box(draw, 0, 17, 31, 17, FLOOR_CYAN_DIM)
    for x in (7, 23):
        box(draw, x, 13, x + 1, 14, FLOOR_CYAN)
        box(draw, x, 17, x + 1, 18, FLOOR_CYAN)
        px(draw, x, 15, FLOOR_CYAN_DIM)
        px(draw, x + 1, 16, FLOOR_CYAN_DIM)
    return image


def tile_wall_top():
    """牆頂：頂緣微暗青厚度線、內縮裝甲頂蓋凹槽與角落螺釘，底緣深黑拉開層次。"""
    image = Image.new("RGBA", (32, 32), WALL_TOP)
    draw = ImageDraw.Draw(image)
    # 頂緣厚度
    box(draw, 0, 0, 31, 1, WALL_TOP_LINE)
    box(draw, 0, 2, 31, 2, (10, 36, 44, 255))
    # 內縮裝甲頂蓋凹槽
    box(draw, 2, 4, 29, 25, (12, 11, 19, 255))
    box(draw, 4, 5, 27, 24, (21, 19, 31, 255))
    box(draw, 4, 5, 27, 6, (28, 26, 41, 255))
    box(draw, 4, 23, 27, 24, (14, 12, 22, 255))
    box(draw, 4, 5, 5, 24, (14, 12, 22, 255))
    box(draw, 26, 5, 27, 24, (14, 12, 22, 255))
    box(draw, 15, 8, 16, 21, (17, 15, 25, 255))
    # 角落螺釘
    for cx, cy in ((7, 7), (24, 7), (7, 22), (24, 22)):
        px(draw, cx, cy, (34, 34, 46, 255))
        px(draw, cx + 1, cy, (17, 16, 26, 255))
        px(draw, cx, cy + 1, (12, 11, 19, 255))
    # 底緣深黑陰影，與牆正面拉開層次
    box(draw, 0, 27, 31, 28, (11, 10, 17, 255))
    box(draw, 0, 29, 31, 31, WALL_SHAFT)
    return image


def tile_wall_front():
    """牆正面：3/4 立體——頂部高光倒角、對稱裝甲窗櫺、鉚釘與暗青符印刻紋。"""
    image = Image.new("RGBA", (32, 32), WALL_FRONT)
    draw = ImageDraw.Draw(image)
    # 頂部高光倒角
    box(draw, 0, 0, 31, 0, WALL_FRONT_LIGHT)
    box(draw, 0, 1, 31, 1, (38, 45, 68, 255))
    box(draw, 0, 2, 31, 2, WALL_FRONT_DARK)
    # 左右收邊
    box(draw, 0, 0, 0, 31, WALL_FRONT_DARK)
    box(draw, 31, 0, 31, 31, WALL_FRONT_DARK)
    # 對稱裝甲板
    box(draw, 2, 3, 14, 28, (26, 31, 51, 255))
    box(draw, 17, 3, 29, 28, (26, 31, 51, 255))
    # 中式賽博窗櫺格線
    for y in (9, 15, 21):
        box(draw, 3, y, 13, y, WALL_FRONT_DARK)
        box(draw, 18, y, 28, y, WALL_FRONT_DARK)
    box(draw, 8, 3, 8, 28, WALL_FRONT_DARK)
    box(draw, 23, 3, 23, 28, WALL_FRONT_DARK)
    # 中央分隔柱
    box(draw, 15, 3, 16, 28, (23, 28, 45, 255))
    box(draw, 15, 3, 15, 28, WALL_FRONT_DARK)
    # 鉚釘
    for cx in (4, 12, 19, 27):
        px(draw, cx, 4, (58, 68, 98, 255))
        px(draw, cx, 5, WALL_FRONT_DARK)
        px(draw, cx, 27, (58, 68, 98, 255))
    # 低對比暗青符印刻紋（對稱雙菱形）
    for cx in (8, 23):
        px(draw, cx, 23, FLOOR_CYAN)
        px(draw, cx - 1, 24, FLOOR_CYAN_DIM)
        px(draw, cx + 1, 24, FLOOR_CYAN_DIM)
        px(draw, cx, 24, FLOOR_CYAN)
        px(draw, cx, 25, FLOOR_CYAN_DIM)
    # 底部陰影
    box(draw, 0, 29, 31, 31, (16, 19, 32, 255))
    return image


def draw_lobby_fret(draw):
    """道觀大廳石板：低對比暗金八角回紋邊框（只比底色亮一階，不刺眼）。"""
    gold = (42, 34, 14, 255)
    gold_dim = (32, 25, 10, 255)
    gold_hi = (54, 44, 19, 255)
    ring = [(5, 1), (26, 1), (30, 5), (30, 26), (26, 30), (5, 30), (1, 26), (1, 5)]
    draw.line(ring + [ring[0]], fill=gold, width=1)
    inner = [(7, 4), (24, 4), (27, 7), (27, 24), (24, 27), (7, 27), (4, 24), (4, 7)]
    draw.line(inner + [inner[0]], fill=gold_dim, width=1)
    # 四角回紋轉角鉤
    for cx, cy, dx, dy in ((8, 8, 1, 1), (23, 8, -1, 1), (8, 23, 1, -1), (23, 23, -1, -1)):
        for step in range(4):
            px(draw, cx + dx * step, cy, gold_dim)
            px(draw, cx, cy + dy * step, gold_dim)
        px(draw, cx + dx, cy + dy, gold_hi)


def build_tileset(frames, columns, relative_path):
    rows = (len(frames) + columns - 1) // columns
    sheet = Image.new("RGBA", (32 * columns, 32 * rows), (0, 0, 0, 0))
    for index, frame_image in enumerate(frames):
        x = (index % columns) * 32
        y = (index // columns) * 32
        sheet.paste(frame_image, (x, y), frame_image)
    path = os.path.join(SPRITES, relative_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sheet.save(path)
    print("  %-46s %dx%d (%d 格)" % (relative_path, sheet.width, sheet.height, len(frames)))
    return sheet


def _gate_pillar(draw, mirror=False):
    """雷射閘門柱基座：3px 寬立體金屬柱＋警示燈，鏡射繪製右柱。"""
    def c(x):
        return 31 - x if mirror else x

    inner = (58, 68, 98, 255)
    mid = (44, 52, 78, 255)
    dark = (24, 29, 46, 255)
    edge = (14, 12, 22, 255)
    # 柱身三階立體（內側亮、外側暗）
    box(draw, c(0), 0, c(0), 31, edge)
    box(draw, c(1), 0, c(1), 31, mid)
    box(draw, c(2), 0, c(2), 31, inner)
    # 基座（上下加厚塊）
    box(draw, c(0), 0, c(3), 3, dark)
    box(draw, c(0), 28, c(3), 31, dark)
    box(draw, c(1), 1, c(3), 2, mid)
    # 柱身節段凹槽
    for y in (8, 16, 24):
        box(draw, c(0), y, c(2), y, dark)
    # 警示燈（琥珀色小燈＋暗紅餘光）
    for y in (11, 20):
        px(draw, c(1), y, (255, 190, 90, 255))
        px(draw, c(2), y, (186, 96, 30, 255))
        px(draw, c(1), y + 1, (92, 44, 14, 255))


def draw_laser_gate():
    """32x32 雷射閘欄：金屬門柱基座 ＋ 4 條桃紅外暈／白粉電漿核心光束 ＋ 青色導軌。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 31, (12, 10, 18, 255))
    # 中央通道底（黑暗低對比）
    box(draw, 3, 3, 28, 28, (9, 8, 14, 255))
    _gate_pillar(draw, mirror=False)
    _gate_pillar(draw, mirror=True)
    # 上下青色高壓導軌
    box(draw, 3, 0, 28, 1, (0, 148, 168, 255))
    box(draw, 3, 30, 28, 31, (0, 148, 168, 255))
    box(draw, 3, 2, 28, 2, (0, 74, 90, 255))
    box(draw, 3, 29, 28, 29, (0, 74, 90, 255))
    neon_dots(draw, [(4, 1), (27, 1), (4, 30), (27, 30)], (120, 250, 255, 255))
    # 垂直雷射光束（5 條）：暗桃紅外暈 ＋ 白粉電漿核心
    for x in (5, 10, 15, 20, 25):
        box(draw, x, 3, x, 28, (150, 0, 56, 255))          # 外暈（暗桃紅）
        box(draw, x + 1, 3, x + 1, 28, (255, 30, 100, 255))  # 光束主體
        for y in (4, 5, 12, 13, 20, 21, 27):
            px(draw, x + 1, y, (255, 226, 240, 255))       # 電漿核心
        px(draw, x, 8, (92, 0, 36, 255))
        px(draw, x, 16, (92, 0, 36, 255))
        px(draw, x, 24, (92, 0, 36, 255))
    return image


# ===========================================================================
# 四大主題大關地磚集（World 2 赤霄煉爐 / World 3 九幽機房 / World 4 太虛天網）
# 嚴格維持低明度低對比地板基準，確保彈幕（#FF0055 / #00F0FF / #FFE600）高可讀性。
# ===========================================================================

def _themed_grid(draw, dark, edge):
    """共用 32x32 格縫：左／上收暗、右／下微亮，拼貼無縫。"""
    box(draw, 0, 0, 31, 0, dark)
    box(draw, 0, 1, 0, 31, dark)
    box(draw, 1, 31, 31, 31, edge)
    box(draw, 31, 1, 31, 31, edge)


# --- World 2：赤霄煉爐（暗炭黑曜地磚、餘燼細縫、赤銅熔岩導管牆） ---
FORGE_BASE = (20, 10, 13, 255)
FORGE_DARK = (12, 6, 8, 255)
FORGE_INNER = (24, 12, 16, 255)
FORGE_EDGE = (32, 16, 20, 255)
FORGE_LINE = (44, 21, 23, 255)
FORGE_EMBER_DIM = (54, 19, 13, 255)
FORGE_EMBER = (82, 29, 15, 255)
FORGE_WALL_TOP = (26, 12, 15, 255)
FORGE_WALL_TOP_LINE = (94, 38, 18, 255)
FORGE_WALL_SHAFT = (9, 4, 6, 255)
FORGE_WALL_FRONT = (56, 24, 29, 255)
FORGE_WALL_DARK = (34, 14, 18, 255)
FORGE_WALL_LIGHT = (74, 34, 38, 255)
FORGE_COPPER = (96, 48, 30, 255)
FORGE_LAVA_DIM = (118, 42, 18, 255)
FORGE_LAVA_CORE = (162, 64, 24, 255)


def tile_forge_floor(variant):
    image = Image.new("RGBA", (32, 32), FORGE_BASE)
    draw = ImageDraw.Draw(image)
    _themed_grid(draw, FORGE_DARK, FORGE_EDGE)
    box(draw, 2, 2, 29, 29, FORGE_INNER)
    if variant == 0:
        # 鍛鑄黑曜重鐵板 ＋ 四隅斜角鉚釘
        box(draw, 3, 3, 28, 3, FORGE_EDGE)
        box(draw, 3, 3, 3, 28, FORGE_EDGE)
        box(draw, 3, 28, 28, 28, FORGE_DARK)
        box(draw, 28, 3, 28, 28, FORGE_DARK)
        box(draw, 15, 4, 15, 27, FORGE_DARK)
        box(draw, 16, 4, 16, 27, FORGE_BASE)
        for cx, cy in ((5, 5), (26, 5), (5, 26), (26, 26)):
            px(draw, cx, cy, FORGE_LINE)
            px(draw, cx + 1, cy + 1, FORGE_DARK)
        for cx, cy in ((12, 10), (19, 21)):
            px(draw, cx, cy, FORGE_EDGE)
    elif variant == 1:
        # 龜裂火山岩板 ＋ 低對比冷卻餘燼細縫
        crack = [
            (4, 22), (5, 22), (6, 21), (7, 21), (8, 20), (9, 20), (10, 19),
            (11, 18), (12, 18), (13, 17), (14, 17), (15, 16), (16, 16),
            (17, 15), (18, 15), (19, 14), (20, 13), (21, 13), (22, 12),
            (23, 12), (24, 11), (25, 10), (26, 10),
        ]
        branch = [(13, 18), (14, 19), (15, 20), (16, 21), (17, 21), (18, 22)]
        for x, y in crack + branch:
            px(draw, x, y, FORGE_DARK)
            if y + 1 < 30:
                px(draw, x, y + 1, FORGE_BASE)
        for x, y in ((8, 20), (11, 18), (15, 16), (19, 14), (22, 12), (15, 20)):
            px(draw, x, y, FORGE_EMBER_DIM)
        neon_dots(draw, [(12, 18), (18, 15), (23, 12)], FORGE_EMBER)
    elif variant == 2:
        # 鑄鐵爐排散熱柵槽 ＋ 暗餘燼底縫
        box(draw, 4, 4, 27, 27, FORGE_DARK)
        for y in (6, 11, 16, 21, 25):
            box(draw, 6, y, 25, y + 2, FORGE_INNER)
            box(draw, 6, y, 25, y, FORGE_EDGE)
            box(draw, 7, y + 3, 24, y + 3, FORGE_EMBER_DIM if y in (11, 16) else FORGE_DARK)
        box(draw, 15, 5, 16, 26, FORGE_LINE)
        neon_dots(draw, [(10, 14), (21, 19)], FORGE_EMBER)
    else:
        # 錯縫耐火煉磚（左右無縫拼接）
        for y in (8, 16, 24):
            box(draw, 1, y, 30, y, FORGE_DARK)
            box(draw, 1, y + 1, 30, y + 1, FORGE_EDGE)
        for row_idx, (y0, y1) in enumerate(((1, 7), (9, 15), (17, 23), (25, 30))):
            offset = 8 if row_idx % 2 == 1 else 0
            for x in (offset, offset + 16):
                vx = x % 32
                if 1 <= vx <= 30:
                    box(draw, vx, y0, vx, y1, FORGE_DARK)
                    if vx + 1 <= 30:
                        box(draw, vx + 1, y0, vx + 1, y1, FORGE_EDGE)
        neon_dots(draw, [(12, 12), (24, 20)], FORGE_EMBER_DIM)
    return image


def tile_forge_corridor():
    image = Image.new("RGBA", (32, 32), FORGE_BASE)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 3, FORGE_DARK)
    box(draw, 0, 28, 31, 31, FORGE_DARK)
    box(draw, 0, 4, 31, 27, FORGE_INNER)
    box(draw, 0, 4, 31, 4, FORGE_EDGE)
    box(draw, 0, 27, 31, 27, FORGE_DARK)
    # 左右貫通赤銅餘燼導軌
    box(draw, 0, 12, 31, 13, FORGE_DARK)
    box(draw, 0, 18, 31, 19, FORGE_DARK)
    box(draw, 0, 13, 31, 13, FORGE_EMBER_DIM)
    box(draw, 0, 18, 31, 18, FORGE_EMBER_DIM)
    for x in (4, 12, 20, 28):
        box(draw, x, 5, x + 1, 11, FORGE_LINE)
        box(draw, x, 20, x + 1, 26, FORGE_LINE)
    for x in (7, 23):
        px(draw, x, 13, FORGE_EMBER)
        px(draw, x, 18, FORGE_EMBER)
        box(draw, x, 15, x + 1, 16, FORGE_LINE)
    return image


def tile_forge_wall_top():
    image = Image.new("RGBA", (32, 32), FORGE_WALL_TOP)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 1, FORGE_WALL_TOP_LINE)
    box(draw, 0, 2, 31, 2, FORGE_EMBER_DIM)
    box(draw, 2, 4, 29, 25, FORGE_DARK)
    box(draw, 4, 6, 27, 23, (34, 15, 19, 255))
    # 散熱鰭片凹槽
    for x in (7, 11, 15, 19, 23):
        box(draw, x, 7, x + 1, 22, FORGE_DARK)
        box(draw, x + 2, 7, x + 2, 22, FORGE_LINE)
    for cx, cy in ((5, 6), (26, 6), (5, 23), (26, 23)):
        px(draw, cx, cy, FORGE_COPPER)
    box(draw, 0, 27, 31, 28, FORGE_DARK)
    box(draw, 0, 29, 31, 31, FORGE_WALL_SHAFT)
    return image


def tile_forge_wall_front():
    image = Image.new("RGBA", (32, 32), FORGE_WALL_FRONT)
    draw = ImageDraw.Draw(image)
    # 頂部高光倒角
    box(draw, 0, 0, 31, 0, FORGE_WALL_LIGHT)
    box(draw, 0, 1, 31, 1, FORGE_COPPER)
    box(draw, 0, 2, 31, 2, FORGE_WALL_DARK)
    box(draw, 0, 0, 0, 31, FORGE_WALL_DARK)
    box(draw, 31, 0, 31, 31, FORGE_WALL_DARK)
    # 左右鍛鐵護板
    box(draw, 2, 3, 11, 28, (46, 19, 24, 255))
    box(draw, 20, 3, 29, 28, (46, 19, 24, 255))
    for y in (9, 17, 24):
        box(draw, 3, y, 10, y, FORGE_WALL_DARK)
        box(draw, 21, y, 28, y, FORGE_WALL_DARK)
    for cx in (4, 9, 22, 27):
        px(draw, cx, 5, FORGE_COPPER)
        px(draw, cx, 26, FORGE_COPPER)
    # 中央赤銅熔岩導管（雙層暗橙／炙核＋銅環卡箍）
    box(draw, 12, 3, 19, 28, FORGE_WALL_DARK)
    box(draw, 14, 4, 17, 27, FORGE_LAVA_DIM)
    box(draw, 15, 5, 16, 26, FORGE_LAVA_CORE)
    for y in (8, 15, 22):
        box(draw, 13, y, 18, y + 1, FORGE_COPPER)
        box(draw, 13, y + 2, 18, y + 2, FORGE_WALL_DARK)
    box(draw, 0, 29, 31, 31, FORGE_WALL_SHAFT)
    return image


def tile_forge_decor():
    """裝飾格：暗黑曜八角煉爐火印（低對比，供特殊地格使用）。"""
    image = tile_forge_floor(0)
    draw = ImageDraw.Draw(image)
    octagon_ring(draw, 16, 16, 9, FORGE_EMBER_DIM)
    octagon_ring(draw, 16, 16, 5, FORGE_LINE)
    neon_dots(draw, [(16, 7), (16, 25), (7, 16), (25, 16)], FORGE_EMBER)
    box(draw, 15, 15, 16, 16, FORGE_EMBER_DIM)
    return image


# --- World 3：九幽機房（墨玉深綠機櫃格紋地磚、微弱幽碧電路走線、陰冥機架牆） ---
NETHER_BASE = (9, 22, 19, 255)
NETHER_DARK = (5, 13, 11, 255)
NETHER_INNER = (11, 26, 22, 255)
NETHER_EDGE = (16, 35, 30, 255)
NETHER_LINE = (21, 44, 38, 255)
NETHER_TRACE_DIM = (13, 46, 38, 255)
NETHER_TRACE = (20, 68, 55, 255)
NETHER_WALL_TOP = (11, 27, 23, 255)
NETHER_WALL_TOP_LINE = (22, 88, 70, 255)
NETHER_WALL_SHAFT = (4, 9, 8, 255)
NETHER_WALL_FRONT = (19, 48, 43, 255)
NETHER_WALL_DARK = (11, 29, 26, 255)
NETHER_WALL_LIGHT = (30, 68, 60, 255)
NETHER_LED_JADE = (38, 138, 108, 255)
NETHER_LED_PURPLE = (90, 46, 124, 255)


def tile_nether_floor(variant):
    image = Image.new("RGBA", (32, 32), NETHER_BASE)
    draw = ImageDraw.Draw(image)
    _themed_grid(draw, NETHER_DARK, NETHER_EDGE)
    box(draw, 2, 2, 29, 29, NETHER_INNER)
    if variant == 0:
        # 機房架高防靜電墨玉格板 ＋ 細微散熱孔陣
        box(draw, 3, 3, 28, 28, NETHER_BASE)
        box(draw, 4, 4, 27, 27, NETHER_INNER)
        for y in (8, 13, 18, 23):
            for x in (8, 13, 18, 23):
                px(draw, x, y, NETHER_DARK)
                px(draw, x + 1, y, NETHER_EDGE)
        for cx, cy in ((5, 5), (26, 5), (5, 26), (26, 26)):
            px(draw, cx, cy, NETHER_LINE)
    elif variant == 1:
        # 地下機房幽碧總線走線與焊點（低飽和）
        box(draw, 0, 10, 12, 10, NETHER_TRACE_DIM)
        box(draw, 12, 10, 12, 22, NETHER_TRACE_DIM)
        box(draw, 12, 22, 31, 22, NETHER_TRACE_DIM)
        box(draw, 20, 0, 20, 14, NETHER_TRACE_DIM)
        box(draw, 20, 14, 31, 14, NETHER_TRACE_DIM)
        box(draw, 6, 16, 6, 31, NETHER_TRACE_DIM)
        neon_dots(draw, [(12, 10), (12, 22), (20, 14), (6, 16)], NETHER_TRACE)
        for cx, cy in ((12, 10), (20, 14)):
            px(draw, cx + 1, cy, NETHER_DARK)
    elif variant == 2:
        # 雙開檢修地艙板 ＋ 隱藏拉槽
        box(draw, 3, 3, 28, 28, NETHER_DARK)
        box(draw, 4, 4, 14, 27, NETHER_INNER)
        box(draw, 17, 4, 27, 27, NETHER_INNER)
        box(draw, 4, 4, 14, 4, NETHER_EDGE)
        box(draw, 17, 4, 27, 4, NETHER_EDGE)
        box(draw, 7, 14, 11, 16, NETHER_DARK)
        box(draw, 20, 14, 24, 16, NETHER_DARK)
        px(draw, 9, 15, NETHER_TRACE)
        px(draw, 22, 15, NETHER_TRACE)
        box(draw, 15, 4, 16, 27, NETHER_TRACE_DIM)
    else:
        # 墨玉十字矩陣微格紋（無縫續接）
        box(draw, 15, 0, 16, 31, NETHER_DARK)
        box(draw, 0, 15, 31, 16, NETHER_DARK)
        for qx, qy in ((4, 4), (20, 4), (4, 20), (20, 20)):
            box(draw, qx, qy, qx + 7, qy + 7, NETHER_BASE)
            box(draw, qx + 1, qy + 1, qx + 6, qy + 6, NETHER_INNER)
            px(draw, qx + 3, qy + 3, NETHER_TRACE_DIM)
        neon_dots(draw, [(15, 7), (16, 24), (7, 15), (24, 16)], NETHER_TRACE)
    return image


def tile_nether_corridor():
    image = Image.new("RGBA", (32, 32), NETHER_BASE)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 3, NETHER_DARK)
    box(draw, 0, 28, 31, 31, NETHER_DARK)
    box(draw, 0, 4, 31, 27, NETHER_INNER)
    box(draw, 0, 4, 31, 4, NETHER_EDGE)
    box(draw, 0, 27, 31, 27, NETHER_DARK)
    # 雙條數據匯流光纖溝槽（左右無縫）
    box(draw, 0, 11, 31, 11, NETHER_TRACE_DIM)
    box(draw, 0, 20, 31, 20, NETHER_TRACE_DIM)
    box(draw, 0, 15, 31, 16, NETHER_DARK)
    for x in (3, 11, 19, 27):
        box(draw, x, 11, x + 2, 11, NETHER_TRACE)
        box(draw, x, 20, x + 2, 20, NETHER_TRACE)
        px(draw, x + 1, 15, NETHER_LINE)
    return image


def tile_nether_wall_top():
    image = Image.new("RGBA", (32, 32), NETHER_WALL_TOP)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 1, NETHER_WALL_TOP_LINE)
    box(draw, 0, 2, 31, 2, NETHER_TRACE_DIM)
    box(draw, 2, 4, 29, 25, NETHER_DARK)
    box(draw, 4, 5, 27, 24, (14, 34, 29, 255))
    # 機櫃頂蓋百葉散熱窗
    for y in (8, 12, 16, 20):
        box(draw, 6, y, 25, y + 1, NETHER_DARK)
        box(draw, 6, y + 2, 25, y + 2, NETHER_LINE)
    for cx in (6, 25):
        px(draw, cx, 6, NETHER_TRACE)
        px(draw, cx, 23, NETHER_TRACE)
    box(draw, 0, 27, 31, 28, NETHER_DARK)
    box(draw, 0, 29, 31, 31, NETHER_WALL_SHAFT)
    return image


def tile_nether_wall_front():
    image = Image.new("RGBA", (32, 32), NETHER_WALL_FRONT)
    draw = ImageDraw.Draw(image)
    # 頂部金屬框倒角
    box(draw, 0, 0, 31, 0, NETHER_WALL_LIGHT)
    box(draw, 0, 1, 31, 1, NETHER_LINE)
    box(draw, 0, 2, 31, 2, NETHER_WALL_DARK)
    box(draw, 0, 0, 1, 31, NETHER_WALL_DARK)
    box(draw, 30, 0, 31, 31, NETHER_WALL_DARK)
    # 陰冥伺服器機架刀鋒槽（4 層）
    for idx, y in enumerate((4, 10, 16, 22)):
        box(draw, 3, y, 28, y + 4, NETHER_WALL_DARK)
        box(draw, 4, y + 1, 27, y + 3, (15, 38, 34, 255))
        # 機櫃散熱孔橫列
        for gx in range(6, 20, 3):
            px(draw, gx, y + 2, NETHER_WALL_DARK)
            px(draw, gx + 1, y + 2, NETHER_LINE)
        # 微弱幽碧／紫冥狀態指示燈
        px(draw, 23, y + 2, NETHER_LED_JADE if idx % 2 == 0 else NETHER_LED_PURPLE)
        px(draw, 25, y + 2, NETHER_TRACE)
    box(draw, 0, 29, 31, 31, NETHER_WALL_SHAFT)
    return image


def tile_nether_decor():
    """裝飾格：九幽算力節點八角核心（低對比）。"""
    image = tile_nether_floor(0)
    draw = ImageDraw.Draw(image)
    octagon_ring(draw, 16, 16, 10, NETHER_TRACE_DIM)
    box(draw, 12, 12, 19, 19, NETHER_DARK)
    box(draw, 13, 13, 18, 18, NETHER_TRACE_DIM)
    neon_dots(draw, [(14, 14), (17, 14), (14, 17), (17, 17)], NETHER_TRACE)
    return image


# --- World 4：太虛天網（深紫星淵卦紋地磚、細緻流金星點與天道符文牆） ---
ASTRAL_BASE = (15, 10, 30, 255)
ASTRAL_DARK = (9, 6, 19, 255)
ASTRAL_INNER = (19, 13, 37, 255)
ASTRAL_EDGE = (26, 19, 48, 255)
ASTRAL_LINE = (36, 26, 65, 255)
ASTRAL_VIOLET_DIM = (42, 27, 74, 255)
ASTRAL_GOLD_DIM = (54, 44, 22, 255)
ASTRAL_GOLD_DOT = (86, 70, 34, 255)
ASTRAL_WALL_TOP = (21, 14, 42, 255)
ASTRAL_WALL_TOP_LINE = (86, 68, 34, 255)
ASTRAL_WALL_SHAFT = (7, 5, 14, 255)
ASTRAL_WALL_FRONT = (38, 26, 74, 255)
ASTRAL_WALL_DARK = (22, 15, 46, 255)
ASTRAL_WALL_LIGHT = (56, 40, 102, 255)
ASTRAL_WALL_GOLD = (118, 94, 42, 255)
ASTRAL_WALL_VIOLET = (94, 54, 136, 255)


def tile_astral_floor(variant):
    image = Image.new("RGBA", (32, 32), ASTRAL_BASE)
    draw = ImageDraw.Draw(image)
    _themed_grid(draw, ASTRAL_DARK, ASTRAL_EDGE)
    box(draw, 2, 2, 29, 29, ASTRAL_INNER)
    if variant == 0:
        # 紫禁星殿石板 ＋ 階梯內框與微量暗金星芒點
        box(draw, 4, 4, 27, 27, ASTRAL_BASE)
        box(draw, 5, 5, 26, 26, ASTRAL_INNER)
        box(draw, 4, 4, 27, 4, ASTRAL_EDGE)
        box(draw, 4, 4, 4, 27, ASTRAL_EDGE)
        box(draw, 4, 27, 27, 27, ASTRAL_DARK)
        box(draw, 27, 4, 27, 27, ASTRAL_DARK)
        for cx, cy in ((7, 7), (24, 7), (7, 24), (24, 24)):
            px(draw, cx, cy, ASTRAL_LINE)
        neon_dots(draw, [(10, 19), (21, 11)], ASTRAL_GOLD_DIM)
    elif variant == 1:
        # 星淵經緯連線 ＋ 極細流金星點（低亮度）
        draw.line([(5, 9), (15, 13), (25, 8)], fill=ASTRAL_VIOLET_DIM, width=1)
        draw.line([(15, 13), (12, 23), (24, 24)], fill=ASTRAL_VIOLET_DIM, width=1)
        neon_dots(draw, [(5, 9), (25, 8), (12, 23), (24, 24)], ASTRAL_GOLD_DIM)
        neon_dots(draw, [(15, 13), (20, 19)], ASTRAL_GOLD_DOT)
    elif variant == 2:
        # 太虛八卦爻紋磚（八角外環 ＋ 四向微弱爻線）
        octagon_ring(draw, 16, 16, 10, ASTRAL_VIOLET_DIM)
        octagon_ring(draw, 16, 16, 5, ASTRAL_LINE)
        # 上下左右卦爻短線（陽爻／陰爻交替）
        box(draw, 12, 3, 19, 3, ASTRAL_GOLD_DIM)
        box(draw, 12, 28, 14, 28, ASTRAL_GOLD_DIM)
        box(draw, 17, 28, 19, 28, ASTRAL_GOLD_DIM)
        box(draw, 3, 12, 3, 19, ASTRAL_GOLD_DIM)
        box(draw, 28, 12, 28, 14, ASTRAL_GOLD_DIM)
        box(draw, 28, 17, 28, 19, ASTRAL_GOLD_DIM)
        px(draw, 16, 16, ASTRAL_GOLD_DOT)
    else:
        # 星殿菱格暗紋 ＋ 四隅流金鎖扣
        for step in range(16):
            px(draw, 16 - step, step, ASTRAL_DARK)
            px(draw, 15 + step, step, ASTRAL_DARK)
            px(draw, 16 - step, 31 - step, ASTRAL_DARK)
            px(draw, 15 + step, 31 - step, ASTRAL_DARK)
        for cx, cy in ((4, 4), (27, 4), (4, 27), (27, 27)):
            px(draw, cx, cy, ASTRAL_GOLD_DIM)
            px(draw, cx, cy + (1 if cy < 16 else -1), ASTRAL_LINE)
        neon_dots(draw, [(16, 8), (16, 23), (8, 16), (23, 16)], ASTRAL_VIOLET_DIM)
    return image


def tile_astral_corridor():
    image = Image.new("RGBA", (32, 32), ASTRAL_BASE)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 3, ASTRAL_DARK)
    box(draw, 0, 28, 31, 31, ASTRAL_DARK)
    box(draw, 0, 4, 31, 27, ASTRAL_INNER)
    box(draw, 0, 4, 31, 4, ASTRAL_EDGE)
    box(draw, 0, 27, 31, 27, ASTRAL_DARK)
    # 紫金星橋雙線中軸（左右無縫）
    box(draw, 0, 12, 31, 12, ASTRAL_VIOLET_DIM)
    box(draw, 0, 19, 31, 19, ASTRAL_VIOLET_DIM)
    box(draw, 0, 15, 31, 16, ASTRAL_BASE)
    for cx in (7, 23):
        px(draw, cx, 14, ASTRAL_GOLD_DIM)
        px(draw, cx - 1, 15, ASTRAL_GOLD_DIM)
        px(draw, cx + 1, 15, ASTRAL_GOLD_DIM)
        px(draw, cx, 15, ASTRAL_GOLD_DOT)
        px(draw, cx, 16, ASTRAL_GOLD_DIM)
    return image


def tile_astral_wall_top():
    image = Image.new("RGBA", (32, 32), ASTRAL_WALL_TOP)
    draw = ImageDraw.Draw(image)
    box(draw, 0, 0, 31, 1, ASTRAL_WALL_TOP_LINE)
    box(draw, 0, 2, 31, 2, ASTRAL_VIOLET_DIM)
    box(draw, 2, 4, 29, 25, ASTRAL_DARK)
    box(draw, 4, 6, 27, 23, (28, 19, 55, 255))
    octagon_ring(draw, 16, 15, 7, ASTRAL_VIOLET_DIM)
    neon_dots(draw, [(16, 15), (7, 8), (24, 8), (7, 21), (24, 21)], ASTRAL_GOLD_DIM)
    box(draw, 0, 27, 31, 28, ASTRAL_DARK)
    box(draw, 0, 29, 31, 31, ASTRAL_WALL_SHAFT)
    return image


def tile_astral_wall_front():
    image = Image.new("RGBA", (32, 32), ASTRAL_WALL_FRONT)
    draw = ImageDraw.Draw(image)
    # 天道宮牆高光檐線
    box(draw, 0, 0, 31, 0, ASTRAL_WALL_GOLD)
    box(draw, 0, 1, 31, 1, ASTRAL_WALL_LIGHT)
    box(draw, 0, 2, 31, 2, ASTRAL_WALL_DARK)
    box(draw, 0, 0, 0, 31, ASTRAL_WALL_DARK)
    box(draw, 31, 0, 31, 31, ASTRAL_WALL_DARK)
    # 左右立柱凹槽
    box(draw, 2, 3, 6, 28, (30, 20, 60, 255))
    box(draw, 25, 3, 29, 28, (30, 20, 60, 255))
    box(draw, 4, 4, 4, 27, ASTRAL_WALL_DARK)
    box(draw, 27, 4, 27, 27, ASTRAL_WALL_DARK)
    # 中央紫金天道符文浮雕框
    box(draw, 8, 4, 23, 27, ASTRAL_WALL_DARK)
    box(draw, 9, 5, 22, 26, (32, 22, 64, 255))
    box(draw, 10, 6, 21, 6, ASTRAL_WALL_VIOLET)
    box(draw, 10, 25, 21, 25, ASTRAL_WALL_VIOLET)
    # 符文主脊與雲雷回紋
    box(draw, 15, 8, 16, 23, ASTRAL_WALL_GOLD)
    box(draw, 12, 11, 19, 11, ASTRAL_WALL_GOLD)
    box(draw, 11, 15, 20, 15, ASTRAL_WALL_VIOLET)
    box(draw, 12, 19, 19, 19, ASTRAL_WALL_GOLD)
    neon_dots(draw, [(12, 8), (19, 8), (12, 23), (19, 23)], ASTRAL_WALL_VIOLET)
    box(draw, 0, 29, 31, 31, ASTRAL_WALL_SHAFT)
    return image


def tile_astral_decor():
    """裝飾格：太虛星盤八卦印（低對比；第 13 層太古天庭套金調亦契合）。"""
    image = tile_astral_floor(0)
    draw = ImageDraw.Draw(image)
    octagon_ring(draw, 16, 16, 10, ASTRAL_GOLD_DIM)
    octagon_ring(draw, 16, 16, 6, ASTRAL_VIOLET_DIM)
    neon_dots(draw, [(16, 6), (16, 26), (6, 16), (26, 16), (16, 16)], ASTRAL_GOLD_DOT)
    return image


def build_batch3():
    print("第三批：地磚集與雷射柵欄…")
    dungeon_frames = [tile_floor(0), tile_floor(1), tile_floor(2), tile_floor(3),
                      tile_corridor(), tile_wall_top(), tile_wall_front(), tile_floor(0)]
    dungeon = build_tileset(dungeon_frames, 4, "tilesets/dungeon_tileset.png")

    forge_frames = [tile_forge_floor(0), tile_forge_floor(1), tile_forge_floor(2), tile_forge_floor(3),
                    tile_forge_corridor(), tile_forge_wall_top(), tile_forge_wall_front(), tile_forge_decor()]
    dungeon_forge = build_tileset(forge_frames, 4, "tilesets/dungeon_tileset_forge.png")

    nether_frames = [tile_nether_floor(0), tile_nether_floor(1), tile_nether_floor(2), tile_nether_floor(3),
                     tile_nether_corridor(), tile_nether_wall_top(), tile_nether_wall_front(), tile_nether_decor()]
    dungeon_nether = build_tileset(nether_frames, 4, "tilesets/dungeon_tileset_nether.png")

    astral_frames = [tile_astral_floor(0), tile_astral_floor(1), tile_astral_floor(2), tile_astral_floor(3),
                     tile_astral_corridor(), tile_astral_wall_top(), tile_astral_wall_front(), tile_astral_decor()]
    dungeon_astral = build_tileset(astral_frames, 4, "tilesets/dungeon_tileset_astral.png")

    # 道觀大廳石板：暗金八角回紋邊框（低對比，不刺眼）
    lobby_frames = [tile_floor(0), tile_floor(2), tile_floor(1), tile_floor(0)]
    for frame_image in lobby_frames:
        draw_lobby_fret(ImageDraw.Draw(frame_image))
    lobby = build_tileset(lobby_frames, 2, "tilesets/lobby_tileset.png")

    gate = save_frames([draw_laser_gate()], "props/laser_gate.png")
    return [
        ("tilesets/dungeon_tileset", dungeon),
        ("tilesets/dungeon_tileset_forge", dungeon_forge),
        ("tilesets/dungeon_tileset_nether", dungeon_nether),
        ("tilesets/dungeon_tileset_astral", dungeon_astral),
        ("tilesets/lobby_tileset", lobby),
        ("props/laser_gate", gate),
    ]
# ---------------------------------------------------------------------------
# 開局封面背景（480 x 270 — Phase 7.3 主選單 TitleScreen）
# ---------------------------------------------------------------------------
# 構圖（全部以 480x270 邏輯像素為單位）：
#   天空漸層 → 遠景天際線 → 近景天際線＋霓虹招牌 → 全息八卦光輪
#   → 道觀牌樓（飛簷／斗拱／匾額／立柱）→ 電子符咒與霓虹燈籠
#   → 石階（透視橫帶）→ 道士背影剪影 → 左側壓暗（給主選單按鈕留空間）
# 一切皆由固定 seed 決定，重複執行位元級一致。

TITLE_W, TITLE_H = 480, 270
TITLE_SEED = 20261211


def _lerp(a, b, t):
    t = max(0.0, min(1.0, t))
    return (int(a[0] + (b[0] - a[0]) * t),
            int(a[1] + (b[1] - a[1]) * t),
            int(a[2] + (b[2] - a[2]) * t))


def _glow(layer, radius, gain=1.0):
    """把圖層模糊成光暈後回傳（確定性，不做隨機取樣）。"""
    blurred = layer.filter(ImageFilter.GaussianBlur(radius))
    if gain == 1.0:
        return blurred
    out = blurred.copy()
    out.putalpha(out.split()[3].point(lambda v: int(max(0, min(255, v * gain)))))
    return out


def _ring(draw, cx, cy, radius, color, width=1):
    draw.ellipse([int(cx - radius), int(cy - radius), int(cx + radius), int(cy + radius)],
                 outline=color, width=width)


def title_sky():
    """夜空：左側低對比黑曜石夜色，右側融入霓虹朱紅與冷青的賽博大氣層。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (6, 5, 14, 255))
    draw = ImageDraw.Draw(image)
    top = (6, 5, 14)
    mid = (18, 12, 36)
    horizon = (44, 24, 68)
    for y in range(TITLE_H):
        if y < 124:
            color = _lerp(top, mid, float(y) / 124.0)
        else:
            color = _lerp(mid, horizon, float(y - 124) / 86.0)
        box(draw, 0, y, TITLE_W - 1, y, color + (255,))

    glow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    # 牌樓後方主光暈：深靛紫過渡到微暖朱紅霓虹霾（營造 Katana ZERO / Ghostwire 氛圍）。
    for step in range(7):
        radius = 122 - step * 14
        alpha = 12 + step * 6
        gdraw.ellipse([306 - radius, 118 - int(radius * 0.72), 306 + radius, 118 + int(radius * 0.72)],
                      fill=(92, 30, 88, alpha))
    # 右側高空與地平線的朱紅／電青雙色反差光暈。
    for step in range(5):
        radius = 96 - step * 15
        gdraw.ellipse([392 - radius, 142 - int(radius * 0.60), 392 + radius, 142 + int(radius * 0.60)],
                      fill=(166, 30, 56, 12 + step * 5))
    for step in range(4):
        radius = 84 - step * 16
        gdraw.ellipse([268 - radius, 92 - int(radius * 0.65), 268 + radius, 92 + int(radius * 0.65)],
                      fill=(0, 122, 166, 10 + step * 4))
    halo = _glow(glow, 14.0, 1.0)
    # 嚴格壓低左側（x < 195）天空輝光，保住主選單黑曜石底色。
    mask = Image.new("L", (TITLE_W, TITLE_H), 0)
    mdraw = ImageDraw.Draw(mask)
    for x in range(TITLE_W):
        weight = max(0.0, min(1.0, (float(x) - 168.0) / 72.0))
        mdraw.line([x, 0, x, TITLE_H - 1], fill=int(255 * weight))
    halo.putalpha(Image.composite(halo.split()[3], Image.new("L", (TITLE_W, TITLE_H), 0), mask))
    return Image.alpha_composite(image, halo)


def title_stars(rng):
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for _ in range(46):
        x = rng.randrange(0, TITLE_W)
        y = rng.randrange(4, 132)
        alpha = rng.choice([70, 100, 140, 180])
        if x < 195:
            alpha = int(alpha * 0.55)
        box(draw, x, y, x, y, (168, 186, 232, alpha))
    return image


def title_far_skyline():
    """遠景：九龍式密集天際線剪影（含天線與稀疏窗光）。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    rng = random.Random(TITLE_SEED + 1)
    buildings = [
        (0, 30, 132), (26, 24, 110), (46, 36, 140), (78, 20, 120), (94, 40, 100),
        (130, 26, 134), (152, 22, 116), (172, 34, 146), (202, 20, 124), (220, 38, 104),
        (254, 26, 138), (276, 20, 112), (294, 36, 144), (326, 24, 120), (348, 38, 102),
        (382, 26, 136), (404, 20, 114), (422, 36, 142), (454, 26, 118), (472, 20, 128),
    ]
    for x, w, top in buildings:
        box(draw, x, top, x + w - 1, 212, (17, 15, 36, 255))
        box(draw, x, top, x + w - 1, top, (27, 25, 54, 255))
        if rng.random() < 0.55:
            antenna = x + rng.randrange(2, max(3, w - 2))
            antenna_top = top - rng.randrange(4, 12)
            box(draw, antenna, antenna_top, antenna, top - 1, (23, 21, 47, 255))
            # 天線頂端的微弱航空警示點（交錯紅／青，亮度壓到只讀得出「有燈」）。
            if rng.random() < 0.62:
                beacon = ((196, 42, 68, 168) if rng.random() < 0.55
                          else (66, 196, 214, 150))
                box(draw, antenna, antenna_top - 1, antenna, antenna_top - 1, beacon)
                box(draw, antenna - 1, antenna_top, antenna + 1, antenna_top,
                    beacon[:3] + (70,))
        # 樓頂水塔剪影：圓桶＋支架，讓遠景天際線不只是方塊森林。
        if rng.random() < 0.34 and w >= 8:
            tank_x = x + rng.randrange(3, w - 7)
            box(draw, tank_x, top - 9, tank_x + 6, top - 8, (24, 22, 46, 255))
            box(draw, tank_x, top - 8, tank_x + 6, top - 3, (20, 18, 40, 255))
            box(draw, tank_x, top - 8, tank_x, top - 3, (32, 30, 60, 255))
            box(draw, tank_x + 1, top - 2, tank_x + 1, top - 1, (18, 16, 36, 255))
            box(draw, tank_x + 4, top - 2, tank_x + 4, top - 1, (18, 16, 36, 255))
            box(draw, tank_x + 3, top - 2, tank_x + 3, top - 1, (18, 16, 36, 255))
        for gy in range(top + 5, 208, 7):
            for gx in range(x + 3, x + w - 2, 3):
                if rng.random() < 0.11:
                    box(draw, gx, gy, gx, gy, (36, 34, 76, 255))
    return image


def title_depth_mist():
    """遠近景之間的霓虹薄霧：讓遠景退後、牌樓浮前，撐開朱紅／電青空氣透視。
    左側（x < 200）刻意壓到近乎無感，保住標題區的低對比。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    # 橫向霧帶：貼著遠景樓腳（y ≈ 144..214）水平鋪開。
    for row in range(144, 214):
        depth = (row - 144) / 70.0
        alpha = int(34 * math.sin(depth * 3.14159265))
        if alpha <= 0:
            continue
        for x_start, x_end, tone in (
                (192, 276, (124, 34, 68, int(alpha * 0.75))),
                (260, 368, (28, 108, 146, alpha)),
                (352, 480, (164, 38, 62, int(alpha * 0.95)))):
            draw.line([x_start, row, x_end, row], fill=tone)
    mist = _glow(image, 9.0, 1.0)
    # 再用遮罩把左側（x < 200）削掉，避免霧把選單區提亮。
    mask = Image.new("L", (TITLE_W, TITLE_H), 0)
    mdraw = ImageDraw.Draw(mask)
    for x in range(TITLE_W):
        weight = max(0.0, min(1.0, (float(x) - 178.0) / 68.0))
        mdraw.line([x, 0, x, TITLE_H - 1], fill=int(255 * weight))
    mist.putalpha(Image.composite(mist.split()[3], Image.new("L", (TITLE_W, TITLE_H), 0), mask))
    return mist


def title_near_skyline():
    """近景：深色樓體 ＋ 右半部強烈朱紅／電青直立霓虹招牌與霓虹窗。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    glow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    rng = random.Random(TITLE_SEED + 2)
    buildings = [
        (0, 52, 158), (48, 38, 172), (84, 50, 148), (130, 34, 178), (160, 56, 152),
        (212, 40, 182), (248, 48, 150), (292, 36, 170), (324, 54, 158), (374, 42, 176),
        (412, 50, 154), (452, 32, 168),
    ]
    for x, w, top in buildings:
        right_half = x >= 200
        box(draw, x, top, x + w - 1, 206, (11, 9, 25, 255))
        top_rim = (52, 34, 68, 255) if right_half else (18, 16, 36, 255)
        box(draw, x, top, x + w - 1, top + 1, top_rim)
        for gx in range(x + 3, x + w - 2, 6):
            if rng.random() < 0.40:
                strip_top = top + 6 + (gx * 7) % 14
                strip_h = 12 + (gx * 11) % 24
                for gy in range(strip_top, min(strip_top + strip_h, 202), 3):
                    if right_half:
                        win_c = (0, 158, 194, 255) if (gx // 6) % 3 != 0 else (216, 48, 76, 255)
                        win_g = (0, 192, 224, 110) if (gx // 6) % 3 != 0 else (232, 52, 74, 110)
                    else:
                        win_c = (0, 68, 92, 170)
                        win_g = (0, 88, 112, 42)
                    box(draw, gx, gy, gx, gy + 1, win_c)
                    box(gdraw, gx, gy, gx, gy + 1, win_g)
        if rng.random() < 0.36:
            neon_y = top + 8 + (x * 5) % 20
            if right_half:
                box(draw, x + 2, neon_y, x + 2, neon_y + 12, (238, 42, 68, 255))
                box(gdraw, x + 1, neon_y, x + 3, neon_y + 12, (255, 56, 76, 140))
            else:
                box(draw, x + 2, neon_y, x + 2, neon_y + 8, (116, 26, 62, 170))
                box(gdraw, x + 1, neon_y, x + 3, neon_y + 8, (116, 26, 62, 48))

    # 右半部直立朱紅／赤紅／電青霓虹招牌（帶暗色燈箱底框與擬字發光刻度）。
    signs = (
        (218, 152, 26, (248, 44, 66), (255, 214, 198)),   # 左柱外側朱紅直招
        (264, 138, 24, (0, 226, 255), (210, 252, 255)),   # 牌樓後方偏左電青直招
        (348, 146, 26, (255, 58, 52), (255, 224, 176)),   # 牌樓後方偏右赤霄直招
        (394, 154, 24, (236, 24, 78), (255, 206, 226)),   # 右翼朱紅直招
        (434, 140, 32, (255, 48, 62), (255, 222, 190)),   # 右側主朱紅大直招
        (456, 152, 22, (0, 218, 248), (206, 252, 255)),   # 最右電青輔招
        (468, 146, 26, (255, 162, 44), (255, 244, 198)),  # 遠右暖琥珀霓虹牌
    )
    for sign_x, sign_y, sign_h, sign_color, glyph_color in signs:
        # 燈箱背框與細支架。
        box(draw, sign_x - 2, sign_y - 1, sign_x + 4, sign_y + sign_h + 1, (14, 10, 24, 255))
        box(draw, sign_x - 1, sign_y, sign_x + 3, sign_y + sign_h, (28, 14, 28, 255))
        box(draw, sign_x, sign_y, sign_x + 2, sign_y + sign_h, sign_color + (255,))
        box(gdraw, sign_x - 2, sign_y - 1, sign_x + 4, sign_y + sign_h + 1, sign_color + (155,))
        # 擬漢字發光刻度。
        for tick in range(sign_y + 2, sign_y + sign_h - 1, 4):
            box(draw, sign_x, tick, sign_x + 2, tick, glyph_color + (255,))
            if tick + 2 < sign_y + sign_h:
                box(draw, sign_x + 1, tick + 1, sign_x + 1, tick + 2, (48, 12, 24, 210))

    return Image.alpha_composite(image, _glow(glow, 5.5, 1.0))


def title_bagua(cx=300, cy=74, radius=84):
    """背景巨型全息八卦光輪（朱紅外環靈氣 ＋ 電青爻線 ＋ 暖金琥珀核心）。"""
    body = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(body)
    glow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)

    # 內底盤：外層幽藍電青 ＋ 中心暖金琥珀月暈，托起道觀屋頂與道士背光。
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=(12, 74, 114, 34))
    for step in range(5):
        r_warm = int(radius * (0.64 - step * 0.10))
        gdraw.ellipse([cx - r_warm, cy - r_warm, cx + r_warm, cy + r_warm],
                      fill=(255, 168, 46, 22 + step * 14))

    # 外圈朱紅靈氣光環（Ghostwire / Katana ZERO 紅月逆光張力）。
    _ring(gdraw, cx, cy, radius + 4, (236, 48, 56, 128), 4)
    _ring(draw, cx, cy, radius + 3, (232, 56, 66, 175), 1)
    _ring(gdraw, cx, cy, radius, (0, 216, 244, 118), 3)
    _ring(draw, cx, cy, radius, (0, 214, 240, 215), 2)
    _ring(draw, cx, cy, radius - 3, (96, 246, 255, 150), 1)
    _ring(draw, cx, cy, int(radius * 0.80), (0, 224, 246, 170), 1)
    _ring(draw, cx, cy, int(radius * 0.62), (242, 164, 62, 135), 1)
    _ring(gdraw, cx, cy, int(radius * 0.44), (255, 184, 62, 165), 4)
    _ring(draw, cx, cy, int(radius * 0.44), (255, 214, 96, 225), 1)
    _ring(draw, cx, cy, int(radius * 0.40), (0, 240, 255, 180), 1)

    # 八卦爻線：乾／坤交替，爻為切線方向的短條。
    for index in range(8):
        angle = index * (3.14159265 / 4.0) - 3.14159265 / 2.0
        base_cos, base_sin = math.cos(angle), math.sin(angle)
        tan_cos, tan_sin = -base_sin, base_cos
        for bar in range(3):
            # 半徑往內收（0.72~0.82 圈），八方位爻線才不會被畫面頂端裁掉。
            radial = radius * 0.72 + bar * 4
            bx = cx + base_cos * radial
            by = cy + base_sin * radial
            half = 8
            x0 = int(round(bx - tan_cos * half))
            y0 = int(round(by - tan_sin * half))
            x1 = int(round(bx + tan_cos * half))
            y1 = int(round(by + tan_sin * half))
            solid = (index + bar) % 2 == 0
            bar_color = (255, 224, 120, 215) if bar == 0 else (0, 242, 255, 215)
            if solid:
                draw.line([x0, y0, x1, y1], fill=bar_color, width=1)
            else:
                # 陰爻：沿「切線方向」對稱留 3px 缺口，兩個線段才與爻的走向共線，
                # 不會因為中點只減固定值而在斜向方位歪掉。
                gap = 3.0
                half_len = math.hypot(x1 - x0, y1 - y0)
                if half_len < 0.5:
                    continue
                ux = (x1 - x0) / half_len
                uy = (y1 - y0) / half_len
                mid_x = (x0 + x1) * 0.5
                mid_y = (y0 + y1) * 0.5
                draw.line([x0, y0,
                           int(round(mid_x - ux * gap)), int(round(mid_y - uy * gap))],
                          fill=bar_color, width=1)
                draw.line([int(round(mid_x + ux * gap)), int(round(mid_y + uy * gap)),
                           x1, y1], fill=bar_color, width=1)

    # 光輪內圈的細微圓周刻度 ＋ 八角刻度環：主刻度改用金琥珀點亮。
    tick_radius = int(radius * 0.89)
    for tick in range(48):
        angle = tick * (3.14159265 / 24.0)
        cos_a, sin_a = math.cos(angle), math.sin(angle)
        major = (tick % 6) == 0
        inner = tick_radius - (4 if major else 2)
        outer = tick_radius + (1 if major else 0)
        tick_color = (255, 212, 92, 190) if major else (0, 198, 226, 110)
        draw.line([int(round(cx + cos_a * inner)), int(round(cy + sin_a * inner)),
                   int(round(cx + cos_a * outer)), int(round(cy + sin_a * outer))],
                  fill=tick_color, width=1)
    octagon = []
    for corner in range(8):
        angle = corner * (3.14159265 / 4.0) + 3.14159265 / 8.0
        octagon.append((int(round(cx + math.cos(angle) * radius * 0.52)),
                        int(round(cy + math.sin(angle) * radius * 0.52))))
    draw.line(octagon + [octagon[0]], fill=(255, 198, 86, 138), width=1)

    # 暖金琥珀六角核心（外金內熾白，帶朱紅微邊，為道觀飛簷提供強背光）。
    core_outer = []
    core_inner = []
    for index in range(6):
        angle = index * (3.14159265 / 3.0)
        core_outer.append((int(cx + math.cos(angle) * 20), int(cy + math.sin(angle) * 20)))
        core_inner.append((int(cx + math.cos(angle) * 14), int(cy + math.sin(angle) * 14)))
    poly(gdraw, core_outer, (255, 152, 42, 220))
    poly(draw, core_outer, (255, 192, 68, 225))
    poly(draw, core_inner, (255, 232, 146, 240))
    draw.line(core_outer + [core_outer[0]], fill=(255, 246, 196, 245), width=1)
    box(draw, cx - 4, cy - 4, cx + 4, cy + 4, (226, 74, 48, 235))
    box(draw, cx - 2, cy - 2, cx + 2, cy + 2, (255, 248, 214, 255))

    combined = Image.alpha_composite(body, _glow(glow, 8.0, 0.92))
    return Image.alpha_composite(combined, _glow(body, 3.0, 0.62))


def _edge_y(points, x):
    """在「x 單調遞增」的折線上求 x 對應的 y（用來把瓦壟／瓦層切齊屋緣）。"""
    if x <= points[0][0]:
        return float(points[0][1])
    for index in range(len(points) - 1):
        x0, y0 = points[index]
        x1, y1 = points[index + 1]
        if x0 <= x <= x1 and x1 > x0:
            return y0 + (y1 - y0) * float(x - x0) / float(x1 - x0)
    return float(points[-1][1])


def _paint_roof(draw, top_edge, bottom_edge, fill, rib_color, course_color,
                ridge_color=(70, 78, 120, 140), eave_color=(190, 204, 250, 215)):
    """畫一片中式屋面：上緣折線 ＋ 下緣折線閉合，瓦壟直立、瓦層橫向，兩者都切齊屋緣。"""
    outline = list(top_edge) + list(reversed(bottom_edge))
    poly(draw, outline, fill)
    x_start = int(top_edge[0][0])
    x_end = int(top_edge[-1][0])

    # 直立瓦壟：逐列求上下緣，短於 3px 處（翼角尖端）自動跳過。
    for tile_x in range(x_start + 2, x_end - 1, 5):
        top_y = _edge_y(top_edge, tile_x)
        bottom_y = _edge_y(bottom_edge, tile_x)
        if bottom_y - top_y >= 3.0:
            draw.line([tile_x, int(top_y) + 1, tile_x, int(bottom_y) - 1], fill=rib_color, width=1)

    # 橫向瓦層：逐列求出該列真正存在的 x 區間，避免瓦層溢出屋面。
    y_top = int(min(y for _, y in top_edge))
    y_bottom = int(max(y for _, y in bottom_edge))
    for row in range(y_top + 3, y_bottom - 1, 4):
        first = -1
        last = -1
        for scan_x in range(x_start + 2, x_end - 1):
            if _edge_y(top_edge, scan_x) <= row <= _edge_y(bottom_edge, scan_x):
                if first < 0:
                    first = scan_x
                last = scan_x
        if first >= 0 and last - first >= 3:
            draw.line([first, row, last, row], fill=course_color, width=1)

    # 屋脊線與出簷受光邊（逆光下上脊承接八卦金光、簷口承接電青與燈火）。
    draw.line([(int(x), int(y)) for x, y in top_edge], fill=ridge_color, width=1)
    draw.line([(int(x), int(y)) for x, y in bottom_edge], fill=eave_color, width=1)


def _rot(point_x, point_y, center_x, center_y, angle):
    """繞中心旋轉一個點（螢幕座標，y 向下；正角度為順時針）。"""
    dx = point_x - center_x
    dy = point_y - center_y
    cos_a = math.cos(angle)
    sin_a = math.sin(angle)
    return (int(round(center_x + dx * cos_a - dy * sin_a)),
            int(round(center_y + dx * sin_a + dy * cos_a)))


def _hang_talisman(draw, gdraw, center_x, center_y, angle, length):
    """一張被風掀起、斜掛的金朱電子符咒（黃符 ＋ 朱砂符文 ＋ 柔光）。"""
    half = 2
    corners = [(-half, 0), (half, 0), (half, length), (-half, length)]
    points = [_rot(center_x + dx, center_y + dy, center_x, center_y, angle) for dx, dy in corners]
    poly(draw, points, (255, 224, 58, 255))
    poly(gdraw, points, (255, 178, 48, 138))
    draw.line([_rot(center_x - half, center_y, center_x, center_y, angle),
               _rot(center_x + half, center_y, center_x, center_y, angle)],
              fill=(255, 250, 198, 255), width=1)
    for notch in range(2, int(length) - 1, 3):
        draw.line([_rot(center_x - half + 1, center_y + notch, center_x, center_y, angle),
                   _rot(center_x + half, center_y + notch, center_x, center_y, angle)],
                  fill=(206, 36, 40, 255), width=1)


def _floating_talisman(draw, gdraw, cx, cy, angle, length=9, half=2):
    """半空中緩緩漂浮的發光金朱符紙（暖金紙面 ＋ 朱砂敕令印 ＋ 柔和光暈）。"""
    hy = length * 0.5
    corners = [(-half, -hy), (half, -hy), (half, hy), (-half, hy)]
    points = [_rot(cx + dx, cy + dy, cx, cy, angle) for dx, dy in corners]
    # 外層暖朱光暈 ＋ 內層亮金核心。
    glow_pts = [_rot(cx + dx * 1.6, cy + dy * 1.35, cx, cy, angle) for dx, dy in corners]
    poly(gdraw, glow_pts, (255, 118, 44, 130))
    poly(gdraw, points, (255, 222, 92, 185))
    poly(draw, points, (255, 224, 68, 255))
    # 頂邊反光與朱砂符紋。
    draw.line([_rot(cx - half, cy - hy, cx, cy, angle),
               _rot(cx + half, cy - hy, cx, cy, angle)],
              fill=(255, 252, 212, 255), width=1)
    for dy in (-hy + 2.5, 0.0, hy - 2.5):
        draw.line([_rot(cx - half + 0.8, cy + dy, cx, cy, angle),
                   _rot(cx + half - 0.8, cy + dy, cx, cy, angle)],
                  fill=(218, 34, 42, 255), width=1)
    # 中心垂直一筆朱砂咒線。
    draw.line([_rot(cx, cy - hy + 2.0, cx, cy, angle),
               _rot(cx, cy + hy - 2.0, cx, cy, angle)],
              fill=(228, 44, 48, 220), width=1)


def title_gate():
    """道觀牌樓：飛簷、斗拱、匾額、朱漆立柱與暖琥珀神龕燈籠（戲劇性金／朱／青三色受光）。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    glow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)

    stone_dark = (14, 11, 25, 255)
    stone = (26, 30, 50, 255)
    stone_mid = (34, 38, 64, 255)
    stone_light = (52, 58, 96, 255)
    rim = (138, 166, 226, 155)
    cyan_edge = (0, 216, 244, 185)
    amber_rim = (255, 178, 72, 185)
    vermilion_inlay = (224, 44, 58, 230)

    # 門洞內的雙色逆光霧：底層暖朱琥珀 ＋ 中層電青，強力托出道士剪影。
    for step in range(7):
        radius = 114 - step * 14
        gdraw.ellipse([300 - radius, 194 - int(radius * 0.62), 300 + radius, 194 + int(radius * 0.62)],
                      fill=(128, 36, 70, 22))
    for step in range(5):
        radius = 74 - step * 12
        gdraw.ellipse([300 - radius, 196 - int(radius * 0.56), 300 + radius, 196 + int(radius * 0.56)],
                      fill=(0, 154, 198, 22 + step * 5))
    for step in range(4):
        radius = 48 - step * 10
        gdraw.ellipse([300 - radius, 194 - int(radius * 0.52), 300 + radius, 194 + int(radius * 0.52)],
                      fill=(255, 172, 62, 16 + step * 5))

    # 立柱（含柱礎、朱漆霓虹符紋鑲嵌、內側暖琥珀反光與外側電青輪廓光）。
    for px0, flip in ((204, False), (410, True)):
        box(draw, px0, 170, px0 + 25, 212, stone)
        # 柱體暗朱漆直條陰影，打破純冷灰的單調感。
        box(draw, px0 + 4, 173, px0 + 21, 207, (38, 20, 38, 255))
        for rx in range(px0 + 3, px0 + 25, 7):
            box(draw, rx, 172, rx, 211, stone_dark)
        # 立柱中央發光朱紅符紋電路帶（Ghostwire 賽博神道風格）。
        stripe_x = px0 + (12 if not flip else 13)
        box(draw, stripe_x, 175, stripe_x + 1, 205, vermilion_inlay)
        box(gdraw, stripe_x - 1, 175, stripe_x + 2, 205, (255, 62, 66, 120))
        for ry in range(178, 204, 6):
            box(draw, stripe_x, ry, stripe_x + 1, ry, (255, 206, 118, 235))
        # 內側受燈籠暖琥珀光、外側受霓虹電青光。
        if flip:
            # 右柱：左側為門洞內側（暖金反光），右側為外側（電青輪廓）。
            box(draw, px0, 170, px0 + 1, 212, amber_rim)
            box(draw, px0 + 25, 170, px0 + 25, 212, cyan_edge)
            box(gdraw, px0 - 1, 173, px0 + 3, 210, (255, 152, 54, 86))
        else:
            # 左柱：右側為門洞內側（暖金反光），左側為外側（柔和冷青，不污染左側選單區）。
            box(draw, px0, 170, px0, 212, rim)
            box(draw, px0 + 24, 170, px0 + 25, 212, amber_rim)
            box(gdraw, px0 + 22, 173, px0 + 26, 210, (255, 152, 54, 86))
        box(draw, px0 + 1, 170, px0 + 24, 172, stone_light)
        box(draw, px0 - 5, 208, px0 + 30, 215, stone_mid)
        box(draw, px0 - 5, 208, px0 + 30, 208, (255, 186, 94, 150) if flip else rim)

    # 額枋與斗拱（底部鑲一道暗朱橫梁，承接燈火反光）。
    box(draw, 196, 148, 444, 172, stone_mid)
    box(draw, 198, 152, 442, 161, (48, 22, 40, 255))
    box(draw, 196, 148, 444, 149, (110, 114, 164, 255))
    box(draw, 196, 171, 444, 172, stone_dark)
    for bx in range(202, 440, 13):
        box(draw, bx, 162, bx + 7, 170, stone_dark)
        box(draw, bx, 162, bx + 7, 162, (112, 66, 78, 255))

    # ------------------------------------------------------------------
    # 重簷歇山頂：上簷承接八卦暖金月光逆光，下簷承接電青與暖燈雙色反光。
    # ------------------------------------------------------------------
    upper_top = [(236, 98), (246, 88), (264, 81), (280, 78), (320, 78),
                 (336, 81), (354, 88), (364, 98)]
    upper_bottom = [(236, 98), (244, 104), (300, 106), (356, 104), (364, 98)]
    lower_top = [(178, 128), (194, 122), (220, 116), (260, 113), (300, 112),
                 (340, 113), (380, 116), (406, 122), (422, 128)]
    lower_bottom = [(178, 128), (190, 144), (300, 147), (410, 144), (422, 128)]

    _paint_roof(draw, lower_top, lower_bottom, stone, (21, 25, 45, 190), (24, 28, 50, 120),
                ridge_color=(168, 134, 96, 170), eave_color=(160, 224, 255, 225))
    _paint_roof(draw, upper_top, upper_bottom, stone_mid, (20, 24, 44, 190), (26, 30, 54, 120),
                ridge_color=(255, 206, 104, 235), eave_color=(255, 224, 146, 220))
    # 上屋脊暖金逆光柔暈：讓歇山頂從八卦光輪前銳利浮出。
    draw.line([(int(x), int(y)) for x, y in upper_top], fill=(255, 222, 126, 240), width=1)
    gdraw.line([(int(x), int(y)) for x, y in upper_top], fill=(255, 186, 70, 130), width=2)

    # 平座帶：兩層屋簷之間的暗色腰帶，重簷才讀得出「兩層」而不是一座圓丘。
    box(draw, 244, 104, 356, 112, (13, 11, 24, 255))
    box(draw, 244, 104, 356, 104, (238, 166, 86, 180))
    for bracket_x in range(250, 352, 9):
        box(draw, bracket_x, 106, bracket_x + 5, 111, stone_dark)
        box(draw, bracket_x, 106, bracket_x + 5, 106, (88, 58, 72, 255))

    # 翼角：兩端向上翻起的亮邊（上翼暖金、下翼冷青）。
    draw.line([178, 128, 190, 144], fill=(176, 224, 255, 230), width=2)
    draw.line([422, 128, 410, 144], fill=(176, 224, 255, 230), width=2)
    draw.line([178, 128, 175, 122], fill=(255, 212, 122, 195), width=2)
    draw.line([422, 128, 425, 122], fill=(255, 212, 122, 195), width=2)
    draw.line([236, 98, 233, 93], fill=(255, 224, 136, 225), width=2)
    draw.line([364, 98, 367, 93], fill=(255, 224, 136, 225), width=2)

    # 簷口暗帶（下簷與額枋之間的厚度）。
    box(draw, 196, 144, 444, 148, stone_dark)

    # 正脊與脊上寶珠（承接八卦核心金光）。
    box(draw, 292, 76, 308, 79, stone_light)
    box(draw, 292, 76, 308, 76, (255, 226, 136, 230))
    box(draw, 296, 70, 303, 77, stone)
    box(draw, 298, 66, 301, 71, stone_dark)
    box(draw, 299, 66, 300, 68, (255, 238, 168, 220))

    # 飛簷尖端：各掛一盞暖朱琥珀宮燈（左燈光暈收斂以免影響左側選單暗度），並附斜掛電子符咒。
    for tip_x, outward, glow_alpha in ((178, -1.0, 92), (422, 1.0, 146)):
        tip_y = 128
        box(draw, tip_x, tip_y, tip_x, tip_y + 12, (62, 54, 84, 255))
        body_top = tip_y + 12
        draw.ellipse([tip_x - 6, body_top, tip_x + 6, body_top + 16], fill=(104, 18, 26, 255))
        draw.ellipse([tip_x - 5, body_top + 1, tip_x + 5, body_top + 15], fill=(214, 46, 38, 255))
        draw.ellipse([tip_x - 3, body_top + 3, tip_x + 3, body_top + 13], fill=(255, 162, 52, 255))
        draw.ellipse([tip_x - 1, body_top + 5, tip_x + 1, body_top + 10], fill=(255, 242, 186, 255))
        box(draw, tip_x - 3, body_top, tip_x + 3, body_top + 1, (48, 24, 34, 255))
        box(draw, tip_x - 3, body_top + 15, tip_x + 3, body_top + 16, (48, 24, 34, 255))
        box(draw, tip_x - 1, body_top + 17, tip_x + 1, body_top + 20, (255, 178, 56, 235))
        box(gdraw, tip_x - 8, body_top - 2, tip_x + 8, body_top + 19, (255, 114, 44, glow_alpha))

        _hang_talisman(draw, gdraw, tip_x + 4 * outward, tip_y + 3, -0.34 * outward, 11)
        _hang_talisman(draw, gdraw, tip_x + 9 * outward, tip_y + 7, -0.60 * outward, 8)

    # 門洞左右內角：懸掛一對小暖琥珀宮燈，直接將暖金光打在立柱與濕滑石階上。
    for inner_lx in (235, 405):
        ltop = 173
        box(draw, inner_lx, ltop, inner_lx, ltop + 5, (64, 48, 66, 255))
        draw.ellipse([inner_lx - 4, ltop + 5, inner_lx + 4, ltop + 15], fill=(138, 22, 30, 255))
        draw.ellipse([inner_lx - 3, ltop + 6, inner_lx + 3, ltop + 14], fill=(242, 82, 42, 255))
        draw.ellipse([inner_lx - 1, ltop + 8, inner_lx + 1, ltop + 12], fill=(255, 232, 146, 255))
        box(draw, inner_lx, ltop + 16, inner_lx, ltop + 18, (255, 180, 62, 220))
        box(gdraw, inner_lx - 7, ltop + 3, inner_lx + 7, ltop + 18, (255, 134, 46, 138))

    # 匾額：嵌在額枋正面（金框 ＋ 發光金朱篆字）。
    box(draw, 256, 150, 344, 170, (22, 12, 28, 255))
    box(draw, 256, 150, 344, 151, (236, 186, 68, 255))
    box(draw, 256, 169, 344, 170, (236, 186, 68, 255))
    box(draw, 256, 150, 257, 170, (236, 186, 68, 255))
    box(draw, 343, 150, 344, 170, (236, 186, 68, 255))
    box(draw, 259, 153, 341, 153, (255, 224, 114, 130))
    for glyph_x in (268, 288, 308):
        box(draw, glyph_x, 156, glyph_x + 12, 158, (255, 230, 68, 240))
        box(draw, glyph_x, 161, glyph_x + 12, 163, (255, 206, 56, 240))
        box(draw, glyph_x + 5, 156, glyph_x + 6, 166, (255, 242, 148, 245))
    box(gdraw, 256, 150, 344, 170, (255, 174, 44, 96))

    return Image.alpha_composite(Image.alpha_composite(image, _glow(glow, 8.0, 0.92)),
                                 _glow(glow, 2.2, 0.78))


def title_lanterns_and_talismans(rng):
    """額枋垂掛符咒 ＋ 牌樓周圍緩緩漂浮的發光金朱紙符。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    glow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)

    # 電子符咒：沿額枋下緣不等長垂掛（亮金符紙 ＋ 朱砂符紋）。
    for index, talisman_x in enumerate(range(214, 442, 26)):
        length = rng.choice([8, 10, 12, 14, 11])
        top = 173
        box(draw, talisman_x - 2, top, talisman_x + 2, top + length, (255, 226, 48, 255))
        box(draw, talisman_x - 2, top, talisman_x + 2, top + 1, (255, 252, 200, 255))
        box(draw, talisman_x - 2, top + length - 2, talisman_x + 2, top + length, (224, 150, 24, 255))
        for notch in range(3, length - 2, 4):
            box(draw, talisman_x - 1, top + notch, talisman_x + 1, top + notch, (206, 36, 42, 255))
        box(gdraw, talisman_x - 3, top, talisman_x + 3, top + length, (255, 196, 54, 160))

    # 牌樓下與道士周圍半空漂浮的 4 張發光金朱符咒（帶柔和暖光暈）。
    floating_specs = (
        (248, 188, -0.28, 9, 2),
        (271, 214, 0.24, 8, 2),
        (335, 195, 0.30, 9, 2),
        (360, 216, -0.22, 8, 2),
    )
    for fx, fy, angle, length, half in floating_specs:
        _floating_talisman(draw, gdraw, fx, fy, angle, length=length, half=half)

    return Image.alpha_composite(image, _glow(glow, 5.2, 1.0))


def _title_stone_guardian(draw, gdraw, ax, ay, flip):
    """賽博石獅／石燈籠複合體：方座＋石獅剪影＋青色靈珠燈＋暖琥珀反光邊。
    ax 為座的中心線，flip 控制獅頭與燈罩朝內側的鏡像。"""
    inner = -1 if not flip else 1
    base = (30, 34, 58, 255)
    dark = (15, 14, 28, 255)
    mid = (42, 46, 78, 255)
    rim = (132, 160, 224, 175)
    warm_rim = (255, 174, 78, 165)

    # 三層石座（逐層收窄，撐出重量）。
    box(draw, ax - 11, ay + 4, ax + 11, ay + 11, dark)
    box(draw, ax - 9, ay + 1, ax + 9, ay + 4, base)
    box(draw, ax - 8, ay - 2, ax + 8, ay + 1, mid)
    box(draw, ax - 9, ay + 1, ax + 9, ay + 1, warm_rim if flip else rim)
    box(draw, ax - 9, ay + 11, ax + 9, ay + 11, (54, 46, 82, 255))

    # 石獅：坐姿剪影（頭、鬃、前腿）。
    box(draw, ax - 5, ay - 10, ax + 5, ay - 2, base)
    box(draw, ax - 4, ay - 14, ax + 4, ay - 9, base)          # 頭
    box(draw, ax + inner * 4, ay - 13, ax + inner * 6, ay - 9, dark)  # 頭側鬃毛
    box(draw, ax - 6, ay - 12, ax + 6, ay - 11, (40, 44, 76, 255))
    box(draw, ax - 2, ay - 6, ax + 2, ay - 1, dark)           # 前腿陰影
    box(draw, ax - 5, ay - 14, ax + 5, ay - 14, warm_rim if flip else rim)

    # 獅口含的青色靈珠（微弱光點）。
    box(draw, ax + inner * 2, ay - 11, ax + inner * 3, ay - 10, (156, 246, 255, 255))
    box(gdraw, ax - 4, ay - 13, ax + 4, ay - 9, (0, 206, 236, 112))

    # 獅背上的小燈籠：青焰 ＋ 托架（與飛簷暖琥珀宮燈形成冷暖對比）。
    lamp_x = ax - inner * 6
    box(draw, lamp_x, ay - 20, lamp_x, ay - 15, (48, 54, 88, 255))
    draw.ellipse([lamp_x - 4, ay - 28, lamp_x + 4, ay - 18], fill=(0, 44, 58, 255))
    draw.ellipse([lamp_x - 3, ay - 27, lamp_x + 3, ay - 19], fill=(0, 174, 210, 255))
    draw.ellipse([lamp_x - 1, ay - 25, lamp_x + 1, ay - 21], fill=(176, 250, 255, 255))
    box(draw, lamp_x - 4, ay - 30, lamp_x + 4, ay - 29, (74, 80, 122, 255))
    box(gdraw, lamp_x - 6, ay - 29, lamp_x + 6, ay - 17, (0, 212, 244, 118))


def title_steps():
    """雨濕石階：左側沉暗，右側映出暖琥珀宮燈、朱紅霓虹招牌與八卦電青的濕地倒影。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    bands = [212, 219, 227, 236, 246, 257, 269, 270]
    for index in range(len(bands) - 1):
        top = bands[index]
        bottom = bands[index + 1] - 1
        tone = _lerp((20, 17, 33), (10, 9, 19), float(index) / float(len(bands) - 2))
        box(draw, 0, top, TITLE_W - 1, bottom, tone + (255,))
        box(draw, 0, top, 196, top, (28, 25, 48, 255))
        box(draw, 197, top, TITLE_W - 1, top, (48, 42, 76, 255))
        box(draw, 210, top, 412, top, (70, 62, 108, 255))
        box(draw, 252, top, 352, top, (96, 86, 144, 255))
    box(draw, 0, 212, 196, 212, (34, 30, 56, 255))
    box(draw, 197, 212, TITLE_W - 1, 212, (64, 58, 104, 255))

    # 門下石階的雙色濕面光池：中央暖金琥珀 ＋ 外擴電青，以及左右燈籠／霓虹落地反射。
    pool = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    pdraw = ImageDraw.Draw(pool)
    for row in range(212, 270):
        depth = float(row - 212) / 58.0
        half_cyan = int(56 + depth * 64)
        alpha_cyan = int(58 * (1.0 - depth * 0.58))
        pdraw.rectangle([300 - half_cyan, row, 300 + half_cyan, row], fill=(32, 134, 188, alpha_cyan))
        half_warm = int(32 + depth * 28)
        alpha_warm = int(54 * (1.0 - depth * 0.62))
        pdraw.rectangle([300 - half_warm, row, 300 + half_warm, row], fill=(246, 154, 52, alpha_warm))
        # 兩側宮燈在石階上拖出的暖琥珀光池（門內角 x=235 / 405）。
        for lx, span in ((235, 16), (405, 18), (424, 14)):
            w_span = int(span + depth * 12)
            a_lamp = int(46 * (1.0 - depth * 0.65))
            if a_lamp > 0:
                pdraw.rectangle([lx - w_span, row, lx + w_span, row], fill=(255, 118, 42, a_lamp))
        # 右半部朱紅霓虹招牌映在濕石階上的長條赤紅倒影。
        for rx, rspan in ((354, 10), (442, 18), (466, 10)):
            a_red = int(42 * (1.0 - depth * 0.55))
            if a_red > 0:
                pdraw.rectangle([rx - rspan, row, rx + rspan, row], fill=(232, 34, 62, a_red))
    image = Image.alpha_composite(image, _glow(pool, 6.0, 1.0))

    # 雨濕石階表層：銳利的橫向水光條紋（暖琥珀、朱紅、電青交織）。
    sheen = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(sheen)
    for index in range(len(bands) - 1):
        top = bands[index] + 1
        mid_y = min(TITLE_H - 1, bands[index] + 3)
        if top >= TITLE_H:
            continue
        depth = float(index) / float(len(bands) - 2)
        half = int(50 - depth * 18)
        alpha = int(86 * (1.0 - depth * 0.45))
        sdraw.line([300 - half, top, 300 + half, top], fill=(104, 212, 248, alpha))
        sdraw.line([300 - half // 2, mid_y, 300 + half // 2, mid_y],
                   fill=(255, 198, 92, int(alpha * 0.78)))
        # 暖琥珀宮燈在每一階邊緣落下的水平反光條。
        for lx in (235, 405, 422):
            lag = int(lx + (lx - 300) * depth * 0.08)
            sdraw.line([lag - 7, top, lag + 7, top], fill=(255, 174, 66, int(alpha * 0.92)))
            sdraw.line([lag - 4, mid_y, lag + 4, mid_y], fill=(255, 106, 46, int(alpha * 0.65)))
        # 右側朱紅霓虹在濕石階上的像素碎波反射。
        for rx in (266, 352, 438, 462):
            lag = int(rx + (rx - 300) * depth * 0.06)
            sdraw.line([lag - 6, top, lag + 6, top], fill=(248, 52, 74, int(alpha * 0.80)))
            sdraw.line([lag - 3, mid_y, lag + 3, mid_y], fill=(255, 118, 128, int(alpha * 0.50)))
        # 兩側石獅青燈倒影（右側明亮，左側收斂以免入侵選單區）。
        for lx, gain in ((194, 0.35), (432, 0.85)):
            lag = int(lx + (lx - 300) * depth * 0.10)
            sdraw.line([lag - 4, top, lag + 4, top], fill=(0, 224, 255, int(alpha * gain)))
    image = Image.alpha_composite(image, _glow(sheen, 1.5, 1.0))

    # 立柱外側的對稱賽博石獅／石燈籠（接地穩定感）。
    guards = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw2 = ImageDraw.Draw(guards)
    gglow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gglow_draw = ImageDraw.Draw(gglow)
    _title_stone_guardian(gdraw2, gglow_draw, 188, 208, False)
    _title_stone_guardian(gdraw2, gglow_draw, 432, 208, True)
    image = Image.alpha_composite(image, guards)
    image = Image.alpha_composite(image, _glow(gglow, 4.0, 1.0))
    return image


def title_taoist():
    """前景主角：斗笠 ＋ 飄逸深色道袍 ＋ 背劍 ＋ 浮空金朱符咒（強烈的暖金與電青雙色輪廓光）。"""
    image = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    glow = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)

    body = (7, 6, 14, 255)
    robe_dark = (10, 18, 28, 255)
    cyan_rim = (76, 238, 255, 245)
    cyan_soft = (0, 178, 218, 170)
    gold_rim = (255, 224, 114, 245)
    gold_warm = (255, 178, 64, 210)

    # 主角背後的微妙暖金／電青邊緣背光，確保在 1080p 下剪影立體且銳利。
    gdraw.ellipse([282, 186, 318, 210], fill=(255, 198, 78, 78))
    gdraw.ellipse([280, 208, 322, 246], fill=(0, 198, 236, 56))

    # 道袍（下襬外張、左暖金受光＋右電青輪廓）。
    robe = [(286, 212), (314, 212), (322, 246), (278, 246)]
    poly(draw, robe, robe_dark)
    draw.line([286, 212, 278, 246], fill=gold_warm, width=1)
    draw.line([287, 213, 280, 245], fill=(120, 74, 38, 140), width=1)
    draw.line([314, 212, 322, 246], fill=cyan_rim, width=1)
    draw.line([313, 213, 320, 245], fill=cyan_soft, width=1)
    draw.line([278, 246, 322, 246], fill=(44, 134, 168, 225), width=1)
    gdraw.line([314, 212, 322, 246], fill=(0, 226, 255, 130), width=2)
    gdraw.line([286, 212, 278, 246], fill=(255, 180, 62, 105), width=2)

    # 下襬被風掀起的褶皺：深折線 ＋ 鮮明受光細邊。
    draw.line([293, 244, 296, 236, 294, 226], fill=(5, 10, 18, 235), width=1)
    draw.line([307, 244, 305, 236, 307, 227], fill=(5, 10, 18, 235), width=1)
    draw.line([284, 243, 289, 239], fill=(255, 184, 78, 175), width=1)
    draw.line([316, 243, 311, 239], fill=(72, 232, 255, 195), width=1)

    # 肩與頸（左暖金、右電青不對稱硬光）。
    poly(draw, [(285, 212), (315, 212), (312, 204), (288, 204)], body)
    box(draw, 293, 198, 307, 205, body)
    draw.line([285, 212, 288, 205], fill=gold_rim, width=1)
    draw.line([315, 212, 312, 205], fill=cyan_rim, width=1)

    # 斗笠（上尖下寬的經典錐形，承接上方八卦暖金逆光與右側電青霓虹光）。
    hat = [(282, 203), (318, 203), (308, 194), (292, 194)]
    poly(draw, hat, (16, 13, 26, 255))
    poly(draw, [(292, 194), (308, 194), (300, 186)], (24, 19, 36, 255))
    # 寬簷：暖金受光下緣 ＋ 簷下暗影 ＋ 笠坡左右雙色銳利輪廓光。
    draw.line([282, 203, 318, 203], fill=(255, 242, 166, 245), width=1)
    draw.line([283, 204, 317, 204], fill=(162, 112, 46, 185), width=1)
    draw.line([282, 203, 292, 194], fill=gold_rim, width=1)
    draw.line([292, 194, 300, 186], fill=(255, 246, 188, 255), width=1)
    draw.line([300, 186, 308, 194], fill=(255, 224, 126, 240), width=1)
    draw.line([318, 203, 308, 194], fill=cyan_rim, width=1)
    draw.line([285, 201, 294, 195], fill=(255, 216, 120, 120), width=1)
    draw.line([315, 201, 306, 195], fill=(96, 240, 255, 135), width=1)
    box(draw, 298, 189, 302, 192, (42, 32, 54, 255))       # 笠頂小結
    box(draw, 299, 186, 301, 187, (255, 250, 208, 255))    # 笠尖金光點
    gdraw.line([282, 203, 300, 186], fill=(255, 204, 82, 135), width=2)
    gdraw.line([300, 186, 318, 203], fill=(72, 232, 255, 125), width=2)

    # 背上的電磁桃木長劍：暗鞘 ＋ 金色護手柄頭 ＋ 電青能量導槽。
    draw.line([289, 209, 319, 236], fill=(48, 40, 74, 255), width=2)
    draw.line([290, 210, 318, 235], fill=(20, 18, 36, 255), width=1)
    draw.line([291, 210, 317, 234], fill=(72, 236, 255, 210), width=1)
    box(draw, 287, 206, 293, 212, (238, 186, 66, 255))     # 暖金護手
    box(draw, 288, 205, 291, 207, (255, 246, 196, 255))    # 劍柄高光
    box(gdraw, 286, 204, 293, 212, (255, 206, 86, 150))
    draw.line([316, 234, 321, 238], fill=(96, 246, 255, 245), width=1)  # 鞘尾強青光
    box(gdraw, 315, 233, 322, 239, (0, 224, 255, 165))

    # 腰間符囊與背部電子符咒（金紙 ＋ 朱砂咒文 ＋ 暖金光暈）。
    box(draw, 301, 222, 309, 224, (36, 26, 48, 255))
    box(draw, 297, 216, 302, 226, (255, 226, 48, 255))
    box(draw, 297, 216, 302, 217, (255, 252, 208, 255))
    box(draw, 298, 219, 301, 220, (214, 36, 40, 255))
    box(draw, 298, 222, 301, 223, (214, 36, 40, 255))
    box(gdraw, 295, 214, 304, 228, (255, 194, 54, 175))

    # 道士身側懸浮的隨行金朱符咒（呼應「電子符咒」主題，帶細微電青靈力絲）。
    draw.line([315, 219, 321, 216, 324, 213], fill=(72, 234, 255, 140), width=1)
    _floating_talisman(draw, gdraw, 325, 212, 0.22, length=8, half=2)

    # 被風吹起的兩道飄帶（腰後向左下飛揚，電青配暖金尾光）。
    for offset, length, alpha, r_color in (
            (0, 9, 225, (64, 228, 255)),
            (3, 7, 185, (255, 198, 86))):
        ribbon = [(300 + offset, 219), (292 + offset, 224 + length // 2),
                  (284 + offset, 227 + length)]
        draw.line(ribbon, fill=r_color + (alpha,), width=1)
        box(draw, 283 + offset, 226 + length, 285 + offset, 227 + length,
            r_color + (alpha // 2,))
        box(gdraw, 285 + offset, 221, 295 + offset, 229 + length // 2, r_color + (78,))

    # 腳下接觸陰影。
    draw.ellipse([280, 244, 320, 250], fill=(5, 4, 10, 180))
    return Image.alpha_composite(image, _glow(glow, 3.8, 1.0))


def title_vignette():
    """嚴格限定左側（x < 205）與最底緣（y > 235）壓暗：
    左側為標題與無框選單保留純淨黑曜石對比，右側道觀與道士則保持鮮明戲劇光影。"""
    overlay = Image.new("RGBA", (TITLE_W, TITLE_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    for x in range(TITLE_W):
        if x < 205:
            strength = (205.0 - float(x)) / 205.0
            alpha = int(172 * (strength ** 1.35))
            if alpha > 0:
                draw.line([x, 0, x, TITLE_H - 1], fill=(8, 6, 15, alpha))
    for y in range(TITLE_H):
        if y > 235:
            strength = (float(y) - 235.0) / 35.0
            alpha = int(68 * (strength ** 1.25))
            if alpha > 0:
                draw.line([0, y, TITLE_W - 1, y], fill=(8, 6, 15, alpha))
    return overlay


def build_title_background():
    """組裝 480 x 270 封面並輸出 assets/ui/title_bg.png（不透明）。"""
    rng = random.Random(TITLE_SEED)

    image = title_sky()
    image = Image.alpha_composite(image, title_stars(rng))
    image = Image.alpha_composite(image, title_far_skyline())
    image = Image.alpha_composite(image, title_bagua())
    # 遠近景之間的薄霧：壓在近景前面，遠景才退得開（左側已遮罩削弱）。
    image = Image.alpha_composite(image, title_depth_mist())
    image = Image.alpha_composite(image, title_near_skyline())
    image = Image.alpha_composite(image, title_gate())
    image = Image.alpha_composite(image, title_lanterns_and_talismans(rng))
    image = Image.alpha_composite(image, title_steps())
    image = Image.alpha_composite(image, title_taoist())
    image = Image.alpha_composite(image, title_vignette())

    flat = image.convert("RGB")
    os.makedirs(UI_DIR, exist_ok=True)
    path = os.path.join(UI_DIR, "title_bg.png")
    flat.save(path)
    print("  %-46s %dx%d" % ("ui/title_bg.png", flat.width, flat.height))
    return path


# ===========================================================================
# Phase 11.4：27 張分層法器部件（3 原型 × 3 槽位 × 3 外型變體，32x32 RGBA）
#   - 統一朝右、握把基準 (7,16)、透明背景
#   - grip 在握柄、frame 在刃／槍身／盤體、core 在能量核心；三層疊加即完整武器剪影
# ===========================================================================
ARTIFACT_METAL_LIGHT = (214, 230, 246, 255)
ARTIFACT_METAL = (150, 174, 204, 255)
ARTIFACT_METAL_DARK = (70, 84, 110, 255)
ARTIFACT_JOINT = (40, 52, 76, 255)
ARTIFACT_GOLD = (255, 212, 94, 255)
ARTIFACT_GOLD_DARK = (150, 110, 24, 255)
ARTIFACT_ENERGY = (140, 248, 255, 255)
ARTIFACT_ENERGY_DEEP = (16, 108, 140, 255)
ARTIFACT_RED = (255, 90, 110, 255)

ARTIFACT_ARCHETYPES = ("sword", "gun", "bagua")
ARTIFACT_SLOTS = ("core", "frame", "grip")


def _artifact_grip(variant):
    """符座（握把）：統一握持基準 (7,16)。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)

    # 握把骨幹
    box(draw, 4, 14, 12, 18, ARTIFACT_METAL_DARK)
    box(draw, 5, 14, 11, 15, ARTIFACT_METAL)
    box(draw, 5, 17, 11, 18, tone(ARTIFACT_METAL_DARK, 0.7))

    if variant == 0:
        # 纏繩握把 ＋ 圓形柄頭
        for x in (6, 8, 10):
            box(draw, x, 14, x, 18, ARTIFACT_GOLD_DARK)
        box(draw, 1, 13, 3, 19, ARTIFACT_METAL)
        box(draw, 2, 15, 2, 17, ARTIFACT_GOLD)
    elif variant == 1:
        # 環形柄頭 ＋ 指槽
        box(draw, 1, 12, 2, 20, ARTIFACT_METAL)
        box(draw, 0, 13, 0, 19, ARTIFACT_GOLD)
        box(draw, 3, 13, 3, 19, ARTIFACT_JOINT)
        for x in (6, 9):
            box(draw, x, 13, x, 19, ARTIFACT_JOINT)
    else:
        # 菱柄頭 ＋ 雙導能刻痕
        poly(draw, [(0, 16), (2, 12), (4, 16), (2, 20)], ARTIFACT_GOLD)
        box(draw, 6, 13, 6, 19, ARTIFACT_METAL_LIGHT)
        box(draw, 9, 13, 9, 19, ARTIFACT_METAL_LIGHT)

    # 與法身接合的插槽（金色箍）
    box(draw, 12, 13, 14, 19, ARTIFACT_JOINT)
    box(draw, 13, 15, 14, 17, ARTIFACT_ENERGY_DEEP)
    box(draw, 12, 13, 12, 19, ARTIFACT_GOLD_DARK)
    return add_outline(image)


def _artifact_frame(archetype, variant):
    """法身：劍刃／槍身／盤體。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)

    if archetype == "sword":
        # 護手
        box(draw, 12, 10, 14, 22, ARTIFACT_GOLD_DARK)
        box(draw, 12, 11, 13, 21, ARTIFACT_GOLD)
        if variant == 0:
            # 直刃雙面開鋒
            poly(draw, [(14, 13), (30, 15), (30, 17), (14, 19)], ARTIFACT_METAL)
            poly(draw, [(15, 14), (29, 16), (15, 16)], ARTIFACT_METAL_LIGHT)
            poly(draw, [(15, 18), (29, 16), (15, 17)], ARTIFACT_METAL_DARK)
        elif variant == 1:
            # 彎刀（月牙刀身）
            poly(draw, [(14, 13), (22, 10), (30, 13), (30, 16), (22, 18), (14, 19)],
                 ARTIFACT_METAL)
            poly(draw, [(15, 14), (22, 12), (29, 15)], ARTIFACT_METAL_LIGHT)
            poly(draw, [(16, 18), (23, 17), (29, 16)], ARTIFACT_METAL_DARK)
        else:
            # 闊刃 ＋ 符文缺口
            poly(draw, [(14, 12), (30, 13), (30, 19), (14, 20)], ARTIFACT_METAL)
            box(draw, 15, 13, 29, 14, ARTIFACT_METAL_LIGHT)
            box(draw, 15, 18, 29, 19, ARTIFACT_METAL_DARK)
            for x in (19, 23, 27):
                box(draw, x, 15, x, 17, ARTIFACT_ENERGY_DEEP)
                px(draw, x, 16, ARTIFACT_GOLD)

    elif archetype == "gun":
        # 機匣
        box(draw, 11, 12, 15, 20, ARTIFACT_METAL_DARK)
        box(draw, 12, 13, 15, 14, ARTIFACT_METAL)
        if variant == 0:
            # 單管 ＋ 制退器
            box(draw, 15, 14, 27, 17, ARTIFACT_METAL)
            box(draw, 16, 15, 26, 15, ARTIFACT_METAL_LIGHT)
            box(draw, 27, 12, 30, 19, ARTIFACT_METAL_DARK)
            box(draw, 28, 14, 29, 17, ARTIFACT_ENERGY_DEEP)
            box(draw, 18, 10, 19, 12, ARTIFACT_GOLD)
        elif variant == 1:
            # 雙管 ＋ 供彈槽
            for y in (13, 18):
                box(draw, 15, y, 27, y + 1, ARTIFACT_METAL)
                box(draw, 16, y, 26, y, ARTIFACT_METAL_LIGHT)
            box(draw, 27, 12, 29, 20, ARTIFACT_METAL_DARK)
            box(draw, 28, 14, 28, 18, ARTIFACT_ENERGY)
            box(draw, 20, 15, 24, 17, ARTIFACT_JOINT)
        else:
            # 重機匣 ＋ 瞄準鏡
            box(draw, 14, 11, 24, 20, ARTIFACT_METAL)
            box(draw, 15, 12, 23, 13, ARTIFACT_METAL_LIGHT)
            box(draw, 24, 14, 29, 17, ARTIFACT_METAL_DARK)
            box(draw, 19, 8, 25, 11, ARTIFACT_METAL_DARK)
            box(draw, 20, 9, 24, 9, ARTIFACT_ENERGY_DEEP)
            for x in (16, 18, 20, 22):
                box(draw, x, 17, x, 18, ARTIFACT_ENERGY_DEEP)

    else:  # bagua
        cx, cy = 19, 16
        if variant == 0:
            # 單環法盤
            octagon_ring(draw, cx, cy, 9, ARTIFACT_METAL)
            octagon_ring(draw, cx, cy, 6, ARTIFACT_METAL_DARK)
            for angle in range(0, 360, 90):
                rad = math.radians(angle)
                px(draw, cx + math.cos(rad) * 8, cy + math.sin(rad) * 8, ARTIFACT_GOLD)
        elif variant == 1:
            # 雙環 ＋ 四輻（旋轉盤）
            octagon_ring(draw, cx, cy, 10, ARTIFACT_METAL)
            octagon_ring(draw, cx, cy, 7, ARTIFACT_METAL_LIGHT)
            octagon_ring(draw, cx, cy, 4, ARTIFACT_METAL_DARK)
            for angle in (0, 90, 180, 270):
                rad = math.radians(angle)
                draw.line([cx, cy, cx + math.cos(rad) * 9.5, cy + math.sin(rad) * 9.5],
                          fill=ARTIFACT_GOLD_DARK, width=1)
        else:
            # 六角盤體 ＋ 八方位刻度
            poly(draw, [(cx, cy - 10), (cx + 9, cy - 5), (cx + 9, cy + 5),
                        (cx, cy + 10), (cx - 9, cy + 5), (cx - 9, cy - 5)],
                 ARTIFACT_METAL)
            poly(draw, [(cx, cy - 7), (cx + 6, cy - 3), (cx + 6, cy + 3),
                        (cx, cy + 7), (cx - 6, cy + 3), (cx - 6, cy - 3)],
                 ARTIFACT_METAL_DARK)
            for index in range(8):
                rad = math.radians(index * 45 + 22.5)
                px(draw, cx + math.cos(rad) * 8.5, cy + math.sin(rad) * 8.5, ARTIFACT_ENERGY)
    return add_outline(image)


def _artifact_core(archetype, variant):
    """陣核：法器能量核心／符陣節點。"""
    image = new_frame(32)
    draw = ImageDraw.Draw(image)
    if archetype == "sword":
        cx, cy = 13, 16
    elif archetype == "gun":
        cx, cy = 16, 16
    else:
        cx, cy = 19, 16

    if variant == 0:
        # 菱形寶石
        poly(draw, [(cx, cy - 5), (cx + 4, cy), (cx, cy + 5), (cx - 4, cy)],
             ARTIFACT_ENERGY_DEEP)
        poly(draw, [(cx, cy - 3), (cx + 2, cy), (cx, cy + 3), (cx - 2, cy)],
             ARTIFACT_ENERGY)
        px(draw, cx, cy - 1, ARTIFACT_METAL_LIGHT)
    elif variant == 1:
        # 圓核 ＋ 雙角天線
        ellipse_px(draw, cx, cy, 5, 5, ARTIFACT_GOLD_DARK)
        ellipse_px(draw, cx, cy, 3, 3, ARTIFACT_ENERGY)
        px(draw, cx, cy, ARTIFACT_METAL_LIGHT)
        draw.line([cx - 1, cy - 5, cx - 3, cy - 9], fill=ARTIFACT_GOLD, width=1)
        draw.line([cx + 1, cy - 5, cx + 3, cy - 9], fill=ARTIFACT_GOLD, width=1)
    else:
        # 六角核 ＋ 雷紋
        poly(draw, [(cx, cy - 5), (cx + 5, cy - 2), (cx + 5, cy + 2),
                    (cx, cy + 5), (cx - 5, cy + 2), (cx - 5, cy - 2)],
             ARTIFACT_ENERGY_DEEP)
        poly(draw, [(cx, cy - 4), (cx + 3, cy - 1), (cx + 3, cy + 1),
                    (cx, cy + 4), (cx - 3, cy + 1), (cx - 3, cy - 1)],
             ARTIFACT_GOLD_DARK)
        # 閃電刻痕
        draw.line([cx + 1, cy - 3, cx - 1, cy, cx + 1, cy, cx - 1, cy + 3],
                  fill=ARTIFACT_ENERGY, width=1)
    return add_outline(image)


def _artifact_layer(archetype, slot, variant):
    if slot == "grip":
        return _artifact_grip(variant)
    if slot == "frame":
        return _artifact_frame(archetype, variant)
    return _artifact_core(archetype, variant)


def _composite_artifact(archetype, variant):
    image = new_frame(32)
    for slot in ("grip", "frame", "core"):
        image = Image.alpha_composite(image, _artifact_layer(archetype, slot, variant))
    return image


def build_artifacts():
    """產出 27 張 32x32 RGBA 分層部件 PNG ＋ 組裝預覽圖。"""
    print("Phase 11.4 法器部件分層精靈生成中…")
    count = 0
    for archetype in ARTIFACT_ARCHETYPES:
        for slot in ARTIFACT_SLOTS:
            for variant in range(3):
                image = _artifact_layer(archetype, slot, variant)
                relative = "artifacts/%s_%s_%d.png" % (archetype, slot, variant)
                path = os.path.join(SPRITES, relative)
                os.makedirs(os.path.dirname(path), exist_ok=True)
                image.save(path)
                count += 1
                print("  %-46s %dx%d" % (relative, image.width, image.height))

    # 組裝預覽：3 原型（列）× 3 變體（欄），各自由 grip→frame→core 疊出完整剪影。
    sheet = Image.new("RGBA", (32 * 3, 32 * 3), (0, 0, 0, 0))
    for row, archetype in enumerate(ARTIFACT_ARCHETYPES):
        for variant in range(3):
            composite = _composite_artifact(archetype, variant)
            sheet.paste(composite, (variant * 32, row * 32), composite)
    preview = make_preview([("artifacts composited (sword / gun / bagua × variant 0..2)", sheet)], 6)
    preview_path = os.path.join(HERE, "preview_artifacts.png")
    preview.save(preview_path)
    print("  %-46s %dx%d" % ("tools/preview_artifacts.png", preview.width, preview.height))
    print("  法器部件合計 %d 張。" % count)
    return count


def main():
    print("Phase 7.2 精靈圖生成中…")
    batch1 = build_batch1()
    batch2 = build_batch2()
    preview1 = make_preview(batch1, 6)
    path1 = os.path.join(HERE, "preview_batch1.png")
    preview1.save(path1)
    print("  %-46s %dx%d" % ("tools/preview_batch1.png", preview1.width, preview1.height))

    batch3 = build_batch3()

    preview3 = make_preview(batch3, 5)
    path3 = os.path.join(HERE, "preview_batch3.png")
    preview3.save(path3)
    print("  %-46s %dx%d" % ("tools/preview_batch3.png", preview3.width, preview3.height))

    preview2 = make_preview(batch2, 5)
    path2 = os.path.join(HERE, "preview_batch2.png")
    preview2.save(path2)
    print("  %-46s %dx%d" % ("tools/preview_batch2.png", preview2.width, preview2.height))

    print("Phase 7.3 主選單封面生成中…")
    build_title_background()

    build_artifacts()

    print("完成：第一批 %d 張、第二批 %d 張。" % (len(batch1), len(batch2)))


def build_batch1():
    sheets = []

    for variant, filename in (("aoxuan", "taoist_aoxuan"),
                              ("zixiao", "sword_zixiao"),
                              ("danqing", "talisman_danqing")):
        palette = PALETTES[variant]
        frames = [draw_taoist(palette, index, variant) for index in range(6)]
        sheets.append(("characters/" + filename, save_sheet(frames, "characters/" + filename + ".png")))

    for variant, filename in (("zombie", "cyber_zombie"),
                              ("doll", "glitch_doll"),
                              ("server", "wraith_server")):
        palette = PALETTES[variant]
        frames = [draw_zombie(palette, index) if variant == "zombie"
                  else draw_doll(palette, index) if variant == "doll"
                  else draw_server(palette, index)
                  for index in range(4)]
        sheets.append(("enemies/" + filename, save_sheet(frames, "enemies/" + filename + ".png")))

    boss_palette = PALETTES["boss"]
    boss_frames = [draw_boss(boss_palette, index) for index in range(4)]
    path = os.path.join(SPRITES, "bosses", "boss_cuijue.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    boss_sheet = Image.new("RGBA", (64 * 4, 64), (0, 0, 0, 0))
    for index, frame_image in enumerate(boss_frames):
        boss_sheet.paste(frame_image, (index * 64, 0), frame_image)
    boss_sheet.save(path)
    print("  %-46s %dx%d (4 幀)" % ("bosses/boss_cuijue.png", boss_sheet.width, boss_sheet.height))
    sheets.append(("bosses/boss_cuijue", boss_sheet))
    return sheets


if __name__ == "__main__":
    main()
