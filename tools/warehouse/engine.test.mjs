import {snapshotOrder,timeline} from "./history.mjs";
import {challengeState,recordChallenge} from "./missions.mjs";
import {records} from "./records.mjs";
import {truck} from "./truck.mjs";
import {progress} from "./journey.mjs";
import test from "node:test";
import assert from "node:assert/strict";
import {advance,aisle,balance,defects,fits,stackOn,freight,floor,forecast,pack,robots,route,vehicles} from "./engine.mjs";

test("the fleet avoids blocked aisles, occupied cells and racks",()=>{
  const cells=floor(),fleet=robots(cells);
  assert.equal(fleet.length,20);
  assert.equal(route(aisle-1,aisle+1,new Set([aisle])).length,4);
  let trips=0,charged=false;
  for(let t=0;t<150;t++){
    const before=fleet.map(b=>b.battery);
    trips+=advance(fleet,cells,true,t);
    assert.equal(new Set(fleet.map(b=>b.at)).size,20);
    assert.ok(fleet.every(b=>b.at!==aisle&&cells[b.at]!=="rack"));
    charged ||= fleet.some((b,i)=>b.battery>before[i]);
  }
  assert.ok(trips>0&&charged);
});
test("all vehicle plans respect boundaries, payload and non-overlap",()=>{
  for(const name of Object.keys(vehicles))for(const strategy of ["Balanced","Front to back"]){
    const deck=pack(name,35,strategy);
    assert.ok(deck.length);
    for(const p of deck)assert.ok(fits(deck.filter(q=>q!==p),p,name));
    assert.ok(!fits(deck,deck[0],name));
    const {front,rear,kg,fill}=balance(deck,name);
    assert.equal(front+rear,kg);
    assert.ok(kg<=vehicles[name][2]&&fill<=100);
  }
});
test("forecast handles steady vibration and threshold crossing",()=>{
  assert.equal(forecast([1,2,3]),6);
  assert.equal(forecast([4,3,3]),null);
  assert.equal(forecast([6,9]),0);
});
test("inspection marks the changed block only",()=>{
  const ref=new Uint8ClampedArray(800),test=ref.slice();
  assert.deepEqual(defects(ref,test,20,10),[]);
  test.fill(255,40,80);
  assert.deepEqual(defects(ref,test,20,10),[[10,0]]);
});

test("the order journey follows postings and holds independently of the open view",()=>{
  const p={ordered:5, demand:5, picked:0, loaded:0, pending:5};
  const step=change=>progress(Object.assign(p,change)).next;
  assert.equal(step({}),0);
  assert.equal(step({configured:"X"}),1);
  assert.equal(step({pending:0}),2);
  assert.equal(step({inspected:"X"}),3);
  assert.equal(step({picked:5}),4);
  assert.equal(step({hold:"X"}),2);
  assert.equal(step({hold:"",closed:"X"}),5);
  assert.equal(step({detour:"X"}),4);
  assert.equal(step({demand:3,picked:3}),4);
  assert.equal(step({demand:0,picked:0}),5);
  assert.equal(step({tracked:"X"}),6);
  assert.equal(step({reviewed:"X"}),-1);
});

test("3D picking follows visible pallets and inverts the floor at every yaw",()=>{
  const canvas={getContext:()=>({createImageData:(w,h)=>({data:new Uint8ClampedArray(w*h*4)}),putImageData(){}})};
  for(const vehicle of Object.keys(vehicles)){
    const p={id:35,x:5,y:2,w:3,h:2,z:5};
    for(const angle of [-.56,0,1.57,3.8]){
      const view=truck(canvas,{vehicle,cargo:[p]},angle);
      const [x,y]=view.deck(...view.project([6.5,3,0]));
      assert.ok(Math.abs(x-6.5)<1e-8&&Math.abs(y-3)<1e-8);
      const top=view.project([6.5,3,5.375]);
      assert.equal(view.hit(...top),35);
      assert.equal(truck(canvas,{vehicle,cargo:[]},angle).hit(...top),0);
    }
  }
});

