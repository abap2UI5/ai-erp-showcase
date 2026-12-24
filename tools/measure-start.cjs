// Cold Chromium startup, including the network. See README for the profile.
const { chromium } = require("playwright");
const assert = require("node:assert/strict");

async function measure(browser, url, mobile) {
  const page = await browser.newPage({ viewport: { width: 375, height: 740 }, isMobile: true, hasTouch: true });
  try {
    if (mobile) {
      const session = await page.context().newCDPSession(page);
      await session.send("Network.enable");
      await session.send("Network.emulateNetworkConditions", {
        offline: false, latency: 80, downloadThroughput: 1250000, uploadThroughput: 300000
      });
      await session.send("Emulation.setCPUThrottlingRate", { rate: 4 });
    }
    const controls = [];
    page.on("request", r => {
      const resource = new URL(r.url());
      if (/\/(controls|apps)\//.test(resource.pathname) || resource.hostname === "sdk.openui5.org") controls.push(r.url());
    });
    await page.goto(url, { waitUntil: "commit" });
    // Time a real edit and the calculated response as well as a fully loaded page.
    await page.locator("#create").click();
    await page.locator('#draft [name="qty"]').fill("7");
    await page.waitForFunction(() => document.getElementById("estimate")?.textContent.includes("6,622"));
    const editMs = await page.evaluate(() => performance.now());
    await page.waitForSelector(".erpModules", { timeout: 120000 });
    await page.locator("#return").click();
    await page.waitForSelector("#boot", { state: "detached" });
    const result = await page.evaluate(() => {
      const script = performance.getEntriesByType("resource").find(r => new URL(r.name).pathname.endsWith("/app.js"));
      return {
        catalogMs: Math.round(performance.getEntriesByName("catalog-ready")[0].startTime),
        readyMs: Math.round(performance.getEntriesByName("runtime-ready")[0].startTime),
        bundleMs: Math.round(script.duration),
        transferredBytes: script.encodedBodySize,
        decodedBytes: script.decodedBodySize
      };
    });
    assert.deepEqual(controls, [], "Startup requested optional control libraries");
    return { ...result, editMs: Math.round(editMs) };
  } finally {
    await page.context().close();
  }
}

(async () => {
  const [, , url, runs = "3", mode] = process.argv;
  assert.ok(url && Number.isInteger(+runs) && +runs > 0, "Pass a URL and optional run count");
  const browser = await chromium.launch();
  try {
    const times = [];
    for (let i = 0; i < +runs; i++) {
      const result = await measure(browser, url, mode === "mobile");
      console.log(result);
      times.push(result.editMs);
    }
    times.sort((a, b) => a - b);
    console.log("Median time to edited quote (ms)", (times[Math.floor((times.length - 1) / 2)] + times[Math.floor(times.length / 2)]) / 2);
  } finally {
    await browser.close();
  }
})();
