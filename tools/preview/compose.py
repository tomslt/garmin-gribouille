#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Gribouille - composition du cadran (port 1:1 de source/Composer.mc).

Entree : taille d'ecran, heure, donnees, reglages, graine.
Sortie : liste d'elements (couleur, donnees de traits en pixels entiers),
exactement ce que la montre dessine avec drawLine + fillCircle.
"""
import math
from engine import Rng, Sketch, build_glyph, build_icon, chaikin, rnd, DEG

# ---------------------------------------------------------------- palettes
GREEN = 0x35D04A
YELLOW = 0xFFD21F
CYAN = 0x26A6FF
VIOLET = 0xA855F7
CORAL = 0xFF4F4F
ORANGE = 0xFF8C1A
PINK = 0xFF5FB0
TURQ = 0x2EE6C8
BLUE = 0x2E9BFF
WHITE = 0xF2F2F2

PALETTES = [
    ([GREEN, YELLOW, CYAN, VIOLET, CORAL, ORANGE], CORAL),  # 0 Feutres
    ([CORAL, ORANGE, YELLOW, PINK], ORANGE),                # 1 Chaud
    ([CYAN, VIOLET, GREEN, TURQ], CYAN),                    # 2 Froid
    ([BLUE], CORAL),                                        # 3 Bleu
    ([WHITE], CORAL),                                       # 4 Blanc
]
PALETTE_NAMES = ["Feutres", "Chaud", "Froid", "Bleu", "Blanc"]

IRR_LEVELS = [0.55, 1.0, 1.5]        # Sage, Normal, Gribouillis
ITERS_BIG = [1, 0, 0]                # lissage des grands chiffres par niveau
ITERS_SMALL = [1, 0, 0]              # lissage des petits chiffres par niveau
ITERS_ICON = 1                       # lissage des icones
SIZE_LEVELS = [0.86, 1.0, 1.10]      # Petite, Moyenne, Grande

# ------------------------------------------------------- constantes de mise en page
TIME_H = 0.350          # hauteur nominale des chiffres / largeur ecran
TIME_W = 0.066          # epaisseur du feutre (em)
AOD_W = 0.050           # epaisseur en Always-On (em de l'heure reduite)
AOD_SCALE = 0.58        # taille de l'heure en Always-On / taille normale
AOD_GAP = 0.010         # marge entre position haute et basse / largeur ecran
SMALL_H = 0.080         # hauteur des petits chiffres / largeur ecran
SMALL_W = 0.110         # epaisseur des petits traits (em)
ICON_SCALE = 0.86       # taille des icones relativement aux petits chiffres
ROW_TOP = 0.205         # centre de la ligne du haut / largeur ecran
ROW_BOT = 0.795         # centre de la ligne du bas
SAFE_R = 0.480          # rayon utile (marge avec le bord rond)
BAND = 0.220            # demi-hauteur max du bloc horaire si infos affichees


class Mark:
    __slots__ = ("strokes", "a0", "b0", "c0", "d0", "gx", "gy",
                 "minx", "maxx", "miny", "maxy", "wm", "cx", "dy", "color", "data")

    def __init__(self):
        self.strokes = None
        self.data = None
        self.color = 0
        self.cx = 0.0


def make_mark(rng, seed, is_icon, code, irr, var, sc):
    """Construit un chiffre ou une icone et sa transformation locale."""
    rng.seed(seed)
    k = irr * var
    sx = 1.0 + rng.r(0.08 * k)
    sy = 1.0 + rng.r(0.10 * k)
    rot = rng.r(5.0 * k) * DEG
    sh = rng.r(0.08 * k)
    dy = rng.r(0.055 * k)
    wm = 1.0 + rng.r(0.08)
    sk = Sketch(rng, irr)
    if is_icon:
        build_icon(sk, code)
    else:
        build_glyph(sk, chr(code))
    m = Mark()
    m.strokes = sk.strokes
    minx = sk.minx
    maxx = sk.maxx
    miny = sk.miny
    maxy = sk.maxy
    if minx > maxx:
        minx = 0.0
        maxx = 0.0
        miny = 0.0
        maxy = 0.0
    m.gx = (minx + maxx) * 0.5
    m.gy = (miny + maxy) * 0.5 if is_icon else 0.5
    co = math.cos(rot)
    si = math.sin(rot)
    m.a0 = co * sx * sc
    m.b0 = sy * (co * sh - si) * sc
    m.c0 = si * sx * sc
    m.d0 = sy * (si * sh + co) * sc
    m.dy = dy
    m.wm = wm
    # boite englobante transformee : image des 4 coins (enveloppe sure,
    # la transformation etant lineaire), relative au centre
    hu = (maxx - minx) * 0.5
    v0 = miny - m.gy
    v1 = maxy - m.gy
    ex = abs(m.a0) * hu
    ey = abs(m.c0) * hu
    bx0 = m.b0 * v0
    bx1 = m.b0 * v1
    by0 = m.d0 * v0
    by1 = m.d0 * v1
    m.minx = min(bx0, bx1) - ex
    m.maxx = max(bx0, bx1) + ex
    m.miny = min(by0, by1) - ey
    m.maxy = max(by0, by1) + ey
    return m


def layout_line(marks, gaps):
    cur = 0.0
    n = len(marks)
    for i in range(n):
        m = marks[i]
        m.cx = cur - m.minx
        cur = m.cx + m.maxx
        if i < n - 1:
            cur += gaps[i]
    for m in marks:
        m.cx -= cur * 0.5
    return cur


def project(m, H, px0, py0, wbase, iters):
    px = px0 + H * m.cx
    py = py0 + H * m.dy
    a = H * m.a0
    b = H * m.b0
    c = H * m.c0
    d = H * m.d0
    tx = px - a * m.gx - b * m.gy
    ty = py - c * m.gx - d * m.gy
    W = H * wbase * m.wm
    data = []
    for s in m.strokes:
        sm = chaikin(s, iters)
        n = len(sm) // 4
        w = int(W * sm[2] + 0.5)
        if w < 1:
            w = 1
        out = [w]
        for i in range(0, 4 * n, 4):
            x = sm[i]
            y = sm[i + 1]
            out.append(int(a * x + b * y + tx + 0.5))
            out.append(int(c * x + d * y + ty + 0.5))
        data.append(out)
    m.data = data
    m.strokes = None


def slot_seed(main, slot, code):
    return main * 31 + slot * 7919 + code * 104729


def time_string(hour, minute, mode24):
    if not mode24:
        hour = hour % 12
        if hour == 0:
            hour = 12
    mm = ("0" + str(minute)) if minute < 10 else str(minute)
    return str(hour) + ":" + mm


class Settings:
    def __init__(self):
        self.show_steps = True
        self.show_weather = True
        self.show_calories = True
        self.show_hr = True
        self.palette = 0
        self.irregularity = 1
        self.size = 1
        self.fmt = 0          # 0 auto, 1 = 12 h, 2 = 24 h


def compose_time(S, text, seed, st, aod, shift_k, has_rows):
    """Compose l'heure. Retourne (marks, H)."""
    rng = Rng(1)
    irr = IRR_LEVELS[st.irregularity]
    marks = []
    gaps = []
    for i, ch in enumerate(text):
        code = ord(ch)
        m = make_mark(rng, slot_seed(seed, i, code), False, code, irr, 1.0, 1.0)
        marks.append(m)
    # ecarts entre caracteres (aleatoires mais reproductibles)
    rng.seed(seed + 4441)
    for i in range(len(marks) - 1):
        colon = text[i] == ':' or text[i + 1] == ':'
        g = (0.12 if colon else 0.16) + rng.r(0.035 * irr)
        gaps.append(g)
    layout_line(marks, gaps)
    # taille : cible, puis contraintes cercle et bande verticale
    H = S * TIME_H * SIZE_LEVELS[st.size]
    pad = TIME_W * 0.6
    need_c = 0.0
    need_v = 0.0
    for m in marks:
        for xx in (m.cx + m.minx, m.cx + m.maxx):
            for yy in (m.dy + m.miny, m.dy + m.maxy):
                dd = math.sqrt(xx * xx + yy * yy) + pad
                if dd > need_c:
                    need_c = dd
                vv = abs(yy) + pad
                if vv > need_v:
                    need_v = vv
    lim = S * SAFE_R / need_c
    if lim < H:
        H = lim
    if has_rows:
        lim = S * BAND / need_v
        if lim < H:
            H = lim
    # couleurs
    pal, accent = PALETTES[st.palette]
    rng.seed(seed + 9001)
    order = list(range(len(pal)))
    for i in range(len(order) - 1, 0, -1):
        j = rng.i(i + 1)
        order[i], order[j] = order[j], order[i]
    ci = 0
    colors = []
    for i, ch in enumerate(text):
        if ch == ':':
            colors.append(-1)
        else:
            colors.append(pal[order[ci % len(pal)]])
            ci += 1
    # position (+ anti-marquage en Always-On : alternance haut / bas,
    # les deux zones sont disjointes donc aucun pixel ne reste allume
    # plus d'une minute d'affilee)
    cx = S * 0.5
    cy = S * 0.5
    wb = TIME_W
    if aod:
        H = H * AOD_SCALE
        wb = AOD_W
        half = need_v * H + S * AOD_GAP
        if shift_k % 2 == 0:
            cy -= half
        else:
            cy += half
    out = []
    for i, m in enumerate(marks):
        project(m, H, cx, cy, wb, ITERS_BIG[st.irregularity])
        if colors[i] == -1:
            # deux points du separateur : deux couleurs differentes
            c1 = pal[rng.i(len(pal))]
            c2 = c1
            if len(pal) > 1:
                while c2 == c1:
                    c2 = pal[rng.i(len(pal))]
            out.append((c1, [m.data[0]]))
            out.append((c2, [m.data[1]]))
        else:
            out.append((colors[i], m.data))
    return out, H


