// Mini-interpreteur du sous-ensemble Monkey C utilise par Gribouille.
// But : executer le VRAI code source/*.mc (sans SDK) pour verifier qu'il
// produit les memes traits que le moteur de reference Python, et detecter
// les erreurs d'execution (symbole inconnu, mauvais nombre d'arguments,
// index hors limites, null...). Semantique emulee : Number = entier 32 bits
// (division entiere, debordement), Float = flottant 32 bits (Math.fround).
import fs from "fs";
import path from "path";
const plugin = (await import("@markw65/prettier-plugin-monkeyc")).default;

export const F32 = { on: true };
const fr = (x) => (F32.on ? Math.fround(x) : x);

class MNum { constructor(v) { this.v = v | 0; } }        // Number
class MFloat { constructor(v) { this.v = fr(v); } }      // Float
class MSym { constructor(n) { this.n = n; } }
class MChar { constructor(c) { this.c = c; } }
class MObj { constructor(cls) { this.cls = cls; this.f = new Map(); } }
class MErr extends Error {}
const N = (v) => new MNum(v);
const FL = (v) => new MFloat(v);
const isNum = (x) => x instanceof MNum || x instanceof MFloat;

function arith(op, a, b) {
  if (op === "+" && (typeof a === "string" || typeof b === "string")) return str(a) + str(b);
  if (!isNum(a) || !isNum(b)) throw new MErr(`operation ${op} sur valeurs non numeriques (${desc(a)}, ${desc(b)})`);
  const flt = a instanceof MFloat || b instanceof MFloat;
  const x = a.v, y = b.v;
  switch (op) {
    case "+": return flt ? FL(x + y) : N(x + y);
    case "-": return flt ? FL(x - y) : N(x - y);
    case "*": return flt ? FL(x * y) : N(Math.imul(x, y));
    case "/":
      if (flt) return FL(x / y);
      if (y === 0) throw new MErr("division entiere par zero");
      return N(Math.trunc(x / y));
    case "%":
      if (flt) throw new MErr("% sur un Float");
      if (y === 0) throw new MErr("modulo par zero");
      return N(x % y);
    case "&": return N(x & y);
    case "|": return N(x | y);
    case "^": return N(x ^ y);
    case "<<": return N(x << y);
    case ">>": return N(x >> y);
    case "<": return x < y;
    case ">": return x > y;
    case "<=": return x <= y;
    case ">=": return x >= y;
  }
  throw new MErr("operateur inconnu " + op);
}
function eq(a, b) {
  if (isNum(a) && isNum(b)) return a.v === b.v;
  if (a instanceof MSym && b instanceof MSym) return a.n === b.n;
  if (a instanceof MChar && b instanceof MChar) return a.c === b.c;
  return a === b;
}
function str(x) {
  if (typeof x === "string") return x;
  if (x instanceof MNum) return String(x.v);
  if (x instanceof MFloat) return x.v.toFixed(6);
  if (x === null) return "null";
  if (x === true || x === false) return String(x);
  if (Array.isArray(x)) return "[" + x.map(str).join(", ") + "]";
  return desc(x);
}
function desc(x) {
  if (x === null) return "null";
  if (x instanceof MObj) return "objet " + x.cls.name;
  if (Array.isArray(x)) return "Array";
  return x && x.constructor ? x.constructor.name : typeof x;
}
function truthy(x) {
  if (x === true) return true;
  if (x === false || x === null) return false;
  if (isNum(x)) return x.v !== 0;
  throw new MErr("condition non booleenne : " + desc(x));
}

