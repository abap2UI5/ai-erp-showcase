import test from "node:test";
import assert from "node:assert/strict";
import {advance,aisle,balance,defects,fits,floor,forecast,pack,robots,route,vehicles} from "./engine.mjs";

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
