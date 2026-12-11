//
// Gribouille - Glyphs.mc : bibliotheque de chiffres traces a la main.
//
// Chaque chiffre est decrit par son squelette de traits, dans l'ordre
// et le sens ou un enfant le dessine (le 0 en partant du haut vers la
// gauche, le 1 avec son petit drapeau, le 4 ouvert ou en L...).
// Plusieurs chiffres ont des variantes tirees au sort. Le tremblement
// des points, les arcs irreguliers et la transformation globale
// (taille, inclinaison, decalage) rendent chaque dessin unique.
//
import Toybox.Lang;

module Glyphs {

    //! Code de caractere du symbole degre (lettre 'd').
    const DEGREE = 100;

    //! Chemin du 8 "en un seul trait" (16 points x, y).
    const EIGHT = [0.47, 0.13, 0.38, 0.02, 0.20, 0.02, 0.07, 0.15, 0.11, 0.33,
                   0.28, 0.46, 0.47, 0.58, 0.55, 0.78, 0.44, 0.96, 0.20, 0.98,
                   0.04, 0.82, 0.10, 0.62, 0.27, 0.48, 0.45, 0.35, 0.49, 0.18,
                   0.44, 0.07];

    //! Construit le caractere ch (code) dans le Sketch sk.
    function build(sk, ch) as Void {
        var r = sk.rng;
        var irr = sk.irr;
        var rx = 0.0;
        var ry = 0.0;
        var a0 = 0.0;
        var a1 = 0.0;
        var egg = 0.0;
        var ex = 0.0;
        var ey = 0.0;
        var n = 0;
        var fy = 0.0;
        var tx = 0.0;
        var bx = 0.0;
        var sy = 0.0;
        var mx = 0.0;
        var sw = 0.0;
        var sweep = 0.0;
        var cusp = 0;
        var one = false;
        if (ch == 48) {          // 0
            sk.startStroke();
            rx = 0.29 + r.r(0.03);
            ry = 0.48 + r.r(0.015);
            egg = r.r(0.12) * irr;
            a0 = -100.0 + r.r(18.0);
            sweep = 362.0 + r.f() * 16.0 * irr;
            n = 7 + r.i(2);
            if (irr > 1.2) {
                n -= 1;
            }
            if (irr < 0.8) {
                n += 2;
            }
            sk.arc(0.30, 0.50, rx, ry, a0, a0 - sweep, n, egg, false, 0, true);
            sk.finishStroke();
        } else if (ch == 49) {   // 1
            sk.startStroke();
            if (r.f() < 0.85) {
                fy = 0.25 + r.r(0.05);
                sk.p(0.03, fy, 0);
                tx = 0.24 + r.r(0.02);
                sk.p(tx, 0.0, 1);
                bx = tx - 0.05 - r.f() * 0.07;
                sk.seg(bx, 1.0, 1, 0);
            } else {
                sk.p(0.16, 0.0, 0);
                bx = 0.13 + r.r(0.03);
                sk.seg(bx, 1.0, 1, 0);
            }
            sk.finishStroke();
        } else if (ch == 50) {   // 2
            sk.startStroke();
            rx = 0.28 + r.r(0.02);
            ry = 0.27 + r.r(0.02);
            a0 = 198.0 + r.r(10.0);
            a1 = 382.0 + r.r(10.0);
            egg = r.r(0.08) * irr;
            sk.arc(0.30, 0.29, rx, ry, a0, a1, 5, egg, false, 0, false);
            sk.p(0.33, 0.67, 0);
            sk.p(0.03, 0.98, 1);
            ex = 0.66 + r.f() * 0.10;
            ey = 0.96 + r.r(0.03);
            sk.seg(ex, ey, 1, 0);
            sk.finishStroke();
        } else if (ch == 51) {   // 3
            sk.startStroke();
            rx = 0.25 + r.r(0.02);
            ry = 0.23 + r.r(0.02);
            a0 = 212.0 + r.r(10.0);
            a1 = 468.0 + r.r(8.0);
            cusp = (r.f() < 0.75) ? 1 : 0;
            sk.arc(0.28, 0.26, rx, ry, a0, a1, 5, 0.0, false, cusp, false);
            rx = 0.29 + r.r(0.02);
            ry = 0.255 + r.r(0.02);
            a0 = -108.0 + r.r(8.0);
            a1 = 152.0 + r.r(10.0);
            sk.arc(0.29, 0.73, rx, ry, a0, a1, 5, 0.0, true, 0, false);
            sk.finishStroke();
        } else if (ch == 52) {   // 4
            if (r.f() < 0.7) {
                // 4 "ouvert" : diagonale, barre, puis trait vertical
                sk.startStroke();
                sk.p(0.46, 0.0, 0);
                sk.seg(0.02, 0.66, 1, 1);
                ey = 0.64 + r.r(0.02);
                sk.seg(0.68, ey, 1, 0);
                sk.finishStroke();
                sk.startStroke();
                sy = 0.22 + r.f() * 0.14;
                sk.p(0.52, sy, 0);
                ex = 0.50 + r.r(0.03);
                sk.seg(ex, 1.0, 1, 0);
                sk.finishStroke();
            } else {
                // 4 "en L" puis trait vertical
                sk.startStroke();
                sk.p(0.07, 0.0, 0);
                sk.seg(0.04, 0.60, 1, 1);
                sk.seg(0.66, 0.60, 1, 0);
                sk.finishStroke();
                sk.startStroke();
                sy = 0.10 + r.f() * 0.12;
                sk.p(0.49, sy, 0);
                ex = 0.48 + r.r(0.03);
                sk.seg(ex, 1.0, 1, 0);
                sk.finishStroke();
            }
        } else if (ch == 53) {   // 5
            one = r.f() < 0.4;
            sk.startStroke();
            if (one) {
                sk.p(0.58, 0.0, 0);
                sk.p(0.12, 0.02, 1);
            } else {
                sk.p(0.12, 0.02, 0);
            }
            sk.seg(0.08, 0.46, 1, 1);
            rx = 0.28 + r.r(0.02);
            ry = 0.27 + r.r(0.02);
            a0 = -125.0 + r.r(8.0);
            a1 = 160.0 + r.r(10.0);
            egg = r.r(0.08) * irr;
            sk.arc(0.29, 0.70, rx, ry, a0, a1, 5, egg, false, 0, false);
            sk.finishStroke();
            if (!one) {
                sk.startStroke();
                sk.p(0.12, 0.02, 0);
                ex = 0.58 + r.r(0.04);
                sk.seg(ex, 0.0, 1, 0);
                sk.finishStroke();
            }
        } else if (ch == 54) {   // 6
            sk.startStroke();
            sk.p(0.50, 0.03, 0);
            sk.p(0.24, 0.15, 0);
            sk.p(0.07, 0.45, 0);
            rx = 0.27 + r.r(0.02);
            ry = 0.26 + r.r(0.02);
            a0 = 172.0 + r.r(8.0);
            a1 = -150.0 + r.r(15.0);
            egg = r.r(0.06) * irr;
            sk.arc(0.30, 0.72, rx, ry, a0, a1, 6, egg, false, 0, false);
            sk.finishStroke();
        } else if (ch == 55) {   // 7
            sk.startStroke();
            sk.p(0.03, 0.05, 0);
            sk.p(0.60, 0.02, 1);
            mx = 0.42 + r.r(0.03);
            sk.p(mx, 0.48, 0);
            sk.p(0.21, 1.0, 0);
            sk.finishStroke();
            if (r.f() < 0.08 * irr) {
                // barre "a l'europeenne", rare
                sk.startStroke();
                sk.p(0.24, 0.53, 0);
                sk.seg(0.56, 0.50, 0, 0);
                sk.finishStroke();
            }
        } else if (ch == 56) {   // 8
            if (r.f() < 0.5) {
                // bonhomme de neige : deux boucles
                sk.startStroke();
                a0 = -60.0 + r.r(30.0);
                rx = 0.21 + r.r(0.02);
                sw = 364.0 + r.f() * 14.0;
                egg = r.r(0.10);
                sk.arc(0.28, 0.25, rx, 0.235, a0, a0 - sw, 6, egg, false, 0, true);
                sk.finishStroke();
                sk.startStroke();
                a0 = -70.0 + r.r(30.0);
                rx = 0.28 + r.r(0.02);
                sw = 364.0 + r.f() * 14.0;
                egg = r.r(0.10);
                sk.arc(0.28, 0.72, rx, 0.27, a0, a0 - sw, 7, egg, false, 0, true);
                sk.finishStroke();
            } else {
                // 8 en un seul trait
                sk.startStroke();
                for (var k = 0; k < 16; k++) {
                    sk.p(EIGHT[2 * k], EIGHT[2 * k + 1], 0);
                }
                sk.finishStroke();
            }
        } else if (ch == 57) {   // 9
            sk.startStroke();
            a0 = -15.0 + r.r(10.0);
            rx = 0.25 + r.r(0.02);
            ry = 0.25 + r.r(0.02);
            egg = r.r(0.08);
            sk.arc(0.27, 0.27, rx, ry, a0, a0 - 365.0, 6, egg, false, 1, true);
            if (r.f() < 0.7) {
                ex = 0.44 + r.r(0.04);
                sk.seg(ex, 1.0, 1, 0);
                sk.finishStroke();
            } else {
                sk.finishStroke();
                sk.startStroke();
                sk.p(0.52, 0.10, 0);
                ex = 0.45 + r.r(0.04);
                sk.seg(ex, 1.0, 1, 0);
                sk.finishStroke();
            }
        } else if (ch == 58) {   // :
            sk.startStroke();
            sk.dot(0.05, 0.33);
            sk.finishStroke();
            sk.startStroke();
            sk.dot(0.05, 0.69);
            sk.finishStroke();
        } else if (ch == DEGREE) {
            sk.startStroke();
            a0 = -90.0 + r.r(30.0);
            sk.arc(0.15, 0.17, 0.15, 0.16, a0, a0 - 370.0, 6, 0.0, false, 0, true);
            sk.finishStroke();
        } else if (ch == 45) {   // -
            sk.startStroke();
            sk.p(0.02, 0.56, 0);
            ey = 0.53 + r.r(0.03);
            sk.seg(0.30, ey, 0, 0);
            sk.finishStroke();
        }
    }
}
