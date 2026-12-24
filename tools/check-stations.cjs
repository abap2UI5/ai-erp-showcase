// Run against a standalone static build with Playwright available on NODE_PATH.
const {chromium}=require("playwright");
const assert=require("node:assert/strict");
(async()=>{
  const b=await chromium.launch();
  const p=await b.newPage({viewport:{width:1440,height:1140}});
  const errors=[];
  p.on("pageerror",e=>errors.push(e.message));
  const go=async scene=>{
    const url=new URL(process.argv[2]);
    url.searchParams.set("app_start","ZCERP_CL_99_LAB");url.searchParams.set("scene",scene);
    await p.goto(url.href,{waitUntil:"commit"});
    await p.locator(".whMount[data-station="+scene+"] #body").waitFor({timeout:45000});
    await p.locator("#boot").waitFor({state:"detached"});
    console.log("Opened",scene);
  };
  const button=k=>p.locator(".whMount [data-do="+k+"]");
  const click=async k=>{await button(k).click();await button(k).evaluate(b=>b.disabled?new Promise(r=>{const t=setInterval(()=>{if(!b.disabled){clearInterval(t);r();}},30);}):null);};
  const data=()=>p.evaluate(()=>JSON.parse(localStorage.getItem("showcase.w100.4")));
  const shot=async name=>{if(process.env.SHOTS)await p.screenshot({path:process.env.SHOTS+"/"+name+".png"});};
  try{
    await go("CONFIG");await p.locator(".whMount #qty").fill("5");await click("release");
    assert.equal((await data()).plant.demand,5);
    await go("AUTO");await click("leak");await click("service");
    for(let i=0;i<3;i++)await click("tick");
    assert.equal((await data()).plant.pending,0);await shot("line");
    await go("COUNT");await click("scan");assert.ok((await data()).plant.hold);
    const notices=await p.evaluate(async()=>{
      const db=await new Promise(resolve=>{const r=indexedDB.open("showcase.w100.4");r.onsuccess=()=>resolve(r.result);});
      const qm=await new Promise(resolve=>{const r=db.transaction("domains").objectStore("domains").get("qm");r.onsuccess=()=>resolve(r.result);});
      db.close();return JSON.stringify(qm).split("Parcel damage marker detected").length-1;
    });
    assert.equal(notices,1);
    await shot("camera");await click("clear");await click("scan");assert.ok((await data()).plant.hold);
    await go("VISION");await click("clean");await click("release");assert.ok(!(await data()).plant.hold);
    await go("VOICE");
    for(const text of ["Z99","C04","two","confirm"]){
      await p.locator(".whMount #speech").fill(text);await click("reply");
    }
    assert.equal((await data()).plant.picked,2);
    await go("WHATIF");await click("detour");assert.ok((await data()).plant.detour);await click("direct");
    await go("PACK3D");await p.waitForSelector('#bench[width="1440"]');
    await shot("bench");
    const rect=await p.locator("#bench").boundingBox();
    const move=(x,y)=>p.mouse.move(rect.x+x*rect.width,rect.y+y*rect.height,{steps:10});
    await move(.34,.38);await p.mouse.down();await move(.465,.46);await p.mouse.up();
    assert.equal(await p.locator("#manifest tbody tr").count(),1);
    await click("rotate");await click("auto");await click("stage");
    assert.equal((await data()).plant.loaded,5);assert.ok((await data()).cargo.some(q=>q.on));
    await shot("pack");
    await p.getByText("How it works",{exact:true}).first().click();await p.locator("#inspect").click();
    await p.getByText("UI5 XML",{exact:true}).click();assert.match(await p.locator("dialog pre").innerText(),/mvc:View/);
    await p.getByText("ABAP",{exact:true}).click();await p.locator("dialog pre").filter({hasText:/CLASS zcerp_cl_99_lab/i}).waitFor();
    await shot("inspector");
    await go("TRUCK");await click("dispatch");assert.equal((await data()).plant.demand,0);
    await go("CONFIG");await p.locator(".whMount #qty").fill("3");await click("release");
    await go("AUTO");await click("start");
    await p.waitForFunction(()=>JSON.parse(localStorage.getItem("showcase.w100.4")).plant.demand===0);
    assert.equal((await data()).plant.order_cost,24);
    await go("CONFIG");await p.locator(".whMount #qty").fill("5");await click("release");
    await go("AUTO");await click("tick");await click("tick");
    await go("TEAM");
    async function pair(width){
      const guest=await b.newPage({viewport:{width,height:950}});
      await guest.goto(p.url(),{waitUntil:"commit"});
      await guest.locator("#received").waitFor();
      const code=async page=>{
        await page.waitForFunction(()=>document.querySelector(".whMount").shadowRoot.getElementById("outgoing").value.length>0);
        return page.locator("#outgoing").inputValue();
      };
      await click("offer");await guest.locator("#received").fill(await code(p));
      await guest.locator("[data-do=join]").click();
      await p.locator("#received").fill(await code(guest));
      await click("connect");
      await guest.locator("#remote").filter({hasText:"Host sales"}).waitFor({timeout:18000});
      return guest;
    }
    const picker=await pair(390),viewer=await pair(1200);
    await picker.locator("[data-do=guestPick]").click();
    await viewer.waitForFunction(()=>document.querySelector(".whMount").shadowRoot.querySelectorAll("#remote b")[2]?.textContent==="2",null,{timeout:10000}).catch(async e=>{
      for(const page of [picker,viewer])console.error("Remote",await page.locator("#remote").innerText(),await page.locator("#network").innerText());
      throw e;
    });
    assert.equal((await data()).plant.picked,2);
    await click("claim");await click("pick");await click("free");
    await viewer.waitForFunction(()=>document.querySelector(".whMount").shadowRoot.querySelectorAll("#remote b")[2]?.textContent==="4",null,{timeout:10000});
    console.log("Guest and host picks replicated to three contexts");
    await click("disconnect");await picker.close();await viewer.close();
    await go("COPILOT");await click("q0");assert.match(await p.locator("#response").innerText(),/Pick 1/);
    await click("q1");assert.match(await p.locator("#response").innerText(),/P-100/);
    await click("q2");assert.equal((await data()).plant.loaded,0);await click("confirm");
    assert.equal((await data()).plant.loaded,5);await click("model");await shot("copilot");
    assert.deepEqual(errors,[]);console.log("Passed station checks");
  }catch(e){
    console.error(errors.slice(-3),await p.locator(".whMount #body").first().innerText({timeout:1200}).catch(()=>""),await p.locator(".whMount #feedback").first().textContent({timeout:1200}).catch(()=>""));
    await shot("bug");throw e;
  }finally{await b.close();}
})();
