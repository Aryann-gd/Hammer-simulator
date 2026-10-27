import os
import math
from PIL import Image, ImageDraw

TEX_DIR = r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\textures"
os.makedirs(TEX_DIR, exist_ok=True)

def generate_roblox_smirk_face():
    scale = 4
    size = 512 * scale
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    # Face center is at (256 * scale, 256 * scale)
    cx = 256 * scale
    cy = 256 * scale

    # Colors
    black = (18, 18, 20, 255)
    white = (255, 255, 255, 255)

    # 1. Eyebrows
    # Left eyebrow: arched thick stroke above left eye
    # Polygon / curve for left eyebrow
    left_brow_pts = [
        (135 * scale, 175 * scale),
        (165 * scale, 155 * scale),
        (205 * scale, 152 * scale),
        (225 * scale, 168 * scale),
        (220 * scale, 178 * scale),
        (195 * scale, 165 * scale),
        (160 * scale, 168 * scale),
        (135 * scale, 182 * scale),
    ]
    draw.polygon(left_brow_pts, fill=black)

    # Right eyebrow: slightly more raised, confident smirk arch
    right_brow_pts = [
        (287 * scale, 168 * scale),
        (307 * scale, 152 * scale),
        (347 * scale, 155 * scale),
        (377 * scale, 175 * scale),
        (377 * scale, 182 * scale),
        (352 * scale, 168 * scale),
        (317 * scale, 165 * scale),
        (292 * scale, 178 * scale),
    ]
    draw.polygon(right_brow_pts, fill=black)

    # 2. Eyes
    # Classic Roblox stylized almond/oval eyes
    # Left Eye
    lx0, ly0 = 150 * scale, 188 * scale
    lx1, ly1 = 215 * scale, 245 * scale
    draw.ellipse([lx0, ly0, lx1, ly1], fill=black)

    # White highlight in left eye (upper right corner of pupil)
    hx_l, hy_l = 188 * scale, 198 * scale
    hr = 10 * scale
    draw.ellipse([hx_l - hr, hy_l - hr, hx_l + hr, hy_l + hr], fill=white)
    # Secondary tiny highlight
    draw.ellipse([hx_l - 12*scale, hy_l + 16*scale, hx_l - 7*scale, hy_l + 21*scale], fill=white)

    # Right Eye
    rx0, ry0 = 297 * scale, 188 * scale
    rx1, ry1 = 362 * scale, 245 * scale
    draw.ellipse([rx0, ry0, rx1, ry1], fill=black)

    # White highlight in right eye
    hx_r, hy_r = 335 * scale, 198 * scale
    draw.ellipse([hx_r - hr, hy_r - hr, hx_r + hr, hy_r + hr], fill=white)
    # Secondary tiny highlight
    draw.ellipse([hx_r - 12*scale, hy_r + 16*scale, hx_r - 7*scale, hy_r + 21*scale], fill=white)

    # 3. Smirk Mouth
    # Iconic Roblox smirk:
    # Starts gently curving at (190, 310), dips slightly in middle, then curves UPWARD strongly to (325, 290)
    # Ending in a cheek crease tick!
    mouth_line = [
        (175 * scale, 312 * scale),
        (205 * scale, 312 * scale),
        (235 * scale, 312 * scale),
        (265 * scale, 310 * scale),
        (290 * scale, 302 * scale),
        (315 * scale, 290 * scale),
        (330 * scale, 280 * scale),
    ]
    draw.line(mouth_line, fill=black, width=9 * scale, joint="round")

    # Corner smirk crease tick (rising upward from end of mouth)
    crease = [
        (326 * scale, 285 * scale),
        (338 * scale, 268 * scale),
    ]
    draw.line(crease, fill=black, width=8 * scale, joint="round")

    # Tiny lower lip shadow / accent dot under mouth
    # draw.line([(248 * scale, 335 * scale), (268 * scale, 335 * scale)], fill=black, width=4 * scale)

    # Downsample with Lanczos for ultra crisp rendering
    res = im.resize((512, 512), Image.Resampling.LANCZOS)
    out_path = os.path.join(TEX_DIR, "roblox_face_smirk.png")
    res.save(out_path)
    print(f"Generated {out_path} successfully!")

if __name__ == "__main__":
    generate_roblox_smirk_face()
