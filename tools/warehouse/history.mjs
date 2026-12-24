// A compact snapshot on each order event. Never keep a reference to a mutable
// cargo manifest or use the current shift's layout to reconstruct an old one.
const cells=["","rack","charger","door"];
const fields="pending picked loaded demand order_cost downtime broken repair hold inspected closed detour blocked tracked reviewed packed".split(" ");
export function snapshotOrder(s){
  const p=s.plant;
  if(!p.configured||!p.sales)return;
  return {
    ...Object.fromEntries(fields.map(k=>[k,p[k]])),
    layout:s.layout.map(c=>cells.indexOf(c)).join(""),
    cargo:s.cargo.map(({id,x,y,w,h,z,on})=>[id,x,y,w,h,z,on]),
    vehicle:s.vehicle,color:s.product.color
  };
}

export function timeline(s,order){
  const frames=[];
  let last;
  for(const event of s.log.slice().reverse()){
    if(event.order!==order.sales||!event.frame)continue;
    const {hour,stock,frame:f,action}=event;
    const key=JSON.stringify([hour,stock,f]);
    if(last===key)continue;
    last=key;
    const {layout,cargo,vehicle,color,...values}=f;
    const plant={...values,configured:true,stock,step:hour,shipped:order.ordered-f.demand};
    const scene={plant,layout:[...layout].map(i=>cells[i]),vehicle,product:{color},
      cargo:cargo.map(([id,x,y,w,h,z,on])=>({id,x,y,w,h,z,on}))};
    const prev=frames.at(-1)?.scene;
    const [title,detail,station]=describe(order,scene,prev,action);
    frames.push({scene,title,detail,station,costDelta:prev?plant.order_cost-prev.plant.order_cost:0,
      stockDelta:prev?plant.stock-prev.plant.stock:0});
  }
  return frames;
}

function describe(o,s,previous,action){
  const p=s.plant,b=previous?.plant;
  if(!b){
    const start=action==="CONFIGURE"||action==="CHALLENGE";
    const flags=[p.broken&&"line stopped",p.hold&&"lot on hold",p.closed&&!p.detour&&"port closed"].filter(Boolean);
    return [start?"Sales order released":"First saved state",o.ordered+" × "+o.sku+" · "+o.motor+" kW"+(flags.length?" · "+flags.join(", "):""),"Sales"];
  }
  if(action==="RESUME")return ["Order resumed","The shared shift continued while this order was inactive.","Sales"];
  if(p.shipped>b.shipped)return ["Goods issued",(p.shipped-b.shipped)+" units via "+(p.detour?"Rotterdam":"Hamburg")+" · Delivery "+o.delivery,"Dispatch"];
  if(p.shipped<b.shipped||p.step<b.step)return ["Earlier state restored","The simulation returned to a previous checkpoint.","History"];
  if(p.reviewed&&!b.reviewed)return ["Costs reviewed","Warehouse costs for W100-"+o.sequence+" total € "+p.order_cost+".","Controlling"];
  if(p.tracked&&!b.tracked)return ["Shipment tracked","Delivery "+o.delivery+" · "+p.shipped+" units shipped.","Tracking"];
  if(p.hold&&!b.hold)return ["Quality hold","Lot "+o.lot+" blocked picking and dispatch.","Quality"];
  if(p.inspected&&!b.inspected)return ["Lot released","Lot "+o.lot+" cleared for picking.","Quality"];
  if(p.detour&&!b.detour)return ["Freight rerouted","Rotterdam replaced Hamburg · € 13 per unit.","Tracking"];
  if(p.closed!==b.closed)return [p.closed?"Port closed":"Port reopened",p.closed?"Hamburg unavailable.":"Hamburg available · € 8 per unit.","Tracking"];
  if(!p.broken&&b.broken)return ["Line restarted","Maintenance completed. Production can resume.","Maintenance"];
  if(p.repair>b.repair)return ["Repair scheduled","The line will be down for "+p.repair+" shift hours.","Maintenance"];
  if(p.broken&&!b.broken)return ["Machine stopped","The production line needs maintenance.","Maintenance"];
  if(p.downtime>b.downtime)return ["Line stopped",p.repair?p.repair+" h of maintenance remaining.":"Production is waiting for service.","Maintenance"];
  if(p.pending!==b.pending)return [p.pending<b.pending?"Production confirmed":"Confirmation reversed",
    "Order "+o.production+" · "+(o.ordered-p.pending)+" of "+o.ordered+" produced.","Production"];
  if(p.loaded!==b.loaded)return [p.loaded>b.loaded?"Truck loaded":"Load adjusted",p.loaded+" units staged for delivery "+o.delivery+".","Dispatch"];
  if(p.picked!==b.picked)return [p.picked+" of "+o.ordered+" picked",p.picked+" units picked · "+p.stock+" available in W100.","Picking"];
  if(p.blocked!==b.blocked)return [p.blocked?"A12 blocked":"A12 reopened","Robot routes changed in the warehouse.","Picking"];
  if(action==="LAYOUT")return ["Layout saved","The new storage layout is now in use.","Warehouse"];
  return [action||"Shift updated","Stock in W100 · "+p.stock+" units.","Warehouse"];
}
