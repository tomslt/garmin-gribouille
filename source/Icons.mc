//
// Gribouille - Icons.mc : petites icones dessinees au feutre.
//
// Memes regles que les chiffres : des points de passage qui tremblent,
// tires d'une graine. Unites : hauteur de l'icone = 1, y vers le bas.
//
import Toybox.Lang;
import Toybox.Math;

module Icons {

    const SHOE = 0;
    const FLAME = 1;
    const HEART = 2;
    const SUN = 3;
    const PARTLY = 4;
    const CLOUD = 5;
    const RAIN = 6;
    const SNOW = 7;
    const STORM = 8;
    const FOG = 9;
    const WIND = 10;
    const MOON = 11;
    const MOON_CLOUD = 12;
    const UNKNOWN = 13;

    // Points de passage (x, y) et coins (1 = angle vif).
    const SHOE_P = [0.10, 0.12, 0.03, 0.50, 0.05, 0.86, 1.06, 0.86, 1.10, 0.68,
                    0.94, 0.57, 0.64, 0.47, 0.50, 0.28, 0.43, 0.10, 0.12, 0.13];
    const SHOE_C = [0, 0, 1, 1, 0, 0, 0, 0, 1, 0];
    const FLAME_P = [0.42, 0.99, 0.10, 0.82, 0.03, 0.56, 0.17, 0.30, 0.38, 0.0,
                     0.62, 0.30, 0.79, 0.55, 0.75, 0.83, 0.43, 0.99];
    const FLAME_C = [0, 0, 0, 0, 1, 0, 0, 0, 0];
    const FLAME_IN_P = [0.41, 0.90, 0.27, 0.73, 0.40, 0.47, 0.54, 0.73, 0.43, 0.90];
    const FLAME_IN_C = [0, 0, 1, 0, 0];
    const HEART_P = [0.46, 0.98, 0.13, 0.64, 0.0, 0.34, 0.09, 0.09, 0.26, 0.02,
                     0.42, 0.16, 0.47, 0.30, 0.53, 0.15, 0.70, 0.02, 0.87, 0.09,
                     0.94, 0.34, 0.81, 0.64, 0.48, 0.98];
    const HEART_C = [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0];
    const CLOUD_P = [0.17, 0.88, 0.04, 0.73, 0.12, 0.53, 0.30, 0.50, 0.37, 0.31,
                     0.57, 0.23, 0.73, 0.35, 0.77, 0.47, 0.93, 0.52, 1.0, 0.70,
                     0.89, 0.88, 0.20, 0.89];
    const CLOUD_C = [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0];
    const MOON_P = [0.70, 0.10, 0.30, 0.10, 0.07, 0.45, 0.28, 0.86, 0.72, 0.90,
                    0.44, 0.68, 0.37, 0.42, 0.50, 0.22, 0.71, 0.12];
    const MOON_C = [0, 0, 0, 0, 1, 0, 0, 0, 0];
    const QMARK_P = [0.18, 0.28, 0.30, 0.06, 0.55, 0.04, 0.70, 0.22, 0.62, 0.42,
                     0.47, 0.52, 0.45, 0.68];

    //! Correspondance Weather.CONDITION_* (0 a 53) -> icone.
    const CONDITION_ICON = [3, 4, 5, 6, 7, 10, 8, 7, 9, 9,
                            7, 6, 8, 6, 6, 6, 7, 7, 7, 7,
                            5, 7, 4, 3, 6, 6, 6, 6, 8, 9,
                            9, 6, 8, 9, 7, 9, 8, 9, 9, 9,
                            3, 8, 8, 7, 7, 6, 7, 7, 7, 6,
                            7, 7, 4, 5];

    //! Trait passant par une liste de points (avec tremblement).
    function poly(sk, pts, corners, sx, sy, ox, oy) as Void {
        var n = pts.size() / 2;
        sk.startStroke();
        for (var k = 0; k < n; k++) {
            var c = (corners != null) ? corners[k] : 0;
            sk.p(ox + pts[2 * k] * sx, oy + pts[2 * k + 1] * sy, c);
        }
        sk.finishStroke();
    }

    function cloud(sk, sx, sy, ox, oy) as Void {
        poly(sk, CLOUD_P, CLOUD_C, sx, sy, ox, oy);
    }

