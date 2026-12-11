// Analyse statique "maison" du projet Monkey C (faute de compilateur ici).
// Verifie : symboles non declares, arite des appels entre nos modules/classes,
// variables redeclarees dans une meme fonction, et liste les appels Toybox.
import fs from "fs";
import path from "path";
const plugin = (await import("@markw65/prettier-plugin-monkeyc")).default;

const dir = process.argv[2];
const files = fs.readdirSync(dir).filter(f => f.endsWith(".mc")).sort();
const asts = {};
for (const f of files) {
  asts[f] = await plugin.parsers.monkeyc.parse(fs.readFileSync(path.join(dir, f), "utf8"), {});
}

// ---------------------------------------------------------------- collecte
const modules = {};   // nom -> {consts:Set, vars:Set, funcs:{name:arity}}
const classes = {};   // nom -> {vars:Set, methods:{name:arity}, sup}
function declsOf(block, into, isClass) {
  for (let el of block.body) {
    if (el.type === "ClassElement") el = el.item;
    if (el.type === "VariableDeclaration") {
      for (const d of el.declarations) (el.kind === "const" ? into.consts : into.vars).add(d.id.name);
    } else if (el.type === "FunctionDeclaration") {
      if (into.funcs[el.id.name] !== undefined) problems.push(`fonction declaree deux fois : ${el.id.name}`);
      into.funcs[el.id.name] = el.params.length;
    }
  }
}
const problems = [];
for (const [f, ast] of Object.entries(asts)) {
  for (const top of ast.body) {
    if (top.type === "ModuleDeclaration") {
      const m = modules[top.id.name] = { consts: new Set(), vars: new Set(), funcs: Object.create(null), file: f };
      declsOf(top.body, m, false);
    } else if (top.type === "ClassDeclaration") {
      const c = classes[top.id.name] = { consts: new Set(), vars: new Set(), funcs: Object.create(null), sup: top.superClass && (top.superClass.name || top.superClass.property?.name), file: f };
      declsOf(top.body, c, true);
    }
  }
}

// noms globaux connus (Toybox importes + nos modules/classes)
const GLOBALS = new Set(["Toybox", "Rez", "Graphics", "System", "WatchUi", "Lang", "Math", "Application",
  "ActivityMonitor", "Activity", "Time", "Weather", "Dc", "WatchFace", "AppBase", "Menu2",
  "Menu2InputDelegate", "null", "true", "false", "self", "me",
  ...Object.keys(modules), ...Object.keys(classes)]);

// methodes de nos classes : nom -> [arites] (pour verifier obj.methode(...))
const methodArity = Object.create(null);
for (const [cn, c] of Object.entries(classes)) for (const [fn, a] of Object.entries(c.funcs)) (methodArity[fn] ||= []).push([cn, a]);

const toyboxUses = new Map();
function memberChain(e) {
  if (e.type === "Identifier") return e.name;
  if (e.type === "MemberExpression" && !e.computed) {
    const o = memberChain(e.object);
    return o ? o + "." + e.property.name : null;
  }
  return null;
}

