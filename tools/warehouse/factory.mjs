import {state,post} from "./store.mjs";
import {actions,btn,metrics} from "./ui.mjs";
import {drawFloor} from "./graphics.mjs";
import {robots} from "./engine.mjs";
import {buildFactory} from "./factory-scene.mjs";

// Use the same pinned rendering library as the custom controls. Load only
// when the factory is opened, and share it across visits.
let library;
async function three(){
  if(window.z2ui5CciThree)return window.z2ui5CciThree;
  const source=(await abap.Classes.Z2UI5_CL_CCI_LIB_THREE.get()).get();
  const url=URL.createObjectURL(new Blob([source,"\nexport default z2ui5CciThree;"],{type:"text/javascript"}));
  try{return (await import(url)).default;}finally{URL.revokeObjectURL(url);}
}

const stations={LINE:"Assembly",VISION:"Quality",STOCK:"Storage",HEALTH:"Maintenance",FLEET:"Robot fleet",TRUCK:"Dispatch"};
const css=`
#plant{position:relative;overflow:hidden;border:1px solid var(--line);border-radius:1rem;background:radial-gradient(ellipse at 50% 40%,#fff,#dfedf9)}
#plant canvas{width:100%;height:clamp(360px,44vw,620px);max-height:none;background:none;display:block}
#plant:fullscreen{background:#e8f1fb}
#plant:fullscreen canvas{height:100%}
#plantTools,#hours{position:absolute;top:12px;display:flex;align-items:center;gap:4px}
#hours{left:12px;font-size:.87rem;font-weight:600;background:var(--paper);padding:7px 12px;border-radius:20px}
#hours:before{content:"";width:9px;height:9px;background:#0ca681;border-radius:100%;margin-right:4px}
#hours.fault:before{background:#da3d34}
#plantTools{right:12px}
#plantTools[hidden]{display:none}
#plantTools button{min-width:34px;padding:.2rem .55rem;font-size:1rem}
#pins button{position:absolute;transform:translate(-50%,-100%);box-shadow:0 2px 6px #14365830;border:1px solid #acc7e5;background:#fff;color:#064584;border-radius:1.2rem;font-size:.82rem;min-height:1.9rem;white-space:nowrap;padding:.28rem .7rem}
#pins button:after{content:"";position:absolute;top:100%;left:50%;height:13px;border-left:2px solid #0766c8}
#pins button:hover,#pins button:focus{background:#0064d9;color:white;z-index:2}
#plant .caption{position:absolute;left:14px;bottom:8px;font-size:.8rem;color:#355376}
#factoryStats .metrics{padding:.75rem 1rem;margin:.5rem 0}
#factoryStats b{font-size:1rem}
#stageTools{display:flex;align-items:center;justify-content:space-between;gap:.45rem;flex-wrap:wrap}
#plantTools button:first-child{font-size:.8rem}
@media(max-width:640px){#plant canvas{height:320px}#hours{font-size:.75rem;left:5px;padding:8px}#hours span{display:none}#plantTools button{min-width:30px;padding:0 6px}#plantTools{right:5px}#pins button{font-size:.69rem;padding:3px 6px;min-height:24px}#plant .caption{font-size:.7rem;left:8px}#factoryStats .metrics{display:grid;grid-template-columns:repeat(3,1fr);gap:.5rem}}
`;

