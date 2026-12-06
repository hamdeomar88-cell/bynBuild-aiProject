import os
from PIL import Image, ImageDraw, ImageFont

def make(size):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2.0 * size)
            px[x, y] = (int(124 + (255 - 124) * t), int(77 + (64 - 77) * t), int(255 + (129 - 255) * t))
    d = ImageDraw.Draw(img)
    font = None
    for p in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
              "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"]:
        if os.path.exists(p):
            font = ImageFont.truetype(p, int(size * 0.62))
            break
    if font is None:
        font = ImageFont.load_default()
    bbox = d.textbbox((0, 0), "H", font=font)
    w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
    d.text(((size - w) / 2 - bbox[0], (size - h) / 2 - bbox[1]), "H", fill="white", font=font)
    return img

sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for name, s in sizes.items():
    d = f"android/app/src/main/res/mipmap-{name}"
    os.makedirs(d, exist_ok=True)
    make(s).save(f"{d}/ic_launcher.png")