def item_marks(rng, seed, slot0, icon, text, irr):
    """Construit [icone, chiffres...] d'une donnee + les ecarts associes."""
    marks = [make_mark(rng, slot_seed(seed, slot0, 200 + icon), True, icon, irr, 0.5, ICON_SCALE)]
    gaps = [0.16]
    for k, ch in enumerate(text):
        code = ord(ch)
        marks.append(make_mark(rng, slot_seed(seed, slot0 + 1 + k, code), False, code, irr, 0.5, 1.0))
        gaps.append(0.12)
    return marks, gaps


def compose_row(S, seed, items, row_y, slot0, st):
    """items : liste de (icone, texte). Retourne la liste (couleur, data)."""
    if not items:
        return []
    rng = Rng(1)
    irr = IRR_LEVELS[st.irregularity] * 0.6
    pal, accent = PALETTES[st.palette]
    marks = []
    gaps = []
    kinds = []
    for idx, (icon, text) in enumerate(items):
        ms, gs = item_marks(rng, seed, slot0 + idx * 10, icon, text, irr)
        if marks:
            gaps[-1] = 0.55
        marks.extend(ms)
        gaps.extend(gs)
        kinds.extend([1] + [0] * len(text))
    total = layout_line(marks, gaps)
    H = S * SMALL_H
    # largeur disponible a cette hauteur (corde du cercle)
    yfar = abs(row_y - 0.5) * S + H * 0.6
    half = math.sqrt(max(0.0, (S * SAFE_R) ** 2 - yfar * yfar))
    if total * H > 2 * half:
        H = 2 * half / total
    out = []
    for m, kd in zip(marks, kinds):
        project(m, H, S * 0.5, S * row_y, SMALL_W, ITERS_ICON if kd == 1 else ITERS_SMALL[st.irregularity])
        out.append((accent if kd == 1 else WHITE, m.data))
    return out


def compose_face(S, hour, minute, data, st, seed, aod=False, shift_k=0, is24=True):
    """data : dict steps, cal, hr, temp (int ou None), wicon."""
    mode24 = is24 if st.fmt == 0 else (st.fmt == 2)
    text = time_string(hour, minute, mode24)
    top = []
    bot = []
    if not aod:
        if st.show_steps:
            top.append((0, fmt_val(data.get("steps"))))
        if st.show_weather:
            t = data.get("temp")
            top.append((data.get("wicon", 13), (fmt_val(t) + "d")))
        if st.show_calories:
            bot.append((1, fmt_val(data.get("cal"))))
        if st.show_hr:
            bot.append((2, fmt_val(data.get("hr"))))
    has_rows = len(top) > 0 or len(bot) > 0
    out, H = compose_time(S, text, seed, st, aod, shift_k, has_rows)
    out += compose_row(S, seed, top, ROW_TOP, 10, st)
    out += compose_row(S, seed, bot, ROW_BOT, 30, st)
    return out


def fmt_val(v):
    if v is None:
        return "--"
    return str(v)
