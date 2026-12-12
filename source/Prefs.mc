//
// Gribouille - Prefs.mc : reglages de l'utilisateur.
//
// Les valeurs sont stockees dans Application.Properties (cles definies
// dans resources/properties/properties.xml). Elles se modifient :
//   - sur la montre : Personnaliser le cadran (menu SettingsMenu),
//   - dans le simulateur : File > Edit Persistent Storage,
//   - depuis le telephone si le cadran est installe via le Store (beta).
//
// Pour ajouter une option : une propriete dans properties.xml, une
// entree dans settings.xml, une variable + une ligne dans load(),
// et une ligne dans SettingsMenu.
//
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module Prefs {

    var showSteps = true;
    var showWeather = true;
    var showCalories = true;
    var showHeartRate = true;
    var palette = 0;            // 0 Feutres, 1 Chaud, 2 Froid, 3 Bleu, 4 Blanc
    var irregularity = 1;       // 0 Sage, 1 Normal, 2 Gribouillis
    var timeSize = 1;           // 0 Petite, 1 Moyenne, 2 Grande
    var timeFormat = 0;         // 0 comme la montre, 1 = 12 h, 2 = 24 h
    var tempUnit = 0;           // 0 comme la montre, 1 = degres Celsius, 2 = Fahrenheit
    var redrawOnWake = true;    // nouveau dessin a chaque lever de poignet
    var redrawEveryMinute = true; // nouveau dessin a chaque minute

    //! Incremente a chaque relecture : la vue sait qu'il faut recomposer.
    var version = 0;

    function load() as Void {
        showSteps = readBool("showSteps", true);
        showWeather = readBool("showWeather", true);
        showCalories = readBool("showCalories", true);
        showHeartRate = readBool("showHeartRate", true);
        palette = readNum("palette", 0, Palette.COUNT - 1);
        irregularity = readNum("irregularity", 1, 2);
        timeSize = readNum("timeSize", 1, 2);
        timeFormat = readNum("timeFormat", 0, 2);
        tempUnit = readNum("tempUnit", 0, 2);
        redrawOnWake = readBool("redrawOnWake", true);
        redrawEveryMinute = readBool("redrawEveryMinute", true);
        version += 1;
    }

    function readBool(key, def) {
        var v = null;
        try {
            v = Application.Properties.getValue(key);
        } catch (e) {
            v = null;
        }
        if (v instanceof Lang.Boolean) {
            return v;
        }
        return def;
    }

    function readNum(key, def, maxv) {
        var v = null;
        try {
            v = Application.Properties.getValue(key);
        } catch (e) {
            v = null;
        }
        if (v instanceof Lang.Number) {
            if (v >= 0 && v <= maxv) {
                return v;
            }
        }
        return def;
    }

    //! Enregistre une valeur puis relit tous les reglages.
    function store(key, value) as Void {
        try {
            Application.Properties.setValue(key, value);
        } catch (e) {
            // cle inconnue : ignoree
        }
        load();
    }

    // ---- reglages a choix multiples (menu de la montre) ----------------

    //! Nombre de choix d'un reglage a choix multiples.
    function choiceCount(key) {
        if (key.equals("palette")) {
            return Palette.COUNT;
        }
        return 3;
    }

    //! Passe au choix suivant (en boucle).
    function cycle(key) as Void {
        var count = choiceCount(key);
        var v = readNum(key, 0, count - 1) + 1;
        if (v >= count) {
            v = 0;
        }
        store(key, v);
    }

    //! Libelle du choix courant.
    function choiceLabel(key) {
        var ids;
        if (key.equals("palette")) {
            ids = [Rez.Strings.PalFeutres, Rez.Strings.PalChaud, Rez.Strings.PalFroid,
                   Rez.Strings.PalBleu, Rez.Strings.PalBlanc];
        } else if (key.equals("irregularity")) {
            ids = [Rez.Strings.IrrSage, Rez.Strings.IrrNormal, Rez.Strings.IrrFou];
        } else if (key.equals("timeSize")) {
            ids = [Rez.Strings.SizeS, Rez.Strings.SizeM, Rez.Strings.SizeL];
        } else if (key.equals("tempUnit")) {
            ids = [Rez.Strings.TempAuto, Rez.Strings.TempC, Rez.Strings.TempF];
        } else {
            ids = [Rez.Strings.FmtAuto, Rez.Strings.Fmt12, Rez.Strings.Fmt24];
        }
        var v = readNum(key, 0, ids.size() - 1);
        return WatchUi.loadResource(ids[v]);
    }
}
