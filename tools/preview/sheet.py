#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Planche de previsualisation : plusieurs heures / graines cote a cote."""
import sys
import numpy as np
import cv2
from compose import compose_face, Settings
from render import render, to_array

S = 416


def face(hour, minute, seed, st=None, data=None, aod=False, shift_k=0, is24=True):
    st = st or Settings()
    data = data or {"steps": 7087, "temp": 16, "wicon": 4, "cal": 1649, "hr": 62}
    items = compose_face(S, hour, minute, data, st, seed, aod, shift_k, is24)
    return to_array(render(items, S, dim=(0.75 if aod else 1.0)))


def grid(imgs, cols, pad=8, bg=30):
    rows = (len(imgs) + cols - 1) // cols
    h, w = imgs[0].shape[:2]
    out = np.full((rows * (h + pad) + pad, cols * (w + pad) + pad, 3), bg, np.uint8)
    for k, im in enumerate(imgs):
        r, c = divmod(k, cols)
        out[pad + r * (h + pad):pad + r * (h + pad) + h, pad + c * (w + pad):pad + c * (w + pad) + w] = im
    return out


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/sheet.png"
    times = [(10, 42), (10, 10), (7, 30), (16, 5), (23, 58), (12, 34), (19, 7), (8, 46), (21, 59)]
    imgs = []
    for k, (h, m) in enumerate(times):
        imgs.append(face(h, m, 1000 + k * 37, is24=True))
    cv2.imwrite(out, cv2.cvtColor(grid(imgs, 3), cv2.COLOR_RGB2BGR))
    print("ok", out)
