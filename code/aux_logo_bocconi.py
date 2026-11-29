"""Crea due loghi per le slide a partire dallo stemma dell'Universita' Bocconi
(Wikimedia Commons, "Universita Bocconi, coat of arms.png", CC BY-SA 4.0, autore:
Universita' Bocconi). Lo stemma viene reso monocromatico e affiancato dalla scritta
"UNIVERSITÀ / BOCCONI":
  bocconi_logo_blue.png  -> stemma e scritta in #0948AA (prima slide, in alto a sinistra)
  bocconi_logo_white.png -> stemma e scritta in bianco (footer blu di ogni slide)
Uso: python code/aux_logo_bocconi.py <stemma.png> <cartella_output>
Modifica dell'opera originale: ricolorazione e aggiunta della scritta (da dichiarare
nei crediti, licenza CC BY-SA 4.0)."""
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageOps

SRC, OUT = sys.argv[1], sys.argv[2]
BLUE = (9, 72, 170)
WHITE = (255, 255, 255)
FONT = '/usr/share/fonts/truetype/crosextra/Caladea-Bold.ttf'  # serif, metrica di Cambria

# --- maschera dello stemma: le parti scure/colorate diventano piene, quelle chiare trasparenti ---
im = Image.open(SRC).convert('RGBA')
alpha = im.getchannel('A')
lum = ImageOps.grayscale(im.convert('RGB'))
ink = ImageOps.invert(lum)                                    # 0 = bianco, 255 = nero
ink = ink.point(lambda v: max(0, min(255, int((v - 20) * 255 / 150))))  # contrasto
mask = Image.composite(ink, Image.new('L', im.size, 0), alpha)  # rispetta la trasparenza
bbox = mask.point(lambda v: 255 if v > 10 else 0).getbbox()
mask = mask.crop(bbox)

H = 600                                                       # altezza del logo in px
emb = mask.resize((round(mask.width * H / mask.height), H), Image.LANCZOS)

def logo(colour, name):
    f1 = ImageFont.truetype(FONT, int(H * 0.25))              # UNIVERSITÀ
    f2 = ImageFont.truetype(FONT, int(H * 0.42))              # BOCCONI
    t1, t2 = 'UNIVERSITÀ', 'BOCCONI'
    d = ImageDraw.Draw(Image.new('L', (1, 1)))
    w1 = d.textlength(t1, font=f1); w2 = d.textlength(t2, font=f2)
    # spaziatura tra le lettere di "UNIVERSITÀ" per allinearla alla larghezza di "BOCCONI"
    sp = max(0.0, (w2 - w1) / (len(t1) - 1))
    gap, rule = int(H * 0.16), max(4, int(H * 0.012))
    W = emb.width + 2 * gap + rule + int(w2) + 8
    canvas = Image.new('RGBA', (W, H), colour + (0,))
    a = Image.new('L', (W, H), 0)
    a.paste(emb, (0, 0))
    dr = ImageDraw.Draw(a)
    x0 = emb.width + gap
    dr.rectangle([x0, int(H * 0.08), x0 + rule, int(H * 0.92)], fill=255)  # filetto verticale
    x = x0 + rule + gap
    y1, y2 = int(H * 0.12), int(H * 0.42)
    cx = x
    for ch in t1:
        dr.text((cx, y1), ch, font=f1, fill=255)
        cx += d.textlength(ch, font=f1) + sp
    dr.text((x, y2), t2, font=f2, fill=255)
    canvas.putalpha(a)
    canvas.save(os.path.join(OUT, name))
    return canvas.size

print('blue', logo(BLUE, 'bocconi_logo_blue.png'))
print('white', logo(WHITE, 'bocconi_logo_white.png'))