export function TWIN(u){
  const {$,act,signal}=u;
  u.view(`<style>${css}</style><div id="stageTools">
    ${actions(btn("hour","Advance one hour",true),btn("run","Run shift"),btn("block","Block A12"))}
    <b id="lineStatus"></b></div>
    <div id="plant"><canvas id="factory3d" aria-label="Interactive 3D factory floor"></canvas>
      <div id="pins">${Object.entries(stations).map(([id,title])=>`<button id="pin${id}" data-do="${id}">${title} ›</button>`).join("")}</div>
      <div id="hours"><span>W100 · </span><b id="hourCount"></b></div><div id="plantTools">
      ${btn("labels","Labels")}${btn("out","−")}${btn("in","+")}${btn("home","↺")}${btn("expand","⛶")}</div>
      <div class="caption" id="caption">Preparing 3D view…</div>
    </div><div id="factoryStats"></div>`);
  const canvas=$("factory3d"),stage=$("plant"),host=u.root.host.closest(".erpScene");
  let scene,running=false,busy=false,fallback=false;
  function open(id){
    const link=host.querySelector(".factory"+id);
    if(link){run(false);link.click();}
  }
  for(const id of Object.keys(stations))act[id]=()=>open(id);
  for(const [key,title] of Object.entries({out:"Zoom out",in:"Zoom in",home:"Reset view",expand:"Full screen",labels:"Toggle station labels"})){
    const b=u.root.querySelector('[data-do="'+key+'"]');
    b.title=title;b.setAttribute("aria-label",title);
  }
  act.labels=()=>{$("pins").hidden=!$("pins").hidden;scene?.draw();};
  act.in=()=>scene?.zoom(1.2);
  act.out=()=>scene?.zoom(1/1.2);
  act.home=()=>scene?.reset();
  if(!stage.requestFullscreen)u.root.querySelector('[data-do="expand"]').hidden=true;
  act.expand=()=>document.fullscreenElement?document.exitFullscreen():stage.requestFullscreen();
  act.block=()=>post(state().plant.blocked?"OPEN A12":"BLOCK A12");
  function run(on){
    running=on;u.actionLabel("run",running?"Pause":"Run shift");
  }
  act.run=()=>run(!running);
  async function hour(){
    if(busy||signal.aborted)return;
    busy=true;
    try{
      const error=await post("STEP");
      if(error){run(false);u.say(error);}
      const p=state().plant;
      if(p.configured&&!p.pending&&!p.repair)run(false);
    }finally{busy=false;}
  }
  act.hour=hour;
  u.every(()=>{if(running&&!document.hidden)hour().catch(()=>{run(false);u.say("Could not advance the shift.");});},2400);
  function refresh(){
    const s=state(),p=s.plant;
    $("hourCount").textContent="Hour "+p.step;
    $("hours").classList.toggle("fault",!!p.broken);
    $("lineStatus").textContent=p.broken?(p.repair?"Repair · "+p.repair+" h left":"Line stopped · Open Maintenance"):
      p.configured?(p.pending?p.pending+" of "+p.ordered+" to produce":"Production complete"):"Automatic production";
    $("caption").textContent=(p.blocked?"A12 blocked":"A12 open")+"   ·   "+(p.hold?"Quality hold":p.inspected?"Quality released":"Inspection open")+"   ·   "+(p.detour?"Rotterdam":p.closed?"Port closed":"Hamburg");
    u.actionLabel("block",p.blocked?"Open A12":"Block A12");
    $("factoryStats").innerHTML=metrics([["Available",p.stock],["Picked",p.picked],["Loaded",p.loaded],["Shipped",p.shipped],["Downtime",p.downtime+" h"],["Shift cost","€ "+p.cost.toLocaleString("en")]]);
    scene?.sync(s);
    if(fallback)drawFloor($("planB"),s,robots(s.layout));
  }
  u.changed=refresh;
  $("pins").hidden=true;
  refresh();
  (library??=three()).then(T=>{
    if(signal.aborted)return;
    scene=buildFactory(T,canvas,id=>$("pin"+id),open,signal);
    $("pins").hidden=false;
    refresh();
  }).catch(error=>{
    if(signal.aborted)return;
    console.warn("Factory 3D unavailable",error);
    library=null;fallback=true;
    $("plantTools").hidden=true;
    const flat=document.createElement("canvas");flat.id="planB";canvas.replaceWith(flat);
    u.say("3D unavailable. Use the station links below the floor plan.");
    refresh();
  });
}
