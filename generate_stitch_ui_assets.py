import os
import math
from PIL import Image, ImageDraw

UI_DIR = r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\ui"
os.makedirs(UI_DIR, exist_ok=True)

def hex_to_rgb(hex_str):
    hex_str = hex_str.lstrip('#')
    return tuple(int(hex_str[i:i+2], 16) for i in (0, 2, 4))

def lerp_color(c1, c2, t):
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
    )

def apply_dot_texture(im, rect, dot_spacing=8, dot_radius=1.2, dot_opacity=28):
    # Overlay faint white dot texture
    overlay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    x0, y0, x1, y1 = rect
    for y in range(int(y0), int(y1), dot_spacing):
        for x in range(int(x0), int(x1), dot_spacing):
            draw.ellipse(
                [x - dot_radius, y - dot_radius, x + dot_radius, y + dot_radius],
                fill=(255, 255, 255, dot_opacity)
            )
    # Mask overlay to the shape inside rect
    im.alpha_composite(overlay)

def create_nine_patch_button(
    name,
    width=128,
    height=80,
    radius=12,
    border_width=3,
    shadow_offset=4,
    color_top="#3ED400",
    color_bot="#1EA000",
    border_color="#000000",
    shadow_color=(0, 0, 0, 230),
    add_dots=True,
    pressed=False
):
    scale = 4  # 4x supersampling for ultra crisp borders
    w, h = width * scale, height * scale
    r = radius * scale
    bw = border_width * scale
    so = (shadow_offset - (2 if pressed else 0)) * scale
    py = (2 * scale) if pressed else 0

    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    # Box coordinates
    x0, y0 = bw, bw + py
    x1, y1 = w - bw - 1, h - bw - so - 1 + py

    # Draw Hard Shadow if so > 0
    if so > 0:
        sx0, sy0 = x0, y0 + so
        sx1, sy1 = x1, y1 + so
        draw.rounded_rectangle([sx0, sy0, sx1, sy1], radius=r, fill=shadow_color)

    # Draw gradient fill
    c_top = hex_to_rgb(color_top)
    c_bot = hex_to_rgb(color_bot)
    if pressed:
        # slightly darker when pressed
        c_top = tuple(int(c * 0.9) for c in c_top)
        c_bot = tuple(int(c * 0.9) for c in c_bot)

    # Draw body shape with border
    draw.rounded_rectangle([x0, y0, x1, y1], radius=r, fill=c_bot, outline=hex_to_rgb(border_color), width=bw)

    # Draw gradient inside
    # Create mask for interior
    mask = Image.new("L", (w, h), 0)
    mask_draw = ImageDraw.Draw(mask)
    inner_bw = bw // 2
    mask_draw.rounded_rectangle([x0 + inner_bw, y0 + inner_bw, x1 - inner_bw, y1 - inner_bw], radius=max(1, r - inner_bw), fill=255)

    grad = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    grad_draw = ImageDraw.Draw(grad)
    interior_h = max(1, y1 - y0)
    for y in range(int(y0), int(y1) + 1):
        t = (y - y0) / interior_h
        c = lerp_color(c_top, c_bot, t)
        grad_draw.line([(x0, y), (x1, y)], fill=(c[0], c[1], c[2], 255))

    im.paste(grad, (0, 0), mask)

    # Redraw crisp border on top
    draw.rounded_rectangle([x0, y0, x1, y1], radius=r, outline=hex_to_rgb(border_color), width=bw)

    if add_dots:
        # Add subtle dots
        dot_overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d_draw = ImageDraw.Draw(dot_overlay)
        spacing = 8 * scale
        dr = 1.2 * scale
        for dy in range(int(y0), int(y1), spacing):
            for dx in range(int(x0), int(x1), spacing):
                d_draw.ellipse([dx - dr, dy - dr, dx + dr, dy + dr], fill=(255, 255, 255, 30))
        dot_overlay_masked = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dot_overlay_masked.paste(dot_overlay, (0, 0), mask)
        im.alpha_composite(dot_overlay_masked)

    # Downsample with Lanczos
    res = im.resize((width, height), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, name))
    print(f"Generated {name}")

