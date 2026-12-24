// npm run build:static [-- <out folder>] - the apps as a static site.
// The framework, src and what src calls are transpiled to JavaScript and
// bundled for the browser (the steps of build_static of @abap2ui5/mcp-server): the whole
// backend runs in the visitor's tab, the data are the mock of business-api.
// The site starts zcerp_cl_99_app_start with source=demo; any static host
// serves it (static hosting). The dependencies and versions are those of
// tools/deps.mjs, the same as for the unit tests.
import { createHash } from "node:crypto";
import { splitApps } from "./static-apps.mjs";
import { installUi5, ui5 } from "./static-ui5.mjs";
import { homeTemplate } from "./home-template.mjs";
import { lazyControls } from "./static-controls.mjs";
import { execFileSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { basename, join, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { MCP_SERVER, RUNTIME, checkMcpJson, checkUnique, dependencies, objects, root } from "./deps.mjs";

const out = resolve(process.argv[2] ?? join(root, "..", "site"));
const stage = join(root, "node_modules", ".static", "src");
const START = "zcerp_cl_99_app_start";

checkMcpJson();
// the framework the project pins (tools/deps.mjs), not the registry's latest
process.env.A2UI5_MCP_RUNTIME_VERSION = RUNTIME;
const files = checkUnique([...objects(join(root, "src")), ...dependencies({ bundle: true })]);
rmSync(stage, { recursive: true, force: true });
mkdirSync(stage, { recursive: true });
for (const f of files) copyFileSync(f, join(stage, basename(f)));
console.log(`static: ${files.length} files staged`);

// build_static of the MCP server stops at 300 objects (it is made for one
// package); its steps are exported, so they are taken one by one here. The
// version is pinned (tools/deps.mjs): these are modules of the package, not
// its interface.
const tool = join(root, "node_modules", ".static", "tool");
const lib = join(tool, "node_modules", "@abap2ui5", "mcp-server", "lib");
const installed = existsSync(join(lib, "..", "package.json")) ? JSON.parse(readFileSync(join(lib, "..", "package.json"), "utf8")).version : "";
if (installed !== MCP_SERVER) {
  mkdirSync(tool, { recursive: true });
  execFileSync("npm", ["install", "--prefix", tool, "--no-audit", "--no-fund", "--no-save", `@abap2ui5/mcp-server@${MCP_SERVER}`], { stdio: "inherit" });
}
const load = (name) => import(pathToFileURL(join(lib, name)).href);
const { buildNpm } = await load("npm-backend.mjs");
const { ensureTools, bundleOptions, outProblem, SITE_MARKER } = await load("static-build.mjs");
const fail = (stage, reason) => {
  console.error(`static: ${stage} failed - ${reason}`);
  process.exit(1);
};
const refused = outProblem(out, stage);
if (refused) fail("out", refused);
const onLine = (line) => console.log(line);
const built = await buildNpm({ inputDir: stage, appsName: "static", withLint: false, onLine });
if (!built.ok) fail("transpile", built.reason);
if (built.version !== RUNTIME) fail("transpile", `the framework is ${built.version}, the project pins ${RUNTIME}`);
const tools = await ensureTools({ onLine });
if (!tools.ok) fail("tools", tools.reason);
if (existsSync(join(out, SITE_MARKER))) for (const e of readdirSync(out)) rmSync(join(out, e), { recursive: true, force: true });
mkdirSync(join(out, "css"), { recursive: true });
const esbuild = createRequire(join(tools.dir, "package.json"))("esbuild");
// The frontend loads its own controls and the addon's (?z2ui5-bundle=cc and
// =cci) with two script elements at once. In the tab both are answered
// through blob URLs, and the UI5 loader then misses the module the first one
// defines - the view fails with "the custom controls ... could not be
// loaded". One after the other they arrive: the entry of the package is
// taken with its script loads in a queue.
const ONE_LOAD = "    backendFetch(el[ORIGINAL], { method: 'GET' })\n";
const home = join(root, "node_modules", ".static", "home.json");
const controls = join(root, "node_modules", ".static", "controls.json");
const warehouse = join(root, "node_modules", ".static", "warehouse.json");
execFileSync(process.execPath, [join(root, "tools", "build-warehouse.mjs"),
  join(built.apps, "host.mjs"), warehouse, join(out, "controls"), controls, home], { stdio: "inherit" });
const entrySource = readFileSync(join(lib, "static-site", "entry.mjs"), "utf8")
  + "\n" + readFileSync(join(root, "tools", "navigation.js"), "utf8")
  + '\nimport { installWarehouse } from "../../tools/warehouse.mjs";\n'
  + '\nimport { startStations } from "../../tools/warehouse/index.mjs";\nstartStations();\n'
  + "installWarehouse(" + JSON.stringify(readFileSync(warehouse, "utf8")) + ");\n";
if (!entrySource.includes(ONE_LOAD)) fail("bundle", `the entry of @abap2ui5/mcp-server ${MCP_SERVER} loads its scripts another way - tools/static.mjs has to follow`);
// Stylesheets of the custom controls (Util.loadStyle: a <link> to
// ?z2ui5-bundle=cci&z2ui5-name=lib/<name>.css) are not taken by the entry,
// which only answers script elements - the static server answers the link
// with index.html and the maps and the Gantt stay unstyled. In front of the
// boot, link elements addressed to the backend are answered the same way:
// through the backend in the tab, as a blob URL of type text/css, and in the
// same queue as the scripts.
const BOOT = "/* ---- boot: ";
if (!entrySource.includes(BOOT)) fail("bundle", `the entry of @abap2ui5/mcp-server ${MCP_SERVER} boots another way - tools/static.mjs has to follow`);
const STYLES = `/* ---- link elements: the stylesheets of the custom controls (tools/static.mjs of ai-erp-showcase) ---- */
const hrefDesc = Object.getOwnPropertyDescriptor(HTMLLinkElement.prototype, 'href');
Object.defineProperty(HTMLLinkElement.prototype, 'href', {
  configurable: true,
  enumerable: hrefDesc.enumerable,
  get() {
    return this[ORIGINAL] || hrefDesc.get.call(this);
  },
  set(value) {
    if (!isBackendUrl(value)) {
      hrefDesc.set.call(this, value);
      return;
    }
    const el = this;
    el[ORIGINAL] = new URL(String(value), window.location.href).href;
    // in the queue of the script loads: two loads at once through the
    // backend in the tab answer one of them with the other's file
    const turn = globalThis.__scriptTurn ?? Promise.resolve();
    globalThis.__scriptTurn = turn.then(() => new Promise((next) => {
      const done = () => setTimeout(next, 50);
      el.addEventListener('load', done, { once: true });
      el.addEventListener('error', done, { once: true });
    }));
    turn.then(() => backendFetch(el[ORIGINAL], { method: 'GET' }))
      .then(async (r) => {
        if (!r.ok) throw new Error(\`HTTP \${r.status}\`);
        const blob = new Blob([await r.arrayBuffer()], { type: 'text/css' });
        hrefDesc.set.call(el, URL.createObjectURL(blob));
      })
      .catch((e) => {
        console.error(\`abap2UI5 static: \${el[ORIGINAL]} - \${e.message}\`);
        el.dispatchEvent(new Event('error'));
      });
  },
});
const scriptSetAttribute = Element.prototype.setAttribute;
Element.prototype.setAttribute = function setAttribute(name, value) {
  if (this instanceof HTMLLinkElement && String(name).toLowerCase() === 'href') {
    this.href = value;
    return undefined;
  }
  return scriptSetAttribute.call(this, name, value);
};

`;
// Web Workers of the custom controls (Ocr: new Worker(<endpoint URL of
// lib/tesseract_worker.js>#<the endpoint URLs of its engine and language
// data>), which the worker loads with importScripts) are not taken by the
// entry either: the static server answers the worker and each of its
// importScripts with index.html - "Unexpected token '<'". A worker addressed
// to the backend is started from blob URLs instead: its script and every
// backend URL in its fragment are fetched through the backend in the tab, in
// the queue of the script loads, and the worker starts once they are there.
// Until then the page talks to a stand-in that keeps the messages for it.
const WORKERS = `/* ---- web workers: the workers of the custom controls (tools/static.mjs of ai-erp-showcase) ---- */
const NativeWorker = window.Worker;
async function workerBlob(href, type) {
  const r = await backendFetch(href, { method: 'GET' });
  if (!r.ok) throw new Error(\`\${href} - HTTP \${r.status}\`);
  return URL.createObjectURL(new Blob([await r.arrayBuffer()], { type }));
}
async function workerBlobs(value) {
  if (typeof value === 'string') return value && isBackendUrl(value) ? workerBlob(value, 'text/javascript') : value;
  if (Array.isArray(value)) {
    const list = [];
    for (const v of value) list.push(await workerBlobs(v));
    return list;
  }
  if (value && typeof value === 'object') {
    const copy = {};
    for (const [k, v] of Object.entries(value)) copy[k] = await workerBlobs(v);
    return copy;
  }
  return value;
}
async function workerUrl(href) {
  const url = new URL(String(href), window.location.href);
  const fragment = url.hash.slice(1);
  url.hash = '';
  const script = await workerBlob(url.href, 'text/javascript');
  if (!fragment) return script;
  let config;
  try {
    config = JSON.parse(decodeURIComponent(fragment));
  } catch {
    return \`\${script}#\${fragment}\`;
  }
  return \`\${script}#\${encodeURIComponent(JSON.stringify(await workerBlobs(config)))}\`;
}
class BackendWorker extends EventTarget {
  constructor(href, options) {
    super();
    this.onmessage = null;
    this.onmessageerror = null;
    this.onerror = null;
    this._pending = [];
    const turn = globalThis.__scriptTurn ?? Promise.resolve();
    const ready = turn.then(() => workerUrl(href));
    globalThis.__scriptTurn = ready.then(() => undefined, () => undefined);
    ready.then((url) => {
      if (this._ended) return;
      const worker = new NativeWorker(url, options);
      worker.onmessage = (e) => this._emit(new MessageEvent('message', { data: e.data, ports: [...e.ports] }));
      worker.onmessageerror = (e) => this._emit(new MessageEvent('messageerror', { data: e.data }));
      worker.onerror = (e) => {
        e.preventDefault();
        this._emit(new ErrorEvent('error', { message: e.message, filename: e.filename, lineno: e.lineno, colno: e.colno, error: e.error }));
      };
      this._worker = worker;
      for (const [message, transfer] of this._pending) worker.postMessage(message, transfer);
      this._pending = null;
    }).catch((e) => {
      console.error(\`abap2UI5 static: worker \${href} - \${e.message}\`);
      this._emit(new ErrorEvent('error', { message: e.message, error: e }));
    });
  }
  _emit(event) {
    this.dispatchEvent(event);
    const handler = this[\`on\${event.type}\`];
    if (typeof handler === 'function') handler.call(this, event);
  }
  postMessage(message, transfer) {
    if (this._worker) this._worker.postMessage(message, transfer);
    else if (this._pending) this._pending.push([message, transfer]);
  }
  terminate() {
    this._ended = true;
    this._pending = null;
    if (this._worker) this._worker.terminate();
  }
}
window.Worker = function Worker(href, options) {
  if (!new.target) throw new TypeError("Failed to construct 'Worker': Please use the 'new' operator.");
  return isBackendUrl(href) ? new BackendWorker(href, options) : new NativeWorker(href, options);
};
window.Worker.prototype = NativeWorker.prototype;

`;
const entry = join(root, "node_modules", ".static", "entry.mjs");
const init = "await initializeABAP();";
const close = "document.close();";
if (!entrySource.includes(init) || !entrySource.includes(close)) fail("bundle", "Static startup hooks have changed");
writeFileSync(entry, entrySource
  .replace(init, `window.showcaseBoot?.step(60, "Preparing sample data…");
try {
  await initializeABAP();
} catch (error) {
  window.showcaseBoot?.fail();
  throw error;
}
window.showcaseBoot?.step(75, "Starting the interface…");`)
  .replace("  document.open();", `  html = html.replace(BOOTSTRAP_OPEN_TAG, tag =>
    tag.replace(/src="[^"]*"/i, 'src="./${ui5}/resources/sap-ui-core.js"'));
  window.showcaseBoot?.detach();
  document.open();`)
  .replace(close, close + "\n  window.showcaseBoot?.mount();")
  .replace(BOOT, STYLES + WORKERS + BOOT).replace(ONE_LOAD, `    const turn = globalThis.__scriptTurn ?? Promise.resolve();
    globalThis.__scriptTurn = turn.then(() => new Promise((next) => {
      const done = () => setTimeout(next, 50);
      el.addEventListener('load', done, { once: true });
      el.addEventListener('error', done, { once: true });
    }));
    turn.then(() => backendFetch(el[ORIGINAL], { method: 'GET' }))
`));
try {
  const options = bundleOptions({
    target: built.apps,
    tools: join(tools.dir, "node_modules"),
    runtime: join(built.dir, "node_modules"),
    outfile: join(out, "app.js"),
    startClass: START,
  });
  await esbuild.build({
    ...options,
    plugins: [...options.plugins, lazyControls(controls), await splitApps(esbuild, built.apps, out)],
    define: { ...options.define, SHOWCASE_GUIDES: JSON.stringify(JSON.parse(readFileSync(home, "utf8")).guides) },
    entryPoints: [entry],
  });
} catch (e) {
  fail("bundle", (e.errors ?? []).slice(0, 5).map((x) => `${x.text} (${x.location?.file}:${x.location?.line})`).join("; ") || e.message);
}
const wasm = createRequire(join(built.dir, "node_modules", "@abaplint", "database-sqlite", "package.json")).resolve("sql.js/dist/sql-wasm-browser.wasm");
copyFileSync(wasm, join(out, "sql-wasm-browser.wasm"));
// Keep upstream license notices with the distributed browser bundle.
const vendor = join(root, "vendor");
const notices = readdirSync(vendor, { withFileTypes: true })
  .filter(entry => entry.isDirectory())
  .flatMap(entry => readdirSync(join(vendor, entry.name))
    .filter(file => file.startsWith("LICENSE"))
    .map(file => entry.name + "/" + file));
writeFileSync(join(out, "licenses.txt"), notices.map(file =>
  file + "\n" + readFileSync(join(vendor, file), "utf8")).join("\n\n"));
// The ABAP entry points enforce mock mode for direct links as well.
copyFileSync(join(root, "tools", "favicon.svg"), join(out, "favicon.svg"));
installUi5(join(root, "node_modules", ".static"), out);
const digest = file => createHash("sha256").update(readFileSync(join(out, file))).digest("hex").slice(0, 16);
const quick = await esbuild.build({
  entryPoints: [join(root, "tools", "quick-home.mjs")], bundle: true, minify: true,
  format: "iife", globalName: "Quick", write: false
});
const template = name => readFileSync(join(root, "tools", name), "utf8")
  .replaceAll("APP_URL", "app.js?v=" + digest("app.js"))
  .replaceAll("UI5_PATH", ui5);
writeFileSync(join(out, "index.html"), template("index.html")
  .replace("QUICK_HOME", () => homeTemplate(JSON.parse(readFileSync(home, "utf8"))))
  .replace("QUICK_STYLE", () => readFileSync(join(root, "tools", "quick-home.css"), "utf8"))
  .replace("QUICK_CODE", () => quick.outputFiles[0].text));
writeFileSync(join(out, "sw.js"), template("sw.js").replace("WASM_HASH", digest("sql-wasm-browser.wasm")));
// the frontend's manifest names css/style.css; static hosting processes the site without .nojekyll
writeFileSync(join(out, "css", "style.css"), "");
writeFileSync(join(out, ".nojekyll"), "");
writeFileSync(join(out, SITE_MARKER), JSON.stringify({ note: "Written by tools/static.mjs of ai-erp-showcase. The whole folder is replaced by the next build into it.", startClass: START, runtime: built.version, builtAt: new Date().toISOString() }, null, 2) + "\n");
console.log(`static: ${out} - ${(statSync(join(out, "app.js")).size / 1e6).toFixed(1)} MB bundle, framework ${built.version}`);
