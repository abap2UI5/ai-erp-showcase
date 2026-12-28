import {snapshotOrder} from "./history.mjs";
import {recordChallenge} from "./missions.mjs";
import {business} from "./business.mjs";
let documents;
import {floor} from "./engine.mjs";

const key = "showcase.w100.4";
const lockKey = key + ".write";
export const operator = crypto.getRandomValues(new Uint32Array(1))[0].toString(16).toUpperCase();
export const esc = text => String(text).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
export const stationUrl = code => {
  const url = new URL(location.pathname,location.origin);
  url.searchParams.set("app_start","ZCERP_CL_99_LAB");
  url.searchParams.set("scene",code);
  return url.href;
};
function fresh(plant) {
  return {plant,orders:[],revision:0,log:[],layout:floor(),vehicle:"Trailer",cargo:[],lock:null,
    product:{motor:5,color:"#0070f2",steel:false},shipment:null,queued:[],charts:[{dimension:"action",measure:"units"}],journal:[],register:[],
    sensor:[2.1,2.4,2.3,2.6,2.7,2.8],speed:.35,completed:0};
}
let memory, lab, last, channel, pending=Promise.resolve();
const readPlant=()=>Object.fromEntries(Object.entries(lab.plant.get()).map(([k,v])=>[k,v.get()===" "?"":v.get()]));
function applyPlant(p) {
  const switched=lab.plant.get().sequence.get()!==p.sequence;
  for(const [k,v] of Object.entries(lab.plant.get())) if(Object.hasOwn(p,k) && typeof v.get()===typeof p[k]) v.set(p[k]);
  if(switched){lab.history.clear();lab.history.appendInitial().set(lab.plant);lab.cursor.set(1);}
  last=JSON.stringify(readPlant());
}
// The stations are ABAP. The staged cargo, its vehicle, the last truck that
// left, the configured pump, the floor layout, the vibration sensor, the
// journal of postings, the orders of the shift, the charts, the offline queue
// and the order lock are class data of the lab. The store keeps them across
// reloads and tabs, in the shape the order replay reads.
let desk;
const kinds={R:"rack",D:"door",C:"charger",".":""};
const letters={rack:"R",door:"D",charger:"C"};
const pallet=row=>{
  const v=row.get(),id=k=>Number(k.slice(1));
  return {id:id(v.key.get()),x:v.x.get(),y:v.y.get(),w:v.width.get(),h:v.depth.get(),z:Number(v.height.get()),kg:Number(v.weight.get()),on:v.on.get()?id(v.on.get()):null};
};
function fill(table,items){
  table.clear();
  for(const p of items||[]){
    if(!p)continue;
    const v=table.appendInitial().get();
    v.key.set("P"+p.id);v.x.set(p.x);v.y.set(p.y);v.width.set(p.w);v.depth.set(p.h);v.height.set(p.z);v.weight.set(p.kg);
    v.on.set(p.on?"P"+p.on:"");v.loaded.set("X");v.title.set("P"+p.id);v.text.set(p.kg+" kg");
  }
}
const flat=row=>Object.fromEntries(Object.entries(row.get()).map(([k,v])=>[k,v.get()===" "?"":v.get()]));
const rows=table=>table.array().map(flat);
function put(table,list){
  table.clear();
  for(const item of list||[]){
    const row=table.appendInitial().get();
    for(const [k,v] of Object.entries(row))if(Object.hasOwn(item,k)&&typeof v.get()===typeof item[k])v.set(item[k]);
  }
}
// An ABAP UTC time stamp (yyyymmddhhmmss) and the milliseconds the browser counts in.
const millis=stamp=>{
  const t=String(Math.floor(stamp)).padStart(14,"0");
  return stamp?Date.UTC(+t.slice(0,4),t.slice(4,6)-1,+t.slice(6,8),+t.slice(8,10),+t.slice(10,12),+t.slice(12,14)):0;
};
const stamp=ms=>Number(new Date(ms).toISOString().replace(/\D/g,"").slice(0,14));
function readDesk(){
  const sent=lab.shipment.get(),pump=lab.product.get();
  return {vehicle:lab.vehicle.get()||"Trailer",cargo:lab.cargo.array().map(pallet),
    product:{motor:pump.motor.get()||5,color:pump.color.get()||"#0070f2",steel:pump.steel.get()==="X"},
    journal:rows(lab.journal),register:rows(lab.register),queued:rows(lab.queue),charts:rows(lab.charts),
    lock:lab.lock_by.get()?{by:lab.lock_by.get(),until:millis(lab.lock_until.get())}:null,
    layout:[...lab.layout.get()].map(c=>kinds[c]||""),sensor:lab.sensor.array().map(v=>Number(v.get())),speed:Number(lab.drift.get()),
    shipment:sent.vehicle.get()?{items:sent.cargo.array().map(pallet),vehicle:sent.vehicle.get(),via:sent.via.get(),hour:sent.hour.get()}:null};
}
function applyDesk(s){
  const sent=lab.shipment.get(),pump=lab.product.get();
  pump.motor.set(s.product.motor);pump.color.set(s.product.color);pump.steel.set(s.product.steel?"X":" ");
  lab.layout.set(s.layout.map(v=>letters[v]||".").join(""));lab.drift.set(s.speed);
  lab.sensor.clear();for(const v of s.sensor)lab.sensor.appendInitial().set(v);
  lab.vehicle.set(s.vehicle);fill(lab.cargo,s.cargo);
  put(lab.journal,s.journal);put(lab.register,s.register);put(lab.queue,s.queued);
  put(lab.charts,(s.charts||[]).map(c=>Array.isArray(c)?{dimension:c[0]==="order"?"sales":c[0],measure:c[1]}:c));
  const held=owner(s)?s.lock:null;
  lab.lock_by.set(held?.by||"");lab.lock_until.set(held?stamp(held.until):0);
  lab.operator.set(operator);
  sent.vehicle.set(s.shipment?.vehicle||"");sent.via.set(s.shipment?.via||"");sent.hour.set(s.shipment?.hour||0);fill(sent.cargo,s.shipment?.items);
  desk=JSON.stringify(readDesk());
}
// Inventory, the clock, equipment and the cost ledger belong to the warehouse.
const individual="sequence buyer po_ref lead_days order_cost net_value sales production delivery lot last_doc configured demand ordered pending motor hold inspected tracked reviewed picked loaded packed sku".split(" ");
const attachments=["product","cargo","vehicle","shipment","queued","lock","completed"];
function remember(s){
  const p=s.plant;
  if(!p.configured)return;
  const entry={};
  for(const name of individual)entry[name]=p[name];
  for(const name of attachments)entry[name]=structuredClone(s[name]);
  const index=s.orders.findIndex(o=>o.sequence===p.sequence);
  if(index<0)s.orders.unshift(entry);
  else s.orders[index]=entry;
}
function resetLoad(s){
  const defaults=fresh(s.plant);
  for(const name of attachments)s[name]=defaults[name];
}
export function resume(sequence){
  return modify("RESUME",async s=>{
    const order=s.orders.find(o=>o.sequence===sequence);
    if(!order)return "Order no longer available.";
    for(const name of individual)s.plant[name]=order[name]??"";
    for(const name of attachments)s[name]=structuredClone(order[name]);
    s.plant.activity="RESUME";
    applyPlant(s.plant);
    await documents.prepare(s);
  });
}
function upgrade(s){
  if(!s||s.orders)return s;
  s.orders=[];
  const p=s.plant;
  if(p.configured){
    Object.assign(p,{sequence:17,highwater:17,buyer:"0000300010",po_ref:"W100-17",lead_days:0,
      sales:"10004717",production:"1000117",delivery:"80012117",lot:"040000000117",
      net_value:p.ordered*(120*s.product.motor+(s.product.steel?596:346)),order_cost:p.billed_cost});
    remember(s);
  }
  return s;
}
export function state(){
  try {return upgrade(JSON.parse(localStorage.getItem(key)) || memory);}catch{return memory;}
}
function publish(s, action, previous, units){
  remember(s);
  recordChallenge(s,previous);
  if(action){
    const p=s.plant;
    s.log.unshift({action,frame:snapshotOrder(s),order:p.sales||"—",operator,hour:p.step,at:Date.now(),stock:p.stock,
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
  const expected=memory.plant.sequence;
  return locked(async()=>{
    const s=structuredClone(state()),before={...s.plant};
    if(before.sequence!==expected)return "Active order changed. Review it before retrying.";
    applyPlant(s.plant);
    await documents.prepare(s);
    const message=await edit(s);
    if(message)return message;
    await documents.flush(s);
    publish(s,action,before);
    return "";
  });
}
export function owner(s){
  return s.lock && s.lock.until>Date.now()?s.lock.by:null;
}
export async function execute(s,command,amount=0,order={}){
  const p=s.plant;
  if(["PICK","DISPATCH","LOAD"].includes(command)){
    if(owner(s)&&owner(s)!==operator)return "Another operator owns this order. Ask them to release it.";
    if(p.hold)return "Lot on hold. Inspect and release the part in Quality.";
    if(command==="PICK"&&p.configured&&p.demand<=p.loaded+p.picked)return "Order covered. Dispatch the truck or release another order.";
    if(command==="PICK"&&p.stock<(p.configured?Math.min(2,p.demand-p.picked-p.loaded):2))return "Insufficient stock. Run production first.";
    if(command==="LOAD"&&amount>p.stock+p.picked+p.loaded)return "Not enough available stock for this load.";
    if(command==="DISPATCH"&&(!p.loaded||p.closed&&!p.detour))return "Load a truck and choose an open port first.";
  }
  if(command==="CONFIGURE"){resetLoad(s);s.product=order.product;}
  if(command==="LOAD"&&p.configured&&amount>p.demand)return "This load exceeds the remaining order. Reduce the pallet count.";
  if(command==="SERVICE"&&p.repair)return "Maintenance already scheduled.";
  applyPlant(p);
  await lab.record({sold_to:new abap.types.String().set(order.buyer||"0000300010"),
    reference:new abap.types.String().set(order.reference||""),lead_days:new abap.types.Integer().set(order.days||0),
    command:new abap.types.String().set(command),amount:new abap.types.Integer().set(amount),motor:new abap.types.Integer().set(s.product.motor),steel:new abap.types.Character(1).set(s.product.steel?"X":" ")});
  s.plant=readPlant();
  last=JSON.stringify(s.plant);
  return "";
}
export const post=(command,amount,update)=>modify(command,async s=>{
  const msg=await execute(s,command,amount);
  if(!msg)update?.(s);
  return msg;
});
async function changed(){
  const p=readPlant(),staged=JSON.stringify(readDesk());
  if(!documents.pending()&&JSON.stringify(p)===last&&staged===desk)return;
  last=JSON.stringify(p);
  {
    let s=structuredClone(state());
    const before=s.plant;
    if(p.sequence!==before.sequence)resetLoad(s);
    if(p.activity==="SD ISSUE"&&p.shipped>before.shipped){
      s.shipment={items:s.cargo.length?s.cargo:Array(p.shipped-before.shipped).fill(null),vehicle:"SD "+p.delivery,via:p.detour?"Rotterdam":"Hamburg",hour:p.step};
    }
    if(p.generation!==before.generation)s=fresh(p);
    // A timeline rewind can restore staged units from before dispatch.
    if(p.loaded!==s.cargo.length){
      const manifest=s.shipment?.items.filter(Boolean)||[];
      s.cargo=(p.loaded>s.cargo.length?manifest:s.cargo).slice(0,p.loaded);
    }
    if(p.shipped<before.shipped||s.shipment?.hour>p.step)s.shipment=null;
    s.plant=p;
    // A load staged or dispatched in ABAP replaces what the store derived.
    if(staged!==desk){Object.assign(s,JSON.parse(staged));desk=staged;}
    const areas=await documents.flush(s);
    const label=document.querySelector(".erpWorkHead .erpTitle")?.innerText;
    const event=areas&&before.activity===p.activity&&p.step===before.step?(label||areas)+" · "+areas:p.activity;
    publish(s,event,before);
  }
}
export function connect(){
  lab=abap.Classes.ZCERP_CL_99_LAB;
  const fromDisk=state();
  memory=fromDisk || fresh({...readPlant(),generation:1,stock:120,demand:12,sku:"P-100",activity:"Shift start"});
  // A new tab has no ABAP event history yet. Its first visit seeds the history.
  applyPlant(memory.plant);
  applyDesk(memory);
  documents=business(key);
  function sync(){
    const s=state();
    if(s){memory=s;applyPlant(s.plant);window.dispatchEvent(new Event("warehouse-change"));}
  }
  if("BroadcastChannel" in window){
    channel=new BroadcastChannel(key);
    channel.onmessage=()=>locked(sync);
  }else window.addEventListener("storage",e=>{if(e.key===key)locked(sync);});
  const send=window.fetch;
  window.fetch=function(input,opts){
    if((opts?.method||input?.method)?.toUpperCase()!=="POST")return send.call(this,input,opts);
    return locked(async()=>{
      const s=state();
      applyPlant(s.plant);
      applyDesk(s);
      await documents.prepare(s);
      const response=await send.call(this,input,opts);
      await changed();
      return response;
    });
  };
}
