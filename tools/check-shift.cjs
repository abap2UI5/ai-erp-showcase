// Usage with Playwright available: node tools/check-shift.cjs <site URL>
// The temporary browser context isolates all postings from a user's demo.
const assert = require("node:assert/strict");
const { chromium } = require("playwright");

async function tour(page, url) {
  const click = text => page.getByText(text, { exact: true }).first().click();
  const proceed = label => page.locator(".whProgress button").filter({hasText:"Go to "+label}).click();
  const action = key => page.locator(`.whMount [data-do="${key}"]`).click();
  const expectState = values => page.waitForFunction(expected => {
    const current = JSON.parse(localStorage.getItem("showcase.w100.4"));
    return current && Object.entries(expected).every(([k,v]) => current.plant[k] === v);
  }, values);
  const errors = [];
  page.on("pageerror", e => errors.push(e.message));
  page.setDefaultTimeout(45000);
  await page.goto(url);
  await click("Start guided tour");
  await action("release");
  await expectState({ configured: "X", demand: 12, stock: 120 });
  await click("Picking");
  await page.locator(".whMount [data-do=go]").waitFor();
  await click("Hide steps ▴");
  await page.locator(".erpRail").waitFor({state:"hidden"});
  await proceed("Production");
  await click("Show steps ▾");
  await page.locator(".erpRail .isViewed").filter({hasText:"Production"}).waitFor();
  for (const stock of [126, 132]) {
    await click("Advance one hour");
    await expectState({ stock });
  }
  await page.locator(".erpRail .isDue").filter({hasText:"Quality check"}).click();
  await action("scratch");
  await action("inspect");
  await action("hold");
  await expectState({ hold: "X" });
  await page.locator(".erpRail .isHeld").waitFor();
  await action("clean");
  await action("inspect");
  await action("release");
  await expectState({ hold: "" });
  await proceed("Picking");
  await action("go");
  await action("speed");
  await action("speed");
  await expectState({ picked: 12, stock: 120 });
  await proceed("Dispatch");
  await action("auto");
  await action("reserve");
  await expectState({ loaded: 12, picked: 0, stock: 120 });
  await click("Packing desk");
  await page.getByText("W100 pump", { exact: true }).first().waitFor();
  await page.locator(".erpBack:visible, .erpWork .sapMBarLeft button:visible").first().click();
  await action("dispatch");
  await expectState({ demand: 0, loaded: 0, shipped: 12, cost: 96, stock: 120 });
  await proceed("Tracking");
  await proceed("Controlling");
  await click("Finish tour");
  await page.waitForSelector(".erpModules");
  await page.reload();
  await click("Business apps");
  await page.locator(".erpResults .sapMLIB").filter({hasText:"Sales order overview"}).first().click();
  await page.getByRole("button", {name:"Search", exact:true}).first().click();
  await page.getByText("10004717", {exact:true}).first().waitFor();
  await click("Create or resume sales order");
  await page.locator(".whMount #buyer").selectOption({index:1});
  await page.locator(".whMount #reference").fill("PO-2048");
  await page.locator(".whMount #qty").fill("3");
  await action("release");
  await expectState({sales:"10004718", demand:3, buyer:"0000300020", order_cost:0});
  await proceed("Production");
  await click("Advance one hour");
  await expectState({pending:0, stock:123});
  await proceed("Quality check");
  await action("scratch");
  await action("inspect");
  await action("hold");
  await expectState({hold:"X"});
  await page.goto(url);
  await click("Sales orders");
  await action("open17");
  await expectState({sales:"10004717", hold:"", demand:0, order_cost:96, stock:123});
  await action("open18");
  await expectState({sales:"10004718", hold:"X", demand:3, stock:123});
  await proceed("Quality check");
  await action("clean");
  await action("inspect");
  await action("release");
  await expectState({hold:""});
  await proceed("Picking");
  await action("go");
  await action("speed");
  await action("speed");
  await expectState({picked:3, stock:120});
  await proceed("Dispatch");
  await action("auto");
  await action("reserve");
  await expectState({loaded:3, stock:120});
  await click("Sales orders");
  await action("open17");
  await expectState({sales:"10004717", loaded:0, stock:120});
  await action("open18");
  await expectState({sales:"10004718", loaded:3, picked:0, stock:120});
  await proceed("Dispatch");
  await action("dispatch");
  await expectState({demand:0, shipped:15, cost:120, order_cost:24, stock:120});
  await proceed("Tracking");
  await proceed("Controlling");
  const costs=page.locator(".whMount #costs");
  await costs.getByText("PO-2048",{exact:true}).waitFor();
  assert.match(await costs.innerText(), /80012118/);
  assert.match(await costs.innerText(), /80012117/);
  assert.deepEqual(errors, []);
  console.log("Two orders reached controlling with separate lots, deliveries and costs.");
}

(async () => {
  const browser = await chromium.launch();
  try {
    await tour(await browser.newPage({viewport:{width:1440,height:1040}}), process.argv[2] || "http://localhost:3000");
  } finally { await browser.close(); }
})();
