import {floor} from "./engine.mjs";

const key = "showcase.w100.3";
const lockKey = key + ".write";
export const operator = crypto.getRandomValues(new Uint32Array(1))[0].toString(16);
export const esc = text => String(text).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
export const stationUrl = code => {
  const url = new URL(location.pathname,location.origin);
  url.searchParams.set("app_start","ZCERP_CL_99_LAB");
  url.searchParams.set("scene",code);
  return url.href;
};
function fresh(plant) {
  return {plant,revision:0,log:[],layout:floor(),vehicle:"Trailer",cargo:[],lock:null,
    product:{motor:5,color:"#0070f2",steel:false},shipment:null,queued:[],charts:[["action","units"]],
    sensor:[2.1,2.4,2.3,2.6,2.7,2.8],speed:.35,completed:0};
}
let memory, lab, last, channel, pending=Promise.resolve();
const readPlant=()=>Object.fromEntries(Object.entries(lab.plant.get()).map(([k,v])=>[k,v.get()===" "?"":v.get()]));
function applyPlant(p) {
  for(const [k,v] of Object.entries(lab.plant.get())) if(Object.hasOwn(p,k) && typeof v.get()===typeof p[k]) v.set(p[k]);
  last=JSON.stringify(readPlant());
}
export function state(){
  try {return JSON.parse(localStorage.getItem(key)) || memory;}catch{return memory;}
}
function publish(s, action, previous, units){
  if(action){
    const p=s.plant;
    s.log.unshift({action,operator,hour:p.step,at:Date.now(),stock:p.stock,
      units:units??Math.abs(p.stock-previous.stock)+Math.max(0,p.shipped-previous.shipped),
      cost:p.cost-previous.cost,port:p.detour?"Rotterdam":"Hamburg",shipped:p.shipped-previous.shipped});
    s.log.length=Math.min(300,s.log.length);
  }
  s.revision++;
  memory=s;
  try {localStorage.setItem(key,JSON.stringify(s));}catch{console.warn("Warehouse changes are in memory only");}
  applyPlant(s.plant);
  channel?.postMessage(s.revision);
  window.dispatchEvent(new Event("warehouse-change"));
}
export function locked(fn){
  const run=()=>navigator.locks?navigator.locks.request(lockKey,fn):fn();
  pending=pending.then(run,run);
  return pending;
}
export function modify(action,edit){
  return locked(async()=>{
    const s=structuredClone(state()),before={...s.plant};
    const message=await edit(s);
    if(message)return message;
    publish(s,action,before);
    return "";
  });
}
export function owner(s){
  return s.lock && s.lock.until>Date.now()?s.lock.by:null;
}
export async function execute(s,command,amount=0){
  const p=s.plant;
  if(["PICK","DISPATCH","LOAD"].includes(command)){
    if(owner(s)&&owner(s)!==operator)return "Another operator owns this order. Ask them to release it.";
    if(p.hold)return "Lot on hold. Inspect and release the part in Quality.";
    if(command==="PICK"&&p.stock<2)return "Insufficient stock. Run production first.";
    if(command==="LOAD"&&amount>p.stock+p.picked+p.loaded)return "Not enough available stock for this load.";
    if(command==="DISPATCH"&&(!p.loaded||p.closed&&!p.detour))return "Load a truck and choose an open port first.";
  }
  if(command==="SERVICE"&&p.repair)return "Maintenance already scheduled.";
  applyPlant(p);
  await lab.record({command:new abap.types.String().set(command),amount:new abap.types.Integer().set(amount),motor:new abap.types.Integer().set(s.product.motor)});
  s.plant=readPlant();
  last=JSON.stringify(s.plant);
  return "";
}
export const post=(command,amount,update)=>modify(command,async s=>{
  const msg=await execute(s,command,amount);
  if(!msg)update?.(s);
  return msg;
});
function changed(){
  const p=readPlant();
  if(!p.generation || JSON.stringify(p)===last)return;
  last=JSON.stringify(p);
  return locked(()=>{
    let s=state();
    const before=s.plant;
    if(p.generation!==before.generation)s=fresh(p);
    // A timeline rewind can restore staged units from before dispatch.
    if(p.loaded!==s.cargo.length){
      const manifest=s.shipment?.items||[];
      s.cargo=(p.loaded>s.cargo.length?manifest:s.cargo).slice(0,p.loaded);
    }
    if(p.shipped<before.shipped||s.shipment?.hour>p.step)s.shipment=null;
    s.plant=p;
    publish(s,p.activity,before);
  });
}
export function connect(){
  lab=abap.Classes.ZCERP_CL_99_LAB;
  const fromDisk=state();
  memory=fromDisk || fresh({...readPlant(),generation:1,stock:48,demand:12,sku:"P-17",activity:"Shift start"});
  // A new tab has no ABAP event history yet. Its first visit seeds the history.
  if(fromDisk) applyPlant(memory.plant);
  else last=JSON.stringify(readPlant());
  function sync(){
    const s=state();
    if(s){memory=s;applyPlant(s.plant);window.dispatchEvent(new Event("warehouse-change"));}
  }
  if("BroadcastChannel" in window){
    channel=new BroadcastChannel(key);
    channel.onmessage=sync;
  }else window.addEventListener("storage",e=>{if(e.key===key)sync();});
  const send=window.fetch;
  window.fetch=function(input,opts){
    if((opts?.method||input?.method)?.toUpperCase()!=="POST")return send.call(this,input,opts);
    return send.call(this,input,opts).then(async response=>{
      await changed();
      return response;
    });
  };
}
