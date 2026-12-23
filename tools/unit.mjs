// npm run test:unit [-- <package>...] - the ABAP Unit tests of src without an
// application server. The classes of src are transpiled with what they call from their
// dependencies (tools/deps.mjs: the same list as the static site, without the
// bundle of the custom controls) and run on the framework the project pins;
// only the tests of src run, those of the dependencies are their own.
// business-api comes along as its mocks, so a class that calls it is tested
// through zabaputil_cl_bus_factory in mock mode.
//
// A package (a folder below src, such as 01 or 01/02) runs the tests of the
// classes below it only - everything is still transpiled, since a class calls
// those of other packages. CI runs one job per group of packages (UNIT_GROUPS),
// so no job comes near the time limit of its runner; `-- all` or no argument
// runs every test in one go.
import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { basename, join } from "node:path";
import { MCP_SERVER, checkMcpJson, checkUnique, dependencies, objects, pinnedEnv, root } from "./deps.mjs";

// the groups of the CI matrix - together every folder of src exactly once
// (checked below); the scanner processes of cloud-ewm are a group of their own,
// their sample warehouse is built anew for every test
export const UNIT_GROUPS = {
  "ewm-apps": ["01/01", "01/03", "01/04", "01/05"],
  "ewm-mobile": ["01/02"],
  "sd-im-mm": ["02", "03", "04"],
  "wm-pp-pm": ["05", "06", "07"],
  "qm-co-util": ["08", "09", "99"],
};

const args = process.argv.slice(2);
const packages = args.flatMap((a) => (a === "all" ? [] : UNIT_GROUPS[a] ?? [a]));

checkMcpJson();
checkGroups();
const files = dependencies();
checkUnique([...objects(join(root, "src")), ...files]);

const classes = [];
for (const p of packages) {
  const dir = join(root, "src", p);
  if (!existsSync(dir)) throw new Error(`src/${p} does not exist - name a folder below src or a group: ${Object.keys(UNIT_GROUPS).join(", ")}`);
  for (const f of objects(dir, (n) => n.endsWith(".clas.xml"))) {
    const name = basename(f).replace(/\.clas\.xml$/, "");
    if (existsSync(f.replace(/\.clas\.xml$/, ".clas.testclasses.abap"))) classes.push("--class", name);
  }
}
if (packages.length && !classes.length) {
  console.log(`no class with tests below ${packages.map((p) => `src/${p}`).join(", ")}`);
  process.exit(0);
}

// the sample warehouse W100 is a whole hall: the scanner tests build it anew for every
// test - half an hour unless set
const env = pinnedEnv({ A2UI5_MCP_UNIT_TIMEOUT_MS: process.env.A2UI5_MCP_UNIT_TIMEOUT_MS ?? "1800000" });
execFileSync("npx", ["--yes", "-p", `@abap2ui5/mcp-server@${MCP_SERVER}`, "abap2ui5-unit", "src", ...files, ...classes], { stdio: "inherit", cwd: root, env });

// every package with tests is in exactly one group, so the matrix runs every test once
function checkGroups() {
  const all = Object.values(UNIT_GROUPS).flat();
  const twice = all.filter((p, i) => all.indexOf(p) !== i);
  if (twice.length) throw new Error(`UNIT_GROUPS names ${twice.join(", ")} twice`);
  const covered = (f) => all.some((p) => f.startsWith(join(root, "src", p) + "/"));
  const missing = objects(join(root, "src"), (n) => n.endsWith(".clas.xml"))
    .filter((f) => existsSync(f.replace(/\.clas\.xml$/, ".clas.testclasses.abap")) && !covered(f))
    .map((f) => f.slice(root.length + 1));
  if (missing.length) throw new Error(`tests in no group of UNIT_GROUPS:\n  ${missing.join("\n  ")}`);
}
