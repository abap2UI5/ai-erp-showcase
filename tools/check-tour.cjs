// Run with Playwright available against an isolated static build.
const assert=require("node:assert/strict");
const {chromium}=require("playwright");

(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,args:["--use-gl=swiftshader","--enable-unsafe-swiftshader"]});
  const page=await browser.newPage({viewport:{width:1440,height:1100}});
  const errors=[];
  page.on("pageerror",error=>errors.push(error.message));
  page.setDefaultTimeout(25000);
  const note=page.locator(".erpTour");
  const tool=text=>note.getByText(text,{exact:true}).click();
  // The stations are ABAP views: a button is found by its text inside the scene.
  const scene=page.locator(".erpScene");
  const action=name=>scene.getByRole("button",{name,exact:true}).first().click();
  const shown=name=>scene.getByRole("button",{name,exact:true}).first().waitFor();
  const go=name=>page.locator(".whProgress button").filter({hasText:"Go to "+name}).click();
  const check=values=>page.waitForFunction(expected=>{
    const p=JSON.parse(localStorage.getItem("showcase.w100.4"))?.plant;
    return p&&Object.entries(expected).every(([k,v])=>p[k]===v);
  },values);
  try{
    await page.goto(process.argv[2],{waitUntil:"commit"});
    await page.getByText("Start guided tour",{exact:true}).click({timeout:60000});
    await action("Release order");await check({demand:12,configured:"X"});
    await tool("Live ABAP Inspector");
    await page.locator("dialog pre").filter({hasText:"CONFIGURE"}).waitFor();
    await page.keyboard.press("Escape");
    await tool("ERP copilot");await action("Why has my order not shipped?");
    await scene.getByText(/pumps still in production/).waitFor();
    await tool("Back to Sales orders");await go("Production");
    await tool("Autonomous factory");await action("One cycle");await check({pending:6});
    await tool("Back to Production");await page.getByText("Advance one hour",{exact:true}).click();await check({pending:0,stock:132});
    await go("Quality check");await tool("Parcel inspection");await action("Scan and flag damage");await check({hold:"X"});
    await tool("Back to Quality check");await action("Clean part");await scene.getByText("Pass",{exact:true}).waitFor();await page.waitForTimeout(800);await action("Release lot");await check({hold:"",inspected:"X"});
    await go("Picking");await shown("Start fleet");
    await page.setViewportSize({width:390,height:900});
    await tool("Voice picking");
    await note.getByText(/A12/).waitFor();
    if(process.env.SHOTS)await page.screenshot({path:process.env.SHOTS+"/tour-mobile.png"});
    for(const input of ["A12","two","confirm"]){
      await scene.locator("input").first().fill(input);await action("Send typed response");
      await page.waitForTimeout(800);
    }
    await check({picked:2});await page.locator(".erpBack").first().click();await shown("Start fleet");
    await tool("Multiplayer ERP");await shown("Claim order");await tool("Back to Picking");await shown("Start fleet");
    await page.setViewportSize({width:1440,height:1100});
    await action("Start fleet");await action("Speed x1");await action("Speed x2");await check({picked:12});
    await go("Dispatch");await tool("3D packing station");
    await action("Auto pack");await action("Stage on truck");await check({loaded:12,picked:0});
    await tool("Back to Dispatch");await shown("Dispatch");
    if(process.env.SHOTS)await page.screenshot({path:process.env.SHOTS+"/tour-dispatch.png"});
    await tool("What-if simulation");await action("Reroute via Rotterdam");await check({detour:"X"});
    await tool("Back to Dispatch");await action("Dispatch");
    await check({demand:0,order_cost:156,stock:120});
    await go("Tracking");await go("Controlling");await note.getByText(/€156/).waitFor();
    await page.getByText("Finish tour",{exact:true}).click();await page.waitForSelector(".erpModules");
    assert.deepEqual(errors,[]);console.log("Guided tour passed. Twelve pumps shipped via Rotterdam for EUR 156.");
  }catch(e){
    console.error(errors,await page.evaluate(()=>document.body.innerText.slice(0,800)));
    throw e;
  }finally{await browser.close();}
})();
