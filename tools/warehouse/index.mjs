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
  const {station,area,app}=host.dataset;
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
    const target=routes[app]||routes[area]||["HOME","Connected warehouse"];
    $("summary").innerHTML=`<b>W100 · ${esc(p.sku)}${p.hold?" · On hold":""}</b><span>${p.stock} available · ${p.picked} picked · ${p.loaded} loaded · ${p.shipped} shipped</span>${station?"":link(...target)}`;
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
    for(const host of document.querySelectorAll(".whMount,.whInline"))if(!active.has(host))mount(host);
  };
  new MutationObserver(scan).observe(document.body,{childList:true,subtree:true});
  scan();
}
