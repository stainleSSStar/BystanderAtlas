"""Arkusz do obejrzenia: mapa, siatka co 50 px i znalezione numery (pierscien + odczyt)."""
import json, sys
from PIL import Image, ImageDraw, ImageFont
data, out, names = json.load(open(sys.argv[1])), sys.argv[2], sys.argv[3:]
Z, col = 1.75, 2
W = int(512 * Z)
o = Image.new("RGB", (W * col, W * -(-len(names) // col)))
f, s = ImageFont.load_default(15), ImageFont.load_default(11)
for i, n in enumerate(names):
    e = data[n]
    im = Image.open(e["img"]).convert("RGB").resize((W, W), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    for g in range(50, 512, 50):
        d.line([(g * Z, 0), (g * Z, W)], fill=(70, 70, 70)); d.line([(0, g * Z), (W, g * Z)], fill=(70, 70, 70))
        d.text((g * Z + 1, 0), str(g), fill=(0, 255, 255), font=s); d.text((0, g * Z), str(g), fill=(0, 255, 255), font=s)
    for kind, c in (("marks", (255, 0, 255)), ("extra", (255, 60, 0))):
        for m in e[kind]:
            x, y = m[1] * Z, m[2] * Z
            d.ellipse([x - 14, y - 14, x + 14, y + 14], outline=c, width=2); d.text((x + 14, y - 18), m[0], fill=(255, 255, 0) if kind == "marks" else c, font=f)
    d.text((40, W - 22), n + " brak " + " ".join(e["miss"]), fill=(0, 255, 0), font=f)
    o.paste(im, (i % col * W, i // col * W))
o.save(out)
