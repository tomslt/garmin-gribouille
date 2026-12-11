//
// Gribouille - Composer.mc : mise en page du cadran.
//
// Transforme l'heure et les donnees en une liste de traits en pixels,
// prete a dessiner. Le calcul n'a lieu qu'aux changements (minute,
// lever de poignet, nouvelle valeur) ; entre deux, la montre redessine
// simplement les traits deja calcules.
//
import Toybox.Lang;
import Toybox.Math;

//! Un element dessine (chiffre ou icone) : traits + transformation.
class Mark {
    var strokes = null;   // traits en em (avant projection)
    var data = null;      // traits en pixels (apres projection)
    var a0 = 1.0;         // transformation locale 2x2 (em)
    var b0 = 0.0;
    var c0 = 0.0;
    var d0 = 1.0;
    var gx = 0.0;         // centre du squelette (em)
    var gy = 0.5;
    var minx = 0.0;       // boite englobante transformee, relative au centre
    var maxx = 0.0;
    var miny = 0.0;
    var maxy = 0.0;
    var wm = 1.0;         // multiplicateur d'epaisseur du feutre
    var cx = 0.0;         // position horizontale dans la ligne (em)
    var dy = 0.0;         // decalage vertical (em)

    function initialize() {
    }
}

module Composer {

    // ---- proportions (fraction de la largeur d'ecran) -----------------
    const TIME_H = 0.350;      // hauteur nominale des grands chiffres
    const TIME_W = 0.066;      // epaisseur du feutre (em)
    const AOD_W = 0.050;       // epaisseur en Always-On (em)
    const AOD_SCALE = 0.58;    // taille de l'heure en Always-On
    const AOD_GAP = 0.010;     // marge entre positions haute et basse
    const SMALL_H = 0.080;     // hauteur des petits chiffres
    const SMALL_W = 0.110;     // epaisseur des petits traits (em)
    const ICON_SCALE = 0.86;   // icones / petits chiffres
    const ROW_TOP = 0.205;     // centre de la ligne d'infos du haut
    const ROW_BOT = 0.795;     // centre de la ligne d'infos du bas
    const SAFE_R = 0.480;      // rayon utile de l'ecran rond
    const BAND = 0.220;        // demi-hauteur max de l'heure si infos

    // ---- niveaux des reglages ------------------------------------------
    const IRR_LEVELS = [0.55, 1.0, 1.5];    // Sage, Normal, Gribouillis
    const ITERS_BIG = [1, 0, 0];            // lissage grands chiffres
    const ITERS_SMALL = [1, 0, 0];          // lissage petits chiffres
    const ITERS_ICON = 1;                   // lissage des icones
    const SIZE_LEVELS = [0.86, 1.0, 1.10];  // Petite, Moyenne, Grande

    //! Graine propre a une case (position + caractere) : un chiffre
    //! inchange garde son dessin quand seul son voisin change.
    function slotSeed(main, slot, code) {
        return main * 31 + slot * 7919 + code * 104729;
    }

    //! Construit un chiffre (ou une icone) et sa transformation locale.
    //! vari : amplitude des variations globales (1 grands chiffres,
    //! 0.5 petits) ; sc : echelle (icones).
    function makeMark(rng, seed, isIcon, code, irr, vari, sc) {
        rng.setSeed(seed);
        var k = irr * vari;
        var sx = 1.0 + rng.r(0.08 * k);
        var sy = 1.0 + rng.r(0.10 * k);
        var rot = rng.r(5.0 * k) * Cst.DEG;
        var sh = rng.r(0.08 * k);
        var dy = rng.r(0.055 * k);
        var wm = 1.0 + rng.r(0.08);
        var sk = new Sketch(rng, irr);
        if (isIcon) {
            Icons.build(sk, code);
        } else {
            Glyphs.build(sk, code);
        }
        var m = new Mark();
        m.strokes = sk.strokes;
        var minx = sk.minx;
        var maxx = sk.maxx;
        var miny = sk.miny;
        var maxy = sk.maxy;
        if (minx > maxx) {
            minx = 0.0;
            maxx = 0.0;
            miny = 0.0;
            maxy = 0.0;
        }
        m.gx = (minx + maxx) * 0.5;
        m.gy = isIcon ? (miny + maxy) * 0.5 : 0.5;
        var co = Math.cos(rot);
        var si = Math.sin(rot);
        m.a0 = co * sx * sc;
        m.b0 = sy * (co * sh - si) * sc;
        m.c0 = si * sx * sc;
        m.d0 = sy * (si * sh + co) * sc;
        m.dy = dy;
        m.wm = wm;
        // boite englobante transformee : image des 4 coins (enveloppe sure,
        // la transformation etant lineaire), relative au centre
        var hu = (maxx - minx) * 0.5;
        var v0 = miny - m.gy;
        var v1 = maxy - m.gy;
        var ex = ((m.a0 < 0) ? -m.a0 : m.a0) * hu;
        var ey = ((m.c0 < 0) ? -m.c0 : m.c0) * hu;
        var bx0 = m.b0 * v0;
        var bx1 = m.b0 * v1;
        var by0 = m.d0 * v0;
        var by1 = m.d0 * v1;
        m.minx = ((bx0 < bx1) ? bx0 : bx1) - ex;
        m.maxx = ((bx0 > bx1) ? bx0 : bx1) + ex;
        m.miny = ((by0 < by1) ? by0 : by1) - ey;
        m.maxy = ((by0 > by1) ? by0 : by1) + ey;
        return m;
    }

