// Analyse syntaxique de chaque fichier Monkey C avec le parseur du plugin prettier.
import * as prettier from "prettier";
import fs from "fs";
import path from "path";
const plugin = (await import("@markw65/prettier-plugin-monkeyc")).default;
const dir = process.argv[2];
let ok = true;
for (const f of fs.readdirSync(dir).filter(f => f.endsWith(".mc")).sort()) {
  const src = fs.readFileSync(path.join(dir, f), "utf8");
  try {
    await prettier.format(src, { parser: "monkeyc", plugins: [plugin] });
    console.log("OK     " + f);
  } catch (e) {
    ok = false;
    console.log("ERREUR " + f + "\n" + String(e.message).split("\n").slice(0, 6).join("\n"));
  }
}
process.exit(ok ? 0 : 1);
