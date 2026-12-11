// Execute le vrai code Monkey C (source/*.mc) via le mini-interpreteur et
// compare chaque trait avec le moteur de reference Python.
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
import { Program, F32, N, FL, MNum, MFloat } from "./mcinterp.mjs";

const mode = process.argv[3] || "f64";
F32.on = mode === "f32";
const cases = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));

const mocks = {
  Math: { sin: (x) => FL(Math.sin(x.v)), cos: (x) => FL(Math.cos(x.v)), sqrt: (x) => FL(Math.sqrt(x.v)) },
  Lang: { Boolean: "Boolean", Number: "Number" },
};
const prog = new Program(path.join(ROOT, "source"), mocks);
await prog.load();
const Prefs = prog.modules.get("Prefs");
const Composer = prog.modules.get("Composer");
const plain = (v) => (v instanceof MNum || v instanceof MFloat ? v.v : Array.isArray(v) ? v.map(plain) : v);

let worst = 0, total = 0, exact = 0, errors = 0;
for (const c of cases) {
  Prefs.vars.set("irregularity", N(c.irr));
  Prefs.vars.set("timeSize", N(c.size ?? 1));
  Prefs.vars.set("palette", N(c.pal));
  let got;
  try {
    if (c.kind === "time") {
      got = prog.callFunc(Composer.funcs.get("composeTime"),
        [N(416), c.codes.map(N), N(c.seed), c.aod, N(c.minuteKey), c.hasRows], { mod: Composer });
    } else {
      got = prog.callFunc(Composer.funcs.get("composeRow"),
        [N(416), N(c.seed), c.icons.map(N), c.texts.map((t) => t.map(N)), FL(c.rowY), N(c.slot0), N(c.accent)], { mod: Composer });
    }
  } catch (e) {
    errors++;
    console.log(`ERREUR d'execution (${c.kind} ${c.text || ""}) : ${e.message}`);
    continue;
  }
  got = plain(got);
  // got = [couleur, traits, couleur, traits...]
  const exp = c.items;
  let diff = 0, same = true;
  if (got.length !== exp.length * 2) { console.log(`${c.kind} ${c.text || c.icons} : ${got.length / 2} elements au lieu de ${exp.length}`); errors++; continue; }
  for (let i = 0; i < exp.length; i++) {
    const [ec, es] = exp[i];
    const gc = got[2 * i], gs = got[2 * i + 1];
    if (gc !== ec) { same = false; console.log(`${c.kind} ${c.text || ""} element ${i} : couleur ${gc.toString(16)} au lieu de ${ec.toString(16)}`); }
    if (gs.length !== es.length) { same = false; console.log(`${c.kind} ${c.text || ""} element ${i} : ${gs.length} traits au lieu de ${es.length}`); continue; }
    for (let s = 0; s < es.length; s++) {
      if (gs[s].length !== es[s].length) { same = false; diff = 999; console.log(`element ${i} trait ${s} : ${gs[s].length / 3} points au lieu de ${es[s].length / 3}`); continue; }
      for (let q = 0; q < es[s].length; q++) {
        const d = Math.abs(gs[s][q] - es[s][q]);
        if (d) same = false;
        diff = Math.max(diff, d);
      }
    }
  }
  total++;
  if (same) exact++;
  worst = Math.max(worst, diff);
}
console.log(`\nMode ${mode === "f32" ? "flottants 32 bits (comme la montre)" : "flottants 64 bits (comme Python)"} : ${total} cas compares, ${exact} identiques au pixel pres, ecart max ${worst} px, ${errors} erreur(s). Appels de fonctions : ${prog.calls}`);
process.exit(errors ? 1 : 0);
