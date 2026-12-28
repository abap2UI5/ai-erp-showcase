import {buyers,quote} from "./quote.mjs";
import {W,H,aisle,bin,robots,advance,pack,fits,covered,stackOn,vehicles,balance,freight,clamp,floor} from "./engine.mjs";
import {resume,state,post,modify,execute,owner,operator,esc} from "./store.mjs";
import {drawFloor,point,truck,plan,pump,hall,globe} from "./graphics.mjs";
import {canvas,actions,btn,select,field,columns,metrics,box,table,orbit,link,printSheet} from "./ui.mjs";

export function CONFIG(u){
  const {s,$,act}=u,p={...s.product};
  let split=false,qty=12;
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
    const {valid,rows,total}=quote(p.motor,p.steel,qty);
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
  const draft=window.showcaseDraft;
  if(draft){
    delete window.showcaseDraft;
    for(const key of ["buyer","reference","motor","housing","qty"])$(key).value=draft[key];
  }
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