    //! Soleil (arc de a0 a a1 degres) avec des rayons sur cet arc.
    function sun(sk, cx, cy, rad, a0, a1, rays, ray0, ray1) as Void {
        var r = sk.rng;
        sk.startStroke();
        var st = r.r(20.0);
        sk.arc(cx, cy, rad, rad, a0 + st, a1 + st, 6, 0.0, false, 0, (a0 - a1) > 359.0);
        sk.finishStroke();
        if (rays > 0) {
            var step = (a1 - a0) / rays;
            for (var k = 0; k < rays; k++) {
                var a = (a0 + step * (k + 0.5) + r.r(8.0)) * Cst.DEG;
                var co = Math.cos(a);
                var si = Math.sin(a);
                sk.startStroke();
                sk.p(cx + co * ray0, cy + si * ray0, 0);
                sk.p(cx + co * ray1, cy + si * ray1, 0);
                sk.finishStroke();
            }
        }
    }

    //! Construit l'icone demandee dans le Sketch sk.
    function build(sk, icon) as Void {
        var r = sk.rng;
        if (icon == SHOE) {
            poly(sk, SHOE_P, SHOE_C, 1.0, 1.0, 0.0, 0.0);
            sk.startStroke();
            sk.p(0.05, 0.72, 0);
            sk.seg(1.07, 0.73, 1, 0);
            sk.finishStroke();
        } else if (icon == FLAME) {
            poly(sk, FLAME_P, FLAME_C, 1.0, 1.0, 0.0, 0.0);
            poly(sk, FLAME_IN_P, FLAME_IN_C, 1.0, 1.0, 0.0, 0.0);
        } else if (icon == HEART) {
            poly(sk, HEART_P, HEART_C, 1.0, 1.0, 0.0, 0.0);
        } else if (icon == SUN) {
            sun(sk, 0.50, 0.50, 0.21, -90.0, -460.0, 8, 0.33, 0.49);
        } else if (icon == PARTLY) {
            sun(sk, 0.32, 0.34, 0.16, 100.0, 350.0, 4, 0.24, 0.36);
            cloud(sk, 0.75, 0.75, 0.28, 0.30);
        } else if (icon == CLOUD) {
            cloud(sk, 1.0, 1.0, 0.0, 0.0);
        } else if (icon == RAIN || icon == SNOW || icon == STORM) {
            cloud(sk, 0.95, 0.80, 0.03, -0.15);
            if (icon == RAIN) {
                for (var k = 0; k < 3; k++) {
                    var x = 0.28 + k * 0.24;
                    sk.startStroke();
                    sk.p(x, 0.74, 0);
                    sk.p(x - 0.08, 0.97, 0);
                    sk.finishStroke();
                }
            } else if (icon == SNOW) {
                for (var k2 = 0; k2 < 3; k2++) {
                    var x2 = 0.25 + k2 * 0.25;
                    var y2 = 0.82 + ((k2 == 1) ? 0.1 : 0.0);
                    sk.startStroke();
                    sk.dot(x2, y2);
                    sk.finishStroke();
                }
            } else {
                sk.startStroke();
                sk.p(0.58, 0.66, 0);
                sk.p(0.44, 0.84, 1);
                sk.p(0.60, 0.84, 1);
                sk.p(0.46, 1.04, 0);
                sk.finishStroke();
            }
        } else if (icon == FOG) {
            for (var k3 = 0; k3 < 3; k3++) {
                var y3 = 0.30 + k3 * 0.24;
                sk.startStroke();
                sk.p(0.04 + ((k3 == 1) ? 0.08 : 0.0), y3, 0);
                var ye = y3 + r.r(0.03);
                sk.seg(0.96, ye, 2, 0);
                sk.finishStroke();
            }
        } else if (icon == WIND) {
            sk.startStroke();
            sk.p(0.02, 0.36, 0);
            sk.p(0.62, 0.36, 0);
            sk.arc(0.66, 0.24, 0.12, 0.12, 90.0, -160.0, 4, 0.0, true, 0, false);
            sk.finishStroke();
            sk.startStroke();
            sk.p(0.02, 0.58, 0);
            sk.seg(0.92, 0.58, 1, 0);
            sk.finishStroke();
            sk.startStroke();
            sk.p(0.10, 0.80, 0);
            sk.p(0.70, 0.80, 0);
            sk.arc(0.72, 0.92, 0.12, 0.12, -90.0, 160.0, 4, 0.0, true, 0, false);
            sk.finishStroke();
        } else if (icon == MOON) {
            poly(sk, MOON_P, MOON_C, 1.0, 1.0, 0.0, 0.0);
        } else if (icon == MOON_CLOUD) {
            poly(sk, MOON_P, MOON_C, 0.60, 0.60, 0.0, 0.0);
            cloud(sk, 0.75, 0.75, 0.28, 0.30);
        } else {
            // donnee meteo indisponible : point d'interrogation
            poly(sk, QMARK_P, null, 1.0, 1.0, 0.05, 0.0);
            sk.startStroke();
            sk.dot(0.47, 0.90);
            sk.finishStroke();
        }
    }
}
