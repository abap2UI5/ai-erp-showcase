// Usage with Playwright available: node tools/measure-warehouse.cjs <site URL> [runs]
const { chromium } = require("playwright");
const assert = require("node:assert/strict");

async function measure(browser, url) {
  const page = await browser.newPage({ viewport: { width: 1440, height: 1040 } });
  try {
    page.setDefaultTimeout(60000);
    const errors = [];
    page.on("pageerror", error => errors.push(error.message));
    page.on("console", msg => {
      if (msg.text().includes("Recalculating the demo warehouse")) errors.push(msg.text());
    });
    await page.goto(url);
    const link = page.getByRole("link", { name: "GitHub", exact: true });
    assert.equal(await link.getAttribute("href"), "https://github.com/abap2UI5/ai-erp-showcase");
    assert.equal(await link.getAttribute("target"), "_blank");
    await page.getByText("Business apps", { exact: true }).first().click();
    const item = page.locator(".erpResults .sapMLIB").filter({ hasText: "Bin occupancy" }).first();
    await item.scrollIntoViewIfNeeded();
    await item.evaluate(el => el.addEventListener("click", () => performance.mark("open-warehouse"),
      { once: true, capture: true }));
    await item.click();
    // Require painted stock, not just the page title or the loading bar.
    await page.waitForFunction(() => document.querySelector(".erpMonitor tbody")?.innerText.includes("4001")
      && document.querySelectorAll(".erpMonitor tbody tr.sapMListTblRow").length >= 25
      && document.querySelectorAll(".erpMonitor svg rect").length >= 240
      && ![...document.querySelectorAll(".sapUiLocalBusyIndicator")].some(
        el => el.getClientRects().length && getComputedStyle(el).opacity !== "0"));
    const ms = await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() =>
      requestAnimationFrame(() => resolve(performance.measure("warehouse-ready", "open-warehouse").duration)))));
    assert.deepEqual(errors, []);
    return Math.round(ms);
  } finally {
    await page.context().close();
  }
}

(async () => {
  const browser = await chromium.launch();
  try {
    const times = [];
    const runs = Number(process.argv[3] || 5);
    assert.ok(Number.isInteger(runs) && runs > 0);
    for (let i = 0; i < runs; i++) {
      const ms = await measure(browser, process.argv[2] || "http://localhost:3000");
      console.log("First open", ms, "ms");
      times.push(ms);
    }
    console.log("Under one second", times.filter(ms => ms < 1000).length, "of", runs);
  } finally {
    await browser.close();
  }
})();
