#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Gribouille - moteur de reference (port Python 1:1 de l'algorithme Monkey C).

Ce fichier reproduit exactement la logique de source/*.mc :
  - meme generateur pseudo-aleatoire (Park-Miller, methode de Schrage),
  - memes squelettes de chiffres et d'icones,
  - meme ordre de consommation des nombres aleatoires,
  - meme lissage (Chaikin avec coins preserves), meme mise en page.

Il sert a :
  1. previsualiser le cadran en 416x416 sans le SDK Garmin,
  2. regler le style des chiffres,
  3. verifier les regles AMOLED Always-On (luminance, pixels, 3 minutes).

Seule difference attendue avec la montre : Monkey C calcule en flottants
32 bits (ici 64 bits) et le moteur de rendu anti-aliasing n'est pas
identique a pixel pres. La geometrie est la meme.
"""
import math

M = 2147483647
DEG = 0.017453292   # identique a Cst.DEG (source/Rng.mc)


# --------------------------------------------------------------------------
# Generateur pseudo-aleatoire deterministe (identique a source/Rng.mc)
# --------------------------------------------------------------------------
class Rng:
    def __init__(self, s=1):
        self.s = 1
        self.seed(s)

    def seed(self, s):
        v = s % (M - 1)
        if v < 0:
            v = -v
        self.s = v + 1
        self.next()
        self.next()

    def next(self):
        s = self.s
        hi = s // 127773
        lo = s % 127773
        t = 16807 * lo - 2836 * hi
        if t <= 0:
            t += M
        self.s = t
        return t

    def f(self):
        """Flottant dans [0, 1), exact en flottant 32 bits (division par 2^24)."""
        return (self.next() % 16777216) / 16777216.0

    def r(self, a):
        """Flottant dans [-a, a]."""
        return (self.f() * 2.0 - 1.0) * a

    def i(self, n):
        """Entier dans [0, n-1]."""
        return self.next() % n


def rnd(v):
    """Arrondi identique a Monkey C : (v + 0.5).toNumber() (troncature)."""
    if v >= 0:
        return int(v + 0.5)
    return -int(-v + 0.5)


# --------------------------------------------------------------------------
# Constructeur de traits (identique a source/Sketch.mc)
# Un trait = liste plate [x, y, w, c, x, y, w, c, ...] en unites "em"
# (hauteur du chiffre = 1, y vers le bas). w = multiplicateur d'epaisseur,
# c = 1 si le point est un coin (preserve par le lissage).
# --------------------------------------------------------------------------
class Sketch:
    def __init__(self, rng, irr):
        self.rng = rng
        self.irr = irr
        self.jit = 0.020 * irr
        self.strokes = []
        self.cur = []
        self.curw = 1.0
        self.lx = 0.0
        self.ly = 0.0
        self.minx = 99.0
        self.maxx = -99.0
        self.miny = 99.0
        self.maxy = -99.0

    def begin(self):
        """Nouveau trait : le feutre se pose, avec sa propre pression."""
        self.cur = []
        self.curw = 1.0 + self.rng.r(0.06)

    def end(self):
        self.strokes.append(self.cur)
        self.cur = []

    def put(self, x, y, c):
        self.cur.extend([x, y, self.curw, c])
        self.lx = x
        self.ly = y
        if x < self.minx:
            self.minx = x
        if x > self.maxx:
            self.maxx = x
        if y < self.miny:
            self.miny = y
        if y > self.maxy:
            self.maxy = y

    def p(self, x, y, c=0):
        # un seul tirage pour les deux tremblements (12 bits chacun)
        t = self.rng.next()
        jx = ((t & 4095) / 2048.0 - 1.0) * self.jit
        jy = (((t >> 12) & 4095) / 2048.0 - 1.0) * self.jit
        self.put(x + jx, y + jy, c)

    def dot(self, x, y):
        """Point de feutre : un micro-trait epais."""
        jx = self.rng.r(0.015)
        jy = self.rng.r(0.015)
        ex = self.rng.r(0.008)
        self.curw = 1.25
        self.put(x + jx, y + jy, 0)
        self.put(x + jx + 0.012 + ex, y + jy + ex, 0)
        self.lx = x
        self.ly = y

    def seg(self, x, y, n, c=0):
        """Ligne presque droite vers (x, y) avec n points intermediaires qui tremblent."""
        x0 = self.lx
        y0 = self.ly
        dx = x - x0
        dy = y - y0
        ln = math.sqrt(dx * dx + dy * dy)
        if ln < 0.001:
            ln = 0.001
        nx = -dy / ln
        ny = dx / ln
        for k in range(1, n + 1):
            t = k / (n + 1.0)
            off = self.rng.r(0.016 * self.irr)
            self.put(x0 + dx * t + nx * off, y0 + dy * t + ny * off, 0)
        self.p(x, y, c)

    def arc(self, cx, cy, rx, ry, a0, a1, n, egg, skip_first, c_end, close=False):
        """Arc d'ellipse (angles en degres, y vers le bas) avec jitter angulaire et radial.
        close=True : boucle fermee, les deux extremites restent sur l'ellipse."""
        step = (a1 - a0) / n
        k = 1 if skip_first else 0
        while k <= n:
            a = a0 + step * k
            t = self.rng.next()
            if k > 0 and k < n:
                a += ((t & 4095) / 2048.0 - 1.0) * (0.28 * self.irr) * step
            rr = 1.0 + (((t >> 12) & 4095) / 2048.0 - 1.0) * (0.05 * self.irr)
            if close and (k == 0 or k == n):
                rr = 1.0
            rad = a * DEG
            s = math.sin(rad)
            co = math.cos(rad)
            x = cx + rx * rr * (1.0 + egg * s) * co
            y = cy + ry * rr * s
            self.put(x, y, c_end if k == n else 0)
            k += 1


# --------------------------------------------------------------------------
# Bibliotheque de chiffres (identique a source/Glyphs.mc)
# --------------------------------------------------------------------------
def build_glyph(sk, ch):
    r = sk.rng
    irr = sk.irr
    if ch == '0':
        sk.begin()
        rx = 0.29 + r.r(0.03)
        ry = 0.48 + r.r(0.015)
        egg = r.r(0.12) * irr
        a0 = -100.0 + r.r(18.0)
        sweep = 362.0 + r.f() * 16.0 * irr
        n = 7 + r.i(2)
        if irr > 1.2:
            n -= 1
        if irr < 0.8:
            n += 2
        sk.arc(0.30, 0.50, rx, ry, a0, a0 - sweep, n, egg, False, 0, True)
        sk.end()
    elif ch == '1':
        sk.begin()
        if r.f() < 0.85:
            fy = 0.25 + r.r(0.05)
            sk.p(0.03, fy)
            tx = 0.24 + r.r(0.02)
            sk.p(tx, 0.0, 1)
            bx = tx - 0.05 - r.f() * 0.07
            sk.seg(bx, 1.0, 1)
        else:
            sk.p(0.16, 0.0)
            bx = 0.13 + r.r(0.03)
            sk.seg(bx, 1.0, 1)
        sk.end()
    elif ch == '2':
        sk.begin()
        rx = 0.28 + r.r(0.02)
        ry = 0.27 + r.r(0.02)
        a0 = 198.0 + r.r(10.0)
        a1 = 382.0 + r.r(10.0)
        egg = r.r(0.08) * irr
        sk.arc(0.30, 0.29, rx, ry, a0, a1, 5, egg, False, 0)
        sk.p(0.33, 0.67)
        sk.p(0.03, 0.98, 1)
        ex = 0.66 + r.f() * 0.10
        ey = 0.96 + r.r(0.03)
        sk.seg(ex, ey, 1)
        sk.end()
    elif ch == '3':
        sk.begin()
        rx = 0.25 + r.r(0.02)
        ry = 0.23 + r.r(0.02)
        a0 = 212.0 + r.r(10.0)
        a1 = 468.0 + r.r(8.0)
        cusp = 1 if r.f() < 0.75 else 0
        sk.arc(0.28, 0.26, rx, ry, a0, a1, 5, 0.0, False, cusp)
        rx = 0.29 + r.r(0.02)
        ry = 0.255 + r.r(0.02)
        a0 = -108.0 + r.r(8.0)
        a1 = 152.0 + r.r(10.0)
        sk.arc(0.29, 0.73, rx, ry, a0, a1, 5, 0.0, True, 0)
        sk.end()
    elif ch == '4':
        if r.f() < 0.7:
            sk.begin()
            sk.p(0.46, 0.0)
            sk.seg(0.02, 0.66, 1, 1)
            ey = 0.64 + r.r(0.02)
            sk.seg(0.68, ey, 1)
            sk.end()
            sk.begin()
            sy = 0.22 + r.f() * 0.14
            sk.p(0.52, sy)
            ex = 0.50 + r.r(0.03)
            sk.seg(ex, 1.0, 1)
            sk.end()
        else:
            sk.begin()
            sk.p(0.07, 0.0)
            sk.seg(0.04, 0.60, 1, 1)
            sk.seg(0.66, 0.60, 1)
            sk.end()
            sk.begin()
            sy = 0.10 + r.f() * 0.12
            sk.p(0.49, sy)
            ex = 0.48 + r.r(0.03)
            sk.seg(ex, 1.0, 1)
            sk.end()
    elif ch == '5':
        one = r.f() < 0.4
        sk.begin()
        if one:
            sk.p(0.58, 0.0)
            sk.p(0.12, 0.02, 1)
        else:
            sk.p(0.12, 0.02)
        sk.seg(0.08, 0.46, 1, 1)
        rx = 0.28 + r.r(0.02)
        ry = 0.27 + r.r(0.02)
        a0 = -125.0 + r.r(8.0)
        a1 = 160.0 + r.r(10.0)
        egg = r.r(0.08) * irr
        sk.arc(0.29, 0.70, rx, ry, a0, a1, 5, egg, False, 0)
        sk.end()
        if not one:
            sk.begin()
            sk.p(0.12, 0.02)
            ex = 0.58 + r.r(0.04)
            sk.seg(ex, 0.0, 1)
            sk.end()
    elif ch == '6':
        sk.begin()
        sk.p(0.50, 0.03)
        sk.p(0.24, 0.15)
        sk.p(0.07, 0.45)
        rx = 0.27 + r.r(0.02)
        ry = 0.26 + r.r(0.02)
        a0 = 172.0 + r.r(8.0)
        a1 = -150.0 + r.r(15.0)
        egg = r.r(0.06) * irr
        sk.arc(0.30, 0.72, rx, ry, a0, a1, 6, egg, False, 0)
        sk.end()
    elif ch == '7':
        sk.begin()
        sk.p(0.03, 0.05)
        sk.p(0.60, 0.02, 1)
        mx = 0.42 + r.r(0.03)
        sk.p(mx, 0.48)
        sk.p(0.21, 1.0)
        sk.end()
        if r.f() < 0.08 * irr:
            sk.begin()
            sk.p(0.24, 0.53)
            sk.seg(0.56, 0.50, 0)
            sk.end()
    elif ch == '8':
        if r.f() < 0.5:
            sk.begin()
            a0 = -60.0 + r.r(30.0)
            rx = 0.21 + r.r(0.02)
            sw = 364.0 + r.f() * 14.0
            egg = r.r(0.10)
            sk.arc(0.28, 0.25, rx, 0.235, a0, a0 - sw, 6, egg, False, 0, True)
            sk.end()
            sk.begin()
            a0 = -70.0 + r.r(30.0)
            rx = 0.28 + r.r(0.02)
            sw = 364.0 + r.f() * 14.0
            egg = r.r(0.10)
            sk.arc(0.28, 0.72, rx, 0.27, a0, a0 - sw, 7, egg, False, 0, True)
            sk.end()
        else:
            sk.begin()
            pts = EIGHT
            for k in range(16):
                sk.p(pts[2 * k], pts[2 * k + 1])
            sk.end()
    elif ch == '9':
        sk.begin()
        a0 = -15.0 + r.r(10.0)
        rx = 0.25 + r.r(0.02)
        ry = 0.25 + r.r(0.02)
        egg = r.r(0.08)
        sk.arc(0.27, 0.27, rx, ry, a0, a0 - 365.0, 6, egg, False, 1, True)
        if r.f() < 0.7:
            ex = 0.44 + r.r(0.04)
            sk.seg(ex, 1.0, 1)
            sk.end()
        else:
            sk.end()
            sk.begin()
            sk.p(0.52, 0.10)
            ex = 0.45 + r.r(0.04)
            sk.seg(ex, 1.0, 1)
            sk.end()
    elif ch == ':':
        sk.begin()
        sk.dot(0.05, 0.33)
        sk.end()
        sk.begin()
        sk.dot(0.05, 0.69)
        sk.end()
    elif ch == 'd':  # symbole degre
        sk.begin()
        a0 = -90.0 + r.r(30.0)
        sk.arc(0.15, 0.17, 0.15, 0.16, a0, a0 - 370.0, 6, 0.0, False, 0, True)
        sk.end()
    elif ch == '-':
        sk.begin()
        sk.p(0.02, 0.56)
        ey = 0.53 + r.r(0.03)
        sk.seg(0.30, ey, 0)
        sk.end()


EIGHT = [0.47, 0.13, 0.38, 0.02, 0.20, 0.02, 0.07, 0.15, 0.11, 0.33,
         0.28, 0.46, 0.47, 0.58, 0.55, 0.78, 0.44, 0.96, 0.20, 0.98,
         0.04, 0.82, 0.10, 0.62, 0.27, 0.48, 0.45, 0.35, 0.49, 0.18,
         0.44, 0.07]


# --------------------------------------------------------------------------
# Icones dessinees a la main (identique a source/Icons.mc)
# Unites : hauteur de l'icone = 1.
# --------------------------------------------------------------------------
ICON_SHOE = 0
ICON_FLAME = 1
ICON_HEART = 2
ICON_SUN = 3
ICON_PARTLY = 4
ICON_CLOUD = 5
ICON_RAIN = 6
ICON_SNOW = 7
ICON_STORM = 8
ICON_FOG = 9
ICON_WIND = 10
ICON_MOON = 11
ICON_MOON_CLOUD = 12
ICON_UNKNOWN = 13

SHOE = [0.10, 0.12, 0.03, 0.50, 0.05, 0.86, 1.06, 0.86, 1.10, 0.68,
        0.94, 0.57, 0.64, 0.47, 0.50, 0.28, 0.43, 0.10, 0.12, 0.13]
SHOE_C = [0, 0, 1, 1, 0, 0, 0, 0, 1, 0]
FLAME = [0.42, 0.99, 0.10, 0.82, 0.03, 0.56, 0.17, 0.30, 0.38, 0.0,
         0.62, 0.30, 0.79, 0.55, 0.75, 0.83, 0.43, 0.99]
FLAME_C = [0, 0, 0, 0, 1, 0, 0, 0, 0]
FLAME_IN = [0.41, 0.90, 0.27, 0.73, 0.40, 0.47, 0.54, 0.73, 0.43, 0.90]
FLAME_IN_C = [0, 0, 1, 0, 0]
HEART = [0.46, 0.98, 0.13, 0.64, 0.0, 0.34, 0.09, 0.09, 0.26, 0.02,
         0.42, 0.16, 0.47, 0.30, 0.53, 0.15, 0.70, 0.02, 0.87, 0.09,
         0.94, 0.34, 0.81, 0.64, 0.48, 0.98]
HEART_C = [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]
CLOUD = [0.17, 0.88, 0.04, 0.73, 0.12, 0.53, 0.30, 0.50, 0.37, 0.31,
         0.57, 0.23, 0.73, 0.35, 0.77, 0.47, 0.93, 0.52, 1.0, 0.70,
         0.89, 0.88, 0.20, 0.89]
CLOUD_C = [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0]
MOON = [0.70, 0.10, 0.30, 0.10, 0.07, 0.45, 0.28, 0.86, 0.72, 0.90,
        0.44, 0.68, 0.37, 0.42, 0.50, 0.22, 0.71, 0.12]
MOON_C = [0, 0, 0, 0, 1, 0, 0, 0, 0]
QMARK = [0.18, 0.28, 0.30, 0.06, 0.55, 0.04, 0.70, 0.22, 0.62, 0.42,
         0.47, 0.52, 0.45, 0.68]


def poly(sk, pts, corners, sx, sy, ox, oy):
    """Ajoute un trait passant par une liste de points (avec jitter)."""
    n = len(pts) // 2
    sk.begin()
    for k in range(n):
        c = corners[k] if corners is not None else 0
        sk.p(ox + pts[2 * k] * sx, oy + pts[2 * k + 1] * sy, c)
    sk.end()


def cloud(sk, sx, sy, ox, oy):
    poly(sk, CLOUD, CLOUD_C, sx, sy, ox, oy)


def sun(sk, cx, cy, rad, a0, a1, rays, ray0, ray1):
    r = sk.rng
    sk.begin()
    st = r.r(20.0)
    sk.arc(cx, cy, rad, rad, a0 + st, a1 + st, 6, 0.0, False, 0, (a0 - a1) > 359.0)
    sk.end()
    if rays > 0:
        step = (a1 - a0) / rays
        for k in range(rays):
            a = (a0 + step * (k + 0.5) + r.r(8.0)) * DEG
            co = math.cos(a)
            si = math.sin(a)
            sk.begin()
            sk.p(cx + co * ray0, cy + si * ray0)
            sk.p(cx + co * ray1, cy + si * ray1)
            sk.end()


def build_icon(sk, icon):
    """Construit l'icone. Retourne rien : les traits sont dans sk.strokes."""
    r = sk.rng
    if icon == ICON_SHOE:
        poly(sk, SHOE, SHOE_C, 1.0, 1.0, 0.0, 0.0)
        sk.begin()
        sk.p(0.05, 0.72)
        sk.seg(1.07, 0.73, 1)
        sk.end()
    elif icon == ICON_FLAME:
        poly(sk, FLAME, FLAME_C, 1.0, 1.0, 0.0, 0.0)
        poly(sk, FLAME_IN, FLAME_IN_C, 1.0, 1.0, 0.0, 0.0)
    elif icon == ICON_HEART:
        poly(sk, HEART, HEART_C, 1.0, 1.0, 0.0, 0.0)
    elif icon == ICON_SUN:
        sun(sk, 0.50, 0.50, 0.21, -90.0, -460.0, 8, 0.33, 0.49)
    elif icon == ICON_PARTLY:
        sun(sk, 0.32, 0.34, 0.16, 100.0, 350.0, 4, 0.24, 0.36)
        cloud(sk, 0.75, 0.75, 0.28, 0.30)
    elif icon == ICON_CLOUD:
        cloud(sk, 1.0, 1.0, 0.0, 0.0)
    elif icon == ICON_RAIN or icon == ICON_SNOW or icon == ICON_STORM:
        cloud(sk, 0.95, 0.80, 0.03, -0.15)
        if icon == ICON_RAIN:
            for k in range(3):
                x = 0.28 + k * 0.24
                sk.begin()
                sk.p(x, 0.74)
                sk.p(x - 0.08, 0.97)
                sk.end()
        elif icon == ICON_SNOW:
            for k in range(3):
                x = 0.25 + k * 0.25
                y = 0.82 + (0.1 if k == 1 else 0.0)
                sk.begin()
                sk.dot(x, y)
                sk.end()
        else:
            sk.begin()
            sk.p(0.58, 0.66)
            sk.p(0.44, 0.84, 1)
            sk.p(0.60, 0.84, 1)
            sk.p(0.46, 1.04)
            sk.end()
    elif icon == ICON_FOG:
        for k in range(3):
            y = 0.30 + k * 0.24
            sk.begin()
            sk.p(0.04 + (0.08 if k == 1 else 0.0), y)
            sk.seg(0.96, y + r.r(0.03), 2)
            sk.end()
    elif icon == ICON_WIND:
        sk.begin()
        sk.p(0.02, 0.36)
        sk.p(0.62, 0.36)
        sk.arc(0.66, 0.24, 0.12, 0.12, 90.0, -160.0, 4, 0.0, True, 0)
        sk.end()
        sk.begin()
        sk.p(0.02, 0.58)
        sk.seg(0.92, 0.58, 1)
        sk.end()
        sk.begin()
        sk.p(0.10, 0.80)
        sk.p(0.70, 0.80)
        sk.arc(0.72, 0.92, 0.12, 0.12, -90.0, 160.0, 4, 0.0, True, 0)
        sk.end()
    elif icon == ICON_MOON:
        poly(sk, MOON, MOON_C, 1.0, 1.0, 0.0, 0.0)
    elif icon == ICON_MOON_CLOUD:
        poly(sk, MOON, MOON_C, 0.60, 0.60, 0.0, 0.0)
        cloud(sk, 0.75, 0.75, 0.28, 0.30)
    else:  # ICON_UNKNOWN : point d'interrogation
        poly(sk, QMARK, None, 1.0, 1.0, 0.05, 0.0)
        sk.begin()
        sk.dot(0.47, 0.90)
        sk.end()


# --------------------------------------------------------------------------
# Lissage de Chaikin avec coins preserves (identique a source/Ink.mc)
# --------------------------------------------------------------------------
def chaikin(s, iters):
    for _ in range(iters):
        n = len(s) // 4
        if n < 3:
            return s
        out = [s[0], s[1], s[2], s[3]]
        for i in range(n - 1):
            a = 4 * i
            b = a + 4
            ax, ay, aw = s[a], s[a + 1], s[a + 2]
            bx, by, bw = s[b], s[b + 1], s[b + 2]
            out.extend([ax * 0.75 + bx * 0.25, ay * 0.75 + by * 0.25, aw * 0.75 + bw * 0.25, 0])
            out.extend([ax * 0.25 + bx * 0.75, ay * 0.25 + by * 0.75, aw * 0.25 + bw * 0.75, 0])
            if i + 1 < n - 1 and s[b + 3] == 1:
                out.extend([bx, by, bw, 1])
        last = 4 * (n - 1)
        out.extend([s[last], s[last + 1], s[last + 2], s[last + 3]])
        s = out
    return s
