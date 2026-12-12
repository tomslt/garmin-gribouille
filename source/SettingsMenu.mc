//
// Gribouille - SettingsMenu.mc : reglages sur la montre.
//
// Acces : maintenir UP (menu) > Cadran > Gribouille > Personnaliser.
// Fonctionne aussi pour un cadran installe a la main (fichier .prg),
// contrairement aux reglages de l'application telephone.
//
import Toybox.Lang;
import Toybox.WatchUi;

class SettingsMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.SettingsTitle)});
        addToggle(Rez.Strings.OptSteps, "showSteps", Prefs.showSteps);
        addToggle(Rez.Strings.OptWeather, "showWeather", Prefs.showWeather);
        addToggle(Rez.Strings.OptCalories, "showCalories", Prefs.showCalories);
        addToggle(Rez.Strings.OptHeartRate, "showHeartRate", Prefs.showHeartRate);
        addChoice(Rez.Strings.OptPalette, "palette");
        addChoice(Rez.Strings.OptIrregularity, "irregularity");
        addChoice(Rez.Strings.OptTimeSize, "timeSize");
        addChoice(Rez.Strings.OptTimeFormat, "timeFormat");
        addChoice(Rez.Strings.OptTempUnit, "tempUnit");
        addToggle(Rez.Strings.OptRedrawWake, "redrawOnWake", Prefs.redrawOnWake);
        addToggle(Rez.Strings.OptRedrawMinute, "redrawEveryMinute", Prefs.redrawEveryMinute);
    }

    //! Option oui/non. L'identifiant de l'element = cle de la propriete.
    function addToggle(label, key, value) as Void {
        addItem(new WatchUi.ToggleMenuItem(WatchUi.loadResource(label), null, key, value, null));
    }

    //! Option a choix multiples : chaque appui passe au choix suivant.
    function addChoice(label, key) as Void {
        addItem(new WatchUi.MenuItem(WatchUi.loadResource(label), Prefs.choiceLabel(key), key, null));
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var key = item.getId();
        if (item instanceof WatchUi.ToggleMenuItem) {
            Prefs.store(key, item.isEnabled());
        } else {
            Prefs.cycle(key);
            item.setSubLabel(Prefs.choiceLabel(key));
        }
        WatchUi.requestUpdate();
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }
}
