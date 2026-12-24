import {inspect} from "./inspector.mjs";
import {openReplay} from "./replay.mjs";
import {state,esc,resume} from "./store.mjs";
import {records} from "./records.mjs";

// Keep the dialog outside the scrollable app. Only the two triggers belong
// to the order guide. Closing it returns focus without rebuilding the app.
const style=`
:host{color:var(--sapTextColor,#131e29);font:16px/1.45 var(--sapFontFamily,Arial,sans-serif)}
*{box-sizing:border-box}
dialog{--blue:var(--sapLinkColor,#0064d9);--line:var(--sapList_BorderColor,#d9e3ed);--sub:var(--sapContent_LabelColor,#556b82);--tint:var(--sapList_SelectionBackgroundColor,#e8f4ff);
color:inherit;background:var(--sapGroup_ContentBackground,#fff);padding:0;border:0;border-radius:20px;box-shadow:0 12px 64px #0f294f45;width:min(620px,96vw);max-width:96vw;max-height:92dvh;overscroll-behavior:contain}
dialog::backdrop{background:#10264166}
dialog.flow{width:min(880px,96vw)}
button,select,a{font:inherit;font-weight:bold;font-size:14px;color:var(--blue);cursor:pointer;border:1px solid var(--line);border-radius:9px;padding:8px 13px;background:transparent;text-decoration:none}
button:hover,a:hover{background:var(--tint)}
button:focus-visible,select:focus-visible,a:focus-visible{outline:2px solid var(--blue);outline-offset:1px}
button.primary{color:var(--sapButton_Emphasized_TextColor,white);background:var(--sapButton_Emphasized_Background,#0064d9);border-color:transparent}
header,footer,.row{display:flex;align-items:center;gap:12px;flex-wrap:wrap}
header,footer{padding:14px 24px;justify-content:space-between}
header{border-bottom:1px solid var(--line);background:inherit;position:sticky;top:0;z-index:2}
header button{border:0;font:24px/1 Arial;padding:5px 9px}
footer{border-top:1px solid var(--line)}
main{padding:24px}
h1,h2,h3,p{margin:0}
h1{font-size:20px}h2{font-size:26px;line-height:1.2;margin:5px 0 8px}h3{font-size:16px;margin-bottom:5px}
p{color:var(--sub);overflow-wrap:anywhere}
small{display:block;color:var(--blue);font-size:12px;font-weight:bold;letter-spacing:1px;text-transform:uppercase}
.try{background:var(--tint);padding:16px 18px;border-radius:13px;margin:20px 0}
.try h3{color:var(--blue)}.try p{color:inherit}
.tags{display:flex;flex-wrap:wrap;gap:6px;margin-top:14px}
code,.badge{font:600 12px/1.5 var(--sapFontFamily,Arial);padding:4px 9px;color:var(--sub);border:1px solid var(--line);border-radius:7px;overflow-wrap:anywhere}
.badge{color:var(--blue);background:var(--tint);border:none}
.grid{display:grid;grid-template-columns:1fr 1.15fr;gap:22px;margin-top:18px}
nav{display:grid;gap:10px;align-content:start}
nav button{text-align:left;display:flex;align-items:center;gap:12px;position:relative;color:inherit;padding:10px 12px;border-radius:12px}
nav button+button:before{content:"";position:absolute;top:-11px;height:10px;left:28px;border-left:2px solid var(--line)}
nav button[aria-pressed=true]{background:var(--tint);border-color:var(--blue);color:var(--blue)}
nav em{display:block;color:var(--sub);font:normal 13px/1.45 var(--sapFontFamily,Arial)}
i{display:grid;place-items:center;min-width:32px;height:32px;border-radius:50%;font:700 14px Arial;background:#edf2f8;color:#465b76}
i.done{color:#08784b;background:#dcf7ed}i.hold{color:#ae180b;background:#ffe4e4}
nav button[aria-pressed=true] i{background:var(--blue);color:white}
nav button[aria-pressed=true] i.hold{background:#bb152c}
article small.hold{color:var(--sapNegativeTextColor,#b00)}
dd button{padding:0 2px;border:none;text-decoration:underline;text-underline-offset:3px}
article{border:1px solid var(--line);border-radius:14px;padding:20px;overflow-wrap:anywhere}
article h2{font-size:22px}article p,.row p{font-size:14px}
dl{margin:14px 0 20px;font-size:14px}
dl div{display:flex;justify-content:space-between;gap:10px;padding:8px 0;border-bottom:1px solid var(--line)}
dt{color:var(--sub)}dd{margin:0;text-align:right;font-weight:bold}
select{max-width:100%;text-overflow:ellipsis}
ol{font-size:14px;margin:10px 0 0;padding:0;list-style:none}li{display:flex;justify-content:space-between;gap:10px;padding:5px 0;overflow-wrap:anywhere}
li span{color:var(--sub)}
details{margin-top:16px}summary{cursor:pointer;color:var(--blue);font-size:14px;font-weight:bold}
@media(max-width:680px){
  header,footer,main{padding:14px}h2{font-size:22px}
  .grid{grid-template-columns:1fr;gap:12px;margin-top:12px}
  nav{grid-template-columns:1fr 1fr;gap:6px}
  nav button{gap:6px;padding:7px;font-size:13px}
  nav button+button:before{display:none}nav em{font-size:11px}
  i{min-width:20px;height:20px;font-size:12px}
  article{padding:13px}.try{padding:12px;margin:14px 0}
}`;

