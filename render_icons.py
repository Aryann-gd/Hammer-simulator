import os
import math
from PIL import Image, ImageDraw

UI_DIR = r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\ui"

def draw_hammer_icon():
    scale = 4
    size = 64 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    # Wooden handle: angled rectangle from bottom-left towards center-right
    # angle -45 deg
    handle_color = (141, 85, 36, 255)
    outline = (0, 0, 0, 255)
    bw = 3 * scale

    # Rotate context using PIL by drawing on separate layers
    handle = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    h_draw = ImageDraw.Draw(handle)
    hx0, hy0 = 24 * scale, 34 * scale
    hx1, hy1 = 40 * scale, 60 * scale
    # Draw vertical handle then rotate -45 deg around center
    hw = 6 * scale
    hh = 36 * scale
    h_draw.rounded_rectangle([size//2 - hw//2, size//2 - hh//4, size//2 + hw//2, size//2 + 3*hh//4], radius=3*scale, fill=handle_color, outline=outline, width=bw)
    handle = handle.rotate(-45, resample=Image.Resampling.BICUBIC)

    # Steel Mallet head
    head = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    hd_draw = ImageDraw.Draw(head)
    mw = 26 * scale
    mh = 18 * scale
    # gradient head
    hd_draw.rounded_rectangle([size//2 - mw//2, size//2 - 18*scale, size//2 + mw//2, size//2 - 18*scale + mh], radius=4*scale, fill=(84, 91, 119, 255), outline=outline, width=bw)
    # highlight stripe
    hd_draw.line([size//2 - mw//2 + 4*scale, size//2 - 12*scale, size//2 + mw//2 - 4*scale, size//2 - 12*scale], fill=(255, 255, 255, 200), width=2*scale)
    head = head.rotate(-45, resample=Image.Resampling.BICUBIC)

    im.alpha_composite(handle)
    im.alpha_composite(head)

    res = im.resize((64, 64), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_hammer.png"))
    print("Saved icon_hammer.png")

def draw_arrow_up_icon():
    scale = 4
    size = 64 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bw = 3 * scale

    # Arrow points
    # (32, 8), (54, 30), (42, 30), (42, 54), (22, 54), (22, 30), (10, 30)
    pts = [
        (32 * scale, 8 * scale),
        (54 * scale, 30 * scale),
        (42 * scale, 30 * scale),
        (42 * scale, 56 * scale),
        (22 * scale, 56 * scale),
        (22 * scale, 30 * scale),
        (10 * scale, 30 * scale)
    ]
    # Hard shadow
    s_pts = [(x, y + 3 * scale) for x, y in pts]
    draw.polygon(s_pts, fill=(0, 0, 0, 200))

    # Outer outline
    draw.polygon(pts, fill=(27, 110, 0, 255), outline=(0, 0, 0, 255), width=bw)

    # Inner lime fill
    in_pts = [
        (32 * scale, 13 * scale),
        (48 * scale, 29 * scale),
        (38 * scale, 29 * scale),
        (38 * scale, 52 * scale),
        (26 * scale, 52 * scale),
        (26 * scale, 29 * scale),
        (16 * scale, 29 * scale)
    ]
    draw.polygon(in_pts, fill=(124, 252, 0, 255))

    res = im.resize((64, 64), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_arrow_up.png"))
    print("Saved icon_arrow_up.png")

def draw_cash_icon():
    scale = 4
    size = 48 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bw = 2 * scale

    # Back rotated note
    back = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    b_draw = ImageDraw.Draw(back)
    b_draw.rounded_rectangle([8*scale, 10*scale, 40*scale, 28*scale], radius=3*scale, fill=(46, 139, 87, 255), outline=(0, 0, 0, 255), width=bw)
    back = back.rotate(-8, resample=Image.Resampling.BICUBIC)
    im.alpha_composite(back)

    # Front main green note
    fx0, fy0, fx1, fy1 = 6*scale, 16*scale, 42*scale, 38*scale
    # shadow
    draw.rounded_rectangle([fx0, fy0 + 2*scale, fx1, fy1 + 2*scale], radius=3*scale, fill=(0, 0, 0, 160))
    draw.rounded_rectangle([fx0, fy0, fx1, fy1], radius=3*scale, fill=(62, 212, 0, 255), outline=(0, 0, 0, 255), width=bw)
    # Center circle
    cx, cy, cr = 24*scale, 27*scale, 6*scale
    draw.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=(40, 167, 69, 255), outline=(0, 0, 0, 255), width=scale)
    # Dollar sign
    from PIL import ImageFont
    try:
        font = ImageFont.truetype(r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\fonts\Baloo2-VariableFont_wght.ttf", 14 * scale)
    except:
        font = ImageFont.load_default()
    draw.text((cx, cy - scale), "$", fill=(255, 255, 255, 255), anchor="mm", font=font)

    res = im.resize((48, 48), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_cash.png"))
    print("Saved icon_cash.png")

def draw_muscle_icon():
    scale = 4
    size = 48 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bw = 2 * scale

    # Cartoon bicep arm
    pts = [
        (8*scale, 30*scale),
        (10*scale, 20*scale),
        (18*scale, 14*scale),
        (26*scale, 14*scale),
        (32*scale, 18*scale),
        (38*scale, 16*scale),
        (44*scale, 20*scale),
        (44*scale, 27*scale),
        (36*scale, 35*scale),
        (24*scale, 36*scale),
        (14*scale, 34*scale)
    ]
    # Shadow
    s_pts = [(x, y + 2*scale) for x, y in pts]
    draw.polygon(s_pts, fill=(0, 0, 0, 160))
    draw.polygon(pts, fill=(255, 170, 0, 255), outline=(0, 0, 0, 255), width=bw)
    draw.ellipse([20*scale, 18*scale, 26*scale, 24*scale], fill=(255, 212, 0, 255))

    res = im.resize((48, 48), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_muscle.png"))
    print("Saved icon_muscle.png")

def draw_trophy_icon():
    scale = 4
    size = 48 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bw = 2 * scale

    # Cup
    cup_pts = [
        (14*scale, 10*scale),
        (34*scale, 10*scale),
        (34*scale, 22*scale),
        (28*scale, 30*scale),
        (20*scale, 30*scale),
        (14*scale, 22*scale)
    ]
    # Handles
    draw.arc([8*scale, 12*scale, 20*scale, 24*scale], start=90, end=270, fill=(0, 0, 0, 255), width=bw)
    draw.arc([28*scale, 12*scale, 40*scale, 24*scale], start=270, end=90, fill=(0, 0, 0, 255), width=bw)

    # Base
    draw.rectangle([21*scale, 30*scale, 27*scale, 38*scale], fill=(229, 155, 0, 255), outline=(0, 0, 0, 255), width=bw)
    draw.rounded_rectangle([15*scale, 36*scale, 33*scale, 42*scale], radius=2*scale, fill=(255, 212, 0, 255), outline=(0, 0, 0, 255), width=bw)

    # Cup body
    draw.polygon(cup_pts, fill=(255, 212, 0, 255), outline=(0, 0, 0, 255), width=bw)

    res = im.resize((48, 48), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_trophy.png"))
    print("Saved icon_trophy.png")

def draw_home_icon():
    scale = 4
    size = 48 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bw = 2 * scale

    # Roof
    roof_pts = [
        (24*scale, 8*scale),
        (8*scale, 22*scale),
        (13*scale, 22*scale),
        (13*scale, 40*scale),
        (35*scale, 40*scale),
        (35*scale, 22*scale),
        (40*scale, 22*scale)
    ]
    # Shadow
    s_pts = [(x, y + 2*scale) for x, y in roof_pts]
    draw.polygon(s_pts, fill=(0, 0, 0, 160))
    draw.polygon(roof_pts, fill=(255, 138, 0, 255), outline=(0, 0, 0, 255), width=bw)
    # Door
    draw.rectangle([20*scale, 26*scale, 28*scale, 40*scale], fill=(255, 212, 0, 255), outline=(0, 0, 0, 255), width=bw)

    res = im.resize((48, 48), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_home.png"))
    print("Saved icon_home.png")

def draw_close_icon():
    scale = 4
    size = 48 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bw = 3 * scale
    # X
    from PIL import ImageFont
    try:
        font = ImageFont.truetype(r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\fonts\Baloo2-VariableFont_wght.ttf", 26 * scale)
    except:
        font = ImageFont.load_default()
    # Outline by offsetting text
    cx, cy = size // 2, size // 2 - scale
    for ox in [-bw, 0, bw]:
        for oy in [-bw, 0, bw]:
            draw.text((cx + ox, cy + oy), "X", fill=(0, 0, 0, 255), anchor="mm", font=font)
    draw.text((cx, cy), "X", fill=(255, 255, 255, 255), anchor="mm", font=font)

    res = im.resize((48, 48), Image.Resampling.LANCZOS)
    res.save(os.path.join(UI_DIR, "icon_close.png"))
    print("Saved icon_close.png")

if __name__ == "__main__":
    draw_hammer_icon()
    draw_arrow_up_icon()
    draw_cash_icon()
    draw_muscle_icon()
    draw_trophy_icon()
    draw_home_icon()
    draw_close_icon()
