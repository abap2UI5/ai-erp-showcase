// Run against a standalone static build with Playwright available on NODE_PATH.
// The stations are ABAP views: a button is found by its text inside the scene.
const {chromium}=require("playwright");
const assert=require("node:assert/strict");
(async()=>{
  const b=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,args:["--use-gl=swiftshader","--enable-unsafe-swiftshader"]});
  const context=await b.newContext({viewport:{width:1440,height:1140}});
  const p=await context.newPage();
  const errors=[];
  p.on("pageerror",e=>errors.push(e.message));
  p.setDefaultTimeout(25000);
  const open=async(page,scene)=>{
    const url=new URL(process.argv[2]);
    url.searchParams.set("app_start","ZCERP_CL_99_LAB");url.searchParams.set("scene",scene);
    await page.goto(url.href,{waitUntil:"commit"});
    await page.locator("#boot").waitFor({state:"detached",timeout:60000});
    await page.locator(".erpScene").waitFor();
  };
  const go=async scene=>{await open(p,scene);console.log("Opened",scene);};
  const button=(name,page=p)=>page.locator(".erpScene").getByRole("button",{name,exact:true}).first();
  const click=(name,page=p)=>button(name,page).click();
  const text=(pattern,page=p)=>page.locator(".erpScene").getByText(pattern).first().waitFor();
  const data=()=>p.evaluate(()=>JSON.parse(localStorage.getItem("showcase.w100.4")));
  // A posting is a roundtrip: wait until the store shows it.
  const plant=async expected=>{
    await p.waitForFunction(values=>{
      const s=JSON.parse(localStorage.getItem("showcase.w100.4"))?.plant;
      return s&&Object.entries(values).every(([k,v])=>s[k]===v);
    },expected);
  };
  const release=async quantity=>{
    await go("CONFIG");
    const input=p.locator(".erpScene .sapMStepInput input").last();
    await input.fill(String(quantity));await input.press("Tab");
    await click("Release order");await plant({demand:quantity,configured:"X"});
  };
  const shot=async name=>{if(process.env.SHOTS)await p.screenshot({path:process.env.SHOTS+"/"+name+".png"});};
  try{
    await release(5);
    await go("AUTO");await click("Trigger leak");await plant({broken:"X"});
    await click("Schedule service / EUR 180");await plant({repair:2});
    for(const pending of [5,5,0]){await click("One cycle");await plant({pending});}
    await shot("line");
    await go("COUNT");await click("Scan and flag damage");await plant({hold:"X"});
    const notices=await p.evaluate(async()=>{
      const db=await new Promise(resolve=>{const r=indexedDB.open("showcase.w100.4");r.onsuccess=()=>resolve(r.result);});
      const qm=await new Promise(resolve=>{const r=db.transaction("domains").objectStore("domains").get("qm");r.onsuccess=()=>resolve(r.result);});
      db.close();return JSON.stringify(qm).split("Parcel damage marker detected").length-1;
    });
    assert.equal(notices,1);
    await shot("parcels");
    await go("VISION");await click("Clean part");await text(/^Pass$/);await p.waitForTimeout(800);
    await click("Release lot");await plant({hold:"",inspected:"X"});
    await go("VOICE");
    for(const word of ["Z99","A12","two","confirm"]){
      await p.locator(".erpScene input").first().fill(word);await click("Send typed response");await p.waitForTimeout(800);
    }
    await plant({picked:2});
    await go("PACK3D");await click("Pack one");
    await p.waitForFunction(()=>document.querySelectorAll(".erpScene .sapMListTbl tbody tr.sapMLIB").length===1);
    await click("Rotate 90 degrees");await click("Auto pack");await click("Stage on truck");
    await plant({loaded:5});assert.equal((await data()).cargo.length,5);
    await shot("pack");
    await p.getByText("How it works",{exact:true}).first().click();await p.locator("#inspect").click();
    await p.getByText("UI5 XML",{exact:true}).click();assert.match(await p.locator("dialog pre").innerText(),/mvc:View/);
    await p.getByText("ABAP",{exact:true}).click();await p.locator("dialog pre").filter({hasText:/CLASS zcerp_cl_99_lab/i}).waitFor();
    await shot("inspector");
    await go("TRUCK");await click("Dispatch");await plant({demand:0});
    await release(3);
    await go("AUTO");await click("Start line");
    await plant({demand:0});
    assert.equal((await data()).plant.order_cost,24);
    await release(5);
    await go("AUTO");await click("One cycle");await plant({pending:0});
    await go("VISION");await click("Clean part");await text(/^Pass$/);await p.waitForTimeout(800);
    await click("Release lot");await plant({inspected:"X"});
    // Two tabs of one browser share the order: only the owner picks.
    await go("TEAM");await click("Claim order");
    await p.waitForFunction(()=>JSON.parse(localStorage.getItem("showcase.w100.4")).lock);
    const second=await context.newPage();
    await open(second,"TEAM");
    await click("Pick 2 units",second);await text("Claim the order in this tab first.",second);
    await click("Claim order",second);await text("Already claimed by the other operator.",second);
    await click("Pick 2 units");await plant({picked:2});
    await text("PICK",second);
    await click("Release order");
    await p.waitForFunction(()=>!JSON.parse(localStorage.getItem("showcase.w100.4")).lock);
    await click("Claim order",second);await click("Pick 2 units",second);await plant({picked:4});
    await click("Release order",second);
    await p.waitForFunction(()=>!JSON.parse(localStorage.getItem("showcase.w100.4")).lock);
    await second.close();
    console.log("Picks of two operators posted to one order");
    await go("OFFLINE");await click("Disconnect");await click("Queue pick");
    await p.waitForFunction(()=>JSON.parse(localStorage.getItem("showcase.w100.4")).queued.length===1);
    await click("Reconnect");await plant({picked:5});
    await go("COPILOT");await click("Why has my order not shipped?");await text(/The picked units wait for a truck/);
    await click("Which machine costs the most?");await text(/P-100 is the only monitored machine/);
    await click("Optimize truck loading");await text(/Balanced trailer \/ 5 pallets/);
    assert.equal((await data()).plant.loaded,0);
    await click("Confirm");await plant({loaded:5});await shot("copilot");
    await go("WHATIF");await click("Reroute via Rotterdam");await plant({detour:"X"});
    await go("BI");await click("Add chart");await text("This chart is already shown.");
    assert.ok((await data()).journal.length>10);
    assert.deepEqual(errors,[]);console.log("Passed station checks");
  }catch(e){
    console.error(errors.slice(-3),(await p.locator(".erpScene").first().innerText({timeout:1200}).catch(()=>"")).slice(0,900));
    await shot("bug");throw e;
  }finally{await b.close();}
})();
