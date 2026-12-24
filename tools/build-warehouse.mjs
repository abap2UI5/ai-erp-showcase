// Run in a separate process to isolate the Node ABAP runtime from esbuild.
import { pathToFileURL } from "node:url";
import { readFileSync, writeFileSync } from "node:fs";
import assert from "node:assert/strict";
import { noteKey, notes } from "./warehouse/guide-notes.mjs";
import { exportControls } from "./static-controls.mjs";
import { snapshot, restore } from "./warehouse.mjs";

const { initialize } = await import(pathToFileURL(process.argv[2]).href);
await initialize();
const C = abap.Classes;
await C.ZABAPUTIL_CL_BUS_MOCK.reset();
const model = await C.ZCERP_CL_EWM_WHM_SOURCES.load();
assert.equal(model.get().error.get(), "");
assert.equal(model.get().calc.get().t_lane.array().length, 240);
const json = JSON.stringify(snapshot(model));
const restored = await restore(JSON.parse(json));
assert.equal(JSON.stringify(snapshot(restored)) === json, true, "Warehouse round trip failed");
const shifted = await restore(JSON.parse(json), "20280301");
assert.equal(shifted.get().advice.get().t_day.array()[0].get().day.get(), "20280301");
writeFileSync(process.argv[3], json);

if (process.argv[4]) await exportControls(C, process.argv[4], process.argv[5]);

// Resolve the same mock menu and ordering as the live launcher.
if (process.argv[6]) {
  const page = await new C.ZCERP_CL_99_APP_START().constructor_();
  page.view_display = async () => {};
  await page.app_main({client: new abap.types.ABAPObject().set({
    z2ui5_if_client$check_on_init: async () => abap.builtin.abap_true
  })});
  const rows = table => table.array().map(row =>
    Object.fromEntries(Object.entries(row.get()).map(([k, v]) => [k, v.get()])));
  const modules = rows(page.t_tile), apps = rows(page.apps);
  assert.ok(apps.length && modules.length);
  const guides = {};
  for (const row of rows(await C.ZCERP_CL_99_APP_CATALOG.apps())) {
    const {module:area, topic, title, description, example, start, source_dir, class:name} = row;
    const id = start || name;
    assert.ok(!guides[id] && title && description && example, "Missing or duplicate guide for " + id);
    const file = source_dir + "/" + name.toLowerCase() + ".clas.abap";
    const source = readFileSync(new URL("../src/" + file, import.meta.url), "utf8");
    writeFileSync(process.argv[4] + "/" + name + ".txt", source);
    const controls = start ? [] : [...new Set(Array.from(source.matchAll(/z2ui5_cl_cci_(\w+)=>render\(/gi), m => m[1]))];
    const note = notes[noteKey(id)];
    assert.ok(note, "Missing explanation for " + id);
    guides[id] = {note, area, topic, title, description, example, name, file, controls};
  }
  assert.equal(Object.keys(guides).length, apps.length);
  const art = (await C.ZCERP_CL_99_APP_START.factory_art()).get();
  writeFileSync(process.argv[6], JSON.stringify({ modules, apps, art, guides }));
}
