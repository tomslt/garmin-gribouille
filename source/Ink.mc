//
// Gribouille - Ink.mc : lissage des traits et dessin a l'ecran.
//
import Toybox.Lang;
import Toybox.Graphics;

module Ink {

    //! Lissage de Chaikin (coupe des angles a 25 % / 75 %) en conservant
    //! les extremites et les points marques comme coins.
    //! s : trait [x, y, w, c, ...]. iters = 0 : trait laisse tel quel
    //! (ligne brisee, aspect "feutre d'enfant").
    function chaikin(s, iters) {
        for (var it = 0; it < iters; it++) {
            var n = s.size() / 4;
            if (n < 3) {
                return s;
            }
            var out = [s[0], s[1], s[2], s[3]];
            for (var i = 0; i < n - 1; i++) {
                var a = 4 * i;
                var b = a + 4;
                var ax = s[a];
                var ay = s[a + 1];
                var aw = s[a + 2];
                var bx = s[b];
                var by = s[b + 1];
                var bw = s[b + 2];
                out.add(ax * 0.75 + bx * 0.25);
                out.add(ay * 0.75 + by * 0.25);
                out.add(aw * 0.75 + bw * 0.25);
                out.add(0);
                out.add(ax * 0.25 + bx * 0.75);
                out.add(ay * 0.25 + by * 0.75);
                out.add(aw * 0.25 + bw * 0.75);
                out.add(0);
                if (i + 1 < n - 1 && s[b + 3] == 1) {
                    out.add(bx);
                    out.add(by);
                    out.add(bw);
                    out.add(1);
                }
            }
            var last = 4 * (n - 1);
            out.add(s[last]);
            out.add(s[last + 1]);
            out.add(s[last + 2]);
            out.add(s[last + 3]);
            s = out;
        }
        return s;
    }

    //! Dessine une liste [couleur, traits, couleur, traits, ...].
    //! Trait = [epaisseur, x0, y0, x1, y1, ...] en pixels entiers.
    //! Segments : drawLine ; joints et extremites : fillCircle
    //! (bouts ronds du feutre). dimmed : couleurs assombries (Always-On).
    function drawItems(dc as Dc, items, dimmed) as Void {
        if (items == null) {
            return;
        }
        var n = items.size();
        for (var i = 0; i < n; i += 2) {
            var c = items[i];
            if (dimmed) {
                c = Palette.dim(c);
            }
            dc.setColor(c, Graphics.COLOR_TRANSPARENT);
            var data = items[i + 1];
            var ns = data.size();
            for (var j = 0; j < ns; j++) {
                var st = data[j];
                var w = st[0];
                var r = w / 2;
                var last = st.size() - 2;
                dc.setPenWidth(w);
                for (var p = 1; p < last; p += 2) {
                    dc.drawLine(st[p], st[p + 1], st[p + 2], st[p + 3]);
                }
                for (var p2 = 1; p2 <= last; p2 += 2) {
                    dc.fillCircle(st[p2], st[p2 + 1], r);
                }
            }
        }
        dc.setPenWidth(1);
    }
}
