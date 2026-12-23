// minimal MCP stdio client: node mcp.mjs <cwd> <json array of [tool, args]>
// The server and its framework are the ones tools/deps.mjs pins.
import { spawn } from "node:child_process";
import { MCP_SERVER, checkMcpJson, pinnedEnv } from "./deps.mjs";
checkMcpJson();
const [cwd, callsJson] = process.argv.slice(2);
const calls = JSON.parse(callsJson);
const srv = spawn("npx", ["--yes", `@abap2ui5/mcp-server@${MCP_SERVER}`], { cwd, env: pinnedEnv(), stdio: ["pipe", "pipe", "inherit"] });
let buf = ""; const waiters = new Map(); let id = 0;
srv.stdout.on("data", (d) => { buf += d; let i; while ((i = buf.indexOf("\n")) >= 0) { const line = buf.slice(0, i); buf = buf.slice(i + 1); if (!line.trim()) continue; try { const m = JSON.parse(line); if (m.id && waiters.has(m.id)) { waiters.get(m.id)(m); waiters.delete(m.id); } } catch {} } });
const rpc = (method, params) => new Promise((res) => { const n = ++id; waiters.set(n, res); srv.stdin.write(JSON.stringify({ jsonrpc: "2.0", id: n, method, params }) + "\n"); });
await rpc("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "check", version: "1" } });
srv.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
for (const [tool, args] of calls) {
  if (tool === "exec") { const { execSync } = await import("node:child_process"); try { console.log(execSync(args.cmd, { encoding: "utf8", timeout: 240000 })); } catch (e) { console.log("exec failed", String(e.stdout || e).slice(0, 800), String(e.stderr || "").slice(0, 800)); } continue; }
  if (tool === "list") { const r = await rpc("tools/list", {}); for (const t of r.result.tools) console.log(t.name, "-", JSON.stringify(Object.keys(t.inputSchema?.properties ?? {})), "-", (t.description || "").slice(0, 110)); continue; }
  const a = JSON.parse(JSON.stringify(args).replaceAll("$session", globalThis.sess || ""));
  const r = await rpc("tools/call", { name: tool, arguments: a });
  { let k = 0; for (const c of r.result?.content ?? []) if (c.type === "image") { const { writeFileSync } = await import("node:fs"); writeFileSync(`${process.env.IMG || "shot"}-${k++}.png`, Buffer.from(c.data, "base64")); console.log("image saved"); } }
  const all = (r.result?.content ?? []).map((c) => c.text || "").join("");
  const m = all.match(/"session":"([0-9A-F]+)"/); if (m) globalThis.sess = m[1];
  if (process.env.SUMMARY) { try { const j = JSON.parse(all); console.log("=== " + tool, JSON.stringify({ msgs: j.messages, tables: (j.tables || []).map((t) => ({ label: t.label, n: t.rows?.length, rows: (t.rows || []).slice(0, 4).map((x) => x.cells || x) })), fields: (j.fields || []).filter((f) => ["INFO"].includes(f.name)), strips: j.texts || j.info }).slice(0, 2600)); continue; } catch (e) {} }
  console.log("=== " + tool + " " + JSON.stringify(args).slice(0, 120));
  for (const c of r.result?.content ?? [{ text: JSON.stringify(r.error) }]) console.log(c.type === "text" ? c.text.slice(0, Number(process.env.MAXLEN || 3500)) : `[${c.type}]`);
}
srv.kill(); process.exit(0);
