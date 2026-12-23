const { chromium } = require("playwright");
// node tools/shots.cjs <dir> [start|ewm] [base url]
const out = process.argv[2];
const set = process.argv[3] || "start";
const base = process.argv[4] || "http://localhost:3000";
const shots = [["start", "zcerp_cl_99_app_start", 1000], ["lab", "zcerp_cl_99_lab", 1000], ["start-ewm", "zcerp_cl_99_app_module&module=EWM", 1600], ["start-sd", "zcerp_cl_99_app_module&module=SD", 630], ["start-im", "zcerp_cl_99_app_module&module=IM", 560],
  ["start-mm", "zcerp_cl_99_app_module&module=MM", 420], ["start-wm", "zcerp_cl_99_app_module&module=WM", 420], ["start-pp", "zcerp_cl_99_app_module&module=PP", 270], ["start-pm", "zcerp_cl_99_app_module&module=PM", 470],
  ["start-qm", "zcerp_cl_99_app_module&module=QM", 270], ["start-co", "zcerp_cl_99_app_module&module=CO", 270], ["start-util", "zcerp_cl_99_app_module&module=UTIL", 270]];
// the warehouse screens on the sample warehouse W100;
// [file, app, width, height, the lane of the plan to click first or ""]
const ewm = [["overview", "zcerp_cl_ewm_whm_app", 1280, 1000, ""], ["dialog", "zcerp_cl_ewm_whm_app", 1280, 1000, "4005"],
  ["wall", "zcerp_cl_ewm_whm_app_wall", 1280, 720, ""], ["mobile", "zcerp_cl_ewm_whm_app_mobile", 480, 860, ""]];
(async () => {
  const b = await chromium.launch();
  if (set === "ewm") {
    for (const [name, app, w, h, click] of ewm) {
      const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
      await p.goto(`${base}/?app_start=${app}&source=demo`);
      await p.waitForSelector(".sapMPage", { timeout: 90000 });
      await p.waitForTimeout(3000);
      if (click) {
        // the plan hit-tests the pointer itself: click where the lane's title is drawn.
        // The whole hall draws no titles: a click on the lane's row in the table flies there and
        // selects it, the first click on the plan then takes the selection away again
        const titled = (key) => p.evaluate((k) => [...document.querySelectorAll("svg text")].some((e) => e.textContent.trim().startsWith(k)), key);
        // a roundtrip on the whole hall takes a while: wait until nothing is busy any more
        const idle = async () => {
          await p.waitForTimeout(500);
          await p.waitForFunction(() => ![...document.querySelectorAll(".sapUiLocalBusyIndicator, #sapUiBusyIndicator")]
            .some((e) => e.offsetParent !== null || getComputedStyle(e).visibility === "visible" && e.getClientRects().length > 0), null, { timeout: 120000 });
          await p.waitForTimeout(1000);
        };
        const viaTable = !(await titled(click));
        if (viaTable) {
          await p.locator("td .sapMText", { hasText: new RegExp(`^${click}$`) }).first().click();
          await idle();
        }
        const r = await p.evaluate((key) => { const t = [...document.querySelectorAll("svg text")].find((e) => e.textContent.trim().startsWith(key)); const b = t && t.getBoundingClientRect(); return b && { x: b.x + b.width / 2, y: b.y + b.height / 2 }; }, click);
        if (r && viaTable) { await p.mouse.click(r.x, r.y); await idle(); }
        if (r) await p.mouse.click(r.x, r.y);
        await p.waitForSelector(".sapMDialog", { timeout: 120000 });
        await p.waitForTimeout(1500);
      }
      await p.screenshot({ path: `${out}/${name}.png` });
      await p.close();
    }
    await b.close();
    return;
  }
  for (const [name, q, h] of shots) {
    const p = await b.newPage({ viewport: { width: 1280, height: h }, deviceScaleFactor: 2 });
    await p.goto(`${base}/?app_start=${q}`);
    await p.waitForSelector(name === "start" ? ".erpModules" : ".erpDeck", { timeout: 60000 });
    await p.waitForTimeout(1500);
    // fit the height to the content of the page
    const need = await p.evaluate(() => { const s = document.querySelector(".sapMPage section"); return s ? Math.ceil(s.scrollHeight + 50) : 0; });
    if (need && Math.abs(need - h) > 4) { await p.setViewportSize({ width: 1280, height: need }); await p.waitForTimeout(600); }
    await p.screenshot({ path: `${out}/${name}.png` });
    await p.close();
  }
  await b.close();
})();
