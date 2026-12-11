//
// Gribouille - Palette.mc : couleurs des feutres.
//
import Toybox.Lang;

module Palette {

    const GREEN = 0x35D04A;   // vert vif
    const YELLOW = 0xFFD21F;  // jaune
    const CYAN = 0x26A6FF;    // bleu cyan
    const VIOLET = 0xA855F7;  // violet
    const CORAL = 0xFF4F4F;   // rouge corail
    const ORANGE = 0xFF8C1A;  // orange
    const PINK = 0xFF5FB0;    // rose
    const TURQ = 0x2EE6C8;    // turquoise
    const BLUE = 0x2E9BFF;    // bleu
    const WHITE = 0xF2F2F2;   // blanc casse (petites infos)

    //! Nombre de palettes proposees dans les reglages.
    const COUNT = 5;

    //! Couleurs des chiffres de la palette i.
    //! 0 Feutres, 1 Chaud, 2 Froid, 3 Bleu, 4 Blanc.
    function colors(i) {
        if (i == 1) {
            return [CORAL, ORANGE, YELLOW, PINK];
        } else if (i == 2) {
            return [CYAN, VIOLET, GREEN, TURQ];
        } else if (i == 3) {
            return [BLUE];
        } else if (i == 4) {
            return [WHITE];
        }
        return [GREEN, YELLOW, CYAN, VIOLET, CORAL, ORANGE];
    }

    //! Couleur des icones de la palette i.
    function accent(i) {
        if (i == 1) {
            return ORANGE;
        } else if (i == 2) {
            return CYAN;
        }
        return CORAL;
    }

    //! Couleur assombrie a 75 % (mode Always-On : moins de luminance).
    function dim(c) {
        var r = ((c >> 16) & 0xFF) * 3 / 4;
        var g = ((c >> 8) & 0xFF) * 3 / 4;
        var b = (c & 0xFF) * 3 / 4;
        return (r << 16) | (g << 8) | b;
    }
}