def create_nine_patch_panel(
    name,
    width=160,
    height=160,
    radius=12,
    border_width=4,
    shadow_offset=6,
    color_top="#3B3B3B",
    color_bot="#2A2A2A",
    border_color="#000000",
    shadow_color=(0, 0, 0, 140),
    add_dots=True
):
    scale = 4
    w, h = width * scale, height * scale
    r = radius * scale
    bw = border_width * scale
    so = shadow_offset * scale

    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    x0, y0 = bw, bw
    x1, y1 = w - bw - 1, h - bw - so - 1

    if so > 0:
        draw.rounded_rectangle([x0, y0 + so, x1, y1 + so], radius=r, fill=shadow_color)

    c_top = hex_to_rgb(color_top)
    c_bot = hex_to_rgb(color_bot)

    mask = Image.new("L", (w, h), 0)
    mask_draw = ImageDraw.Draw(mask)
    inner_bw = bw // 2
    mask_draw.rounded_rectangle([x0 + inner_bw, y0 + inner_bw, x1 - inner_bw, y1 - inner_bw], radius=max(1, r - inner_bw), fill=255)

    grad = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    grad_draw = ImageDraw.Draw(grad)
    interior_h = max(1, y1 - y0)
    for y in range(int(y0), int(y1) + 1):
        t = (y - y0) / interior_h
        c = lerp_color(c_top, c_bot, t)
        grad_draw.line([(x0, y), (x1, y)], fill=(c[0], c[1], c[2], 255))

    im.paste(grad, (0, 0), mask)
    draw.rounded_rectangle([x0, y0, x1, y1], radius=r, outline=hex_to_rgb(border_color), width=bw)

    if add_dots:
        dot_overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d_draw = ImageDraw.Draw(dot_overlay)
        spacing = 8 * scale
        dr = 1.2 * scale
        for dy in range(int(y0), int(y1), spacing):
            for dx in range(int(x0), int(x1), spacing):
                d_draw.ellipse([dx - dr, dy - dr, dx + dr, dy + dr], fill=(255, 255, 255, 20))
        dot_overlay_masked = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dot_overlay_masked.paste(dot_overlay, (0, 0), mask)
        im.alpha_composite(dot_overlay_masked)

    res = im.resize((width, height), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, name))
    print(f"Generated {name}")

def create_chip_bg(name, width=120, height=44, radius=8, bg_color=(0, 0, 0, 140)):
    scale = 4
    w, h = width * scale, height * scale
    r = radius * scale
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=bg_color)
    res = im.resize((width, height), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, name))
    print(f"Generated {name}")

def create_white_tile(name, size=64, radius=8, border_width=3):
    scale = 4
    w, h = size * scale, size * scale
    r = radius * scale
    bw = border_width * scale
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rounded_rectangle([bw, bw, w - bw - 1, h - bw - 1], radius=r, fill=(255, 255, 255, 255), outline=(0, 0, 0, 255), width=bw)
    res = im.resize((size, size), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, name))
    print(f"Generated {name}")

def create_progress_track(name, width=360, height=36, radius=10, border_width=3, shadow_offset=4):
    scale = 4
    w, h = width * scale, height * scale
    r = radius * scale
    bw = border_width * scale
    so = shadow_offset * scale
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    x0, y0 = bw, bw
    x1, y1 = w - bw - 1, h - bw - so - 1
    if so > 0:
        draw.rounded_rectangle([x0, y0 + so, x1, y1 + so], radius=r, fill=(0, 0, 0, 230))
    draw.rounded_rectangle([x0, y0, x1, y1], radius=r, fill=(30, 30, 30, 255), outline=(0, 0, 0, 255), width=bw)
    res = im.resize((width, height), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, name))
    print(f"Generated {name}")

def create_progress_fill(name, width=360, height=36, radius=8, color_top="#FF2B2B", color_bot="#C40000"):
    scale = 4
    w, h = width * scale, height * scale
    r = radius * scale
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    c_top = hex_to_rgb(color_top)
    c_bot = hex_to_rgb(color_bot)

    mask = Image.new("L", (w, h), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=255)

    grad = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    grad_draw = ImageDraw.Draw(grad)
    for y in range(h):
        t = y / max(1, h)
        c = lerp_color(c_top, c_bot, t)
        grad_draw.line([(0, y), (w, y)], fill=(c[0], c[1], c[2], 255))

    im.paste(grad, (0, 0), mask)
    res = im.resize((width, height), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, name))
    print(f"Generated {name}")

