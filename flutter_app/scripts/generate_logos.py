from PIL import Image, ImageDraw, ImageFont
import os

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "logos")
os.makedirs(OUT_DIR, exist_ok=True)

brands = {
    "paypal": {"bg": (0, 114, 198), "text": "PayPal"},
    "amazon": {"bg": (255, 153, 0), "text": "Amazon"},
    "google_play": {"bg": (66, 133, 244), "text": "G"},
    "itunes": {"bg": (169, 57, 255), "text": "iTunes"},
    "spotify": {"bg": (30, 215, 96), "text": "Spotify"},
    "netflix": {"bg": (228, 0, 16), "text": "Netflix"},
    "mobile_topup": {"bg": (0, 150, 136), "text": "Top-up"},
}

SIZE = (256, 256)

# Try to use a nicer system font if available, otherwise fallback
try:
    font = ImageFont.truetype("arial.ttf", 56)
except Exception:
    font = ImageFont.load_default()

for name, meta in brands.items():
    img = Image.new("RGBA", SIZE, (255, 255, 255, 0))
    draw = ImageDraw.Draw(img)

    # Draw rounded rect background
    radius = 40
    x0, y0, x1, y1 = 16, 16, SIZE[0] - 16, SIZE[1] - 16
    draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=meta["bg"])

    # Draw text centered
    text = meta["text"]
    try:
        bbox = draw.textbbox((0, 0), text, font=font)
        w = bbox[2] - bbox[0]
        h = bbox[3] - bbox[1]
    except Exception:
        w, h = draw.textsize(text, font=font)
    tx = (SIZE[0] - w) // 2
    ty = (SIZE[1] - h) // 2
    draw.text((tx, ty), text, fill=(255, 255, 255), font=font)

    out_path = os.path.join(OUT_DIR, f"{name}.png")
    img.save(out_path)
    print("Wrote", out_path)