function helpFor(host){
  const {scene,app,variant}=host.dataset;
  const id=scene?"scene="+scene:variant||app;
  const guide=SHOWCASE_GUIDES[id] || (app==="ZCERP_CL_99_MOB_APP" && SHOWCASE_GUIDES["area=EWM"]);
  if(guide)return guide;
  return {area:"W100",topic:"Overview",title:"Digital Warehouse",description:"Follow an order across the warehouse.",
    example:"Open Sales orders and release twelve pumps. Advance two hours in Production, then inspect the lot.",
    note:"The order guide reads the active simulation. Document flow links each order to its production, inspection, shipping and cost records.",
    file:"99/02/zcerp_cl_99_lab.clas.abap",name:"ZCERP_CL_99_LAB",controls:[]};
}
function explanation(host){
  const g=helpFor(host);
  const hint=host.closest(".erpBody")?.querySelector(".erpSurface .erpHint .sapMText")?.textContent;
  return `<main><small>${esc(g.area)} · ${esc(g.topic)}</small><h2>${esc(g.title)}</h2>
    <p>${esc(g.description)}</p><section class="try"><h3>Try it yourself</h3><p>${esc(hint||g.example)}</p></section>
    <h3>Behind the scenes</h3><p>${esc(g.note)}</p>
    <div class="tags"><code>${esc(g.name)}</code>${g.controls.map(c=>'<code>'+esc(c.replaceAll("_"," "))+'</code>').join("")}</div></main>
    <footer><a href="https://github.com/abap2UI5/ai-erp-showcase/blob/main/src/${esc(g.file)}" target="_blank" rel="noopener">View ABAP code ↗</a>
    <button id="inspect">Live ABAP Inspector</button><button class="primary" data-close>Try it</button></footer>`;
}

export function mountGuide(host,actions,signal,openStage){
  const help=document.createElement("button"),flow=document.createElement("button");
  help.type=flow.type="button";
  help.textContent="How it works";flow.textContent="Document flow";
  for(const trigger of [help,flow])trigger.setAttribute("aria-haspopup","dialog");
  actions.prepend(help,flow);
  actions.style.flexWrap="wrap";
  let layer;
  function show(isFlow,inspector=false){
    if(layer)return;
    layer=document.createElement("div");
    const root=layer.attachShadow({mode:"open"});
    root.innerHTML=`<style>${style}</style><dialog class="${isFlow?"flow":""}" aria-labelledby="heading">
      <header><h1 id="heading">${isFlow?"Document flow":"How it works"}</h1><button aria-label="Close" data-close>×</button></header>
      ${isFlow?'<main></main>':explanation(host)}</dialog>`;
    document.body.append(layer);
    const dialog=root.querySelector("dialog");
    const local=new AbortController();
    const close=()=>{local.abort();dialog.close();layer?.remove();layer=null;signal.removeEventListener("abort",close);};
    signal.addEventListener("abort",close,{once:true});
    dialog.oncancel=event=>{event.preventDefault();close();};
    dialog.onclick=e=>{if(e.target.closest("[data-close]"))close();};
    if(isFlow)documentFlow(root.querySelector("main"),local.signal,index=>{close();openStage(index);});
    if(!isFlow)root.getElementById("inspect").onclick=()=>inspect(dialog,host,helpFor(host),local.signal);
    if(inspector)root.getElementById("inspect").click();
    dialog.showModal();
  }
  help.onclick=()=>show(false);
  flow.onclick=()=>show(true);
  return ()=>show(false,true);
}