// ------------------------------------------------------------- programme
export class Program {
  constructor(dir, mocks) {
    this.modules = new Map();   // nom -> {name, consts:Map, vars:Map, funcs:Map, decl}
    this.classes = new Map();   // nom -> {name, vars:[decl], funcs:Map, sup}
    this.mocks = mocks;         // objets JS pour Toybox
    this.calls = 0;
    this.dir = dir;
  }
  async load() {
    for (const f of fs.readdirSync(this.dir).filter((f) => f.endsWith(".mc"))) {
      const ast = await plugin.parsers.monkeyc.parse(fs.readFileSync(path.join(this.dir, f), "utf8"), {});
      for (const top of ast.body) {
        if (top.type === "ModuleDeclaration") {
          const m = { name: top.id.name, consts: new Map(), vars: new Map(), funcs: new Map(), pending: [] };
          for (let el of top.body.body) {
            if (el.type === "FunctionDeclaration") m.funcs.set(el.id.name, el);
            else if (el.type === "VariableDeclaration") m.pending.push(el);
          }
          this.modules.set(m.name, m);
        } else if (top.type === "ClassDeclaration") {
          const c = { name: top.id.name, vars: [], funcs: new Map(), sup: top.superClass ? (top.superClass.name || top.superClass.property?.name) : null };
          for (let el of top.body.body) {
            if (el.type === "ClassElement") el = el.item;
            if (el.type === "FunctionDeclaration") c.funcs.set(el.id.name, el);
            else if (el.type === "VariableDeclaration") c.vars.push(el);
          }
          this.classes.set(c.name, c);
        }
      }
    }
    // initialiser constantes et variables de module
    for (const m of this.modules.values()) {
      for (const d of m.pending) for (const v of d.declarations) {
        const val = v.init ? this.eval(v.init, { mod: m, locals: [new Map()] }) : null;
        (d.kind === "const" ? m.consts : m.vars).set(v.id.name, val);
      }
    }
  }

  // --- appels
  callFunc(fn, args, ctx) {
    if (args.length !== fn.params.length) throw new MErr(`${fn.id.name}() appelee avec ${args.length} argument(s) au lieu de ${fn.params.length}`);
    if (++this.calls > 5e6) throw new MErr("trop d'appels");
    const locals = new Map();
    fn.params.forEach((p, i) => locals.set(p.name || (p.left && p.left.name), args[i]));
    const c2 = { mod: ctx.mod, self: ctx.self, cls: ctx.cls, locals: [locals] };
    try { this.execBlock(fn.body, c2); } catch (e) { if (e && e.ret !== undefined) return e.ret.v; throw e; }
    return null;
  }
  newObject(cls, args) {
    const o = new MObj(cls);
    for (let c = cls; c; c = this.classes.get(c.sup)) {
      for (const d of c.vars) for (const v of d.declarations) {
        o.f.set(v.id.name, v.init ? this.eval(v.init, { self: o, cls: c, locals: [new Map()] }) : null);
      }
    }
    const init = cls.funcs.get("initialize");
    if (init) this.callFunc(init, args, { self: o, cls });
    else if (args.length) throw new MErr(`new ${cls.name}() sans initialize`);
    return o;
  }
  findMethod(cls, name) {
    for (let c = cls; c; c = this.classes.get(c.sup)) if (c.funcs.has(name)) return [c, c.funcs.get(name)];
    return null;
  }

  // --- resolution des identifiants
  lookup(name, ctx) {
    for (let i = ctx.locals.length - 1; i >= 0; i--) if (ctx.locals[i].has(name)) return { get: () => ctx.locals[i].get(name), set: (v) => ctx.locals[i].set(name, v) };
    if (ctx.self && ctx.self.f.has(name)) return { get: () => ctx.self.f.get(name), set: (v) => ctx.self.f.set(name, v) };
    if (ctx.mod) {
      if (ctx.mod.consts.has(name)) return { get: () => ctx.mod.consts.get(name), set: () => { throw new MErr("affectation d'une constante " + name); } };
      if (ctx.mod.vars.has(name)) return { get: () => ctx.mod.vars.get(name), set: (v) => ctx.mod.vars.set(name, v) };
    }
    if (this.modules.has(name)) return { get: () => ({ module: this.modules.get(name) }) };
    if (this.classes.has(name)) return { get: () => ({ klass: this.classes.get(name) }) };
    if (this.mocks[name] !== undefined) return { get: () => this.mocks[name] };
    if (name === "null") return { get: () => null };
    throw new MErr("symbole non declare : " + name);
  }