    //! Aligne les elements de gauche a droite, centres sur 0.
    //! Retourne la largeur totale (em).
    function layoutLine(marks, gaps) {
        var cur = 0.0;
        var n = marks.size();
        for (var i = 0; i < n; i++) {
            var m = marks[i];
            m.cx = cur - m.minx;
            cur = m.cx + m.maxx;
            if (i < n - 1) {
                cur += gaps[i];
            }
        }
        var half = cur * 0.5;
        for (var i2 = 0; i2 < n; i2++) {
            var m2 = marks[i2];
            m2.cx = m2.cx - half;
        }
        return cur;
    }

    //! Projette un element en pixels : H = pixels par em, (px0, py0) =
    //! centre de la ligne, wbase = epaisseur (em), iters = lissage.
    function project(m, H, px0, py0, wbase, iters) as Void {
        var px = px0 + H * m.cx;
        var py = py0 + H * m.dy;
        var a = H * m.a0;
        var b = H * m.b0;
        var c = H * m.c0;
        var d = H * m.d0;
        var tx = px - a * m.gx - b * m.gy;
        var ty = py - c * m.gx - d * m.gy;
        var ww = H * wbase * m.wm;
        var ns = m.strokes.size();
        var data = new [ns];
        for (var j = 0; j < ns; j++) {
            var sm = Ink.chaikin(m.strokes[j], iters);
            var n4 = sm.size();
            // trait projete : [epaisseur, x0, y0, x1, y1, ...]
            var w = (ww * sm[2] + 0.5).toNumber();
            if (w < 1) {
                w = 1;
            }
            var out = new [1 + n4 / 2];
            out[0] = w;
            var o = 1;
            for (var q = 0; q < n4; q += 4) {
                var x = sm[q];
                var y = sm[q + 1];
                out[o] = (a * x + b * y + tx + 0.5).toNumber();
                out[o + 1] = (c * x + d * y + ty + 0.5).toNumber();
                o += 2;
            }
            data[j] = out;
        }
        m.data = data;
        m.strokes = null;
    }

    //! Codes de caracteres de l'heure, sans zero initial ("7:30").
    function timeCodes(hour, minute, mode24) {
        var h = hour;
        if (!mode24) {
            h = h % 12;
            if (h == 0) {
                h = 12;
            }
        }
        var codes = [];
        if (h >= 10) {
            codes.add(48 + h / 10);
        }
        codes.add(48 + h % 10);
        codes.add(58);
        codes.add(48 + minute / 10);
        codes.add(48 + minute % 10);
        return codes;
    }

    //! Codes de caracteres d'une valeur ("--" si indisponible).
    function valueCodes(v, degree) {
        var codes = [];
        if (v == null) {
            codes.add(45);
            codes.add(45);
        } else {
            var chars = v.toString().toCharArray();
            for (var i = 0; i < chars.size(); i++) {
                codes.add(chars[i].toNumber());
            }
        }
        if (degree) {
            codes.add(Glyphs.DEGREE);
        }
        return codes;
    }

