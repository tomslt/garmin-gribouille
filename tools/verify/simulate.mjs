// Mini-simulateur : execute GribouilleApp / GribouilleView / SettingsMenu
// (le vrai code Monkey C) avec des API Toybox simulees, enregistre les
// appels de dessin de chaque onUpdate et mesure le travail effectue.
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
import { Program, F32, N, FL, MNum, MFloat, MSym, MObj, str } from "./mcinterp.mjs";
F32.on = true;

// ---------------------------------------------------------------- etat simule
const W = {
  hour: 10, min: 42, sec: 5, timer: 123456,
  steps: 7087, calories: 1649, hr: 62, hrHist: 61,
  weather: { temperature: 16, condition: 1 }, statute: false, is24: true,
  props: {}, requested: 0, popped: 0,
};
// valeurs par defaut des proprietes (resources/settings/properties.xml)
const propsXml = fs.readFileSync(path.join(ROOT, "resources/settings/properties.xml"), "utf8");
for (const m of propsXml.matchAll(/<property id="(\w+)" type="(\w+)">([^<]+)<\/property>/g)) {
  W.props[m[1]] = m[2] === "boolean" ? m[3] === "true" : N(parseInt(m[3]));
}
const strings = {};
for (const m of fs.readFileSync(path.join(ROOT, "resources/strings/strings.xml"), "utf8").matchAll(/<string id="(\w+)">([^<]*)<\/string>/g)) strings[m[1]] = m[2];

const has = (...names) => (sym) => names.includes(sym);
let frame = null;
const dc = {
  mockHas: has("setAntiAlias"),
  getWidth: () => N(416), getHeight: () => N(416),
  setColor: (fg) => frame.push(["c", fg.v]),
  clear: () => frame.push(["clear"]),
  setAntiAlias: (b) => frame.push(["aa", b]),
  setPenWidth: (w) => frame.push(["w", w.v]),
  drawLine: (a, b, c, d) => frame.push(["l", a.v, b.v, c.v, d.v]),
  fillCircle: (x, y, r) => frame.push(["o", x.v, y.v, r.v]),
};
const menuItems = [];
const mkItem = (cls) => (args) => {
  const it = { mockClass: cls, label: args[0], sub: args[1], id: args[2], enabled: cls === "ToggleMenuItem" ? args[3] : null };
  it.getId = () => it.id;
  it.isEnabled = () => it.enabled;
  it.setSubLabel = (s) => { it.sub = s; };
  return it;
};
const moment = (t) => ({ value: () => N(t) });
const mocks = {
  Math: { sin: (x) => FL(Math.sin(x.v)), cos: (x) => FL(Math.cos(x.v)), sqrt: (x) => FL(Math.sqrt(x.v)) },
  Lang: { Boolean: "Boolean", Number: "Number" },
  Toybox: { mockHas: has("Weather") },
  Graphics: { COLOR_BLACK: N(0), COLOR_TRANSPARENT: N(-1) },
  System: {
    getClockTime: () => ({ hour: N(W.hour), min: N(W.min), sec: N(W.sec) }),
    getDeviceSettings: () => ({ mockHas: has("requiresBurnInProtection"), is24Hour: W.is24, requiresBurnInProtection: true,
                                temperatureUnits: N(W.statute ? 1 : 0) }),
    getTimer: () => N(W.timer),
    UNIT_STATUTE: N(1), UNIT_METRIC: N(0),
  },
  ActivityMonitor: {
    mockHas: has("getHeartRateHistory"),
    getInfo: () => ({ steps: W.steps === null ? null : N(W.steps), calories: W.calories === null ? null : N(W.calories) }),
    getHeartRateHistory: () => ({ next: () => (W.hrHist === null ? null : { heartRate: N(W.hrHist) }) }),
    INVALID_HR_SAMPLE: N(255),
  },
  Activity: { getActivityInfo: () => ({ currentHeartRate: W.hr === null ? null : N(W.hr) }) },
  Weather: {
    mockHas: has("getCurrentConditions", "getSunrise", "getSunset"),
    getCurrentConditions: () => (W.weather === null ? null : {
      temperature: W.weather.temperature === null ? null : (Number.isInteger(W.weather.temperature) ? N(W.weather.temperature) : FL(W.weather.temperature)),
      condition: W.weather.condition === null ? null : N(W.weather.condition),
      observationLocationPosition: { lat: 48.6 },
    }),
    getSunrise: () => moment(1000), getSunset: () => moment(2000),
  },
  Time: { now: () => moment(W.night ? 2500 : 1500) },
  Application: { Properties: {
    getValue: (k) => { if (!(k in W.props)) throw Object.assign(new Error("InvalidKeyException"), { fromMock: true }); return W.props[k]; },
    setValue: (k, v) => { W.props[k] = v; },
  } },
  WatchUi: {
    requestUpdate: () => { W.requested++; return null; },
    loadResource: (sym) => strings[sym.n],
    popView: () => { W.popped++; return null; },
    SLIDE_IMMEDIATE: N(0),
    ToggleMenuItem: { mockClass: "ToggleMenuItem", mockNew: mkItem("ToggleMenuItem") },
    MenuItem: { mockClass: "MenuItem", mockNew: mkItem("MenuItem") },
  },
  Rez: { Strings: new Proxy({}, { get: (_, k) => (typeof k === "string" && k in strings ? new MSym(k) : undefined), has: (_, k) => k in strings }) },
  WatchFace: { initialize: () => null },
  AppBase: { initialize: () => null },
  Menu2: { initialize: () => null },
  Menu2InputDelegate: { initialize: () => null },
};

