import {state,esc} from "./store.mjs";
import {timeline} from "./history.mjs";
import {factoryLibrary} from "./three.mjs";
import {buildFactory} from "./factory-scene.mjs";
import {drawFloor} from "./graphics.mjs";
import {robots} from "./engine.mjs";

const css=`
*{box-sizing:border-box}
dialog{--blue:var(--sapLinkColor,#0064d9);--sub:var(--sapContent_LabelColor,#536c88);--line:var(--sapList_BorderColor,#dce5ec);
  --paper:var(--sapGroup_ContentBackground,#fff);--soft:var(--sapList_SelectionBackgroundColor,#e8f4ff);
  color:var(--sapTextColor,#13273c);background:var(--paper);font:15px/1.4 var(--sapFontFamily,system-ui);
  width:min(1220px,96vw);max-width:96vw;max-height:95dvh;overscroll-behavior:contain;border:0;border-radius:20px;padding:0;box-shadow:0 12px 64px #0f294f45}
dialog::backdrop{background:#10264188}
button,select{cursor:pointer;background:var(--paper);color:var(--blue);font:600 14px/1.4 var(--sapFontFamily,system-ui);min-height:36px;border-radius:9px;border:1px solid var(--line);padding:5px 12px}
button:hover{background:var(--soft)}button:disabled{opacity:.5;cursor:default}
button:focus-visible,select:focus-visible,input:focus-visible{outline:2px solid var(--blue);outline-offset:1px}
header,.bar,.row,.stats{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
header{position:sticky;top:0;z-index:2;background:var(--paper);padding:14px 22px;gap:14px;border-bottom:1px solid var(--line);background:inherit}
h1,h2,h3,p{margin:0}h1{font-size:21px}h2{font-size:20px}h3{font-size:16px}
small,p{color:var(--sub)}small{font-size:13px}
#close{border:none;font-size:22px;padding:1px 9px;margin-left:auto}
#order{max-width:50%;text-overflow:ellipsis}
main{padding:20px 22px;display:grid;grid-template-columns:minmax(0,1fr) 286px;gap:20px}
.stage{background:radial-gradient(ellipse at 50% 40%,#fff,#dfedf9);border-radius:16px;position:relative;overflow:hidden}
canvas{display:block;width:100%;height:clamp(240px,calc(92dvh - 402px),475px);touch-action:none}
#stamp,#view{position:absolute;top:10px;border-radius:16px;font-weight:bold;font-size:13px;background:var(--paper);padding:6px 12px}
#stamp{left:10px;color:var(--blue)}#view{right:10px;min-height:28px}
#flags{position:absolute;left:14px;bottom:9px;color:#294c72;font-size:13px}
.stats{border:1px solid var(--line);border-radius:13px;padding:10px 14px;margin-top:12px;gap:6px}
.stats div{flex:1}.stats b{display:block;font-size:17px}
#detail{padding:14px 0 10px;min-height:98px}
#detail small{font-weight:bold;text-transform:uppercase;letter-spacing:1px;color:var(--blue);font-size:12px}
#detail p{font-size:14px}
.bar{margin-top:5px}
#play{background:var(--blue);color:var(--sapButton_Emphasized_TextColor,white);min-width:94px}
#position{margin-left:auto;font-size:14px;color:var(--sub)}
input{width:100%;accent-color:var(--blue);margin:0;cursor:pointer}
main>div,aside{min-width:0}aside{display:flex;flex-direction:column;min-height:0;contain:size}
aside .row{justify-content:space-between;margin-bottom:12px}
nav{flex:1;height:0;overflow:auto;scrollbar-width:thin;padding-right:4px;overscroll-behavior:contain}
nav button{display:flex;align-items:center;text-align:left;width:100%;color:inherit;gap:11px;padding:9px 10px;margin-bottom:5px;border-color:transparent}
nav button[aria-current=true]{border-color:var(--blue);color:var(--blue);background:var(--soft)}
nav small{display:block;font-weight:400}
nav i{min-width:29px;height:29px;border-radius:50%;background:var(--soft);color:var(--blue);display:grid;place-items:center;font-style:normal;font-size:12px}
nav [aria-current=true] i{background:var(--blue);color:white}
footer{padding:12px 22px;border-top:1px solid var(--line);color:var(--sub);font-size:13px}
#empty{padding:26px} [hidden]{display:none!important}
@media(max-width:820px){
  main{grid-template-columns:minmax(0,1fr);padding:12px;gap:15px}
  header{padding:9px 12px;gap:6px}h1{font-size:18px}#order{order:3;max-width:100%;width:100%}
  canvas{height:clamp(196px,57vw,324px)}.stats{padding:7px 9px;display:grid;grid-template-columns:repeat(3,1fr)}
  .stats b{font-size:14px}small,#flags{font-size:12px}#flags{left:8px;bottom:5px}
  .bar{gap:4px}button,select{padding:5px 9px}#position{font-size:12px}#play{min-width:75px}
  #detail{min-height:0;padding:8px 0}#detail p{font-size:13px}h2{font-size:18px}
  aside{contain:none}nav{width:100%;flex:auto;display:flex;gap:6px;height:auto}nav button{min-width:175px;width:auto;flex-shrink:0;border-color:var(--line)}
  aside .row{margin-bottom:5px}footer{padding:10px 12px}
}`;