test("a stack uses one footprint, supports two loads and protects the base",()=>{
  const base={...freight[0],x:2,y:1},top=stackOn(freight[1],base);
  const items=[base,top],vehicle="Trailer";
  assert.ok(fits([base],top,vehicle));
  assert.equal(balance(items,vehicle).fill,balance([base],vehicle).fill);
  assert.equal(balance(items,vehicle).kg,base.kg+top.kg);
  assert.ok(!fits([top],{...base,x:10},vehicle));
  assert.ok(!fits(items,stackOn(freight[2],base),vehicle));
  assert.ok(!fits(items,stackOn(freight[2],top),vehicle));
  assert.ok(!fits([],top,vehicle));
  assert.ok(!fits([base],{...top,w:4},vehicle));
  assert.ok(!fits([base],{...top,kg:1500},"Van"));
  assert.ok(fits([base],{...top,on:null,x:10},vehicle));
});

import {quote} from "./quote.mjs";
test("the startup draft and sales order use the same pricing and limits",()=>{
  assert.equal(quote(5,false,7).total,6622);
  assert.equal(quote(11,false,1).valid,false);
  assert.equal(quote(11,true,1).valid,true);
  for(const qty of [0,1.5,1000])assert.equal(quote(5,true,qty).valid,false);
});


test("document flow uses order quantities for a partial delivery, not shift totals",()=>{
  const order={sales:"10004717",production:"1000117",lot:"040000000117",delivery:"80012117",
    sequence:17,ordered:12,pending:0,shipped:95,demand:8,loaded:3,picked:1,hold:"X",inspected:"",
    shipment:{via:"Hamburg",vehicle:"Van"},order_cost:48,cost:1200,net_value:1000};
  const [sales,production,lot,delivery,issue,costs]=records(order);
  assert.equal(sales.id,production.fields["Sales order"]);
  assert.equal(production.id,lot.fields["Production order"]);
  assert.equal(lot.id,"040000000117");
  assert.equal(lot.status,"On hold");
  assert.equal(lot.fields.Delivery,delivery.id);
  assert.equal(delivery.fields["Still to pick"],4);
  assert.equal(delivery.fields.Shipped,"4 of 12");
  assert.equal(issue.status,"Partial");
  assert.equal(issue.fields["Last route"],"Hamburg");
  assert.equal(costs.id,"W100-17");
  assert.equal(costs.fields["Recorded costs"],"€ 48");
  const completed=records({...order,hold:"",inspected:"X",demand:0,picked:0,loaded:0,reviewed:"X"});
  assert.ok(completed.every(r=>r.done));
});


test("a rush order needs the correct route, the quality release and an on-time goods issue",()=>{
  for(const [step,detour,inspected,won] of [[4,"X","X",true],[5,"X","X",false],[3,"","X",false],[4,"X","",false]]){
    const run={id:"rush",start:0};
    const plant={configured:"X",sales:"17",ordered:12,pending:0,demand:0,picked:0,loaded:0,order_cost:336,step,inspected,detour};
    const s={plant,challenges:{"17":run},orders:[plant]};
    recordChallenge(s,{...plant,demand:12});
    assert.equal(run.won,won);
    plant.step+=20;
    recordChallenge(s,plant);
    assert.equal(challengeState(s).hours,step);
    assert.equal(challengeState(s).complete,won);
  }
});

test("shift time expires an inactive rush order and does not award it another order's shipment",()=>{
  const run={id:"rush",start:2};
  const s={plant:{sales:"18",step:7,configured:"X",demand:0},orders:[{sales:"17",order_cost:180}],challenges:{"17":run}};
  recordChallenge(s,{sales:"18",demand:12});
  assert.equal(run.won,false);
  assert.equal(run.cost,180);
  assert.equal(challengeState(s),null);
});

test("a staged load alone does not count as a quality rescue",()=>{
  const plant={sales:"17",configured:"X",ordered:6,demand:6,step:1,pending:0,picked:0,loaded:6,inspected:"X"};
  const s={plant,challenges:{"17":{id:"quality",start:0}}};
  assert.equal(challengeState(s).complete,false);
  plant.picked=6;plant.loaded=0;
  plant.hold="X";
  assert.equal(challengeState(s).complete,false);
  plant.hold="";
  recordChallenge(s,plant);
  assert.equal(s.challenges["17"].won,true);
});

