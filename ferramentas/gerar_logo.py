"""Gera o logo do Korum Provisions no desenho dos outros logos Korum (disco escuro, brilho no alto, aro turquesa) com o
símbolo do addon: um frasco redondo de alquimia com o líquido turquesa.

    python ferramentas/gerar_logo.py      -> Media/logo.tga (64x64) e arquivo/publicar/logo-400.png
"""
import os

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
OUT_TGA = os.path.join(ROOT, "Media", "logo.tga")
OUT_PNG = os.path.join(ROOT, "arquivo", "publicar", "logo-400.png")

TEAL = (64, 230, 214)
TEAL_DIM = (38, 150, 142)
LIQUID = (64, 214, 200)
WHITE = (240, 244, 246)


def draw(n):
    """The logo drawn at n x n pixels (64 units across)."""
    u = n / 64

    def disc_mask(radius):
        m = Image.new("L", (n, n), 0)
        c = n / 2
        ImageDraw.Draw(m).ellipse((c - radius, c - radius, c + radius, c + radius), fill=255)
        return m

    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    c = n / 2
    outer = 31.2 * u
    ring = 2.4 * u
    grad = Image.new("RGBA", (n, n))
    gd = ImageDraw.Draw(grad)
    for y in range(n):
        t = y / n
        gd.line((0, y, n, y), fill=(int(24 - 14 * t), int(44 - 24 * t), int(52 - 28 * t), 255))
    img.paste(grad, (0, 0), disc_mask(outer))
    gloss = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(gloss).ellipse((c - 24 * u, 4 * u, c + 24 * u, 34 * u), fill=(255, 255, 255, 26))
    gloss = gloss.filter(ImageFilter.GaussianBlur(2 * u))
    clip = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    clip.paste(gloss, (0, 0), disc_mask(outer - ring))
    img.alpha_composite(clip)

    d = ImageDraw.Draw(img)
    d.ellipse((c - outer, c - outer, c + outer, c + outer), outline=TEAL + (255,), width=max(1, int(ring)))
    inner = outer - 5 * u
    d.ellipse((c - inner, c - inner, c + inner, c + inner), outline=TEAL_DIM + (90,), width=max(1, int(0.8 * u)))

    # the flask: a round bulb, a neck and a lip, drawn in white lines, with a soft teal glow
    bx, by, br = c, 38 * u, 12.5 * u            # bulb centre and radius
    neck_w, neck_top = 4.2 * u, 17 * u
    line = max(1, int(2.6 * u))

    # the liquid: the lower part of the bulb
    liquid = Image.new("L", (n, n), 0)
    ImageDraw.Draw(liquid).ellipse((bx - br, by - br, bx + br, by + br), fill=255)
    cut = Image.new("L", (n, n), 0)
    ImageDraw.Draw(cut).rectangle((0, by - 1.0 * u, n, n), fill=255)
    liquid = Image.composite(liquid, Image.new("L", (n, n), 0), cut)
    img.paste(Image.new("RGBA", (n, n), LIQUID + (255,)), (0, 0), liquid)

    glow = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    g2 = ImageDraw.Draw(glow)
    g2.ellipse((bx - br, by - br, bx + br, by + br), outline=TEAL + (110,), width=line * 2)
    glow = glow.filter(ImageFilter.GaussianBlur(2.2 * u))
    img.alpha_composite(glow)

    d = ImageDraw.Draw(img)
    d.ellipse((bx - br, by - br, bx + br, by + br), outline=WHITE + (255,), width=line)
    # the neck: two lines from the bulb up, and a lip across the top
    neck_bottom = by - br + 1.2 * u
    d.rectangle((bx - neck_w - line / 2, neck_top, bx - neck_w + line / 2, neck_bottom), fill=WHITE + (255,))
    d.rectangle((bx + neck_w - line / 2, neck_top, bx + neck_w + line / 2, neck_bottom), fill=WHITE + (255,))
    # cover the bulb line between the neck lines (the neck is open into the bulb)
    d.rectangle((bx - neck_w + line / 2, neck_bottom - line, bx + neck_w - line / 2, neck_bottom + 0.6 * u), fill=(16, 32, 40, 255))
    d.rounded_rectangle((bx - neck_w - 3.4 * u, neck_top - 2.6 * u, bx + neck_w + 3.4 * u, neck_top + 0.8 * u),
                        radius=1.2 * u, fill=WHITE + (255,))
    # a bubble in the liquid
    d.ellipse((bx - 6.5 * u, by - 4.5 * u, bx - 3.5 * u, by - 1.5 * u), fill=WHITE + (255,))
    return img


def main():
    draw(64 * 8).resize((64, 64), Image.LANCZOS).save(OUT_TGA, format="TGA", rle=False)
    os.makedirs(os.path.dirname(OUT_PNG), exist_ok=True)
    big = draw(400 * 4).resize((400, 400), Image.LANCZOS)
    bg = Image.new("RGBA", (400, 400), (10, 13, 16, 255))
    bg.alpha_composite(big)
    bg.convert("RGB").save(OUT_PNG)
    print("ok:", os.path.normpath(OUT_TGA), os.path.normpath(OUT_PNG))


if __name__ == "__main__":
    main()
