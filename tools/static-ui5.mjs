import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

// Official OpenUI5 distribution. Versioned paths are immutable in the worker.
export const ui5 = "ui5-1.154.0";
export function installUi5(cache, out) {
  const zip = join(cache, "ui5.zip");
  const url = "https://github.com/UI5/openui5/releases/download/1.154.0/openui5-runtime-1.154.0.zip";
  const digest = "b0f6c194889be5533ee45eb4139c40483759d0c8f95b1e59363fe68591e2d3ed";
  const valid = () => existsSync(zip) && createHash("sha256").update(readFileSync(zip)).digest("hex") === digest;
  if (!valid()) {
    execFileSync("curl", ["-fsSL", "--retry", "3", "-o", zip, url], { stdio: "inherit" });
    if (!valid()) throw new Error("OpenUI5 archive checksum mismatch");
  }
  execFileSync("unzip", ["-qo", zip, "resources/*", "LICENSE.txt", "NOTICE.txt", "THIRDPARTY.txt",
    "-x", "*.map", "*-dbg.js", "-d", join(out, ui5)], { stdio: "inherit" });
}
