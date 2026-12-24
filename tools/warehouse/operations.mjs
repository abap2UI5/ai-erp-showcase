import {bin,freight,stackOn,fits,covered,pack,balance} from "./engine.mjs";

export function task({plant:p,layout}){
  const remaining=p.configured?p.demand-p.picked-p.loaded:2;
  const racks=layout.flatMap((v,i)=>v==="rack"?[bin(i)]:[]);
  if(!racks.length||remaining<=0||p.hold)return null;
  const index=Math.floor(((p.ordered||0)-remaining)/2);
  return {location:racks[Math.abs(index)%racks.length],qty:Math.min(2,remaining)};
}

export function compact(count){
  const jobs=freight.slice(0,count).sort((a,b)=>b.w-a.w||b.kg-a.kg);
  const items=[];
  for(const job of jobs){
    const base=items.find(q=>!q.on&&!covered(items,q.id)&&q.kg>=job.kg&&fits(items,stackOn(job,q),"Trailer"));
    if(base){items.push(stackOn(job,base));continue;}
    const i=items.filter(q=>!q.on).length;
    const slot={...job,y:i%3*2};
    slot.x=15+(Math.floor(i/3)%2?-1:1)*Math.ceil(Math.floor(i/3)/2)*3;
    if(!fits(items,slot,"Trailer"))return pack("Trailer",count,"Balanced");
    items.push(slot);
  }
  return items;
}
export function forecastRoute(p,detour,delay){
  const hours=Math.ceil(p.pending/(p.motor===11?3:6));
  const service=p.pending&&p.broken?(p.repair||2):0;
  const rate=detour?13:8,trips=Math.ceil(p.demand/35);
  return {port:detour?"Rotterdam":"Hamburg",trips,rate,
    cost:p.demand*rate+(service&&!p.repair?180:0)+hours*(p.blocked?12:0),
    eta:p.demand?hours+service+trips+(detour?8:4+delay):0};
}
export function nextAction(p){
  if(!p.configured)return "CONFIGURE";
  if(!p.demand)return "DONE";
  if(p.hold)return "HOLD";
  if(p.pending)return p.broken&&!p.repair?"SERVICE":"STEP";
  if(!p.inspected)return "RELEASE";
  if(p.blocked)return "OPEN A12";
  if(p.loaded)return p.closed&&!p.detour?"REROUTE":"DISPATCH";
  return p.picked>=Math.min(35,p.demand)?"LOAD":"PICK";
}
export function plan(p){
  const items=pack("Trailer",Math.min(p.demand,35),"Balanced");
  return {items,...balance(items,"Trailer")};
}
