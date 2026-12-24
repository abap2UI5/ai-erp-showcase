// Floor cells are 1 m squares. The truck grid uses 400 mm increments.
export const W = 24, H = 14, aisle = 6 * W + 11;
export const clamp = (n, low, high) => Math.min(high, Math.max(low, n));
export function floor() {
  const cells = Array(W * H).fill("");
  for (let x = 3; x <= 20; x += 3)
    for (let y of [2,3,4,5,8,9,10,11]) cells[y * W + x] = "rack";
  for (const y of [2, 6, 10]) {
    cells[y * W] = "charger";
    cells[y * W + W - 1] = "door";
  }
  return cells;
}
export function bin(i) {
  return String.fromCharCode(65 + Math.floor(i / W)) + String(i % W + 1).padStart(2, "0");
}
export function neighbors(i) {
  const x = i % W;
  return [i - W, i + W, x ? i - 1 : -1, x < W - 1 ? i + 1 : -1]
    .filter(n => n >= 0 && n < W * H);
}
function distance(i, j) {
  return Math.abs(i % W - j % W) + Math.abs(Math.floor(i / W) - Math.floor(j / W));
}
// A* with unit traversal cost. Replanning with the occupied cells reserved
// prevents two vehicles from sharing a cell or swapping through each other.
export function route(start, goal, obstacles) {
  const open = new Set([start]), cost = new Map([[start,0]]), previous = new Map();
  while (open.size) {
    let best = Infinity, at;
    for (const n of open) {
      const score = cost.get(n) + distance(n,goal);
      if (score < best) { best = score; at = n; }
    }
    if (at === goal) {
      const path = [];
      while (at !== start) { path.unshift(at); at = previous.get(at); }
      return path;
    }
    open.delete(at);
    for (const n of neighbors(at)) {
      if (obstacles.has(n) || cost.get(at) + 1 >= (cost.get(n) ?? Infinity)) continue;
      previous.set(n, at);
      cost.set(n, cost.get(at) + 1);
      open.add(n);
    }
  }
  return [];
}
export function robots(cells) {
  return cells.map((v,i)=>!v && i !== aisle ? i : -1).filter(i=>i >= 0)
    .sort((a,b)=>a*137%337-b*137%337).slice(0,20)
    .map((at,id)=>({id,at,battery:100-id*5,job:"collect",trips:0,path:[]}));
}
export function advance(bots,cells,blocked,tick) {
  const places = type => cells.flatMap((v,i)=>v===type?[i]:[]);
  const racks = places("rack"), doors = places("door"), chargers = places("charger");
  const stops = [...new Set(racks.flatMap(neighbors))].filter(i=>!cells[i] && i!==aisle);
  const taken = new Set([...racks,...bots.map(b=>b.at)]);
  if (blocked) taken.add(aisle);
  let delivered=0;
  for(let n=0;n<bots.length;n++){
    const b=bots[(n+tick)%bots.length];
    b.path=[];
    if(b.battery<=18 && b.job==="collect") b.job="charge";
    if(b.job==="charge" && cells[b.at]==="charger"){
      b.battery=Math.min(100,b.battery+14);
      if(b.battery===100) b.job="collect";
      continue;
    }
    const candidates=b.job==="charge"?chargers:b.job==="deliver"?doors:stops;
    if(!candidates.length || b.battery<=0) continue;
    let goal=candidates[(b.id*7+b.trips*13)%candidates.length];
    if(b.job!=="collect") goal=[...candidates].filter(i=>!taken.has(i)||i===b.at)
      .sort((x,y)=>distance(x,b.at)-distance(y,b.at))[0];
    if(goal===undefined) continue;
    if(b.at!==goal) {
      b.path=route(b.at,goal,taken);
      if(!b.path.length)continue;
      if(!blocked||b.at!==aisle)taken.delete(b.at);
      b.at=b.path.shift();
      taken.add(b.at);
      b.battery=Math.max(0,b.battery-.42);
    }
    if(b.at===goal && b.job!=="charge"){
      if(b.job==="deliver"){b.trips++;delivered++;b.job="collect";}
      else b.job="deliver";
    }
  }
  return delivered;
}
export const vehicles = {Trailer:[34,6,22000],Container:[30,5,20800],Van:[10,5,1600]};
export const freight = Array.from({length:35},(_,i)=>({
  id:i+1,w:i%6===5?2:3,h:2,z:2+i%4,kg:215+(i*137)%591
}));
// One fully supported upper pallet per floor pallet. Keep bases before
// their children in the manifest so partial loads never leave floating cargo.
export function covered(items,id){
  return items.some(q=>q.on===id);
}
export function stackOn(p,base){
  const turn=(p.w>base.w||p.h>base.h)&&p.h<=base.w&&p.w<=base.h;
  return {...p,x:base.x,y:base.y,w:turn?p.h:p.w,h:turn?p.w:p.h,on:base.id};
}
export function fits(items, p, vehicle) {
  const [x,y,limit]=vehicles[vehicle];
  if(covered(items,p.id)||items.reduce((v,r)=>v+r.kg,p.kg)>limit)return false;
  if(p.on){
    const base=items.find(q=>q.id===p.on);
    return !!base&&!base.on&&!covered(items,base.id)&&p.x===base.x&&p.y===base.y&&p.w<=base.w&&p.h<=base.h;
  }
  return p.x>=0 && p.y>=0 && p.x+p.w<=x && p.y+p.h<=y &&
    !items.some(r=>p.x<r.x+r.w && p.x+p.w>r.x && p.y<r.y+r.h && p.y+p.h>r.y);
}
export function balance(items,vehicle){
  const [length,width]=vehicles[vehicle];
  let kg=0,moment=0,y=0,area=0;
  for(const p of items){
    kg+=p.kg;moment+=p.kg*(p.x+p.w/2);y+=p.kg*(p.y+p.h/2);
    if(!p.on)area+=p.w*p.h;
  }
  const rear=Math.round(moment/length);
  return {kg,front:kg-rear,rear,x:kg?moment/kg:0,y:kg?y/kg:0,fill:Math.round(100*area/(length*width))};
}
export function pack(vehicle,count,strategy){
  const [w,h]=vehicles[vehicle],items=[];
  const jobs=freight.slice(0,count);
  if(strategy==="Balanced")jobs.sort((a,b)=>b.kg-a.kg);
  for(const job of jobs){
    let best,score=Infinity;
    for(const [a,b] of [[job.w,job.h],[job.h,job.w]]){
      for(let x=0;x<=w-a;x++)for(let y=0;y<=h-b;y++){
        const p={...job,x,y,w:a,h:b};
        const d=strategy==="Balanced"?Math.abs(x+a/2-w/2)*10+Math.abs(y+b/2-h/2):x*10+y;
        if(d<score && fits(items,p,vehicle)){best=p;score=d;}
      }
    }
    if(best)items.push(best);
  }
  return items;
}
// Least squares on the last twelve samples. A non-rising series has no finite deadline.
export function forecast(data,limit=9){
  const a=data.slice(-12),n=a.length,mid=(n-1)/2;
  const slope=a.reduce((s,v,i)=>s+(i-mid)*v,0)/a.reduce((s,_,i)=>s+(i-mid)**2,0);
  return a.at(-1)>=limit?0:slope>.005?Math.ceil((limit-a.at(-1))/slope):null;
}
export function defects(reference,sample,w,h) {
  const cells=[];
  for(let y=0;y<h;y+=10)for(let x=0;x<w;x+=10){
    let bad=0;
    for(let j=y;j<Math.min(h,y+10);j++)for(let i=x;i<Math.min(w,x+10);i++){
      const n=(j*w+i)*4;
      if(Math.abs(reference[n]-sample[n])+Math.abs(reference[n+1]-sample[n+1])+Math.abs(reference[n+2]-sample[n+2])>200)bad++;
    }
    if(bad>=8)cells.push([x,y]);
  }
  return cells;
}

