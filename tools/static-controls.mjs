// The generated control library classes store large, constant strings in
// part_NN methods. Preserve the ABAP dispatcher and class metadata, but make
// the browser request the data only when a control calls one of those methods.
import { createHash } from "node:crypto";
import { basename, join } from "node:path";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { pathToFileURL } from "node:url";
import assert from "node:assert/strict";

export async function exportControls(classes, dir, manifest) {
  mkdirSync(dir, { recursive: true });
  const groups = new Map();
  for (const [name, type] of Object.entries(classes)) {
    if (!name.startsWith("Z2UI5_CL_CCI_LIB_")) continue;
    const library = name.slice("Z2UI5_CL_CCI_LIB_".length).toLowerCase().replace(/_\d+$/, "");
    if (!groups.has(library)) groups.set(library, {});
    const parts = {};
    for (const key of Object.getOwnPropertyNames(type).filter(k => /^part_\d+$/.test(k)).sort()) {
      parts[key] = (await type[key]()).get();
    }
    assert.ok(parts.part_01, name);
    assert.ok(Object.values(parts).join("") === (await type.get()).get(), name);
    groups.get(library)[name] = parts;
  }
  assert.ok(groups.size, "No custom control libraries found");
  const files = {};
  for (const [library, data] of groups) {
    // All parts share a single native module request, including multipart
    // libraries. The contents are strings, never executed by this module.
    const source = "export default " + JSON.stringify(data) + ";\n";
    const hash = createHash("sha256").update(source).digest("hex").slice(0, 16);
    const file = library + "-" + hash + ".js";
    writeFileSync(join(dir, file), source);
    const loaded = await import(pathToFileURL(join(dir, file)).href);
    assert.deepEqual(loaded.default, data);
    for (const name of Object.keys(data)) files[name] = file;
  }
  writeFileSync(manifest, JSON.stringify(files));
  console.log("Deferred " + groups.size + " control libraries");
}

export function lazyControls(manifest) {
  const files = JSON.parse(readFileSync(manifest, "utf8"));
  const pending = new Set(Object.keys(files));
  return {
    name: "lazy-control-data",
    setup(build) {
      build.onLoad({ filter: /z2ui5_cl_cci_lib_.*\.clas\.mjs$/ }, ({ path }) => {
        const name = basename(path, ".clas.mjs").toUpperCase();
        if (!pending.delete(name)) throw new Error("Missing control data for " + name);
        const input = readFileSync(path, "utf8");
        const contents = input.replace(/^  static async (part_\d+)\(INPUT\) \{[\s\S]*?^  \}$/gm, (_, part) =>
          `  static async ${part}() {
            const url = new URL("./controls/${files[name]}", import.meta.url);
            const data = (await import(url.href)).default;
            return new abap.types.String({qualifiedName:"STRING"}).set(data.${name}.${part});
          }`);
        if (input === contents || contents.length > 20000) throw new Error("Unexpected control layout in " + name);
        return { contents, loader: "js" };
      });
      build.onEnd(() => {
        if (pending.size) throw new Error("Unused control data: " + [...pending].join(", "));
      });
    }
  };
}
