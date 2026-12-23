// The one list of what the tools take along beside src, and the versions they
// run with. tools/unit.mjs and tools/static.mjs both take their files from
// here; tools/backend.mjs and .mcp.json run the same MCP server.
//
// - Each dependency comes from a checkout beside this repository when there
//   is one, else from a shallow clone of main kept in node_modules/.deps.
// - Only objects (classes, interfaces, tables, data elements, domains, table
//   types) with their includes, never test includes, never the samples.
// - Two files of the same name stop the tools: staged into one folder, one
//   would overwrite the other without a word.
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync } from "node:fs";
import { basename, dirname, join, relative, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

export const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");

// @abap2ui5/mcp-server: the same release for the unit tests, the static
// site, tools/backend.mjs and .mcp.json. tools/static.mjs takes modules of
// the package that are not its interface, so a new release is checked there
// before this changes.
export const MCP_SERVER = "1.5.0";

// @abap2ui5/node-runtime: the release of abap2UI5 the dependency in
// abaplint.jsonc names as its branch - lint, unit tests, the static site and
// the backend run on one framework.
export const RUNTIME = runtimePin();

function runtimePin() {
  for (const file of ["abaplint.jsonc", "abaplint-cloud.jsonc"]) {
    const text = readFileSync(join(root, file), "utf8");
    const config = JSON.parse(text.replace(/^\s*\/\/.*$/gm, ""));
    const dep = config.dependencies.find((d) => /github\.com\/abap2ui5\/abap2ui5$/i.test(d.url));
    if (!dep || !/^\d+\.\d+\.\d+$/.test(dep.branch ?? "")) {
      throw new Error(`${file}: the dependency abap2UI5/abap2UI5 names no release as its branch`);
    }
    if (runtimePin.value && runtimePin.value !== dep.branch) {
      throw new Error(`abaplint.jsonc pins abap2UI5 ${runtimePin.value}, ${file} ${dep.branch} - one release for both`);
    }
    runtimePin.value = dep.branch;
  }
  return runtimePin.value;
}

// the environment for a process of the MCP server: its framework is the pinned one
export function pinnedEnv(extra = {}) {
  return { ...process.env, A2UI5_MCP_RUNTIME_VERSION: RUNTIME, ...extra };
}

// .mcp.json must run what the tools run
export function checkMcpJson() {
  const config = JSON.parse(readFileSync(join(root, ".mcp.json"), "utf8"));
  const server = Object.values(config.mcpServers ?? {})[0] ?? {};
  const args = (server.args ?? []).join(" ");
  if (!args.includes(`@abap2ui5/mcp-server@${MCP_SERVER}`) || server.env?.A2UI5_MCP_RUNTIME_VERSION !== RUNTIME) {
    throw new Error(`.mcp.json does not run @abap2ui5/mcp-server@${MCP_SERVER} with A2UI5_MCP_RUNTIME_VERSION ${RUNTIME} - tools/deps.mjs and .mcp.json name one version`);
  }
}

// a checkout beside this repository, else a shallow clone in node_modules/.deps
function checkout(name, url) {
  const near = resolve(root, "..", name);
  const dir = existsSync(join(near, "src")) ? near : join(root, "node_modules", ".deps", name);
  if (!existsSync(join(dir, "src"))) {
    mkdirSync(dirname(dir), { recursive: true });
    execFileSync("git", ["clone", "--quiet", "--depth", "1", url, dir], { stdio: "inherit" });
  }
  return join(dir, "src");
}

const OBJECT = /\.(clas|intf|tabl|dtel|doma|ttyp)\.(abap|xml|locals_imp\.abap|locals_def\.abap)$/;

// every object below dir whose file name passes; skip: paths below dir
// (such as "99") that are left out with everything under them
export function objects(dir, pass = () => true, skip = []) {
  const found = [];
  const walk = (d) => {
    for (const f of readdirSync(d)) {
      const p = join(d, f);
      if (statSync(p).isDirectory()) {
        if (!skip.includes(relative(dir, p).split(sep).join("/"))) walk(p);
      } else if (OBJECT.test(f) && pass(f)) {
        found.push(p);
      }
    }
  };
  walk(dir);
  return found;
}

// What the classes of src call, from each dependency.
// bundle: the bundle classes of custom-controls (its src/01): the browser
// loads the controls from there - the static site needs them, the unit
// tests do not. The base z2ui5_cl_cci is no part of the bundle: every
// control renders through it, so both take it.
export function dependencies({ bundle = false } = {}) {
  return [
    // Embedded runtime sources are already staged with src/98.
    // the forms: delivery note, labels, certificates
    ...objects(checkout("abap-pdf", "https://github.com/abap-util/abap-pdf"),
      (f) => /^zabapdoc_(cl|cx|if)_adoc_pdf\w*\./.test(f) && !f.includes("_pdf_demo.")),
    // popups, layout tables, select-options - without the samples
    ...objects(checkout("ui-toolkit", "https://github.com/abap2UI5-addons/ui-toolkit"), () => true, ["99"]),
    // the custom controls the views name - without the samples (src/00) and,
    // for the unit tests, without the bundle (src/01)
    ...objects(checkout("custom-controls", "https://github.com/abap2UI5-addons/custom-controls"),
      () => true, bundle ? ["00"] : ["00", "01"]),
  ];
}

// stops when two files have the same name
export function checkUnique(files) {
  const seen = new Map();
  const twice = [];
  for (const f of files) {
    const name = basename(f).toLowerCase();
    if (seen.has(name)) twice.push(`${relative(resolve(root, ".."), seen.get(name))} and ${relative(resolve(root, ".."), f)}`);
    else seen.set(name, f);
  }
  if (twice.length) throw new Error(`the same file name twice - one would overwrite the other:\n  ${twice.join("\n  ")}`);
  return files;
}
