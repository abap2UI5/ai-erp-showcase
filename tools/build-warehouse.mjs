// Run in a separate process to isolate the Node ABAP runtime from esbuild.
import { pathToFileURL } from "node:url";
import { writeFileSync } from "node:fs";
import assert from "node:assert/strict";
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
