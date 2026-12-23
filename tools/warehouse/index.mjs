import * as logistics from "./logistics.mjs";
import * as inspection from "./inspection.mjs";
import * as office from "./office.mjs";
import {style,link} from "./ui.mjs";
import {connect,state,esc} from "./store.mjs";

const stations={...logistics,...inspection,...office};
const routes={
  PP:["TWIN","Digital twin"],PM:["HEALTH","Machine health"],SD:["GLOBE","Global control tower"],
  QM:["VISION","Visual inspection"],CO:["BI","BI studio"],WM:["LAYOUT","Floor plan"],
  EWM:["FLEET","Robot fleet"],IM:["AR","Rack scanner"],MM:["CONFIG","Product configurator"],
  ZCERP_CL_SD_PACK_APP:["TRUCK","Load truck"],ZCERP_CL_EWM_STK_APP:["AR","Rack scanner"]
};
function render(host,controller){
  const {signal}=controller;
  const root=host.shadowRoot||host.attachShadow({mode:"open"});
  const {station,area,app,leg}=host.dataset;
  host.textContent="";
  root.innerHTML=`<style>${style}</style><div class="mini" id="summary"></div><div role="status" id="feedback" hidden class="status"></div><div id="body"></div>`;
  const $=id=>root.getElementById(id);
  const act={};
  const say=message=>{
    $("feedback").textContent=message||"";
    $("feedback").hidden=!message;
  };
  const u={root,$,signal,act,say,s:structuredClone(state()),
    view(html){$("body").innerHTML=html;},
    actionLabel(key,text){const b=root.querySelector(`[data-do="${key}"]`);if(b)b.textContent=text;},
    every(fn,ms){const id=setInterval(fn,ms);signal.addEventListener("abort",()=>clearInterval(id),{once:true});},
    reload(){controller.abort();mount(host);}
  };
  function update(){
    const p=state().plant;
    if(leg){
      const ready={
        CONFIG:p.configured?"Order released · SD 10004717 → PP 1000117 → Delivery 80012117":"Choose Release order to create the three linked documents.",
        TWIN:p.broken?"Machine stopped. Schedule maintenance.":p.pending?p.pending+" still to produce · "+p.stock+" available":"Production complete · "+p.stock+" available in 1000 / 0001.",
        VISION:p.hold?"Lot on hold · Picking and loading blocked":"Lot released · Ready to pick",
        FLEET:p.picked+" picked · "+p.loaded+" loaded · "+p.demand+" still to ship",
        TRUCK:p.loaded+" staged · "+p.demand+" still to ship",
        GLOBE:p.shipped+" shipped · Operating costs € "+p.cost,
        BI:p.stock+" available · "+p.shipped+" shipped · € "+p.cost+" operating costs"
      };
      $("summary").innerHTML=`<b>${esc(ready[leg])}</b><span>W100 · P-100 · ${leg==="BI"?"CO 400102":"Order W100-17"}</span>`;
      return;
    }
    const target=routes[app]||routes[area]||["HOME","Digital Warehouse"];
    $("summary").innerHTML=`<b>W100 · ${esc(p.sku)}${p.hold?" · On hold":""}</b><span>${p.stock} available · ${p.picked} picked · ${p.loaded} loaded · ${p.shipped} shipped</span>${station?"":link(...target)}`;
    if(!station){
      const refs=p.configured?"Sales 10004717 · Production 1000117 · QM 040000000117 · Delivery 80012117 · CO 400102":"";
      const handover=[refs,p.last_doc&&!p.last_doc.startsWith("Sales ")?esc(p.last_doc):""].filter(Boolean).join(" · ");
      if(handover)$("summary").insertAdjacentHTML("beforeend","<small>"+handover+"</small>");
    }
    if(state().volatile)$("summary").insertAdjacentHTML("beforeend","<small>Storage unavailable. Business documents are local to this tab.</small>");
    if(station==="HOME"){
      const stats=host.closest(".sapMPage")?.querySelectorAll(".erpStats b");
      [p.step,p.stock,p.shipped,p.picked,p.cost].forEach((value,i)=>{
        if(stats?.[i])stats[i].textContent=value;
      });
    }
    u.changed?.();
  }
  update();
  if(station)stations[station](u);
  window.addEventListener("warehouse-change",update,{signal});
  root.addEventListener("click",async e=>{
    const button=e.target.closest("button[data-do]");
    if(!button||button.disabled)return;
    const run=act[button.dataset.do];
    if(!run)return;
    button.disabled=true;
    say("");
    try{
      const result=await run();
      if(!signal.aborted&&typeof result==="string")say(result);
    }catch(error){
      console.error(error);
      if(!signal.aborted)say("Action unavailable. Check device permissions or use the sample.");
    }finally{button.disabled=false;}
  },{signal});
}
const active=new Map();
function mount(host){
  const controller=new AbortController();
  active.set(host,controller);
  render(host,controller);
}
export function startStations(){
  connect();
  const scan=()=>{
    for(const [host,controller] of active)if(!host.isConnected){controller.abort();active.delete(host);}
    for(const host of document.querySelectorAll(".whMount,.whInline,.whGuide"))if(!active.has(host))mount(host);
  };
  new MutationObserver(scan).observe(document.body,{childList:true,subtree:true});
  scan();
}
