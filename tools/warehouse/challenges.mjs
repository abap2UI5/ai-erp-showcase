import {openReplay} from "./replay.mjs";
import {missions,challengeState} from "./missions.mjs";
import {state,modify,execute,resume,esc} from "./store.mjs";
import {btn} from "./ui.mjs";

const art={
  quality:'<path d="M37 33h67v76H37z" fill="white"/><path d="M52 56h34M52 70h19M52 84h11"/><rect x="57" y="24" width="27" height="16" rx="4" fill="currentColor"/><circle cx="102" cy="84" r="26" fill="white"/><path d="m120 103 16 17M91 83l8 8 15-17" stroke-width="7"/>',
  port:'<path d="M18 88h122l-18 21H40z" fill="currentColor"/><path d="M34 88V54h25v34m-18-24h10M65 70h25v18H65zM94 70h25v18H94zM65 51h25v18H65z" fill="white"/><path d="M20 118q10 6 20 0t20 0 20 0 20 0 20 0 20 0M26 40q42-40 87-9" stroke-dasharray="5 7"/><path d="M133 36q0 10-15 26-15-16-15-26a15 15 0 1 1 30 0Z" fill="white"/><circle cx="118" cy="36" r="4" fill="currentColor"/>',
  rush:'<path d="M14 54h30M24 69h18M10 84h33M70 18h26M83 18v12m31 12 10-11m-5-4 10 10"/><circle cx="83" cy="73" r="44" fill="white"/><path d="M83 42v6m0 50v6M52 73h6m50 0h6M83 73l18-17" stroke-width="6"/><path d="M67 27a47 47 0 0 0-28 25"/><circle cx="83" cy="73" r="5" fill="currentColor"/>'
};
const style=`
.head{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin:0 0 16px}
.head h2{font-size:clamp(1.6rem,3vw,2.1rem);letter-spacing:-.02em;margin:.2rem 0}
.head b,.level{font-size:.77rem;letter-spacing:.08em;text-transform:uppercase;color:var(--blue)}
.head span{border-radius:1rem;background:#e1f4ff;color:#0754a2;padding:.4rem .9rem;font-weight:bold}
.deck{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px}
section{display:flex;flex-direction:column;overflow:hidden;padding:0;box-shadow:0 2px 6px #1430491a}
.art{background:linear-gradient(125deg,var(--wash),white 135%);color:var(--tone);height:145px;position:relative;display:grid;place-items:center}
.art:before{content:"";position:absolute;inset:0;background:repeating-linear-gradient(30deg,transparent 0 19px,currentColor 20px,transparent 21px),repeating-linear-gradient(-30deg,transparent 0 19px,currentColor 20px,transparent 21px);opacity:.085}
.art svg{height:135px;z-index:1}.art strong{position:absolute;left:16px;top:14px;font-size:1.15rem}
.info{flex:1;padding:20px;display:flex;flex-direction:column;align-items:flex-start}
h3{font-size:1.4rem;margin:.25rem 0 .45rem}.info p{flex:1;color:var(--sapContent_LabelColor,#526a83)}
.target{display:flex;justify-content:space-between;align-items:center;width:100%;margin:12px 0 16px;border-top:1px solid var(--line);padding-top:12px;font-size:.88rem}
.info button{width:100%}.info button+button{margin-top:6px}
.history{display:flex;align-items:center;flex-wrap:wrap;gap:10px;padding:12px 16px;background:var(--paper);border-radius:12px;margin:6px 0}
.history button:first-of-type{margin-left:auto}
.note{display:block;margin:0 0 20px}
@media(max-width:780px){.deck{grid-template-columns:1fr;gap:0}.art{height:98px}.art svg{height:92px}.info{padding:14px}.target{margin:5px 0 12px}.history button{margin:0}}
`;