    //! Compose l'heure (codes = caracteres, ex. "10:42").
    //! aod : mode Always-On (heure reduite, traits fins, position
    //! alternee haut/bas selon la parite de la minute : deux zones
    //! disjointes, aucun pixel ne reste allume plus d'une minute).
    //! Retourne [couleur, traits, couleur, traits, ...].
    function composeTime(S, codes, seed, aod, minuteKey, hasRows) {
        var rng = new Rng(1);
        var irr = IRR_LEVELS[Prefs.irregularity];
        var n = codes.size();
        var marks = new [n];
        for (var i = 0; i < n; i++) {
            marks[i] = makeMark(rng, slotSeed(seed, i, codes[i]), false, codes[i], irr, 1.0, 1.0);
        }
        // espaces entre caracteres (aleatoires mais reproductibles)
        rng.setSeed(seed + 4441);
        var gaps = new [n];
        for (var i2 = 0; i2 < n - 1; i2++) {
            var colon = (codes[i2] == 58 || codes[i2 + 1] == 58);
            gaps[i2] = (colon ? 0.12 : 0.16) + rng.r(0.035 * irr);
        }
        layoutLine(marks, gaps);

        // taille : cible, puis contraintes (cercle de l'ecran, bande)
        var H = S * TIME_H * SIZE_LEVELS[Prefs.timeSize];
        var pad = TIME_W * 0.6;
        var needC = 0.0;
        var needV = 0.0;
        for (var i3 = 0; i3 < n; i3++) {
            var m = marks[i3];
            var xs = [m.cx + m.minx, m.cx + m.maxx];
            var ys = [m.dy + m.miny, m.dy + m.maxy];
            for (var ia = 0; ia < 2; ia++) {
                for (var ib = 0; ib < 2; ib++) {
                    var xx = xs[ia];
                    var yy = ys[ib];
                    var dd = Math.sqrt(xx * xx + yy * yy) + pad;
                    if (dd > needC) {
                        needC = dd;
                    }
                    var vv = ((yy < 0) ? -yy : yy) + pad;
                    if (vv > needV) {
                        needV = vv;
                    }
                }
            }
        }
        var lim = S * SAFE_R / needC;
        if (lim < H) {
            H = lim;
        }
        if (hasRows) {
            lim = S * BAND / needV;
            if (lim < H) {
                H = lim;
            }
        }

        // couleurs : palette melangee, un feutre different par chiffre
        var pal = Palette.colors(Prefs.palette);
        var np = pal.size();
        rng.setSeed(seed + 9001);
        var order = new [np];
        for (var k = 0; k < np; k++) {
            order[k] = k;
        }
        for (var k2 = np - 1; k2 > 0; k2--) {
            var jj = rng.i(k2 + 1);
            var tmp = order[k2];
            order[k2] = order[jj];
            order[jj] = tmp;
        }

        // position
        var cx = S * 0.5;
        var cy = S * 0.5;
        var wb = TIME_W;
        if (aod) {
            H = H * AOD_SCALE;
            wb = AOD_W;
            var half = needV * H + S * AOD_GAP;
            if (minuteKey % 2 == 0) {
                cy -= half;
            } else {
                cy += half;
            }
        }

        var iters = ITERS_BIG[Prefs.irregularity];
        var out = [];
        var ci = 0;
        for (var i4 = 0; i4 < n; i4++) {
            var mk = marks[i4];
            project(mk, H, cx, cy, wb, iters);
            if (codes[i4] == 58) {
                // les deux points du separateur : deux couleurs differentes
                var c1 = pal[rng.i(np)];
                var c2 = c1;
                if (np > 1) {
                    while (c2 == c1) {
                        c2 = pal[rng.i(np)];
                    }
                }
                out.add(c1);
                out.add([mk.data[0]]);
                out.add(c2);
                out.add([mk.data[1]]);
            } else {
                out.add(pal[order[ci % np]]);
                out.add(mk.data);
                ci += 1;
            }
        }
        return out;
    }

    //! Compose une ligne d'infos : icones[i] suivie de textes[i].
    function composeRow(S, seed, icons, texts, rowY, slot0, accent) {
        var ni = icons.size();
        if (ni == 0) {
            return [];
        }
        var rng = new Rng(1);
        var irr = IRR_LEVELS[Prefs.irregularity] * 0.6;
        var marks = [];
        var gaps = [];
        var kinds = [];
        for (var idx = 0; idx < ni; idx++) {
            var s0 = slot0 + idx * 10;
            if (gaps.size() > 0) {
                gaps[gaps.size() - 1] = 0.55;
            }
            marks.add(makeMark(rng, slotSeed(seed, s0, 200 + icons[idx]), true, icons[idx], irr, 0.5, ICON_SCALE));
            gaps.add(0.16);
            kinds.add(1);
            var t = texts[idx];
            for (var k = 0; k < t.size(); k++) {
                marks.add(makeMark(rng, slotSeed(seed, s0 + 1 + k, t[k]), false, t[k], irr, 0.5, 1.0));
                gaps.add(0.12);
                kinds.add(0);
            }
        }
        var total = layoutLine(marks, gaps);
        var H = S * SMALL_H;
        // largeur disponible a cette hauteur de l'ecran rond
        var off = rowY - 0.5;
        if (off < 0) {
            off = -off;
        }
        var yfar = off * S + H * 0.6;
        var rr = S * SAFE_R;
        var h2 = rr * rr - yfar * yfar;
        var half = (h2 > 0) ? Math.sqrt(h2) : 0.0;
        if (total * H > 2 * half) {
            H = 2 * half / total;
        }
        var iters = ITERS_SMALL[Prefs.irregularity];
        var out = [];
        var nm = marks.size();
        for (var q = 0; q < nm; q++) {
            var m = marks[q];
            project(m, H, S * 0.5, S * rowY, SMALL_W, (kinds[q] == 1) ? ITERS_ICON : iters);
            out.add((kinds[q] == 1) ? accent : Palette.WHITE);
            out.add(m.data);
        }
        return out;
    }
}