def main():
    # Buttons
    create_nine_patch_button("btn_green.png", 100, 56, radius=8, border_width=3, shadow_offset=4, color_top="#3ED400", color_bot="#1EA000")
    create_nine_patch_button("btn_green_pressed.png", 100, 56, radius=8, border_width=3, shadow_offset=4, color_top="#3ED400", color_bot="#1EA000", pressed=True)

    create_nine_patch_button("btn_lime_square.png", 72, 72, radius=10, border_width=3, shadow_offset=4, color_top="#8AE000", color_bot="#4EB000")
    create_nine_patch_button("btn_lime_square_pressed.png", 72, 72, radius=10, border_width=3, shadow_offset=4, color_top="#8AE000", color_bot="#4EB000", pressed=True)

    create_nine_patch_button("btn_periwinkle_square.png", 72, 72, radius=10, border_width=3, shadow_offset=4, color_top="#D9DEFF", color_bot="#9FA8E8")
    create_nine_patch_button("btn_periwinkle_square_pressed.png", 72, 72, radius=10, border_width=3, shadow_offset=4, color_top="#D9DEFF", color_bot="#9FA8E8", pressed=True)

    create_nine_patch_button("btn_magenta_square.png", 72, 72, radius=10, border_width=3, shadow_offset=4, color_top="#D24DFF", color_bot="#9B00E0")
    create_nine_patch_button("btn_magenta_square_pressed.png", 72, 72, radius=10, border_width=3, shadow_offset=4, color_top="#D24DFF", color_bot="#9B00E0", pressed=True)

    create_nine_patch_button("btn_red_square.png", 48, 48, radius=8, border_width=3, shadow_offset=4, color_top="#FF2B2B", color_bot="#C40000")
    create_nine_patch_button("btn_red_square_pressed.png", 48, 48, radius=8, border_width=3, shadow_offset=4, color_top="#FF2B2B", color_bot="#C40000", pressed=True)

    create_nine_patch_button("btn_orange.png", 140, 48, radius=8, border_width=3, shadow_offset=4, color_top="#FFC400", color_bot="#FF8A00")
    create_nine_patch_button("btn_disabled.png", 100, 56, radius=8, border_width=3, shadow_offset=0, color_top="#8A8A8A", color_bot="#5A5A5A", shadow_color=(0,0,0,0))

    # Banners and headers
    create_nine_patch_button("banner_gold.png", 260, 44, radius=10, border_width=3, shadow_offset=4, color_top="#FFD400", color_bot="#FFAA00")
    create_nine_patch_button("header_periwinkle.png", 400, 60, radius=10, border_width=3, shadow_offset=4, color_top="#D9DEFF", color_bot="#9FA8E8")
    create_nine_patch_button("header_magenta.png", 400, 60, radius=10, border_width=3, shadow_offset=4, color_top="#D24DFF", color_bot="#9B00E0")
    create_nine_patch_button("card_periwinkle.png", 380, 80, radius=10, border_width=3, shadow_offset=4, color_top="#D9DEFF", color_bot="#9FA8E8")

    # Modals
    create_nine_patch_panel("modal_charcoal.png", 460, 420, radius=12, border_width=4, shadow_offset=6, color_top="#3B3B3B", color_bot="#2A2A2A")

    # Chips and white tile
    create_chip_bg("chip_bg.png", 140, 36, radius=8)
    create_white_tile("white_tile.png", 64, radius=8, border_width=3)

    # Progress tracks and fills
    create_progress_track("hp_track.png", 360, 30, radius=8, border_width=3, shadow_offset=3)
    create_progress_fill("hp_fill_red.png", 360, 30, radius=6, color_top="#FF2B2B", color_bot="#C40000")
    create_progress_track("level_track.png", 400, 42, radius=10, border_width=3, shadow_offset=4)
    create_progress_fill("level_fill_gold.png", 400, 42, radius=8, color_top="#FFD400", color_bot="#FFAA00")

    # Generate SVGs
    save_svg_icons()

