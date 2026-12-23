import {W,H,aisle,bin,robots,advance,pack,fits,covered,stackOn,vehicles,balance,freight,clamp,floor} from "./engine.mjs";
import {resume,state,post,modify,execute,owner,operator,esc} from "./store.mjs";
import {drawFloor,point,truck,plan,pump,hall,globe} from "./graphics.mjs";
import {canvas,actions,btn,select,field,columns,metrics,box,table,orbit,link,printSheet} from "./ui.mjs";

export function CONFIG(u){
  const {s,$,act}=u,p={...s.product};
  let split=false,qty=12;
  const buyers=["Customer 001 · Kassel","Customer 002 · Leipzig","Customer 003 · Flensburg"];
  u.view('<div id="register"></div>'+columns(box("Pump assembly · P-100",canvas("pump","Rotatable motor and centrifugal pump")+actions(btn("explode","Exploded view"),btn("quote","Print quote / PDF"))+"<small>Drag to rotate. Use the arrow keys for fine adjustments.</small>"),
    box("Create sales order",
    field("Sold to",select("buyer",buyers))+
    field("Customer reference",'<input id="reference" maxlength="20" placeholder="e.g. PO-2048 (optional)">')+
    field("Ship in days",'<input id="days" type="number" value="0" min="0" max="365">')+
    field("Motor · kW",select("motor",[3,5,11],p.motor))+field("Finish",select("color",["Ocean","Jade","Amber"],({"#0070f2":"Ocean","#00b6a8":"Jade","#e87b00":"Amber"})[p.color]))+
    field("Housing",select("housing",["Cast iron","Stainless steel"],p.steel?"Stainless steel":"Cast iron"))+
    field("Quantity",`<input id="qty" type="number" min="1" max="999" value="${qty}">`)+
    '<div id="amount"></div>'+actions(btn("release","Release order",true))) )+'<div id="bill"></div>');
  const render=orbit(u,$("pump"),a=>pump($("pump"),p,a,split));
  function update(){
    p.motor=+$("motor").value;p.steel=$("housing").selectedIndex===1;
    p.color=["#0070f2","#00b6a8","#e87b00"][$("color").selectedIndex];qty=+$("qty").value;
    const valid=Number.isInteger(qty)&&qty>0&&qty<=999&&(p.steel||p.motor<11);
    const rows=[["Drive "+p.motor+" kW",qty,120*p.motor],[p.steel?"Steel casing":"Cast casing",qty,p.steel?480:230],["Seal set",2*qty,24],["Mounting kit",qty,68]];
    const total=rows.reduce((v,[,q,c])=>v+q*c,0);
    $("amount").innerHTML=valid?metrics([["Quote","€ "+total.toLocaleString("en")],["Lead time",Math.ceil(qty/(p.motor===11?3:6))+(p.steel?2:1)+" days"]]):'<p class="warn">Use 1–999 pumps. The 11 kW drive needs a stainless housing.</p>';
    $("bill").innerHTML=box("Bill of materials",table(["Part","Qty","EUR / unit"],rows));
    render();return valid;
  }
  for(const id of ["qty","motor","color","housing"])$(id).oninput=update;
  act.explode=()=>{split=!split;render();u.actionLabel("explode",split?"Assemble":"Exploded view");};
  act.quote=()=>update()?printSheet("Quote P-100",'<img src="'+$("pump").toDataURL()+'">'+$("amount").innerHTML+$("bill").innerHTML):"Correct the configuration first.";
  act.release=async()=>{
    if(!update())return "Correct the configuration first.";
    if(!$("days").value||!$("days").checkValidity())return "Enter 0 to 365 days until shipment.";
    const order={product:{...p},reference:$("reference").value.trim(),days:+$("days").value,
      buyer:"00003000"+($("buyer").selectedIndex+1)+"0"};
    const error=await modify("CONFIGURE",x=>execute(x,"CONFIGURE",qty,order));
    if(error)return error;
    $("reference").value="";
    return "Sales order "+state().plant.sales+" released. Use the order guide to open Production.";
  };
  u.changed=()=>{
    const {plant,orders}=state();
    $("register").innerHTML=orders.length?box("Sales orders · "+orders.length,orders.map(o=>{
      const active=o.sequence===plant.sequence,key="open"+o.sequence;
      act[key]=async()=>await resume(o.sequence)||"Resumed "+o.sales+". Continue in the order guide.";
      const status=!o.demand?"Shipped":o.hold?"Quality hold":o.loaded?"Staged":o.picked?"Picking":o.pending?"In production":"Ready to pick";
      return actions(active?"<b>Active · "+esc(o.sales)+"</b>":btn(key,"Resume "+o.sales),
        "<span>"+esc(buyers[Number(o.buyer.slice(-2))/10-1])+" · "+esc(o.po_ref)+"</span>",
        "<span>"+esc(o.ordered+" × "+o.motor+" kW · "+status+" · "+(o.ordered-o.demand)+" shipped · € "+o.order_cost+" costs")+"</span>");
    }).join("")):"";
  };
  u.changed();update();
}
export function LAYOUT(u){
  const {s,$,act}=u;
  const cells=s.layout.slice();
  let selected=0,paint=false,mode="Rack";
  u.view(columns(box("W100 · Floor plan",actions(...["Rack","Door","Charger","Erase"].map(t=>btn(t,t,t==="Rack")))+
      canvas("map","Draw warehouse cells","flat")+'<div id="info"></div>'+actions(btn("save","Apply layout",true),btn("undo","Undo"),btn("default","Default layout"))),
    box("Generated bins",'<div id="bins"></div>'))+
    box("3D walkthrough",canvas("hall","Rotatable 3D warehouse")+"<small>Drag to orbit the new layout. Each rack has three storage levels.</small>"));
  const history=[];
  const spin=orbit(u,$("hall"),a=>hall($("hall"),{...s,layout:cells},a));
  function refresh(){
    drawFloor($("map"),{...s,layout:cells},[],selected);spin();
    const bins=cells.flatMap((v,i)=>v==="rack"?[1,2,3].map(n=>[bin(i)+"-"+n,n]):[]);
    $("info").innerHTML=metrics([["Position",bin(selected)],["Locations",bins.length],["Doors",cells.filter(v=>v==="door").length]]);
    $("bins").innerHTML=table(["Bin","Level"],bins);
  }
  for(const name of ["Rack","Door","Charger","Erase"])act[name]=()=>{
    mode=name;u.root.querySelectorAll("button").forEach(el=>{if(["Rack","Door","Charger","Erase"].includes(el.dataset.do))el.classList.toggle("primary",el.dataset.do===name);});
  };
  const map=$("map");
  function draw(e){
    if(!paint)return;
    const [x,y]=point(map,e,W,H).map(Math.floor);
    if(x<0||y<0||x>=W||y>=H)return;
    selected=x+y*W;
    if(selected===aisle){u.say("A12 is reserved for the shared crossing.");return;}
    cells[selected]=mode==="Erase"?"":mode.toLowerCase();refresh();
  }
  map.onpointerdown=e=>{history.push(cells.slice());map.setPointerCapture(e.pointerId);paint=true;draw(e);};
  map.onpointermove=draw;map.onpointerup=map.onpointercancel=()=>{paint=false;};
  act.undo=()=>{if(history.length)cells.splice(0,cells.length,...history.pop());refresh();};
  act.default=()=>{history.push(cells.slice());cells.splice(0,cells.length,...floor());refresh();};
  act.save=async()=>{
    if(!["rack","door","charger"].every(v=>cells.includes(v))||robots(cells).length<20)return "Keep racks, a door, a charging point and 20 free cells.";
    await modify("LAYOUT",x=>{x.layout=cells.slice();});return "Saved. The fleet and camera station now use these bins.";
  };
  refresh();
}
export function FLEET(u){
  const {$,s,act}=u;
  const bots=robots(s.layout);
  let speed=1,tick=0,running=false,waiting=false,backlog=0;
  u.view(columns(box("Warehouse floor",
    actions(btn("go","Start fleet",true),btn("step","One tick"),btn("block",s.plant.blocked?"Open A12":"Block A12"),btn("speed","Speed ×1"))+canvas("map","Live robot positions and reserved paths","flat")+
    "<small>Blue robots collect · amber deliver · red seek a charger · cyan doors · purple chargers</small>"),
    box("Traffic",'<div id="counter"></div><div id="fleet"></div>')));
  function draw(){
    const x=state();drawFloor($("map"),x,bots);
    $("counter").innerHTML=metrics([["Trips",bots.reduce((a,b)=>a+b.trips,0)],["Waiting",bots.filter(b=>!b.path.length).length],["Units picked",x.plant.picked],["Available",x.plant.stock]]);
    $("fleet").innerHTML=table(["Robot","Job","Cell","Battery"],bots.map(b=>[b.id+1,b.job,bin(b.at),Math.floor(b.battery)+"%"]));
  }
  async function step(){
    if(waiting)return;
    waiting=true;
    try{
      const latest=state();
      if(latest.layout.join()!==s.layout.join()){running=false;u.reload();return;}
      backlog+=advance(bots,s.layout,latest.plant.blocked,tick++);
      if(backlog && latest.plant.picked+latest.plant.loaded<latest.plant.demand && latest.plant.stock>=1 && !latest.plant.hold){
        const err=await post("PICK",0,x=>{x.completed++;});
        if(err)u.say(err);else backlog--;
      }
      draw();
    }finally{waiting=false;}
  }
  act.go=()=>{running=!running;u.actionLabel("go",running?"Pause":"Start fleet");};
  act.speed=()=>{speed=speed===4?1:speed*2;u.actionLabel("speed","Speed ×"+speed);};
  act.step=step;
  act.block=async()=>{await post(state().plant.blocked?"OPEN A12":"BLOCK A12");u.actionLabel("block",state().plant.blocked?"Open A12":"Block A12");draw();};
  let clock=0;u.every(()=>{if(running && ++clock%(4/speed)===0)step();},90);
  u.changed=draw;draw();
}
export function TRUCK(u){
  const {$,act,s}=u;
  let vehicle=s.vehicle,items=s.cargo.map(p=>({...p})),selected=items[0]?.id,grab=null;
  u.view(columns(box("Loading bay · W100",`<div id="bay">${canvas("truck","Drag pallets to load or move them. Use arrow keys to turn the truck.")}
    <span id="dragTag" hidden></span>
    <div id="returnZone"><b>Dock</b> · Drop here to unload<div id="dock"></div></div></div>`+
    '<small>Drag onto a pallet to stack two. Move the top pallet first. Drag the background to turn the truck.</small><h3>Loading plan</h3><small>Red dot · center of mass</small>'+
    canvas("plan","Interactive top-down cargo plan","flat")+actions(btn("rotate","Rotate pallet"),btn("remove","Remove"),btn("clear","Clear deck"))),
    box("Load planner",field("Vehicle",select("vehicle",Object.keys(vehicles),vehicle))+
    field("Strategy",select("strategy",["Balanced","Front to back"]))+
    field("Pallets · up to 35",`<input id="count" type="number" min="1" max="35" value="${Math.min(s.plant.demand||12,35)}">`)+
    actions(btn("auto","Auto-load",true),btn("add","Add pallet"))+
    '<div id="balance"></div>'+actions(btn("reserve","Stage load"),btn("dispatch","Dispatch",true),btn("print","PDF"))+
    "<small>Illustrative end supports and sample weights. Not suitable for actual vehicle loading.</small>"))+'<div id="manifest"></div>');
  const model=()=>({vehicle,cargo:items});
  const scene=$("truck"),dock=$("dock"),tag=$("dragTag");
  const zone=$("returnZone");
  let angle=-.56,view,drag,returned;
  function overDock(e){
    const r=zone.getBoundingClientRect();
    return e.clientX>=r.left&&e.clientX<=r.right&&e.clientY>=r.top&&e.clientY<=r.bottom;
  }
  function resetDrag(){
    drag=null;tag.hidden=true;zone.className="";
  }
  function spin(candidate,valid){
    const cargo=candidate?[...items.filter(p=>p.id!==candidate.id),candidate]:items;
    view=truck(scene,{vehicle,cargo},angle,selected,candidate&&{id:candidate.id,valid});
  }
  function showDock(){
    const available=freight.filter(a=>!items.some(b=>b.id===a.id));
    if(returned)available.sort((a,b)=>Number(b.id===returned)-Number(a.id===returned));
    dock.innerHTML=available.slice(0,4).map(p=>`<button type="button" data-pallet="${p.id}" title="Load P${p.id}">
      <svg viewBox="0 0 40 40" aria-hidden="true">
        <path fill="#ba7738" d="M1 25L20 16 39 25V30L20 40 1 30Z"/>
        <path fill="#0064c8" d="M3 9L20 1 37 9V26L20 35 3 26Z"/>
        <path fill="#65c6ff" d="M3 9L20 1 37 9 20 18Z"/>
        <path fill="#238af0" d="M3 9L20 18V35L3 26Z"/>
        <path fill="none" stroke="white" stroke-width="2" d="M11 30V13L28 5M29 30V13L12 5"/>
      </svg><span>P${p.id}<small>${p.kg} kg</small></span></button>`).join("")||"All pallets loaded";
  }
  const pixel=e=>point(scene,e,scene.width,scene.height);
  scene.tabIndex=0;
  scene.onkeydown=e=>{
    if(!drag&&["ArrowLeft","ArrowRight"].includes(e.key)){
      angle+=e.key==="ArrowRight"?.25:-.25;spin();e.preventDefault();
    }
  };
  dock.onclick=e=>{
    const button=e.target.closest("[data-pallet]");
    if(button&&e.detail===0)place(freight[+button.dataset.pallet-1]);
  };
  $("bay").onpointerdown=e=>{
    if(drag||e.button!==0||!e.isPrimary)return;
    const button=e.target.closest("[data-pallet]");
    if(!button&&e.target!==scene)return;
    const pos=pixel(e),id=view.hit(...pos);
    const p=button?freight[+button.dataset.pallet-1]:items.find(q=>q.id===id);
    if(p&&covered(items,p.id)){u.say("Move the top pallet first.");return;}
    // Preview pixels must never become the next drop target.
    drag={pointer:e.pointerId,x:e.clientX,y:e.clientY,angle,p,start:view.deck(...pos),hit:p&&view.snapshot()};
    if(p?.x!=null)zone.className="ready";
    scene.setPointerCapture(e.pointerId);
  };
  function target(e){
    const {p,start}=drag,[w,h]=vehicles[vehicle];
    if(overDock(e))return;
    const id=drag.hit(...pixel(e));
    const base=items.find(q=>q.id===id&&q.id!==p.id);
    if(base)return stackOn(p,base.on?items.find(q=>q.id===base.on):base);
    let [x,y]=view.deck(...pixel(e));
    // Keep the grab offset when moving by the top of a tall pallet.
    const inside=(a,b)=>a>=0&&a<=w&&b>=0&&b<=h;
    if(p.x!=null&&(!inside(x,y)||inside(...start))){
      x+=p.x+p.w/2-start[0];y+=p.y+p.h/2-start[1];
    }
    if(!inside(x,y))return;
    return {...p,on:null,x:clamp(Math.round(x-p.w/2),0,w-p.w),y:clamp(Math.round(y-p.h/2),0,h-p.h)};
  }
  const allowed=p=>fits(items.filter(q=>q.id!==p.id),p,vehicle);
  scene.onpointermove=e=>{
    if(drag?.pointer!==e.pointerId)return;
    const dx=e.clientX-drag.x,dy=e.clientY-drag.y;
    if(!drag.moved&&Math.hypot(dx,dy)<4)return;
    drag.moved=true;
    if(!drag.p){angle=drag.angle+dx*.009;spin();return;}
    const next=target(e),valid=next&&allowed(next);
    const unload=drag.p.x!=null&&overDock(e);
    zone.classList.toggle("active",unload);
    spin(next,valid);
    const r=$("bay").getBoundingClientRect();
    tag.hidden=false;
    tag.style.left=clamp(e.clientX-r.left,64,r.width-64)+"px";
    tag.style.top=e.clientY-r.top+"px";
    tag.textContent="P"+drag.p.id+" · "+(unload?"Unload":!next?"Aim at deck":!valid?"Cannot load":next.on?"Stack on P"+next.on:"Place here");
  };
  scene.onpointerup=e=>{
    if(drag?.pointer!==e.pointerId)return;
    const {p,moved}=drag,next=p&&moved&&target(e);
    resetDrag();
    if(!p)return;
    if(moved&&p.x!=null&&overDock(e)){remove(p.id);return;}
    if(!moved&&p.x==null){place(p);return;}
    if(next&&allowed(next)){
      items=[...items.filter(q=>q.id!==p.id),next];
      selected=p.id;u.say("");
    }else if(!moved)selected=p.id;
    else u.say(next?.on?"Stack up to two pallets with full support and stay within payload.":
      next?"Position occupied or payload exceeded.":"Drop on the truck or return a loaded pallet to the dock.");
    refresh();
  };
  function cancel(){
    if(!drag)return;
    resetDrag();spin();
  }
  scene.onpointercancel=scene.onlostpointercapture=cancel;
  window.addEventListener("keydown",e=>{if(e.key==="Escape")cancel();},{signal:u.signal});
  function refresh(){
    cancel();showDock();
    const b=balance(items,vehicle);spin();plan($("plan"),model(),selected);
    $("balance").innerHTML=metrics([["Pallets",items.length],["Floor",b.fill+"%"],["Payload",b.kg+" kg"],["Limit",vehicles[vehicle][2]+" kg"],["Front",b.front+" kg"],["Rear",b.rear+" kg"]]);
    $("manifest").innerHTML=box("Cargo manifest · "+(selected?"P"+selected:"No selection"),table(["Pallet","kg","Length × width (m)","Position","Support"],items.map(p=>["P"+p.id,p.kg,(p.w*.4).toFixed(1)+" × "+(p.h*.4).toFixed(1),p.x+" / "+p.y,p.on?"On P"+p.on:"Deck"])));
  }
  $("vehicle").onchange=()=>{vehicle=$("vehicle").value;items=[];selected=null;refresh();};
  act.auto=()=>{
    const count=+$("count").value;
    if(!Number.isInteger(count)||count<1||count>35)return "Choose 1 to 35 pallets.";
    items=pack(vehicle,count,$("strategy").value);selected=items[0]?.id;refresh();
    return items.length+" loaded · "+(count-items.length)+" left on the dock. Stage to reserve inventory.";
  };
  act.add=()=>place(freight.find(a=>!items.some(b=>b.id===a.id)));
  function place(p){
    if(!p)return "All 35 pallets loaded.";
    for(let x=0;x<vehicles[vehicle][0];x++)for(let y=0;y<vehicles[vehicle][1];y++){
      const n={...p,x,y};if(fits(items,n,vehicle)){items.push(n);selected=n.id;u.say("");refresh();return;}
    }u.say("No free position within payload.");
  };
  function change(p){
    if(!fits(items.filter(q=>q.id!==selected),p,vehicle)){u.say("Collision or outside the truck. Previous position retained.");return;}
    items=items.map(q=>q.id===selected?p:q);refresh();
  }
  const pos=e=>point($("plan"),e,...vehicles[vehicle]).map(Math.floor);
  $("plan").onpointerdown=e=>{
    const [x,y]=pos(e),p=[...items].reverse().find(r=>x>=r.x&&x<r.x+r.w&&y>=r.y&&y<r.y+r.h);
    if(p){selected=p.id;grab={p,x,y};$("plan").setPointerCapture(e.pointerId);refresh();}
  };
  $("plan").onpointerup=e=>{
    if(!grab)return;const [x,y]=pos(e);
    if(x!==grab.x||y!==grab.y)change({...grab.p,on:null,x:grab.p.x+x-grab.x,y:grab.p.y+y-grab.y});
    grab=null;
  };
  act.rotate=()=>{const p=items.find(q=>q.id===selected);if(p)change({...p,w:p.h,h:p.w});};
  function remove(id){
    if(!id)return;
    if(covered(items,id)){u.say("Move the top pallet first.");return;}
    const p=items.find(q=>q.id===id);
    items=items.filter(q=>q.id!==id);
    returned=id;selected=p.on||items[0]?.id;
    u.say("");refresh();
  }
  act.remove=()=>remove(selected);
  act.clear=()=>{items=[];selected=null;refresh();return "Stage an empty deck to return all reserved units to picking.";};
  act.print=()=>printSheet("W100 · "+vehicle,'<img src="'+$("plan").toDataURL()+'">'+$("balance").innerHTML+$("manifest").innerHTML);
  const stage=dispatch=>modify(dispatch?"DISPATCH":"LOAD",async x=>{
    if(dispatch&&!items.length)return "Load at least one pallet.";
    if(dispatch&&x.plant.closed&&!x.plant.detour)return "Hamburg is closed. Reroute in Global control tower.";
    if(JSON.stringify(x.cargo)!==JSON.stringify(s.cargo))return "The dock changed. Reopen this station to reload the latest manifest.";
    let error=await execute(x,"LOAD",items.length);
    if(error)return error;
    x.vehicle=vehicle;x.cargo=items.map(p=>({...p}));
    if(dispatch){
      error=await execute(x,"DISPATCH");
      if(error)return error;
      x.shipment={items:x.cargo,vehicle,via:x.plant.detour?"Rotterdam":"Hamburg",hour:x.plant.step};
      x.cargo=[];
    }
  });
  act.reserve=async()=>{const error=await stage(false);if(!error)s.cargo=state().cargo;return error||"Staged "+items.length+" pallets. Available stock updated.";};
  act.dispatch=async()=>{const error=await stage(true);if(!error){s.cargo=[];items=[];selected=null;$("count").value=Math.min(35,state().plant.demand||1);refresh();}return error||"Truck dispatched. Track the shipment in Global control tower.";};
  refresh();
}
export function GLOBE(u){
  const {$,act}=u;
  u.view(columns(box("Global control tower",canvas("globe","Rotating freight globe","space")+
    actions(btn("spin","Pause rotation"),btn("west","West"),btn("east","East"))),
    box("Port operations",'<div id="port"></div>'+actions(btn("port","Close Hamburg"),btn("via","Via Rotterdam"),btn("time","Advance one hour",true))+'<div id="shipment"></div>')));
  let angle=-.2,spin=true,phase=0,x;
  const el=$("globe");el.onpointerdown=e=>{spin=false;u.actionLabel("spin","Rotate");x=e.clientX;el.setPointerCapture(e.pointerId);};
  el.onpointermove=e=>{if(x!=null){angle+=(e.clientX-x)*.009;x=e.clientX;}};el.onpointerup=()=>{x=null;};
  function show(){
    const {plant:p,shipment}=state();
    $("port").innerHTML=metrics([["Port",p.detour?"Rotterdam":p.closed?"Closed":"Hamburg"],["EUR per unit",p.detour?13:8],["Shipped",p.shipped],["Freight & operations","€ "+p.cost]]);
    u.actionLabel("port",p.closed?"Reopen Hamburg":"Close Hamburg");
    $("shipment").innerHTML=shipment?box("Last dispatch",esc(shipment.vehicle)+" · "+shipment.items.length+" pallets via "+esc(shipment.via)+" · "+(p.step-shipment.hour)+" h ago"):"<p>No truck dispatched yet.</p>";
  }
  act.port=()=>post(state().plant.closed?"OPEN PORT":"CLOSE PORT");act.via=()=>post("REROUTE");act.time=()=>post("STEP");
  act.spin=()=>{spin=!spin;u.actionLabel("spin",spin?"Pause rotation":"Rotate");};
  act.east=()=>{angle-=.5;};act.west=()=>{angle+=.5;};
  let current=state();
  u.changed=()=>{current=state();show();};show();
  u.every(()=>{if(spin)angle+=.002;globe(el,current,angle,phase+=.7);},50);
}
