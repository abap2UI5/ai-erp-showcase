// Usage with Playwright available: node tools/check-challenges.cjs <site URL>
// Each scenario runs against the same isolated warehouse and shift clock.
const {chromium}=require("playwright");
const assert=require("node:assert/strict");
const path=require("node:path");

async function test(p,url){
  p.setDefaultTimeout(40000);
  const errors=[];
  p.on("pageerror",error=>errors.push(error.message));
  const shot=async label=>{
    if(!process.env.SHOTS)return;
    await p.waitForTimeout(300);
    await p.screenshot({path:path.join(process.env.SHOTS,label+".png")});
  };
  const act=key=>p.locator('[data-do="'+key+'"]').click();
  const back=()=>p.locator(".erpBack:visible").first().click();
  const state=()=>p.evaluate(()=>JSON.parse(localStorage.getItem("showcase.w100.4")));
  const expect=values=>p.waitForFunction(obj=>{
    const current=JSON.parse(localStorage.getItem("showcase.w100.4"));
    return Object.entries(obj).every(([k,v])=>current.plant[k]===v);
  },values);
  const go=name=>p.locator(".whProgress button").filter({hasText:"Go to "+name}).click();
  const hub=()=>p.locator('[data-do="start-rush"]').waitFor();
  await p.goto(url);
  await p.locator(".erpActions button").filter({hasText:"Challenges"}).click();
  await hub();
  await shot("challenges");
  await p.setViewportSize({width:390,height:844});
  await shot("challenges-mobile");
  await p.setViewportSize({width:1440,height:1040});
  for(const id of ["quality","port","rush"]){
    const qty=id==="quality"?6:12;
    if(id==="port")await p.getByText("Resume 10004718",{exact:true}).click();
    else await act("start-"+id);
    await p.locator(".whMount[data-station=TWIN]").waitFor();
    await expect({pending:qty,hold:id==="port"?"":"X"});
    const {plant}=await state();
    console.log("Created",id,plant.sales);
    if(id==="quality"){
      await back();await hub();
      await act("start-port");
      await p.locator(".whMount[data-station=TWIN]").waitFor();
      await expect({sequence:18});
      await back();await hub();
      await p.getByText("Resume "+plant.sales,{exact:true}).click();
      await p.locator(".whMount[data-station=TWIN]").waitFor();
      await expect({sales:plant.sales,hold:"X",pending:6});
    }
    if(id==="rush"){
      assert.equal(plant.broken,"X");
      await p.locator("#pinHEALTH").click();
      await act("service");
      for(const repair of [1,0]){
        await act("hour");
        await expect({repair});
      }
      await back();
      await p.locator("#pinLINE").waitFor();
      await p.locator(".whProgress summary").click();
      await shot("rush-factory");
    }
    for(let n=qty-6;n>=0;n-=6){
      await act("hour");
      await expect({pending:n});
    }
    await go("Quality check");
    for(const key of ["clean","inspect","release"])await act(key);
    await expect({hold:"",inspected:"X"});
    if(id!=="quality"){
      await go("Tracking");
      await act("via");
      await expect({detour:"X"});
    }
    await go("Picking");
    await act("go");await act("speed");await act("speed");
    await expect({picked:qty});
    if(id!=="quality"){
      await go("Dispatch");
      await act("auto");await act("reserve");
      await expect({loaded:qty});
      await act("dispatch");
      await expect({demand:0});
    }
    await p.locator(".whProgress summary").filter({hasText:"Challenge complete"}).waitFor();
    const s=await state(),result=s.challenges[plant.sales];
    assert.equal(result.won,true);
    if(id==="rush"){
      assert.equal(result.end-result.start,4);
      assert.equal(result.cost,336);
      await p.locator(".whProgress summary").click();
      await shot("rush-success");
    }
    console.log("Completed",id,result);
    await back();await hub();
  }
  await p.reload();
  await p.locator(".erpActions button").filter({hasText:"Challenges"}).click();
  await hub();
  await p.getByText("3 of 3 completed",{exact:true}).waitFor();
  await shot("challenges-done");
  const before=await state();
  await act("watch19");
  const player=p.locator("dialog[open]").filter({hasText:"Order replay"});
  const event=name=>player.locator("nav button").filter({hasText:name}).first();
  await player.locator("#play:enabled").waitFor();
  await player.locator("#play").click();
  await player.locator("#detail").filter({hasText:"Repair scheduled"}).waitFor();
  await player.locator("#play").click();
  await event("Truck loaded").click();
  assert.ok(await player.evaluate(el=>el.scrollHeight<=el.clientHeight+1));
  assert.match(await player.locator("#stats").innerText(),/Loaded\s*12/i);
  await shot("replay-load");
  await player.locator("#prev").click();
  await player.locator("#next").click();
  await player.locator("#speed").selectOption("4");
  await player.locator("#play").click();
  await player.locator("#detail").filter({hasText:"Goods issued"}).waitFor();
  await player.locator("#play").filter({hasText:"Replay"}).waitFor();
  assert.match(await player.locator("#stats").innerText(),/Shipped\s*12/i);
  await shot("replay-shipped");
  await player.locator("#order").selectOption("10004717");
  await event("Lot released").click();
  await p.setViewportSize({width:390,height:844});
  await shot("replay-mobile");
  assert.ok(await player.evaluate(el=>el.scrollWidth<=el.clientWidth+1));
  await p.keyboard.press("Escape");
  await player.waitFor({state:"detached"});
  await p.setViewportSize({width:1440,height:1040});
  assert.deepEqual(await state(),before);
  console.log("Replay closed with all persisted warehouse data unchanged.");
  await back();
  await p.locator(".erpActions button").filter({hasText:"3D factory"}).click();
  await act("replay");
  await player.locator("#play:enabled").waitFor();
  await player.locator("#play").click();
  await player.locator("#play").click();
  await player.locator("#close").click();
  await p.locator(".whProgress").getByText("Document flow").click();
  await p.locator("dialog.flow select").selectOption("18");
  await p.locator("dialog.flow [data-replay]").click();
  assert.equal(await player.locator("#order").inputValue(),"10004718");
  await player.locator("#close").click();
  await p.locator("dialog.flow").getByText("Preview").waitFor();
  assert.equal((await state()).plant.sales,"10004719");
  assert.deepEqual(errors,[]);
}

(async()=>{
  const browser=await chromium.launch();
  const p=await browser.newPage({viewport:{width:1440,height:1040}});
  try{await test(p,process.argv[2]||"http://localhost:3000");}
  catch(error){
    console.error((await p.locator("body").innerText()).slice(0,540));
    if(process.env.SHOTS)await p.screenshot({path:path.join(process.env.SHOTS,"challenge-error.png")});
    throw error;
  }finally{await browser.close();}
})();
