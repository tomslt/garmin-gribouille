#!/usr/bin/env python3
"""Rend les appels de dessin enregistres par le mini-simulateur (vrai code Monkey C)."""
import json, sys, math
import cairocffi as cairo
import numpy as np, cv2
from render import to_array

S = 416
frames = json.load(open(sys.argv[1]))
imgs = []
for fr in frames:
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, S, S)
    ctx = cairo.Context(surf)
    ctx.set_line_cap(cairo.LINE_CAP_BUTT)
    col = (1, 1, 1); w = 1
    for c in fr["calls"]:
        if c[0] == "clear":
            ctx.set_source_rgb(0, 0, 0); ctx.paint()
        elif c[0] == "c":
            v = c[1]; col = (((v >> 16) & 255) / 255, ((v >> 8) & 255) / 255, (v & 255) / 255)
        elif c[0] == "w":
            w = c[1]
        elif c[0] == "l":
            ctx.set_source_rgb(*col); ctx.set_line_width(w)
            ctx.move_to(c[1] + .5, c[2] + .5); ctx.line_to(c[3] + .5, c[4] + .5); ctx.stroke()
        elif c[0] == "o":
            ctx.set_source_rgb(*col); ctx.arc(c[1] + .5, c[2] + .5, c[3] + .5, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgb(0.16, 0.16, 0.17); ctx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    ctx.rectangle(0, 0, S, S); ctx.arc(S / 2, S / 2, S / 2, 0, 2 * math.pi); ctx.fill()
    img = cv2.cvtColor(to_array(surf), cv2.COLOR_RGB2BGR)
    label = fr["label"]
    bar = np.full((34, S, 3), 30, np.uint8)
    cv2.putText(bar, label[:44], (8, 23), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (235, 235, 235), 1, cv2.LINE_AA)
    imgs.append(np.vstack([bar, img]))
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 4
rows = (len(imgs) + cols - 1) // cols
h, wd = imgs[0].shape[:2]
out = np.full((rows * (h + 8) + 8, cols * (wd + 8) + 8, 3), 18, np.uint8)
for k, im in enumerate(imgs):
    r, c = divmod(k, cols)
    out[8 + r * (h + 8):8 + r * (h + 8) + h, 8 + c * (wd + 8):8 + c * (wd + 8) + wd] = im
cv2.imwrite(sys.argv[2], out)
print("ok", len(imgs), "images")