test("order replay isolates shared shift counters and preserves historical stacks and slots",()=>{
  const order={sales:"17",ordered:12,motor:5,sku:"P-100",delivery:"80012117"};
  const plant={configured:"X",sales:"17",shipped:80,demand:12,loaded:2,order_cost:0,picked:0,pending:0};
  const s={plant,vehicle:"Trailer",product:{color:"#0070f2"},layout:floor(),log:[],
    cargo:[{id:1,x:0,y:0,w:3,h:2,z:3},{id:2,x:0,y:0,w:3,h:2,z:2,on:1}]};
  const frame=snapshotOrder(s);
  s.log.push({frame,order:"17",action:"LOAD",hour:5,stock:118},
    {order:"18",frame,action:"CONFIGURE",hour:2,stock:100},
    {order:"17",action:"CONFIGURE",hour:1,stock:100});
  s.cargo[1].on=null;
  s.cargo.length=0;
  s.layout[0]="rack";
  Object.assign(plant,{demand:10,shipped:82,loaded:0,order_cost:26,detour:"X"});
  s.log.unshift({frame:snapshotOrder(s),order:"17",action:"DISPATCH",hour:5,stock:118});
  const data=JSON.parse(JSON.stringify(s)),before=structuredClone(data);
  const frames=timeline(data,order);
  assert.equal(frames.length,2);
  assert.equal(frames[0].scene.cargo[1].on,1);
  assert.equal(frames[0].scene.layout[0],"");
  assert.equal(frames[1].scene.layout[0],"rack");
  assert.equal(frames[1].scene.plant.shipped,2);
  assert.equal(frames[1].costDelta,26);
  assert.match(frames[1].detail,/Rotterdam/);
  frames[0].scene.plant.stock=0;
  assert.deepEqual(data,before);
});

test("replay does not fabricate frames for old logs or duplicate an unchanged state",()=>{
  const o={sales:"17",ordered:6};
  const s={log:[{order:"17",action:"STEP"}]};
  assert.deepEqual(timeline(s,o),[]);
  assert.equal(snapshotOrder({plant:{configured:""}}),undefined);
  const frame=snapshotOrder({plant:{...o,configured:"X",demand:6},product:{},layout:floor(),cargo:[]});
  s.log.unshift({order:"17",frame},{order:"17",frame});
  assert.equal(timeline(s,o).length,1);
});

import {parcels} from "./engine.mjs";
import {compact,task,nextAction,forecastRoute} from "./operations.mjs";

test("cartons remain valid in trailer order at every batch size",()=>{
  for(let n=1;n<=35;n++){
    const items=compact(n),placed=[];
    assert.equal(new Set(items.map(r=>r.id)).size,n);
    for(const item of items){
      assert.ok(fits(placed,item,"Trailer"));
      if(item.on)assert.ok(placed.find(base=>base.id===item.on).kg>=item.kg);
      placed.push(item);
    }
  }
});
test("bin tasks stop on hold and account for odd final units",()=>{
  const s={plant:{configured:"X",ordered:5,demand:5,picked:0,loaded:0},layout:floor()};
  assert.deepEqual(task(s),{location:"C04",qty:2});
  s.plant.picked=4;assert.equal(task(s).qty,1);
  s.plant.hold="X";assert.equal(task(s),null);
  assert.equal(nextAction(s.plant),"HOLD");
});
test("route forecasting separates service, time and freight without posting",()=>{
  const p=Object.freeze({demand:12,pending:12,broken:"X",motor:11});
  const direct=forecastRoute(p,false,8),via=forecastRoute(p,true,8);
  assert.equal(direct.cost,276);assert.equal(via.cost,336);
  assert.equal(direct.eta-via.eta,4);
});
test("two parcels, one red sticker and a stray pixel",()=>{
  const data=new Uint8ClampedArray(100*50*4);
  for(let x=10;x<90;x++)for(let y=10;y<40;y++){
    if(x>40&&x<60)continue;
    data.set(x<20&&y<20?[220,10,20,255]:[185,128,56,255],(100*y+x)*4);
  }
  data.set([185,128,56,255],0);
  assert.deepEqual(parcels({width:100,height:50,data}).map(q=>q.damaged),[true,false]);
});