function documentFlow(main,signal,navigate){
  let selected,sequence;
  function draw(){
    const s=state(),p=s.plant;
    const orders=s.orders;
    if(!p.configured||!orders.length){
      main.innerHTML='<small>W100 · Sales</small><h2>Start with a sales order</h2><p>Release an order to see its production order, inspection lot, delivery and costs here.</p><div class="try"><h3>Try it yourself</h3><p>Choose Customer 002, enter PO-2048 and release three pumps.</p></div><button class="primary" data-stage="0">Open Sales orders →</button>';
      return;
    }
    const o=orders.find(item=>item.sequence===sequence)||orders.find(item=>item.sequence===p.sequence)||orders[0];
    const active=o.sequence===p.sequence;
    const items=records(o);
    const pending=items.findIndex(item=>!item.done);
    const index=selected??(o.hold?2:pending<0?items.length-1:pending);
    const r=items[index];
    const log=s.log.filter(e=>e.order===o.sales).slice(0,10);
    const focused=main.getRootNode().activeElement;
    const expanded=main.querySelector("details")?.open;
    function field(key,value){
      const other=items.findIndex(item=>item!==r&&item.id===value&&["Sales order","Production order","Delivery"].includes(key));
      const text=other<0?esc(value):`<button data-record="${other}" title="Show ${items[other].title}">${esc(value)}</button>`;
      return `<div><dt>${key}</dt><dd>${text}</dd></div>`;
    }
    const button=(stage,label)=>`<button class="primary" data-stage="${stage}">Open ${label} →</button>`;
    main.innerHTML=`<div class="row"><select aria-label="View order">${orders.map(item=>
      `<option value="${esc(item.sequence)}" ${item===o?"selected":""}>Order ${esc(item.sales)} · ${esc(item.po_ref)}</option>`).join("")}</select>
      <button data-replay>▶ Replay</button><span class="badge">${active?"Active order":"Preview"}</span><p>${esc(o.ordered)} × ${esc(o.sku)} · ${esc(o.ordered-o.demand)} shipped</p></div>
      <div class="grid"><nav aria-label="Linked records">${items.map((item,i)=>
        `<button data-record="${i}" aria-pressed="${index===i}"><i class="${item.hold?"hold":item.done?"done":""}">${item.hold?"!":item.done?"✓":i+1}</i>
        <span>${item.title}<em>${esc(item.id)}</em></span></button>`).join("")}</nav>
      <article><small class="${r.hold?"hold":""}">${r.title} · ${r.status}</small><h2>${esc(r.id)}</h2><p>${r.text}</p>
      <dl>${Object.entries(r.fields).filter(([,v])=>v!==undefined&&v!==null&&v!=="").map(([k,v])=>field(k,v)).join("")}</dl>
      <div class="row">${active?button(r.stage,r.action)+(index===3&&o.demand?'<button data-stage="3">Picking</button>':""):
        '<button class="primary" data-resume>Resume '+esc(o.sales)+'</button>'}</div><p role="status"></p></article></div>
      ${log.length?`<details ${expanded?"open":""}><summary>Recent order activity</summary><ol>${log.map(e=>`<li>${esc(e.action)}<span>Hour ${esc(e.hour)} · ${esc(e.stock)} in stock</span></li>`).join("")}</ol></details>`:""}`;
    main.querySelector("[data-replay]").onclick=()=>openReplay(o.sales,signal);
    main.querySelector("select").onchange=e=>{sequence=Number(e.target.value);selected=undefined;draw();};
    if(focused?.matches("select"))main.querySelector("select").focus();
    else if(focused?.matches("[data-record]"))main.querySelector('[aria-pressed=true]').focus({preventScroll:true});
  }
  main.onclick=async e=>{
    const b=e.target.closest("button");
    if(!b)return;
    if(b.hasAttribute("data-stage"))return navigate(Number(b.dataset.stage));
    if(b.hasAttribute("data-record")){
      selected=Number(b.dataset.record);draw();
      if(innerWidth<680)main.querySelector("article").scrollIntoView({block:"nearest"});
    }
    if(b.hasAttribute("data-resume")){
      b.disabled=true;
      const error=await resume(sequence).catch(()=>"Could not resume this order. Try again.");
      if(signal.aborted)return;
      if(error){b.disabled=false;main.querySelector('[role=status]').textContent=error;}
      else {sequence=undefined;draw();}
    }
  };
  window.addEventListener("warehouse-change",draw,{signal});
  draw();
}
