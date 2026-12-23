// Keep the GitHub links in sync with the abapGit package layout.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const src = new URL("../src/", import.meta.url);
const read = path => readFileSync(new URL(path, src), "utf8");
const catalog = read("99/02/zcerp_cl_99_app_catalog.clas.abap");
const entries = [...catalog.matchAll(/class\s*=\s*`(ZCERP_\w+)`(?:\s+source_dir\s*=\s*`([\d/]+)`)?/gi)];
assert.ok(entries.length > 0);
for (const [, name, folder] of entries) {
  assert.ok(folder, "Missing source_dir for " + name);
  const source = read(folder + "/" + name.toLowerCase() + ".clas.abap");
  assert.ok(source.includes("app = `" + name + "`"), "Check app identifier in " + name);
}
console.log("Verified source links for " + entries.length + " catalog entries.");
