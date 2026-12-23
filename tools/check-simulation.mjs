// Every public business service must return its paired in-memory implementation.
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";

const dir = new URL("../src/98/02/", import.meta.url);
const factory = readFileSync(new URL("zabaputil_cl_bus_factory.clas.abap", dir), "utf8")
  .replace(/".*$/gm, "").toLowerCase();
const services = readdirSync(dir).flatMap(name =>
  name.match(/^zabaputil_cl_bus_(\w+)_m\.clas\.abap$/)?.slice(1) ?? []);
assert.ok(services.length > 0);
const declarations = [...factory.matchAll(/class-methods\s+(\w+)/g)].map(m => m[1]);
assert.deepEqual(declarations.sort(), services.sort());
const bodies = [...factory.matchAll(/\bmethod\s+(\w+)\.([\s\S]*?)endmethod\./g)];
assert.deepEqual(bodies.map(m => m[1]).sort(), services);
for (const [, name, body] of bodies) {
  assert.equal(body.trim().replace(/\s+/g, " "), `result = new zabaputil_cl_bus_${name}_m( ).`, name);
}
console.log(`${services.length} business services construct their paired mock directly.`);