def save_svg_icons():
    svgs = {
        "rebirth_token.svg": '''<svg viewBox="0 0 100 100" width="100" height="100" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="redGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FF5277"/>
      <stop offset="50%" stop-color="#E82455"/>
      <stop offset="100%" stop-color="#C71542"/>
    </linearGradient>
    <linearGradient id="cyanGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="60%" stop-color="#C5F6FB"/>
      <stop offset="100%" stop-color="#72D7E8"/>
    </linearGradient>
  </defs>
  <circle cx="50" cy="50" r="44" fill="#111" stroke="#000" stroke-width="4"/>
  <path d="M 12,54 C 14,76 34,92 56,92 C 78,92 90,78 92,62 C 86,65 74,68 62,64 C 44,58 36,46 48,34 C 32,38 18,44 12,54 Z" fill="url(#cyanGrad)" stroke="#000000" stroke-width="3" stroke-linejoin="round"/>
  <path d="M 88,46 C 86,24 66,8 44,8 C 22,8 10,22 8,38 C 14,35 26,32 38,36 C 56,42 64,54 52,66 C 68,62 82,56 88,46 Z" fill="url(#redGrad)" stroke="#000000" stroke-width="3" stroke-linejoin="round"/>
  <path d="M 86,30 L 94,44 L 78,42 Z" fill="#E82455" stroke="#000000" stroke-width="2.5" stroke-linejoin="round"/>
  <path d="M 14,70 L 6,56 L 22,58 Z" fill="#72D7E8" stroke="#000000" stroke-width="2.5" stroke-linejoin="round"/>
  <circle cx="50" cy="50" r="7" fill="#0E1626" stroke="#000000" stroke-width="2.5"/>
</svg>''',

        "icon_hammer.svg": '''<svg viewBox="0 0 40 40" width="40" height="40" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="7" y="27" width="22" height="5.5" rx="2.5" transform="rotate(-45 7 27)" fill="#8D5524" stroke="#000" stroke-width="2.5"/>
  <rect x="18" y="7" width="16" height="12" rx="3" transform="rotate(-45 18 7)" fill="#545B77" stroke="#000" stroke-width="2.5"/>
  <rect x="19.5" y="8.5" width="13" height="9" rx="2" transform="rotate(-45 18 7)" fill="#8A93BA"/>
  <line x1="22" y1="12" x2="28" y2="18" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>
</svg>''',

        "icon_arrow_up.svg": '''<svg viewBox="0 0 40 40" width="40" height="40" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M20 5L33 19H25V33H15V19H7L20 5Z" fill="#1B6E00" stroke="#000" stroke-width="3" stroke-linejoin="round"/>
  <path d="M20 9L29 18H23V30H17V18H11L20 9Z" fill="#7CFC00"/>
</svg>''',

        "icon_cash.svg": '''<svg viewBox="0 0 24 24" width="24" height="24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="5" y="4" width="15" height="10" rx="2" fill="#2E8B57" stroke="#000" stroke-width="1.8" transform="rotate(-6 5 4)"/>
  <rect x="3" y="8" width="16" height="11" rx="2" fill="#3ED400" stroke="#000" stroke-width="2"/>
  <circle cx="11" cy="13.5" r="3" fill="#28A745" stroke="#000" stroke-width="1.4"/>
  <text x="11" y="15.5" font-family="Arial, sans-serif" font-weight="900" font-size="6" fill="#FFFFFF" text-anchor="middle">$</text>
</svg>''',

        "icon_muscle.svg": '''<svg viewBox="0 0 40 40" width="40" height="40" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M7 23C7 18 12 14 18 14C22 14 25 16 27 18C29 17 32 16 35 16C38 16 41 18 41 21C41 25 36 29 29 31C23 33 14 31 10 28C8 26.5 7 25 7 23Z" fill="#FFAA00" stroke="#000" stroke-width="2.5" stroke-linejoin="round"/>
  <circle cx="18" cy="18" r="3" fill="#FFD400"/>
</svg>''',

        "icon_trophy.svg": '''<svg viewBox="0 0 40 40" width="40" height="40" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 8H28V18C28 22.4 24.4 26 20 26C15.6 26 12 22.4 12 18V8Z" fill="#FFD400" stroke="#000" stroke-width="2.5"/>
  <path d="M12 11H7C5.9 11 5 11.9 5 13C5 16.5 7.5 19.5 12 20" stroke="#000" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M28 11H33C34.1 11 35 11.9 35 13C35 16.5 32.5 19.5 28 20" stroke="#000" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M17 26V31H23V26" stroke="#000" stroke-width="2.5"/>
  <rect x="13" y="31" width="14" height="4" rx="2" fill="#E59B00" stroke="#000" stroke-width="2.5"/>
</svg>''',

        "icon_home.svg": '''<svg viewBox="0 0 40 40" width="40" height="40" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M20 6L6 18H11V34H29V18H34L20 6Z" fill="#FF8A00" stroke="#000" stroke-width="2.5" stroke-linejoin="round"/>
  <rect x="16" y="22" width="8" height="12" fill="#FFD400" stroke="#000" stroke-width="2"/>
</svg>'''
    }

    for fname, content in svgs.items():
        with open(os.path.join(UI_DIR, fname), "w", encoding="utf-8") as f:
            f.write(content)
        print(f"Saved {fname}")

if __name__ == "__main__":
    main()


