//
// Gribouille - cadran Connect IQ "chiffres dessines par un enfant"
// Rng.mc : generateur pseudo-aleatoire deterministe.
//
import Toybox.Lang;

//! Constantes partagees.
module Cst {
    //! Degres -> radians.
    const DEG = 0.017453292;
}

//! Generateur "minimal standard" de Park et Miller, calcule par la
//! methode de Schrage : aucun debordement d'entier 32 bits.
//! Produit exactement la meme suite que tools/preview/engine.py,
//! ce qui permet de previsualiser le cadran hors de la montre.
class Rng {
    private var _s = 1;

    function initialize(seed) {
        setSeed(seed);
    }

    //! Repart d'une graine donnee (meme graine = meme dessin).
    function setSeed(seed) as Void {
        var v = seed % 2147483646;
        if (v < 0) {
            v = -v;
        }
        _s = v + 1;
        next();
        next();
    }

    //! Entier dans [1, 2^31 - 2].
    function next() {
        var hi = _s / 127773;
        var lo = _s % 127773;
        var t = 16807 * lo - 2836 * hi;
        if (t <= 0) {
            t += 2147483647;
        }
        _s = t;
        return t;
    }

    //! Flottant dans [0, 1), exact en flottant 32 bits (division par 2^24).
    //! (calcul de next() recopie ici : un appel de moins, c'est la
    //! fonction la plus sollicitee du cadran)
    function f() {
        var hi = _s / 127773;
        var lo = _s % 127773;
        var t = 16807 * lo - 2836 * hi;
        if (t <= 0) {
            t += 2147483647;
        }
        _s = t;
        return (t % 16777216) / 16777216.0;
    }

    //! Flottant dans [-a, a]  (= (f() * 2 - 1) * a, exactement).
    function r(a) {
        var hi = _s / 127773;
        var lo = _s % 127773;
        var t = 16807 * lo - 2836 * hi;
        if (t <= 0) {
            t += 2147483647;
        }
        _s = t;
        return ((t % 16777216) / 8388608.0 - 1.0) * a;
    }

    //! Entier dans [0, n - 1].
    function i(n) {
        return next() % n;
    }
}
