// Run with Playwright available against an isolated static build.
const assert=require("node:assert/strict");
const {chromium}=require("playwright");

(async()=>{
  const browser=await chromium.launch();
  const page=await browser.newPage({viewport:{width:1440,height:1100}});
  const errors=[];
  page.on("pageerror",error=>errors.push(error.message));
  page.setDefaultTimeout(25000);
  const note=page.locator(".erpTour");
  const tool=text=>note.getByText(text,{exact:true}).click();
  const station=scene=>page.locator(".whMount[data-station="+scene+"] #body").waitFor();
  const action=name=>page.locator(".whMount [data-do="+name+"]").click();
  const go=name=>page.locator(".whProgress button").filter({hasText:"Go to "+name}).click();
  const check=values=>page.waitForFunction(expected=>{
    const p=JSON.parse(localStorage.getItem("showcase.w100.4"))?.plant;
    return p&&Object.entries(expected).every(([k,v])=>p[k]===v);
  },values);
  try{
    await page.goto(process.argv[2],{waitUntil:"commit"});
    await page.getByText("Start guided tour",{exact:true}).click({timeout:60000});
    await station("CONFIG");await action("release");await check({demand:12,configured:"X"});
    await tool("Live ABAP Inspector");
    await page.locator("dialog pre").filter({hasText:"CONFIGURE"}).waitFor();
    await page.keyboard.press("Escape");
    await tool("ERP copilot");await station("COPILOT");await action("q0");
    await tool("Back to Sales orders");await go("Production");
    await tool("Autonomous factory");await station("AUTO");await action("tick");await check({pending:6});
    await tool("Back to Production");await page.getByText("Advance one hour",{exact:true}).click();await check({pending:0,stock:132});
    await go("Quality check");await tool("Parcel inspection");await station("COUNT");await action("scan");await check({hold:"X"});
    await tool("Back to Quality check");await station("VISION");await action("clean");await action("inspect");await action("release");await check({hold:"",inspected:"X"});
    await go("Picking");await station("FLEET");
    await page.setViewportSize({width:390,height:900});
    await tool("Voice picking");await station("VOICE");
    await note.getByText(/C04/).waitFor();
    if(process.env.SHOTS)await page.screenshot({path:process.env.SHOTS+"/tour-mobile.png"});
    for(const input of ["C04","2","confirm"]){
      await page.locator(".whMount #speech").fill(input);await action("reply");
    }
    await check({picked:2});await page.locator(".erpBack").first().click();await station("FLEET");
    await tool("Multiplayer ERP");await station("TEAM");await tool("Back to Picking");await station("FLEET");
    await page.setViewportSize({width:1440,height:1100});
    await action("go");await action("speed");await action("speed");await check({picked:12});
    await go("Dispatch");await tool("3D packing station");await station("PACK3D");
    await action("auto");await action("stage");await check({loaded:12,picked:0});
    await tool("Back to Dispatch");await station("TRUCK");
    if(process.env.SHOTS)await page.screenshot({path:process.env.SHOTS+"/tour-dispatch.png"});
    await tool("What-if simulation");await station("WHATIF");await action("detour");await check({detour:"X"});
    await tool("Back to Dispatch");await station("TRUCK");await action("dispatch");
    await check({demand:0,order_cost:156,stock:120});
    await go("Tracking");await go("Controlling");await note.getByText(/€156/).waitFor();
    await page.getByText("Finish tour",{exact:true}).click();await page.waitForSelector(".erpModules");
    assert.deepEqual(errors,[]);console.log("Guided tour passed. Twelve pumps shipped via Rotterdam for EUR 156.");
  }catch(e){
    console.error(errors,await page.evaluate(()=>document.body.innerText.slice(0,800)));
    throw e;
  }finally{await browser.close();}
})();