async function begin(m){
  return modify("CHALLENGE",async s=>{
    const ref=m.ref+"-"+(Math.max(16,s.plant.highwater)+1);
    const err=await execute(s,"CONFIGURE",m.qty,{buyer:"0000300020",reference:ref,product:{motor:5,steel:false,color:"#0070f2"}});
    if(err)return err;
    if(m.port){
      if(s.plant.detour)await execute(s,"OPEN PORT");
      await execute(s,"CLOSE PORT");
    }
    if(m.hold)await execute(s,"HOLD");
    if(m.repair)await execute(s,"LEAK");
    (s.challenges??={})[s.plant.sales]={id:m.id,start:s.plant.step};
  });
}
export function CHALLENGES(u){
  const host=u.root.host.closest(".erpWrap");
  const colors=[["#0070f2","#d7edff"],["#007f75","#cbf4ec"],["#7548cd","#e6dcff"]];
  let busy=false;
  async function launch(fn){
    if(busy)return;
    busy=true;
    try{
      const error=await fn();
      if(error)return error;
      const goal=challengeState(state())?.next;
      const button=host.querySelectorAll(".erpRail button")[goal?.stage??0];
      sap.ui.require("sap/ui/core/Element").getElementById(button.id).firePress();
    }finally{busy=false;}
  }
  function draw(){
    const s=state(),runs=s.challenges||{};
    const wins=new Set(Object.values(runs).filter(r=>r.won).map(r=>r.id));
    const orders=s.orders.filter(o=>runs[o.sales]);
    const cards=missions.map((m,i)=>{
      const [tone,wash]=colors[i];
      const active=orders.find(o=>runs[o.sales].id===m.id&&runs[o.sales].end==null);
      const key="start-"+m.id;
      u.act[key]=()=>launch(()=>begin(m));
      const again=orders.some(o=>runs[o.sales].id===m.id);
      return `<section style="--tone:${tone};--wash:${wash}"><div class="art"><strong>0${i+1}</strong>
        <svg aria-hidden="true" viewBox="0 0 160 140" stroke="currentColor" fill="none" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">${art[m.id]}</svg></div>
        <div class="info"><span class="level">${m.level}${wins.has(m.id)?" · ✓ Completed":""}</span><h3>${m.title}</h3>
        <p>${m.brief}</p><div class="target"><small>Goal</small><b>${m.goal}</b></div>
        ${active?btn("continue"+active.sequence,"Resume "+active.sales,true):""}
        ${btn(key,again?"New attempt":"Start challenge →",!active)}</div></section>`;
    });
    const history=orders.map(o=>{
      const r=runs[o.sales],m=missions.find(x=>x.id===r.id);
      if(!m)return "";
      u.act["continue"+o.sequence]=()=>launch(()=>resume(o.sequence));
      u.act["watch"+o.sequence]=()=>openReplay(o.sales,u.signal);
      const hours=(r.end??s.plant.step)-r.start;
      const units=m.port?(r.shipped??o.ordered-o.demand)+" shipped":(r.picked??o.picked)+" picked";
      return `<div class="history"><b>${m.title} · ${esc(o.sales)}</b><span>${r.won?"✓ Completed":r.end!=null?"Missed":"In progress"}</span>
        <small>${Math.max(0,hours)} h · € ${esc(r.cost??o.order_cost)} · ${esc(units)}</small>
        ${r.end==null?btn("continue"+o.sequence,"Continue →"):""}${btn("watch"+o.sequence,"▶ Replay")}</div>`;
    });
    u.view(`<style>${style}</style><div class="head"><div><b>Warehouse W100 · Shift hour ${s.plant.step}</b>
      <h2>Can you save the order?</h2>Choose a challenge and use the business apps to solve it.</div>
      <span>${wins.size} of 3 completed</span></div><div class="deck">${cards.join("")}</div>
      <small class="note">Each start creates a new sales order. Existing orders stay saved. All orders share stock, equipment, port conditions and the shift clock. Only simulated hours count.</small>
      ${history.length?"<h3>Your attempts</h3>"+history.join(""):""}`);
  }
  u.changed=draw;draw();
}

export function mountChallenge(host){
  const panel=document.createElement("details");
  panel.style.cssText="flex-basis:100%;font-size:.875rem;border-top:1px solid #aac8dd;padding-top:.45rem";
  const title=document.createElement("summary"),body=document.createElement("div");
  title.style.cssText="cursor:pointer;font-weight:bold;color:var(--sapLinkColor,#0064d9)";
  body.style.cssText="display:flex;gap:.45rem 1rem;flex-wrap:wrap;padding-top:.5rem";
  panel.append(title,body);
  host.append(panel);
  return (result,scene)=>{
    panel.hidden=!result;
    if(!result)return;
    const {mission,goals,next,issue,hours,complete,run}=result;
    const count=goals.filter(g=>g.done).length;
    const clock=mission.limit?" · "+hours+" / "+mission.limit+" h":"";
    const hint=scene==="HEALTH"&&next?.localHint||next?.hint;
    const caption=complete?"✓ Challenge complete · "+mission.title+" · "+hours+" h · € "+run.cost:
      issue?mission.title+" · "+issue+" Start a new attempt in Challenges.":
      mission.title+" · "+count+"/"+goals.length+clock+" — "+hint;
    if(title.textContent===caption&&body.childElementCount===goals.length)return;
    title.textContent=caption;
    title.style.color=complete?"var(--sapPositiveTextColor,#08784b)":issue?"var(--sapNegativeTextColor,#b00)":"var(--sapLinkColor,#0064d9)";
    body.replaceChildren(...goals.map((goal,i)=>{
      const line=document.createElement("span");
      line.textContent=(goal.done?"✓ ":i+1+". ")+goal.title;
      if(goal.done)line.style.color="var(--sapPositiveTextColor,#08784b)";
      return line;
    }));
  };
}