// Separated cardboard parcels on a light mat, with red inspection stickers.
export function parcels({width:w,height:h,data}){
  const mask=new Uint8Array(w*h),queue=new Int32Array(w*h),found=[];
  for(let i=0;i<mask.length;i++){
    const r=data[i*4],g=data[i*4+1],b=data[i*4+2];
    if(r>115&&g<r*.49&&b<r*.51)mask[i]=2;
    else if(r>75&&r>g*1.12&&g>b*1.18&&g>r*.49)mask[i]=1;
  }
  for(let i=0;i<mask.length;i++){
    if(!mask[i])continue;
    let left=w,right=0,top=h,bottom=0,red=0,n=0;
    function add(k){
      if(mask[k]){if(mask[k]===2)red++;mask[k]=0;queue[n++]=k;}
    }
    add(i);
    for(let j=0;j<n;j++){
      const k=queue[j],x=k%w,y=Math.floor(k/w);
      left=Math.min(x,left);right=Math.max(x,right);top=Math.min(y,top);bottom=Math.max(y,bottom);
      if(x)add(k-1);if(x<w-1)add(k+1);add(k-w);add(k+w);
    }
    const width=right-left+1,height=bottom-top+1;
    if(n>w*h*.004&&n>width*height*.42&&red<n*.5)
      found.push({left,top,width,height,damaged:red>n*.015});
  }
  return found;
}