const prog = new Program(path.join(ROOT, "source"), mocks);
await prog.load();
// methodes heritees de Menu2 (addItem)
const origNew = prog.newObject.bind(prog);
prog.newObject = (cls, args) => {
  const o = new MObj(cls);
  if (cls.sup === "Menu2") o.mockMethods = { addItem: (it) => { menuItems.push(it); return null; } };
  // reprise de l'initialisation standard
  for (let c = cls; c; c = prog.classes.get(c.sup)) for (const d of c.vars) for (const v of d.declarations)
    o.f.set(v.id.name, v.init ? prog.eval(v.init, { self: o, cls: c, locals: [new Map()] }) : null);
  const init = cls.funcs.get("initialize");
  if (init) prog.callFunc(init, args, { self: o, cls });
  return o;
};

// compteur de noeuds evalues (approximation du nombre d'instructions)
let nodes = 0;
const origEval = prog.eval.bind(prog), origExec = prog.exec.bind(prog);
prog.eval = (e, ctx) => { nodes++; return origEval(e, ctx); };
prog.exec = (s, ctx) => { nodes++; return origExec(s, ctx); };

function method(obj, name, args = []) {
  const fm = prog.findMethod(obj.cls, name);
  if (!fm) throw new Error("methode absente " + name);
  return prog.callFunc(fm[1], args, { self: obj, cls: fm[0] });
}

// ---------------------------------------------------------------- scenario
const frames = [];
const log = [];
function update(label) {
  frame = [];
  nodes = 0;
  method(view, "onUpdate", [dc]);
  const lines = frame.filter((c) => c[0] === "l").length, circles = frame.filter((c) => c[0] === "o").length;
  frames.push({ label, calls: frame });
  log.push(`${label.padEnd(46)} noeuds evalues ${String(nodes).padStart(7)}   dessin : ${lines} lignes, ${circles} cercles`);
  return nodes;
}

const app = prog.newObject(prog.classes.get("GribouilleApp"), []);
const iv = method(app, "getInitialView");
const view = iv[0];
method(view, "onLayout", [dc]);
method(view, "onShow");