  // --- instructions
  execBlock(block, ctx) {
    ctx.locals.push(new Map());
    try { for (const st of block.body) this.exec(st, ctx); } finally { ctx.locals.pop(); }
  }
  exec(st, ctx) {
    switch (st.type) {
      case "BlockStatement": return this.execBlock(st, ctx);
      case "VariableDeclaration":
        for (const d of st.declarations) {
          const top = ctx.locals[ctx.locals.length - 1];
          top.set(d.id.name, d.init ? this.eval(d.init, ctx) : null);
        }
        return;
      case "ExpressionStatement": this.eval(st.expression, ctx); return;
      case "IfStatement":
        if (truthy(this.eval(st.test, ctx))) this.exec(st.consequent, ctx);
        else if (st.alternate) this.exec(st.alternate, ctx);
        return;
      case "ForStatement": {
        ctx.locals.push(new Map());
        try {
          if (st.init) st.init.type === "VariableDeclaration" ? this.exec(st.init, ctx) : this.eval(st.init, ctx);
          let guard = 0;
          while (!st.test || truthy(this.eval(st.test, ctx))) {
            if (++guard > 1e6) throw new MErr("boucle infinie ?");
            try { this.exec(st.body, ctx); } catch (e) { if (e === BREAK) break; if (e !== CONTINUE) throw e; }
            if (st.update) this.eval(st.update, ctx);
          }
        } finally { ctx.locals.pop(); }
        return;
      }
      case "WhileStatement": {
        let guard = 0;
        while (truthy(this.eval(st.test, ctx))) {
          if (++guard > 1e6) throw new MErr("boucle infinie ?");
          try { this.exec(st.body, ctx); } catch (e) { if (e === BREAK) break; if (e !== CONTINUE) throw e; }
        }
        return;
      }
      case "ReturnStatement": throw { ret: { v: st.argument ? this.eval(st.argument, ctx) : null } };
      case "BreakStatement": throw BREAK;
      case "ContinueStatement": throw CONTINUE;
      case "TryStatement":
        try { this.exec(st.block, ctx); }
        catch (e) {
          if (e && (e.ret !== undefined || e === BREAK || e === CONTINUE)) throw e;
          if (e instanceof MErr && !(e.fromMock)) throw e;  // erreur de programme : on la remonte
          if (st.handler) { ctx.locals.push(new Map([[st.handler.param.name, e]])); try { this.exec(st.handler.body, ctx); } finally { ctx.locals.pop(); } }
        }
        return;
      default: throw new MErr("instruction non geree : " + st.type);
    }
  }

