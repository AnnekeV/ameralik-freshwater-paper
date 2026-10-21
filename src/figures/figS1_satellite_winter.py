"""
Combine two JPEGs side by side with a/b labels and a border between them.
Usage: python combine_images.py image1.jpg image2.jpg output.jpg
"""

from PIL import Image, ImageDraw, ImageFont
import sys
import os

def get_font(size):
    for font_path in [
        "/Library/Fonts/Arial Bold.ttf",
        "/Library/Fonts/Arial.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ]:
        if os.path.exists(font_path):
            return ImageFont.truetype(font_path, size)
    return ImageFont.load_default()

def draw_text_with_shadow(draw, pos, text, font, fill=(0,0,0), shadow=(255,255,255)):
    x, y = pos
    offset = max(3, font.size // 15)
    draw.text((x + offset, y + offset), text, font=font, fill=shadow)
    draw.text((x, y), text, font=font, fill=fill)

def combine_images(img1_path, img2_path, output_path="output.jpg"):
    img1 = Image.open(img1_path).convert("RGB")
    img2 = Image.open(img2_path).convert("RGB")

    # Resize img2 to match img1's height, keeping aspect ratio
    if img1.height != img2.height:
        ratio = img1.height / img2.height
        new_w = int(img2.width * ratio)
        img2 = img2.resize((new_w, img1.height), Image.LANCZOS)

    border = 6  # white border thickness in pixels (scale as needed)

    # Canvas: two images + border between + outer border
    total_width  = border + img1.width + border + img2.width + border
    total_height = border + img1.height + border

    combined = Image.new("RGB", (total_width, total_height), color=(0,0,0))  # black background
    combined.paste(img1, (border, border))
    combined.paste(img2, (border + img1.width + border, border))

    draw = ImageDraw.Draw(combined)

    # Label size: ~6% of image height
    label_size = max(40, int(img1.height * 0.06))
    font = get_font(label_size)
    margin = int(img1.height * 0.05)

    # a) on left image, b) on right image — positioned inside each image
    draw_text_with_shadow(draw, (border + margin, border + margin), "a)", font)
    draw_text_with_shadow(draw, (border + img1.width + border + margin, border + margin), "b)", font)
    max_width = 5000

    if combined.width > max_width:
        scale = max_width / combined.width
        combined = combined.resize(
            (int(combined.width * scale),
            int(combined.height * scale)),
            Image.LANCZOS
    )
    combined.save(output_path, "JPEG", quality=80, subsampling=0,     optimize=True,    dpi=(300, 300))
    print(f"Saved: {output_path}  ({combined.width}x{combined.height}px)")

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python combine_images.py image1.jpg image2.jpg [output.jpg]")
        sys.exit(1)
    img1 = sys.argv[1]
    img2 = sys.argv[2]
    out  = sys.argv[3] if len(sys.argv) > 3 else "output.jpg"
    combine_images(img1, img2, out)