update("10:42:05 haute conso (1er affichage)");
W.sec = 6; W.timer += 1000;
update("10:42:06 seconde suivante (rien ne change)");
W.sec = 7; W.hr = 63; W.timer += 1000;
update("10:42:07 FC 62 -> 63 (ligne du bas seule)");
method(view, "onEnterSleep");
update("10:42:20 Always-On (entree en veille)");
W.min = 43; W.sec = 0; W.timer += 40000;
update("10:43:00 Always-On minute suivante");
W.sec = 20; W.timer += 20000;
method(view, "onExitSleep");
update("10:43:20 lever du poignet (nouveau dessin)");
W.min = 44; W.sec = 0; W.steps = 7212; W.timer += 40000;
update("10:44:00 nouvelle minute en haute conso");
W.weather = null; W.hr = null; W.hrHist = null; W.calories = null; W.steps = null; W.timer += 1000;
update("10:44:01 donnees indisponibles");
W.weather = { temperature: -4.6, condition: 4 }; W.hr = 58; W.calories = 812; W.steps = 12951; W.timer += 1000;
update("10:44:02 neige, -4.6 C (arrondi)");

// reglages sur la montre
const sv = method(app, "getSettingsView");
const menu = sv[0], delegate = sv[1];
const byId = (id) => menuItems.find((it) => it.id === id);
log.push(`Menu de reglages : ${menuItems.length} options -> ` + menuItems.map((it) => `${it.label}${it.sub ? " [" + it.sub + "]" : ""}${it.enabled !== null ? (it.enabled ? " (oui)" : " (non)") : ""}`).join(" | "));
const pal = byId("palette");
method(delegate, "onSelect", [pal]);
method(delegate, "onSelect", [pal]);
const stepsItem = byId("showSteps"); stepsItem.enabled = false; method(delegate, "onSelect", [stepsItem]);
const irrItem = byId("irregularity"); method(delegate, "onSelect", [irrItem]);
const fmtItem = byId("timeFormat"); method(delegate, "onSelect", [fmtItem]);
const tuItem = byId("tempUnit");
method(delegate, "onSelect", [tuItem]);
const tuFirst = tuItem.sub;
method(delegate, "onSelect", [tuItem]);
method(delegate, "onBack");
log.push(`Apres selection : couleurs [${pal.sub}], irregularite [${irrItem.sub}], format [${fmtItem.sub}], unite de temperature [${tuFirst}] puis [${tuItem.sub}], pas affiches = ${W.props.showSteps}, vue fermee = ${W.popped === 1}`);
// temperature reellement retenue par la vue (valeur affichee, sans le symbole degre)
const shownTemp = () => { const t = view.f.get("_wTemp"); return t === null || t === undefined ? "null" : t.v; };
W.hour = 18; W.min = 8; W.timer += 5000;
method(view, "onShow");
update("18:08 apres reglages (Froid, Gribouillis, 12 h)");
log.push(`   montre en metrique, unite forcee Fahrenheit : -4.6 C -> ${shownTemp()} (attendu 24)`);
W.statute = true; W.night = true; W.weather = { temperature: 20, condition: 0 }; W.timer += 1000;
W.props.showSteps = true; W.props.tempUnit = N(0);
method(app, "onSettingsChanged");
update("18:08 nuit, montre en degres F, pas reaffiches");
log.push(`   unite comme la montre (imperial) : 20 C -> ${shownTemp()} (attendu 68)`);
W.props.tempUnit = N(1); W.timer += 1000;
method(app, "onSettingsChanged");
update("18:08 meme minute, unite forcee Celsius");
log.push(`   montre en imperial, unite forcee Celsius : 20 C -> ${shownTemp()} (attendu 20, sans attendre la minute suivante)`);
W.props.palette = N(4); W.props.timeSize = N(2); W.props.showCalories = false; W.props.showHeartRate = false;
method(app, "onSettingsChanged");
W.hour = 23; W.min = 59; W.timer += 1000;
update("23:59 Blanc, taille Grande, ligne du bas masquee");
W.props.showSteps = false; W.props.showWeather = false; W.props.timeFormat = N(2); W.props.irregularity = N(0);
method(app, "onSettingsChanged");
W.hour = 0; W.min = 0; W.timer += 1000;
update("0:00 sans infos, Sage, 24 h");

console.log(log.join("\n"));
fs.writeFileSync(process.argv[2] || "/tmp/frames.json", JSON.stringify(frames));
console.log("\n" + frames.length + " images enregistrees, appels de requestUpdate : " + W.requested);