  // --- expressions
  eval(e, ctx) {
    switch (e.type) {
      case "Literal": {
        if (typeof e.value === "number") return /^-?\d+$/.test(e.raw) || /^0x/i.test(e.raw) ? N(e.value) : FL(e.value);
        return e.value;
      }
      case "Identifier": return this.lookup(e.name, ctx).get();
      case "ArrayExpression": return e.elements.map((x) => this.eval(x, ctx));
      case "SizedArrayExpression": {
        const n = this.eval(e.size, ctx);
        if (!(n instanceof MNum)) throw new MErr("taille de tableau non entiere");
        return new Array(n.v).fill(null);
      }
      case "ObjectExpression": {
        const m = new Map();
        for (const p of e.properties) m.set(this.eval(p.key, ctx), this.eval(p.value, ctx));
        return m;
      }
      case "UnaryExpression": {
        if (e.operator === ":") return new MSym(e.argument.name);
        const v = this.eval(e.argument, ctx);
        if (e.operator === "-") { if (v instanceof MNum) return N(-v.v); if (v instanceof MFloat) return FL(-v.v); throw new MErr("- sur non nombre"); }
        if (e.operator === "!") return !truthy(v);
        if (e.operator === "~") return N(~v.v);
        throw new MErr("unaire " + e.operator);
      }
      case "LogicalExpression": {
        const op = e.operator;
        if (op === "&&" || op === "and") return truthy(this.eval(e.left, ctx)) ? truthy(this.eval(e.right, ctx)) : false;
        if (op === "||" || op === "or") return truthy(this.eval(e.left, ctx)) ? true : truthy(this.eval(e.right, ctx));
        throw new MErr("logique " + op);
      }
      case "BinaryExpression": {
        if (e.operator === "as") return this.eval(e.left, ctx);
        const a = this.eval(e.left, ctx);
        if (e.operator === "has") {
          const sym = e.right.argument.name;
          if (a && a.mockHas) return a.mockHas(sym);
          if (a instanceof MObj) return a.f.has(sym) || !!this.findMethod(a.cls, sym);
          if (a && a.module) return a.module.funcs.has(sym) || a.module.consts.has(sym) || a.module.vars.has(sym);
          if (a && typeof a === "object") return sym in a;
          return false;
        }
        if (e.operator === "instanceof") {
          const t = this.eval(e.right, ctx);
          if (t === "Boolean") return a === true || a === false;
          if (t === "Number") return a instanceof MNum;
          if (t && t.klass) return a instanceof MObj && (() => { for (let c = a.cls; c; c = this.classes.get(c.sup)) if (c === t.klass) return true; return false; })();
          if (t && t.mockClass) return a instanceof MObj ? false : !!(a && a.mockClass === t.mockClass);
          throw new MErr("instanceof non gere");
        }
        const b = this.eval(e.right, ctx);
        if (e.operator === "==") return eq(a, b);
        if (e.operator === "!=") return !eq(a, b);
        return arith(e.operator, a, b);
      }
      case "ConditionalExpression": return truthy(this.eval(e.test, ctx)) ? this.eval(e.consequent, ctx) : this.eval(e.alternate, ctx);
      case "AssignmentExpression": {
        const ref = this.ref(e.left, ctx);
        let v = this.eval(e.right, ctx);
        if (e.operator !== "=") v = arith(e.operator.slice(0, -1), ref.get(), v);
        ref.set(v);
        return v;
      }
      case "UpdateExpression": {
        const ref = this.ref(e.argument, ctx);
        const old = ref.get();
        ref.set(arith(e.operator === "++" ? "+" : "-", old, N(1)));
        return old;
      }
      case "MemberExpression": return this.ref(e, ctx).get();
      case "CallExpression": return this.call(e, ctx);
      case "NewExpression": {
        const t = this.eval(e.callee, ctx);
        const args = e.arguments.map((x) => this.eval(x, ctx));
        if (t && t.klass) return this.newObject(t.klass, args);
        if (t && t.mockNew) return t.mockNew(args);
        throw new MErr("new sur une classe inconnue");
      }
      case "ThisExpression": return ctx.self;
      default: throw new MErr("expression non geree : " + e.type);
    }
  }
  ref(e, ctx) {
    if (e.type === "Identifier") return this.lookup(e.name, ctx);
    if (e.type === "MemberExpression") {
      const o = this.eval(e.object, ctx);
      if (e.computed) {
        const i = this.eval(e.property, ctx);
        if (!Array.isArray(o)) throw new MErr("indexation d'une valeur non tableau : " + desc(o));
        if (!(i instanceof MNum)) throw new MErr("index non entier");
        if (i.v < 0 || i.v >= o.length) throw new MErr(`index ${i.v} hors limites (taille ${o.length})`);
        return { get: () => o[i.v], set: (v) => { o[i.v] = v; } };
      }
      const name = e.property.name;
      if (o === null) throw new MErr("acces a ." + name + " sur null");
      if (o instanceof MObj) {
        if (o.f.has(name)) return { get: () => o.f.get(name), set: (v) => o.f.set(name, v) };
        throw new MErr(`champ ${name} inconnu sur ${o.cls.name}`);
      }
      if (o.module && o.module.consts instanceof Map) {
        const m = o.module;
        if (m.consts.has(name)) return { get: () => m.consts.get(name), set: () => { throw new MErr("constante"); } };
        if (m.vars.has(name)) return { get: () => m.vars.get(name), set: (v) => m.vars.set(name, v) };
        throw new MErr(`${m.name}.${name} n'existe pas`);
      }
      if (typeof o === "object" && name in o) return { get: () => o[name], set: (v) => { o[name] = v; } };
      throw new MErr(`membre ${name} inconnu sur ${desc(o)}`);
    }
    throw new MErr("reference non geree " + e.type);
  }
  call(e, ctx) {
    const c = e.callee;
    const args = () => e.arguments.map((x) => this.eval(x, ctx));
    if (c.type === "Identifier") {
      const name = c.name;
      // methode de l'objet courant, puis fonction du module courant
      if (ctx.self) { const fm = this.findMethod(ctx.self.cls, name); if (fm) return this.callFunc(fm[1], args(), { self: ctx.self, cls: fm[0] }); }
      if (ctx.mod && ctx.mod.funcs.has(name)) return this.callFunc(ctx.mod.funcs.get(name), args(), { mod: ctx.mod });
      if (ctx.self && ctx.self.mockMethods && ctx.self.mockMethods[name]) return ctx.self.mockMethods[name](...args());
      throw new MErr("fonction inconnue : " + name + "()");
    }
    if (c.type === "MemberExpression" && !c.computed) {
      const name = c.property.name;
      const o = this.eval(c.object, ctx);
      const a = args();
      if (o && o.module && o.module.funcs instanceof Map) {
        const f = o.module.funcs.get(name);
        if (!f) throw new MErr(`${o.module.name}.${name}() n'existe pas`);
        return this.callFunc(f, a, { mod: o.module });
      }
      if (o && o.klass && o.klass.funcs instanceof Map) {
        // appel du parent : Classe.initialize()
        const f = o.klass.funcs.get(name);
        if (f) return this.callFunc(f, a, { self: ctx.self, cls: o.klass });
        return null;
      }
      if (o instanceof MObj) {
        const fm = this.findMethod(o.cls, name);
        if (!fm) throw new MErr(`methode ${name}() inconnue sur ${o.cls.name}`);
        return this.callFunc(fm[1], a, { self: o, cls: fm[0] });
      }
      return builtin(o, name, a);
    }
    throw new MErr("appel non gere");
  }
}
const BREAK = { brk: 1 };
const CONTINUE = { cont: 1 };

function builtin(o, name, a) {
  if (Array.isArray(o)) {
    if (name === "size") return N(o.length);
    if (name === "add") { o.push(a[0]); return o; }
    if (name === "toString") return str(o);
  }
  if (o instanceof MNum) {
    if (name === "toString") return String(o.v);
    if (name === "toNumber") return o;
    if (name === "toFloat") return FL(o.v);
  }
  if (o instanceof MFloat) {
    if (name === "toNumber") return N(Math.trunc(o.v));
    if (name === "toFloat") return o;
    if (name === "toString") return str(o);
  }
  if (typeof o === "string") {
    if (name === "toCharArray") return [...o].map((ch) => new MChar(ch));
    if (name === "equals") return o === a[0];
    if (name === "toString") return o;
  }
  if (o instanceof MChar && name === "toNumber") return N(o.c.codePointAt(0));
  if (o && typeof o === "object" && typeof o[name] === "function") return o[name](...a);
  throw new MErr(`methode ${name}() inconnue sur ${desc(o)}`);
}

export { MNum, MFloat, MSym, MObj, MErr, N, FL, str };
