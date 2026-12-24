import {parentStage,tourNote} from "./tour.mjs";
import {challengeState} from "./missions.mjs";
import {mountChallenge} from "./challenges.mjs";
import {mountGuide} from "./guide.mjs";
import {state} from "./store.mjs";

const scenes=["CONFIG","TWIN","VISION","FLEET","TRUCK","GLOBE","BI"];
const moduleScene={SD:"CONFIG",PP:"TWIN",QM:"VISION",WM:"FLEET",EWM:"FLEET",IM:"FLEET",CO:"BI"};
const appScene={ZCERP_CL_SD_PACK_APP:"TRUCK",ZCERP_CL_SD_DLV_APP:"TRUCK",ZCERP_CL_SD_SHP_APP:"GLOBE",ZCERP_CL_SD_CAR_APP:"GLOBE"};

export function progress(p){
  const done=Array(7).fill(false);
  if(!p.configured)return {done,next:0,status:"Choose a customer and release an order"};
  const shipped=p.ordered-p.demand;
  const open=Math.max(0,p.demand-p.picked-p.loaded);
  done[0]=true;
  done[1]=!p.pending;
  done[2]=!!p.inspected&&!p.hold;
  done[3]=!open;
  done[4]=!p.demand;
  done[5]=done[4]&&!!p.tracked;
  done[6]=done[4]&&!!p.reviewed;
  if(done[4]){
    const next=!done[5]?5:!done[6]?6:-1;
    return {done,next,status:shipped+" shipped · € "+p.order_cost+" costs"+(next<0?" · Review complete":"")};
  }
  if(p.hold)return {done,next:2,status:"Quality hold · Release the lot before picking"};
  if(p.pending)return {done,next:1,status:p.pending+" of "+p.ordered+" to produce"+(p.broken?" · Line stopped":"")};
  if(!p.inspected)return {done,next:2,status:"Inspection pending · Lot "+p.lot};
  if(p.closed&&!p.detour)return {done,next:5,status:"Port closed · Choose another route"};
  if(p.loaded||!open||p.picked>=35)return {done,next:4,status:p.loaded+" loaded · "+p.demand+" still to ship"};
  return {done,next:3,status:open+" left to pick · "+p.stock+" available"};
}

export function mountProgress(host,signal){
  const rail=host.closest(".erpProgress").querySelector(".erpRail");
  const {scene,app,area}=host.dataset;
  if(scene==="CHALLENGES"){
    // The launcher uses the existing UI5 stage actions after order creation.
    host.closest(".erpProgress").style.display="none";
    return;
  }
  const viewed=scenes.indexOf(parentStage[scene]||scene||appScene[app]||moduleScene[area]);
  const order=document.createElement("b"),info=document.createElement("span"),go=document.createElement("button");
  info.setAttribute("aria-live","polite");
  go.type="button";
  const label=document.createElement("span"),actions=document.createElement("span"),fold=document.createElement("button");
  label.className="guideLabel";
  label.textContent="ORDER GUIDE";
  actions.className="guideActions";
  fold.type="button";
  fold.className="fold";
  const guide=host.closest(".erpProgress");
  guide.setAttribute("role","navigation");
  guide.setAttribute("aria-label","Order guide");
  function expand(show){
    guide.classList.toggle("isFolded",!show);
    fold.setAttribute("aria-expanded",String(show));
    fold.textContent=show?"Hide steps ▴":"Show steps ▾";
  }
  let expanded=true;
  try{expanded=sessionStorage.getItem("orderGuide.folded")!=="yes";}catch{}
  expand(expanded);
  fold.onclick=()=>{
    expanded=!expanded;
    expand(expanded);
    try{sessionStorage.setItem("orderGuide.folded",expanded?"no":"yes");}catch{}
  };
  actions.append(go,fold);
  host.replaceChildren(label,order,info,actions);
  const press=button=>sap.ui.require("sap/ui/core/Element").getElementById(button.id)?.firePress();
  const inspect=mountGuide(host,actions,signal,index=>press(rail.querySelectorAll("button")[index]));
  const describe=tourNote(host,scene,viewed,inspect);
  const showChallenge=mountChallenge(host);
  let target;
  go.onclick=()=>press(target);
  function draw(){
    const buttons=[...rail.querySelectorAll("button")];
    if(buttons.length!==7)return;
    const s=state(),p=s.plant,challenge=challengeState(s);
    const {done,next:normal,status}=progress(p);
    const task=challenge&&!challenge.issue&&!challenge.complete?challenge.next:null;
    const next=task?.stage??normal;
    describe?.(s);
    showChallenge(challenge,scene);
    order.textContent=p.configured?"Order "+p.sales+" · "+p.po_ref:"No active order";
    if(info.textContent!==status)info.textContent=status;
    buttons.forEach((b,i)=>{
      b.classList.toggle("isViewed",i===viewed);
      b.classList.toggle("isDone",done[i]);
      b.classList.toggle("isHeld",i===2&&!!p.hold);
      b.classList.toggle("isDue",i===next);
      b.setAttribute("aria-current",i===viewed?"step":"false");
      b.title=[b.textContent.trim(),i===viewed?"Viewing":"",done[i]?"Completed":"",i===next?"Next action":""].filter(Boolean).join(" · ");
    });
    target=buttons[next<0?0:next];
    go.hidden=next===viewed&&!!scene&&(!parentStage[scene]||!!describe);
    go.textContent=(next<0?"Return to ":"Go to ")+target.textContent.trim()+" →";
    const focus=buttons[viewed]||target;
    const bounds=rail.getBoundingClientRect(),at=focus.getBoundingClientRect();
    rail.scrollLeft+=at.x-bounds.x+(at.width-bounds.width)/2;
  }
  const resize=new ResizeObserver(draw);
  resize.observe(rail);
  signal.addEventListener("abort",()=>resize.disconnect(),{once:true});
  window.addEventListener("warehouse-change",draw,{signal});
  draw();
}
