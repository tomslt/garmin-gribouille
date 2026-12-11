//
// Gribouille - Sketch.mc : construction de traits "dessines a la main".
//
import Toybox.Lang;
import Toybox.Math;

//! Construit des traits en unites "em" : hauteur d'un chiffre = 1,
//! axe y vers le bas. Un trait est un tableau plat
//! [x, y, w, c, x, y, w, c, ...] ou w est la pression du feutre
//! (constante sur un trait) et c vaut 1 pour un coin (preserve par
//! le lissage). La boite englobante est suivie au fil du trace.
//!
//! Chaque point recoit un petit tremblement aleatoire proportionnel
//! a l'irregularite choisie : c'est ce qui donne l'aspect "enfant".
class Sketch {
    var rng;
    var irr;
    var jit;
    var strokes;
    var cur;
    var curW = 1.0;
    var lx = 0.0;
    var ly = 0.0;
    var minx = 99.0;
    var maxx = -99.0;
    var miny = 99.0;
    var maxy = -99.0;

    function initialize(aRng, aIrr) {
        rng = aRng;
        irr = aIrr;
        jit = 0.020 * aIrr;
        strokes = [];
        cur = [];
    }

    //! Commence un nouveau trait : le feutre se pose, avec sa pression.
    function startStroke() as Void {
        cur = [];
        curW = 1.0 + rng.r(0.06);
    }

    //! Termine le trait courant (le feutre se leve).
    function finishStroke() as Void {
        strokes.add(cur);
        cur = [];
    }

    //! Ajoute un point exact (sans tremblement de position).
    function put(x, y, c) as Void {
        cur.add(x);
        cur.add(y);
        cur.add(curW);
        cur.add(c);
        lx = x;
        ly = y;
        if (x < minx) {
            minx = x;
        }
        if (x > maxx) {
            maxx = x;
        }
        if (y < miny) {
            miny = y;
        }
        if (y > maxy) {
            maxy = y;
        }
    }

    //! Ajoute un point avec tremblement (un seul tirage pour x et y).
    function p(x, y, c) as Void {
        var t = rng.next();
        var jx = ((t & 4095) / 2048.0 - 1.0) * jit;
        var jy = (((t >> 12) & 4095) / 2048.0 - 1.0) * jit;
        put(x + jx, y + jy, c);
    }

    //! Point de feutre : micro-trait epais (separateur, neige...).
    function dot(x, y) as Void {
        var jx = rng.r(0.015);
        var jy = rng.r(0.015);
        var ex = rng.r(0.008);
        curW = 1.25;
        put(x + jx, y + jy, 0);
        put(x + jx + 0.012 + ex, y + jy + ex, 0);
        lx = x;
        ly = y;
    }

    //! Ligne presque droite vers (x, y) : n points intermediaires
    //! decales perpendiculairement (la main qui tremble).
    function seg(x, y, n, c) as Void {
        var x0 = lx;
        var y0 = ly;
        var dx = x - x0;
        var dy = y - y0;
        var ln = Math.sqrt(dx * dx + dy * dy);
        if (ln < 0.001) {
            ln = 0.001;
        }
        var nx = -dy / ln;
        var ny = dx / ln;
        for (var k = 1; k <= n; k++) {
            var t = k / (n + 1.0);
            var off = rng.r(0.016 * irr);
            put(x0 + dx * t + nx * off, y0 + dy * t + ny * off, 0);
        }
        p(x, y, c);
    }

    //! Arc d'ellipse de centre (cx, cy), rayons (rx, ry), de a0 a a1
    //! degres (y vers le bas : angles croissants = sens horaire),
    //! en n segments. egg deforme l'ellipse en oeuf. Les sommets
    //! intermediaires sont decales en angle et en rayon : la courbe
    //! devient une ligne brisee irreguliere, comme au feutre.
    //! closed = boucle fermee : les extremites restent sur l'ellipse.
    function arc(cx, cy, rx, ry, a0, a1, n, egg, skipFirst, cEnd, closed) as Void {
        var step = (a1 - a0) / n;
        var k = skipFirst ? 1 : 0;
        while (k <= n) {
            var a = a0 + step * k;
            var t = rng.next();
            if (k > 0 && k < n) {
                a += ((t & 4095) / 2048.0 - 1.0) * (0.28 * irr) * step;
            }
            var rr = 1.0 + (((t >> 12) & 4095) / 2048.0 - 1.0) * (0.05 * irr);
            if (closed && (k == 0 || k == n)) {
                rr = 1.0;
            }
            var rad = a * Cst.DEG;
            var s = Math.sin(rad);
            var co = Math.cos(rad);
            var x = cx + rx * rr * (1.0 + egg * s) * co;
            var y = cy + ry * rr * s;
            put(x, y, (k == n) ? cEnd : 0);
            k += 1;
        }
    }
}
