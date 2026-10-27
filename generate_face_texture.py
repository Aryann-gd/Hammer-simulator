import os
from PIL import Image, ImageDraw

TEX_DIR = r"d:\ONGOING PROJECTS\robloxcopy\new-game-project\assets\textures"
os.makedirs(TEX_DIR, exist_ok=True)

def generate_roblox_smirk_face():
    size = 1024
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    ink = (18, 18, 22, 255)
    white = (255, 255, 255, 255)

    # Eyebrows
    # Left brow: curved downward towards center
    left_brow = [
        (260, 375), (300, 330), (370, 315), (440, 335),
        (435, 360), (380, 340), (315, 355), (265, 395)
    ]
    draw.polygon(left_brow, fill=ink)

    # Right brow: curved downward towards center
    right_brow = [
        (570, 335), (640, 315), (710, 330), (750, 375),
        (745, 395), (695, 355), (630, 340), (575, 360)
    ]
    draw.polygon(right_brow, fill=ink)

    # Eyes:
    # Left eye - arched upper curve with pupil touching the arch
    draw.ellipse([275, 390, 425, 475], fill=white)
    # Heavy upper eyelid
    eyelid_l = [(265, 450), (285, 415), (320, 390), (375, 390), (415, 415), (435, 450)]
    for i in range(len(eyelid_l)-1):
        draw.line([eyelid_l[i], eyelid_l[i+1]], fill=ink, width=22)
    # Pupil
    draw.ellipse([305, 400, 395, 475], fill=ink)
    # Highlight
    draw.ellipse([345, 412, 375, 442], fill=white)
    draw.ellipse([335, 445, 350, 460], fill=white)

    # Right eye
    draw.ellipse([585, 390, 735, 475], fill=white)
    # Heavy upper eyelid
    eyelid_r = [(575, 450), (595, 415), (635, 390), (690, 390), (725, 415), (745, 450)]
    for i in range(len(eyelid_r)-1):
        draw.line([eyelid_r[i], eyelid_r[i+1]], fill=ink, width=22)
    # Pupil
    draw.ellipse([615, 400, 705, 475], fill=ink)
    # Highlight
    draw.ellipse([655, 412, 685, 442], fill=white)
    draw.ellipse([645, 445, 660, 460], fill=white)

    # Mouth:
    mouth = [
        (280, 620), (340, 625), (410, 625), (480, 620),
        (550, 605), (615, 575), (670, 535), (700, 495)
    ]
    for i in range(len(mouth)-1):
        draw.line([mouth[i], mouth[i+1]], fill=ink, width=22)
    for p in mouth:
        draw.ellipse([p[0]-11, p[1]-11, p[0]+11, p[1]+11], fill=ink)

    # Dimple ticks at corner of smirk:
    draw.line([(735, 445), (752, 412)], fill=ink, width=18)
    draw.ellipse([735-9, 445-9, 735+9, 445+9], fill=ink)
    draw.ellipse([752-9, 412-9, 752+9, 412+9], fill=ink)

    draw.line([(715, 505), (730, 475)], fill=ink, width=16)
    draw.ellipse([715-8, 505-8, 715+8, 505+8], fill=ink)
    draw.ellipse([730-8, 475-8, 730+8, 475+8], fill=ink)

    final_im = im.resize((512, 512), Image.Resampling.LANCZOS)
    target_path = os.path.join(TEX_DIR, "roblox_face_smirk.png")
    final_im.save(target_path)
    print("Saved to:", target_path)

if __name__ == "__main__":
    generate_roblox_smirk_face()
