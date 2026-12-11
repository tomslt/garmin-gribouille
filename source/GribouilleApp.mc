//
// Gribouille - GribouilleApp.mc : point d'entree de l'application.
//
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class GribouilleApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
        Prefs.load();
    }

    //! Vue principale : le cadran.
    function getInitialView() {
        return [new GribouilleView()];
    }

    //! Reglages sur la montre (Personnaliser).
    function getSettingsView() {
        return [new SettingsMenu(), new SettingsMenuDelegate()];
    }

    //! Reglages modifies depuis le telephone (installation via le Store).
    function onSettingsChanged() as Void {
        Prefs.load();
        WatchUi.requestUpdate();
    }
}
