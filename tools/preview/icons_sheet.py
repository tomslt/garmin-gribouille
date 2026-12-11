#!/usr/bin/env python3
"""Planche des icones et des petits chiffres agrandis (controle de lisibilite)."""
import sys, cv2, numpy as np
from compose import make_mark, project, ICON_SCALE, SMALL_W
from engine import Rng
from render import render, to_array

def icon_img(icon, seed, size=150, irr=0.6):
    rng = Rng(1)
    m = make_mark(rng, seed, True, icon, irr, 0.5, ICON_SCALE)
    H = size * 0.62
    m.cx = 0.0; 
    project(m, H, size/2, size/2, SMALL_W, 1)
    return to_array(render([(0xFF4F4F, m.data)], size, bezel=False))

if __name__ == "__main__":
    rows = []
    for seed in (11, 222):
        rows.append(np.hstack([icon_img(i, seed + i) for i in range(14)]))
    cv2.imwrite(sys.argv[1], cv2.cvtColor(np.vstack(rows), cv2.COLOR_RGB2BGR))
