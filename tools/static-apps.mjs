import { readFileSync, mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { createHash } from "node:crypto";

// Retain shared classes, sources, scanner backends and interfaces in the
// runtime. Desktop applications can be registered at the point of launch.
export async function splitApps(esbuild, target, out) {
  const groups = new Map(), files = {};
  const init = join(target, "init.mjs");
  const source = readFileSync(init, "utf8").replace(
    /^await import\("\.\/project\/(zcerp_cl_([a-z]+)_\w+)\.clas\.mjs"\);$/gm,
    (line, name, area) => {
      const code = readFileSync(join(target, "project", name + ".clas.mjs"), "utf8");
      // Label studio is also constructed directly by the order journey.
      if (!code.includes("const {zcerp_cl_99_app}") || name === "zcerp_cl_sd_car_app") return line;
      const body = code.replace(/^const \{(cx_root|zcerp_cl_99_app)\} = await import\(.*?\);$/gm,
        (_, base) => `const ${base}=abap.Classes["${base.toUpperCase()}"];`)
        .replace(/^export \{.*?\};$|^\/\/# sourceMappingURL=.*$/gm, "");
      if (body.includes("await import(")) throw new Error("Unresolved dependency in " + name);
      if (!groups.has(area)) groups.set(area, []);
      groups.get(area).push(`{\n${body}\n}\n`);
      return "";
    });
  if (!groups.size) throw new Error("No desktop applications split");
  mkdirSync(join(out, "apps"), { recursive: true });
  for (const [area, blocks] of groups) {
    const { code } = await esbuild.transform(blocks.join(""), {
      format: "esm", target: "es2022", minify: true, keepNames: true, charset: "utf8"
    });
    const file = area + "-" + createHash("sha256").update(code).digest("hex").slice(0, 16) + ".js";
    writeFileSync(join(out, "apps", file), code);
    files[area.toUpperCase()] = file;
  }
  console.log("Deferred desktop classes in " + groups.size + " modules");
  return {
    name: "desktop-apps",
    setup(build) {
      build.onLoad({filter: /\/init\.mjs$/}, ({path}) => {
        if (path !== init) return;
        return { loader: "js", contents: source + `
          const chunks = ${JSON.stringify(files)};
          async function loadArea(area) {
            // The controlling valuation app opens the IM transfer app.
            if (area === "CO") await loadArea("IM");
            if (Object.hasOwn(chunks,area)) {
              await import(new URL("./apps/" + chunks[area], import.meta.url).href);
            }
          }
          const launcher = abap.Classes.ZCERP_CL_99_APP_MODULE;
          const launch = launcher.launch;
          launcher.launch = async function(input) {
            await loadArea(input.module.get().trimEnd());
            return launch.call(this,input);
          };
          const start = new URL(location.href).searchParams.get("app_start");
          if (start) await loadArea(start.toUpperCase().split("_")[2]);
        ` };
      });
    }
  };
}