// ---------------------------------------------------------------- parcours
function checkFunction(fn, ctxName, ctx, isClass, file) {
  const locals = new Set(fn.params.map(p => p.name || p.left?.name));
  const declared = new Map();
  // 1) collecter les var de toute la fonction (et detecter les doublons)
  (function collect(n) {
    if (!n || typeof n !== "object") return;
    if (Array.isArray(n)) return n.forEach(collect);
    if (n.type === "VariableDeclaration") {
      for (const d of n.declarations) {
        if (declared.has(d.id.name)) problems.push(`${file} ${ctxName}.${fn.id.name} : variable "${d.id.name}" declaree deux fois dans la meme fonction`);
        declared.set(d.id.name, true);
        locals.add(d.id.name);
      }
    }
    for (const k of Object.keys(n)) if (k !== "loc" && k !== "range") collect(n[k]);
  })(fn.body);
  // 2) verifier les identifiants et les appels
  (function walk(n, parent, key) {
    if (!n || typeof n !== "object") return;
    if (Array.isArray(n)) return n.forEach(x => walk(x, parent, key));
    if (n.type === "UnaryExpression" && n.operator === ":") return;   // symbole :nom
    if (n.type === "CatchClause" && n.param) locals.add(n.param.name);
    if (n.type === "MemberExpression") {
      const chain = memberChain(n);
      if (chain) {
        const root = chain.split(".")[0];
        if (["Graphics", "System", "WatchUi", "Application", "ActivityMonitor", "Activity", "Time", "Weather", "Math", "Lang", "Toybox"].includes(root)) {
          toyboxUses.set(chain, (toyboxUses.get(chain) || 0) + 1);
        }
        if (modules[root] && chain.split(".").length === 2) {
          const nm = chain.split(".")[1];
          const M = modules[root];
          if (!M.consts.has(nm) && !M.vars.has(nm) && M.funcs[nm] === undefined) problems.push(`${file} ${ctxName}.${fn.id.name} : ${chain} n'existe pas`);
        }
      }
      walk(n.object, n, "object");
      if (n.computed) walk(n.property, n, "property");
      return;
    }
    if (n.type === "CallExpression") {
      const cal = n.callee;
      const nargs = n.arguments.length;
      if (cal.type === "Identifier") {
        const nm = cal.name;
        const a = ctx.funcs[nm];
        if (a !== undefined && a !== nargs) problems.push(`${file} ${ctxName}.${fn.id.name} : appel ${nm}() avec ${nargs} argument(s), attendu ${a}`);
        if (a === undefined && !locals.has(nm) && !GLOBALS.has(nm)) {
          // methode heritee (WatchFace, Menu2...) ou inconnue
          const inherited = isClass && ["addItem", "setLayout", "findDrawableById"].includes(nm);
          if (!inherited) problems.push(`${file} ${ctxName}.${fn.id.name} : fonction inconnue ${nm}()`);
        }
      } else if (cal.type === "MemberExpression" && !cal.computed) {
        const chain = memberChain(cal);
        const parts = chain ? chain.split(".") : null;
        if (parts && parts.length === 2 && modules[parts[0]]) {
          const a = modules[parts[0]].funcs[parts[1]];
          if (a !== undefined && a !== nargs) problems.push(`${file} ${ctxName}.${fn.id.name} : appel ${chain}() avec ${nargs} argument(s), attendu ${a}`);
        } else if (parts && parts.length === 2 && classes[parts[0]] && parts[1] === "initialize") {
          // SuperClass.initialize()
        } else {
          const mn = cal.property.name;
          const ARRAY_LIKE = new Set(["add", "size", "addAll", "remove", "toString", "equals", "toCharArray", "toNumber", "toFloat"]);
          const cands = ARRAY_LIKE.has(mn) ? null : methodArity[mn];
          if (cands && !cands.some(([, a]) => a === nargs)) {
            problems.push(`${file} ${ctxName}.${fn.id.name} : ${chain || "obj." + mn}() avec ${nargs} argument(s), attendu ${cands.map(([c, a]) => c + ":" + a).join(" ou ")}`);
          }
        }
      }
    }
    if (n.type === "NewExpression") {
      const cn = memberChain(n.callee);
      if (classes[cn]) {
        const a = classes[cn].funcs["initialize"] ?? 0;
        if (a !== n.arguments.length) problems.push(`${file} ${ctxName}.${fn.id.name} : new ${cn}() avec ${n.arguments.length} argument(s), attendu ${a}`);
      }
    }
    if (n.type === "Identifier") {
      const nm = n.name;
      const isProp = parent && parent.type === "Property" && key === "key";
      const isDeclId = parent && (parent.type === "VariableDeclarator" && key === "id");
      const inheritedOk = isClass && ["addItem", "setLayout", "findDrawableById"].includes(nm);  // methodes de Menu2 / View
      if (!isProp && !isDeclId && !inheritedOk && !locals.has(nm) && !ctx.consts.has(nm) && !ctx.vars.has(nm) &&
          ctx.funcs[nm] === undefined && !GLOBALS.has(nm)) {
        problems.push(`${file} ${ctxName}.${fn.id.name} : symbole non declare "${nm}"`);
      }
      return;
    }
    for (const k of Object.keys(n)) {
      if (k === "loc" || k === "range" || k === "returnType" || k === "ts") continue;
      walk(n[k], n, k);
    }
  })(fn.body, null, null);
}

for (const [f, ast] of Object.entries(asts)) {
  for (const top of ast.body) {
    if (top.type !== "ModuleDeclaration" && top.type !== "ClassDeclaration") continue;
    const ctx = top.type === "ModuleDeclaration" ? modules[top.id.name] : classes[top.id.name];
    for (let el of top.body.body) {
      if (el.type === "ClassElement") el = el.item;
      if (el.type === "FunctionDeclaration") checkFunction(el, top.id.name, ctx, top.type === "ClassDeclaration", f);
    }
  }
}

console.log("Modules :", Object.entries(modules).map(([k, v]) => `${k}(${Object.keys(v.funcs).length} fn)`).join(", "));
console.log("Classes :", Object.entries(classes).map(([k, v]) => `${k} < ${v.sup || "-"}`).join(", "));
console.log("\nAPI Toybox utilisees :");
for (const [k, v] of [...toyboxUses.entries()].sort()) console.log("   " + k + (v > 1 ? `  (x${v})` : ""));
console.log("\n" + (problems.length ? "PROBLEMES :\n - " + problems.join("\n - ") : "Aucun probleme detecte."));
process.exit(problems.length ? 1 : 0);
