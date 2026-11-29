"""Loghi per le slide a partire dallo stemma e dalla scritta "Bocconi" (immagini fornite
dal gruppo, salvate in docs/presentation/figures/src_logo/).
Uscite (in <cartella_output>):
  bocconi_logo_blue.png      stemma + scritta in #0948AA, sfondo trasparente
                             -> prima slide, angolo in alto a sinistra
  bocconi_wordmark_white.png sola scritta in bianco, sfondo trasparente
                             -> footer blu (opzione predefinita)
  bocconi_wordmark_box.png   sola scritta in blu su riquadro bianco arrotondato
                             -> footer blu (alternativa)
Uso: python code/aux_logo_bocconi.py <stemma.jpg> <scritta.png> <cartella_output>"""
import sys, os
from PIL import Image, ImageOps, ImageDraw

EMB, WORD, OUT = sys.argv[1:4]
BLUE, WHITE = (9, 72, 170), (255, 255, 255)

def ink_mask(path):
    """Maschera 0-255 delle parti disegnate: alpha se presente, altrimenti quanto
    il pixel e' scuro rispetto allo sfondo bianco. Ritagliata sul contenuto."""
    im = Image.open(path)
    if im.mode in ('RGBA', 'LA') and im.getchannel('A').getextrema()[0] < 255:
        m = im.getchannel('A')
    else:
        m = ImageOps.invert(ImageOps.grayscale(im.convert('RGB')))
        # sfondo JPEG non perfettamente bianco -> 0; tratti pieni -> 255
        m = m.point(lambda v: max(0, min(255, int((v - 25) * 255 / 110))))
    return m.crop(m.point(lambda v: 255 if v > 20 else 0).getbbox())

def colorize(mask, colour):
    im = Image.new('RGBA', mask.size, colour + (0,))
    im.putalpha(mask)
    return im

def fit_h(mask, h):
    return mask.resize((round(mask.width * h / mask.height), h), Image.LANCZOS)

emb, word = ink_mask(EMB), ink_mask(WORD)

# 1) logo combinato: stemma a sinistra, scritta centrata in verticale a destra
H = 800
e = fit_h(emb, H)
w = fit_h(word, int(H * 0.40))
gap = int(H * 0.16)
a = Image.new('L', (e.width + gap + w.width, H), 0)
a.paste(e, (0, 0))
a.paste(w, (e.width + gap, (H - w.height) // 2))
colorize(a, BLUE).save(os.path.join(OUT, 'bocconi_logo_blue.png'))

# 2) sola scritta, bianca, per il banner blu
wh = fit_h(word, 300)
colorize(wh, WHITE).save(os.path.join(OUT, 'bocconi_wordmark_white.png'))

# 3) alternativa: scritta blu su riquadro bianco arrotondato
px, py = 70, 45
box = Image.new('RGBA', (wh.width + 2 * px, wh.height + 2 * py), (0, 0, 0, 0))
ImageDraw.Draw(box).rounded_rectangle([0, 0, box.width - 1, box.height - 1], radius=40, fill=WHITE + (255,))
box.alpha_composite(colorize(wh, BLUE), (px, py))
box.save(os.path.join(OUT, 'bocconi_wordmark_box.png'))
print('ok', a.size, wh.size, box.size)