export function openReplay(sales,parentSignal){
  if(parentSignal.aborted||document.body.hasAttribute("data-order-replay"))return;
  // This detached copy is the player's only data source. Switching orders,
  // scrubbing and closing do not call the ABAP posting or resume paths.
  const s=state();
  const layer=document.createElement("div"),root=layer.attachShadow({mode:"open"});
  const controller=new AbortController(),{signal}=controller;
  const playback={playing:false,speed:1,station:""};
  const $=id=>root.getElementById(id);
  const selected=s.orders.find(o=>o.sales===sales)||s.orders[0];
  root.innerHTML=`<style>${css}</style><dialog aria-labelledby="heading">
    <header><h1 id="heading">Order replay</h1><select id="order" aria-label="Recorded order" ${selected?"":"hidden"}>
      ${s.orders.map(o=>`<option value="${esc(o.sales)}" ${o===selected?"selected":""}>Order ${esc(o.sales)} · ${esc(o.po_ref)}</option>`).join("")}</select>
      <small>Read only</small><button id="close" aria-label="Close replay">×</button></header>
    <div id="empty" hidden></div>
    <main hidden><div><div class="stage">
      <canvas id="factory" aria-label="Recorded factory state"></canvas>
      <span id="stamp"></span><button id="view">Reset view</button><div id="flags"></div></div>
      <div class="stats" id="stats"></div><div id="detail" aria-live="polite"></div>
      <input type="range" min="0" step="1" id="seek" aria-label="Replay event">
      <div class="bar"><button id="prev" aria-label="Previous event">❮</button><button id="play">▶ Play</button>
        <button id="next" aria-label="Next event">❯</button><select id="speed" aria-label="Playback speed"><option value=".5">0.5×</option><option value="1" selected>1×</option><option value="2">2×</option><option value="4">4×</option></select>
        <span id="position"></span></div></div>
      <aside><div class="row"><h3>Order timeline</h3><small id="duration"></small></div><nav id="events" aria-label="Recorded events"></nav></aside>
    </main><footer id="note">Recorded from the last 300 warehouse events. Robot movements illustrate the saved layout.</footer></dialog>`;
  const dialog=root.querySelector("dialog"),main=root.querySelector("main");
  document.body.setAttribute("data-order-replay","");
  document.body.append(layer);
  let frames=[],index=0,scene,flat,timer,loading=false;
  function close(){
    clearTimeout(timer);
    controller.abort();parentSignal.removeEventListener("abort",close);
    dialog.close();layer.remove();document.body.removeAttribute("data-order-replay");
  }
  parentSignal.addEventListener("abort",close,{once:true});
  $("close").onclick=close;
  dialog.oncancel=e=>{e.preventDefault();close();};
  dialog.showModal();
  function revealEvent(){
    const list=$("events"),active=list.children[index];
    if(!active||main.hidden)return;
    const a=active.getBoundingClientRect(),b=list.getBoundingClientRect();
    if(a.top<b.top||a.bottom>b.bottom)list.scrollTop+=a.top-b.top+(a.height-b.height)/2;
    if(a.left<b.left||a.right>b.right)list.scrollLeft+=a.left-b.left+(a.width-b.width)/2;
  }
  const resize=new ResizeObserver(revealEvent);
  resize.observe($("events"));
  signal.addEventListener("abort",()=>resize.disconnect(),{once:true});
  function show(n,transition=false){
    index=Math.max(0,Math.min(frames.length-1,n));
    const {scene:model,title,detail,station,costDelta,stockDelta}=frames[index],p=model.plant;
    $("stamp").textContent="W100 · Hour "+p.step;
    $("flags").textContent=[p.broken?"Line stopped":p.pending?"Producing":"Production complete",p.hold?"Quality hold":p.inspected?"Released":"Inspection open",p.detour?"Rotterdam":p.closed?"Port closed":"Hamburg"].join(" · ");
    $("stats").innerHTML=[["Available",p.stock],["To produce",p.pending],["Picked",p.picked],["Loaded",p.loaded],["Shipped",p.shipped],["Order cost","€ "+p.order_cost]]
      .map(([k,v])=>`<div><small>${k}</small><b>${esc(v)}</b></div>`).join("");
    const delta=n=>(n>0?"+":"−")+Math.abs(n);
    const change=[stockDelta?"Stock "+delta(stockDelta):"",costDelta?"Cost "+delta(costDelta)+" €":""].filter(Boolean).join(" · ");
    $("detail").innerHTML=`<small>${esc(station)}${change?" · "+esc(change):""}</small><h2>${esc(title)}</h2><p>${esc(detail)}</p>`;
    $("position").textContent=(index+1)+" / "+frames.length;
    $("seek").value=index;
    $("seek").setAttribute("aria-valuetext",title);
    $("prev").disabled=index===0;$("next").disabled=index===frames.length-1;
    const list=$("events"),active=list.children[index];
    list.querySelector('[aria-current=true]')?.removeAttribute("aria-current");
    active.setAttribute("aria-current","true");
    revealEvent();
    playback.station=station;
    scene?.sync(model,transition);
    if(flat)drawFloor(flat,model,robots(model.layout));
  }
  function schedule(){
    clearTimeout(timer);
    if(!playback.playing)return;
    timer=setTimeout(()=>{
      if(!document.hidden){
        if(index+1>=frames.length)return play(false);
        show(index+1,true);
      }
      schedule();
    },2400/playback.speed);
  }
  function play(on){
    playback.playing=on;
    if(on&&index===frames.length-1)show(0);
    $("play").textContent=on?"Ⅱ Pause":frames.length>1&&index===frames.length-1?"↻ Replay":"▶ Play";
    schedule();
  }
  function seek(n){show(n);play(false);}
  $("seek").oninput=e=>seek(+e.target.value);
  $("events").onclick=e=>{const b=e.target.closest("button");if(b)seek(+b.dataset.index);};
  $("prev").onclick=()=>seek(index-1);
  $("next").onclick=()=>seek(index+1);
  $("play").onclick=()=>play(!playback.playing);
  $("speed").onchange=e=>{playback.speed=+e.target.value;schedule();};
  $("view").onclick=()=>scene?.reset();
  async function select(){
    play(false);
    const order=s.orders.find(o=>o.sales===$("order").value);
    frames=order?timeline(s,order):[];
    main.hidden=!frames.length;
    $("empty").hidden=!!frames.length;
    if(!frames.length){
      $("empty").textContent=order?"No saved 3D states for this order. Earlier activity is available in Document flow. New order events will be recorded here.":"Release a sales order to start recording the factory.";
      return;
    }
    $("events").innerHTML=frames.map(({scene,title},i)=>`<button data-index="${i}"><i>${i+1}</i><span>${esc(title)}<small>Hour ${scene.plant.step} · € ${scene.plant.order_cost}</small></span></button>`).join("");
    $("duration").textContent=frames.length+" events";
    $("seek").max=frames.length-1;
    $("seek").disabled=frames.length===1;
    $("play").disabled=frames.length===1||!scene&&!flat;
    seek(0);
    if(scene||flat||loading)return;
    loading=true;
    try{
      const lib=await factoryLibrary();
      if(signal.aborted)return;
      scene=buildFactory(lib,$("factory"),null,null,signal,playback);
    }catch(error){
      if(signal.aborted)return;
      console.warn("Replay using floor plan",error);
      flat=document.createElement("canvas");$("factory").replaceWith(flat);
      $("view").hidden=true;
      $("note").textContent="3D unavailable. Showing the saved floor plan and order values.";
    }
    $("play").disabled=frames.length<=1;
    if(frames.length)show(index);
  }
  $("order").onchange=select;
  select();
}
