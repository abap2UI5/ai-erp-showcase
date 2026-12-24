import {box,actions,btn,canvas,metrics,table,field,link} from "./ui.mjs";
import {state,post,execute,modify,esc} from "./store.mjs";
import {forecastRoute,nextAction,plan} from "./operations.mjs";
import {buildFactory} from "./factory-scene.mjs";
import {factoryLibrary} from "./three.mjs";

export function monitor(u,read){
  let scene;
  factoryLibrary().then(T=>{
    if(u.signal.aborted)return;
    scene=buildFactory(T,u.$("line"),null,null,u.signal);
    if(read())scene.sync(read());
  }).catch(()=>{u.$("line").hidden=true;});
  return ()=>{if(scene&&read())scene.sync(read());};
}
export function AUTO(u){
  const {$,act}=u;
  let running=false,busy=false;
  u.view(box("W100 · Autonomous line",'<div id="lineStatus"></div>'+
    actions(btn("start","Start line",true),btn("tick","One cycle"),btn("leak","Trigger leak"),btn("service","Schedule service · €180"),btn("bypass","Reroute"),link("VISION","Inspect lot"))+
    '<p id="phase"></p><p>One posting per cycle. The line accepts clean lots and dispatches staged goods automatically. Leave this station to stop.</p>'+
    '<canvas id="line" style="height:clamp(240px,36vw,470px)" aria-label="Live automated production"></canvas><div id="trace"></div>'));
  const sync=monitor(u,state);
  const stops={DONE:"Order shipped. Review tracking and costs.",HOLD:"Lot on hold. Inspect it in Quality.",SERVICE:"Machine stopped. Schedule service.",REROUTE:"Hamburg closed. Choose a detour.","OPEN A12":"A12 blocked. Clear the aisle."};
  function draw(){
    const s=state(),p=s.plant,cmd=nextAction(p);
    if(stops[cmd])running=false;
    u.actionLabel("bypass",p.blocked?"Clear A12":"Reroute");
    u.actionLabel("start",running?"Pause line":p.configured?"Start line":"Create 12-unit order");
    $("lineStatus").innerHTML=metrics([["Sales",p.sales||"—"],["Production left",p.pending],["Picked",p.picked],["Loaded",p.loaded],["To ship",p.demand],["Order cost","€"+p.order_cost]]);
    $("phase").textContent=stops[cmd]||((running?"Running":"Paused")+" · Next cycle · "+cmd+(p.repair?" · "+p.repair+" h repair left":""));
    $("trace").innerHTML=table(["Recent activity","Hour"],s.log.slice(0,5).map(r=>[r.action,r.hour]));
    sync();
  }
  async function cycle(){
    if(busy||u.signal.aborted)return;
    const cmd=nextAction(state().plant);
    if(stops[cmd]||cmd==="CONFIGURE"){running=false;draw();return;}
    busy=true;
    try{
      const err=await modify(cmd,async s=>{
        if(nextAction(s.plant)!==cmd||u.signal.aborted)return "State changed. Review the order.";
        const items=cmd==="LOAD"?plan(s.plant).items:null;
        const message=await execute(s,cmd,items?.length||0);
        if(message)return message;
        if(items){s.cargo=items;s.vehicle="Trailer";}
        if(cmd==="DISPATCH"){
          s.shipment={items:s.cargo,vehicle:s.vehicle,via:s.plant.detour?"Rotterdam":"Hamburg",hour:s.plant.step};
          s.cargo=[];
        }
      });
      if(err){running=false;u.say(err);}
    }finally{busy=false;draw();}
  }
  act.start=()=>{
    if(!state().plant.configured)return modify("CONFIGURE",s=>execute(s,"CONFIGURE",12,{reference:"AUTO-12",product:s.product}));
    running=!running;draw();
  };
  act.tick=cycle;
  act.leak=()=>post("LEAK");
  act.service=()=>state().plant.broken?post("SERVICE"):"The line is healthy.";
  act.bypass=()=>post(state().plant.blocked?"OPEN A12":"REROUTE");
  u.changed=draw;draw();
  u.every(()=>{if(running)cycle().catch(()=>{running=false;draw();u.say("Posting stopped. Check the order.");});},1500);
}
export function WHATIF(u){
  const {$,act}=u;
  u.view(box("Delivery scenarios · "+esc(u.s.plant.delivery),field("Extra delay at Hamburg (hours)",'<input id="delay" type="range" min="0" max="48" value="8">')+
    '<div id="options"></div><p>Includes remaining production, repairs, one hour per trailer and 4 or 8 hours in transit. Freight costs €8 or €13 per unit. Quality holds and picking delays have no fixed duration. Applying a route changes the shared port status.</p>'+
    actions(btn("direct","Reopen Hamburg"),btn("detour","Reroute via Rotterdam"),link("TRUCK","Load truck"))));
  u.changed=()=>{
    const p=state().plant,d=+$("delay").value;
    const a=forecastRoute(p,false,d),b=forecastRoute(p,true,d);
    $("options").innerHTML=metrics([["Open units",p.demand],["Hamburg delay",d+" h"],["Current route",p.detour?b.port:p.closed?"Closed":a.port],["Quality",p.hold?"On hold":p.inspected?"Released":"Pending"]])+
      table(["Route","Loads","Projected arrival","Additional cost"],[a,b].map(r=>[r.port,r.trips,"+"+r.eta+" h","€"+r.cost]))+
      "<p>"+(p.demand?(a.eta>b.eta?"Rotterdam saves "+(a.eta-b.eta)+" h for €"+(b.cost-a.cost)+" more.":"Hamburg saves €"+(b.cost-a.cost)+" with no extra travel time."):"All goods shipped.")+"</p>";
  };
  $("delay").oninput=u.changed;u.changed();
  act.direct=()=>post("OPEN PORT");act.detour=()=>post("REROUTE");
}
