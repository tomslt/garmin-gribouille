//
// Gribouille - GribouilleView.mc : le cadran.
//
// Cycle de vie Connect IQ (Forerunner 265, AMOLED) :
//   - haute consommation (~10 s apres un geste) : onUpdate chaque seconde ;
//   - basse consommation : onEnterSleep puis onUpdate une fois par minute ;
//     ecran AMOLED en mode Always-On => regles anti-marquage
//     (luminance < 10 %, aucun pixel allume plus de 3 minutes) ;
//   - lever du poignet : onExitSleep.
//
// Strategie d'autonomie : les traits ne sont recalcules qu'aux
// changements (nouvelle minute, lever de poignet, nouvelle valeur
// affichee, reglage modifie). Les autres appels se contentent de
// redessiner les traits deja calcules : aucune animation, aucun timer.
//
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class GribouilleView extends WatchUi.WatchFace {

    private var _seed = 1;
    private var _sleeping = false;
    private var _burnIn = false;
    private var _lastMinute = -1;
    private var _prefsVersion = -1;

    private var _timeItems = null;
    private var _topItems = null;
    private var _botItems = null;
    private var _timeKey = "";
    private var _topKey = "";
    private var _botKey = "";

    private var _weatherMinute = -1;
    private var _wTemp = null;
    private var _wIcon = 13;

    function initialize() {
        WatchFace.initialize();
        var ds = System.getDeviceSettings();
        if (ds has :requiresBurnInProtection) {
            _burnIn = ds.requiresBurnInProtection;
        }
        _seed = newSeed(0);
    }

    function onLayout(dc as Dc) as Void {
    }

    //! Retour sur le cadran (apres un widget, les reglages...) :
    //! relecture des reglages (le menu Personnaliser a pu les changer),
    //! puis nouveau dessin, comme au lever du poignet.
    function onShow() as Void {
        Prefs.load();
        if (Prefs.redrawOnWake) {
            _seed = newSeed(_seed);
        }
    }

    function onHide() as Void {
    }

    function onUpdate(dc as Dc) as Void {
        var S = dc.getWidth();
        var clock = System.getClockTime();
        var minuteKey = clock.hour * 60 + clock.min;
        var aod = _sleeping && _burnIn;

        // nouvelle minute : nouveau dessin (si l'option est active)
        if (minuteKey != _lastMinute) {
            if (_lastMinute >= 0 && Prefs.redrawEveryMinute) {
                _seed = newSeed(_seed);
            }
            _lastMinute = minuteKey;
        }
        // reglages modifies : tout recomposer, et relire la meteo tout de
        // suite (l'unite de temperature a pu changer)
        if (Prefs.version != _prefsVersion) {
            _prefsVersion = Prefs.version;
            _timeKey = "";
            _topKey = "";
            _botKey = "";
            _weatherMinute = -1;
        }

        var ds = System.getDeviceSettings();
        var mode24 = (Prefs.timeFormat == 0) ? ds.is24Hour : (Prefs.timeFormat == 2);
        var codes = Composer.timeCodes(clock.hour, clock.min, mode24);

        // informations peripheriques (masquees en Always-On)
        var topIcons = [];
        var topTexts = [];
        var botIcons = [];
        var botTexts = [];
        if (!aod) {
            if (Prefs.showSteps) {
                topIcons.add(Icons.SHOE);
                topTexts.add(Composer.valueCodes(DataSource.steps(), false));
            }
            if (Prefs.showWeather) {
                refreshWeather(minuteKey, clock.hour);
                topIcons.add(_wIcon);
                topTexts.add(Composer.valueCodes(_wTemp, true));
            }
            if (Prefs.showCalories) {
                botIcons.add(Icons.FLAME);
                botTexts.add(Composer.valueCodes(DataSource.calories(), false));
            }
            if (Prefs.showHeartRate) {
                botIcons.add(Icons.HEART);
                botTexts.add(Composer.valueCodes(DataSource.heartRate(), false));
            }
        }
        var hasRows = topIcons.size() > 0 || botIcons.size() > 0;

        // ne recalculer que ce qui a change
        var seedKey = _seed.toString() + "|";
        var tKey = seedKey + codesKey(codes) + (aod ? "A" : "N") + (hasRows ? "R" : "-");
        if (!tKey.equals(_timeKey)) {
            _timeItems = Composer.composeTime(S, codes, _seed, aod, minuteKey, hasRows);
            _timeKey = tKey;
        }
        var accent = Palette.accent(Prefs.palette);
        var kTop = seedKey + rowKey(topIcons, topTexts);
        if (!kTop.equals(_topKey)) {
            _topItems = Composer.composeRow(S, _seed, topIcons, topTexts, Composer.ROW_TOP, 10, accent);
            _topKey = kTop;
        }
        var kBot = seedKey + rowKey(botIcons, botTexts);
        if (!kBot.equals(_botKey)) {
            _botItems = Composer.composeRow(S, _seed, botIcons, botTexts, Composer.ROW_BOT, 30, accent);
            _botKey = kBot;
        }

        // dessin : fond noir (pixels AMOLED eteints) + traits
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        Ink.drawItems(dc, _timeItems, aod);
        if (!aod) {
            Ink.drawItems(dc, _topItems, false);
            Ink.drawItems(dc, _botItems, false);
        }
    }

    //! Passage en basse consommation : dessin Always-On.
    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    //! Lever du poignet : nouvelle composition (si l'option est active).
    function onExitSleep() as Void {
        _sleeping = false;
        if (Prefs.redrawOnWake) {
            _seed = newSeed(_seed);
        }
        WatchUi.requestUpdate();
    }

    //! Meteo relue au plus une fois par minute.
    private function refreshWeather(minuteKey, hour) as Void {
        if (_weatherMinute == minuteKey) {
            return;
        }
        _weatherMinute = minuteKey;
        var w = DataSource.weather(hour);
        _wTemp = w[0];
        _wIcon = w[1];
    }

    //! Nouvelle graine, differente de la precedente, < 1 000 000
    //! (garantit l'absence de debordement dans Composer.slotSeed).
    private function newSeed(prev) {
        var t = System.getTimer();
        var s = (t + prev * 7) % 999983;
        if (s < 0) {
            s = -s;
        }
        s += 1;
        if (s == prev) {
            s = (s % 999983) + 1;
        }
        return s;
    }

    private function codesKey(codes) {
        var s = "";
        for (var i = 0; i < codes.size(); i++) {
            s = s + codes[i] + ",";
        }
        return s;
    }

    private function rowKey(icons, texts) {
        var s = "";
        for (var i = 0; i < icons.size(); i++) {
            s = s + icons[i] + ":" + codesKey(texts[i]) + ";";
        }
        return s;
    }
}
