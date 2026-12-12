//
// Gribouille - DataSource.mc : lecture des donnees Garmin.
//
// Regle : jamais de valeur inventee. Une donnee absente renvoie null
// et le cadran affiche "--" (et "?" a la place de l'icone meteo).
//
import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

module DataSource {

    //! Pas du jour.
    function steps() {
        var info = ActivityMonitor.getInfo();
        if (info != null && info.steps != null) {
            return info.steps;
        }
        return null;
    }

    //! Calories du jour (kcal, total Garmin).
    function calories() {
        var info = ActivityMonitor.getInfo();
        if (info != null && info.calories != null) {
            return info.calories;
        }
        return null;
    }

    //! Frequence cardiaque : valeur courante du capteur, sinon dernier
    //! echantillon valide de l'historique.
    function heartRate() {
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentHeartRate != null) {
            return ai.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var s = it.next();
                if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return s.heartRate;
                }
            }
        }
        return null;
    }

    //! Meteo : [temperature arrondie ou null, icone]. Unite : reglage
    //! "Unite de temperature" (Prefs.tempUnit), sinon celle de la montre.
    function weather(hour) {
        if (!(Toybox has :Weather)) {
            return [null, Icons.UNKNOWN];
        }
        var cc = null;
        try {
            cc = Weather.getCurrentConditions();
        } catch (e) {
            cc = null;
        }
        if (cc == null) {
            return [null, Icons.UNKNOWN];
        }
        var temp = null;
        if (cc.temperature != null) {
            var tf = cc.temperature.toFloat();      // toujours en degres Celsius
            if (useFahrenheit()) {
                tf = tf * 9.0 / 5.0 + 32.0;
            }
            temp = (tf < 0) ? (tf - 0.5).toNumber() : (tf + 0.5).toNumber();
        }
        var icon = Icons.CLOUD;
        var cond = cc.condition;
        if (cond != null && cond >= 0 && cond < Icons.CONDITION_ICON.size()) {
            icon = Icons.CONDITION_ICON[cond];
        }
        if (temp == null && cond == null) {
            icon = Icons.UNKNOWN;
        }
        if (icon == Icons.SUN || icon == Icons.PARTLY) {
            if (isNight(cc, hour)) {
                icon = (icon == Icons.SUN) ? Icons.MOON : Icons.MOON_CLOUD;
            }
        }
        return [temp, icon];
    }

    //! Fahrenheit ? Choix de l'utilisateur, ou unite de la montre.
    function useFahrenheit() {
        if (Prefs.tempUnit == 1) {
            return false;
        }
        if (Prefs.tempUnit == 2) {
            return true;
        }
        return System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE;
    }

    //! Nuit ? Lever/coucher du soleil au lieu d'observation si possible,
    //! sinon simple estimation horaire (avant 7 h ou apres 20 h).
    function isNight(cc, hour) {
        try {
            var loc = cc.observationLocationPosition;
            if (loc != null && (Weather has :getSunrise) && (Weather has :getSunset)) {
                var now = Time.now();
                var sr = Weather.getSunrise(loc, now);
                var ss = Weather.getSunset(loc, now);
                if (sr != null && ss != null) {
                    var t = now.value();
                    return t < sr.value() || t > ss.value();
                }
            }
        } catch (e) {
            // on retombe sur l'estimation horaire
        }
        return hour < 7 || hour >= 20;
    }
}
