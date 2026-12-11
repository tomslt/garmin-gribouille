#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Rendu des elements composes, avec les memes primitives que la montre :
pour chaque trait, drawLine(epaisseur = moyenne entiere) entre points
successifs, puis fillCircle(rayon = w/2) sur chaque point (joints ronds).
Anti-aliasing via cairo (la montre utilise dc.setAntiAlias(true)).
"""
import math
import cairocffi as cairo
import numpy as np


def _rgb(color, dim):
    return (((color >> 16) & 255) / 255.0 * dim,
            ((color >> 8) & 255) / 255.0 * dim,
            (color & 255) / 255.0 * dim)


def draw_items(ctx, items, dim=1.0):
    ctx.set_line_cap(cairo.LINE_CAP_BUTT)
    for color, data in items:
        ctx.set_source_rgb(*_rgb(color, dim))
        for st in data:
            w = st[0]
            r = w // 2
            n = (len(st) - 1) // 2
            ctx.set_line_width(w)
            for k in range(n - 1):
                p = 1 + 2 * k
                ctx.move_to(st[p] + 0.5, st[p + 1] + 0.5)
                ctx.line_to(st[p + 2] + 0.5, st[p + 3] + 0.5)
                ctx.stroke()
            for k in range(n):
                p = 1 + 2 * k
                ctx.arc(st[p] + 0.5, st[p + 1] + 0.5, r + 0.5, 0, 2 * math.pi)
                ctx.fill()


def render(items, S, dim=1.0, bezel=True):
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, S, S)
    ctx = cairo.Context(surf)
    ctx.set_source_rgb(0, 0, 0)
    ctx.paint()
    draw_items(ctx, items, dim)
    if bezel:
        ctx.set_source_rgb(0.16, 0.16, 0.17)
        ctx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
        ctx.rectangle(0, 0, S, S)
        ctx.arc(S / 2.0, S / 2.0, S / 2.0, 0, 2 * math.pi)
        ctx.fill()
    return surf


def to_array(surf):
    """Image RGB uint8 (H, W, 3)."""
    surf.flush()
    w = surf.get_width()
    h = surf.get_height()
    buf = np.frombuffer(surf.get_data(), dtype=np.uint8).reshape(h, surf.get_stride() // 4, 4)
    return buf[:, :w, [2, 1, 0]].copy()


def save_png(surf, path):
    surf.write_to_png(path)
