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
export function plan(p){
  const items=pack("Trailer",Math.min(p.demand,35),"Balanced");
  return {items,...balance(items,"Trailer")};
}
