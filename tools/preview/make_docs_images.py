#!/usr/bin/env python3
"""Regenere les images de docs/images a partir du moteur de reference."""
import os, cv2, numpy as np
from sheet import face, grid
from compose import Settings
from icons_sheet import icon_img

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "docs", "images")
bgr = lambda im: cv2.cvtColor(im, cv2.COLOR_RGB2BGR)

# 1. apercu : plusieurs heures, palette Feutres
times = [(10, 42), (7, 30), (16, 5), (23, 58), (12, 34), (8, 46)]
cv2.imwrite(os.path.join(OUT, "apercu.png"), grid([bgr(face(h, m, 8100 + 29 * k)) for k, (h, m) in enumerate(times)], 3))

# 2. reglages : palettes, irregularite, tailles, champs
cfg = []
for pal, t in ((0, (10, 42)), (1, (8, 58)), (2, (19, 7)), (3, (16, 5)), (4, (21, 59))):
    st = Settings(); st.palette = pal; cfg.append((st, t, None, "Couleurs"))
st = Settings(); st.irregularity = 0; cfg.append((st, (23, 58), None, "Sage"))
st = Settings(); st.irregularity = 2; cfg.append((st, (23, 58), None, "Gribouillis"))
st = Settings(); st.show_steps = st.show_weather = st.show_calories = st.show_hr = False; st.size = 2; cfg.append((st, (20, 48), None, "Sans infos"))
nodata = {"steps": None, "temp": None, "wicon": 13, "cal": None, "hr": None}
st = Settings(); cfg.append((st, (9, 15), nodata, "Donnees absentes"))
imgs = [bgr(face(t[0], t[1], 8800 + 41 * k, st=st, data=d)) for k, (st, t, d, _) in enumerate(cfg)]
cv2.imwrite(os.path.join(OUT, "reglages.png"), grid(imgs, 3))

# 3. Always-On : 4 minutes consecutives
aod = [bgr(face(10, 42 + k, 9100 + k, aod=True, shift_k=10 * 60 + 42 + k)) for k in range(4)]
cv2.imwrite(os.path.join(OUT, "always-on.png"), grid(aod, 4))

# 4. icones
cv2.imwrite(os.path.join(OUT, "icones.png"), bgr(np.hstack([icon_img(i, 31 + i) for i in range(14)])))
print("images ecrites dans", os.path.abspath(OUT))
