#!/usr/bin/env python3
"""
Verification Always-On (AMOLED) :
  - luminance totale < 10 % (regle System 7 / API 5+),
  - pixels allumes < 10 % (ancienne regle, par securite),
  - aucun pixel allume plus de 3 minutes consecutives.
Simule 60 minutes d'Always-On (une image par minute).
"""
import sys, math, numpy as np, cv2
from compose import compose_face, Settings
from render import render, to_array

S = 416
AOD_DIM = 0.75

def frames(st, h0, m0, minutes, regen_each_minute, seed0=4242):
    yy, xx = np.mgrid[0:S, 0:S]
    disk = (xx - S/2 + 0.5)**2 + (yy - S/2 + 0.5)**2 <= (S/2)**2
    seed = seed0
    for k in range(minutes):
        t = h0 * 60 + m0 + k
        h, m = (t // 60) % 24, t % 60
        if regen_each_minute:
            seed = seed0 + 7 * k + 1
        items = compose_face(S, h, m, {}, st, seed, aod=True, shift_k=t)
        img = to_array(render(items, S, dim=AOD_DIM, bezel=False)).astype(np.float32)
        yield img, disk

def analyse(st, regen, label, h0=10, m0=42, minutes=60):
    run = np.zeros((S, S), np.int32)
    worst_run = 0
    lum_max = 0.0
    lit_max = 0.0
    for img, disk in frames(st, h0, m0, minutes, regen):
        Y = 0.2126 * img[..., 0] + 0.7152 * img[..., 1] + 0.0722 * img[..., 2]
        lum = Y[disk].sum() / (disk.sum() * 255.0)
        lit = (img.max(axis=2) > 8)[disk].mean()
        lum_max = max(lum_max, lum)
        lit_max = max(lit_max, lit)
        on = img.max(axis=2) > 8
        run = np.where(on, run + 1, 0)
        worst_run = max(worst_run, int(run.max()))
    ok = lum_max < 0.10 and lit_max < 0.10 and worst_run <= 3
    print(f"{label:38s} luminance max {lum_max*100:5.2f} %  pixels max {lit_max*100:5.2f} %  "
          f"plus longue serie allumee {worst_run} min  -> {'OK' if ok else 'ECHEC'}")
    return ok

if __name__ == "__main__":
    allok = True
    for irr in (0, 1, 2):
        for size in (0, 1, 2):
            st = Settings(); st.irregularity = irr; st.size = size
            allok &= analyse(st, True, f"irr={irr} taille={size} redessin/min")
    st = Settings(); st.size = 2; st.irregularity = 2
    allok &= analyse(st, False, "irr=2 taille=2 SANS redessin/min")
    st = Settings(); st.palette = 4; st.size = 2
    allok &= analyse(st, True, "palette Blanc taille=2")
    allok &= analyse(st, False, "palette Blanc taille=2 SANS redessin", h0=8, m0=8)
    print("RESULTAT GLOBAL :", "OK" if allok else "ECHEC")
