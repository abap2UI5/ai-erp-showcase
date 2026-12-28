import {parcels,W,bin,forecast,defects,clamp} from "./engine.mjs";
import {state,post,modify,execute} from "./store.mjs";
import {chart,drawFloor,surface,point} from "./graphics.mjs";
import {canvas,actions,btn,field,columns,metrics,box,table,link} from "./ui.mjs";

export function HEALTH(u){
  const {s,$,act}=u;
  let running=false,pending=false;
  u.view(columns(box("Pump P-100 · Bearing vibration",canvas("series","Vibration trend in millimeters per second")+
    "<small>Red line at 9 mm/s · linear forecast over the last 12 simulated hours. Training data only.</small>"+actions(btn("run","Run sensor",true),btn("read","Take reading"))),
    box("Condition monitoring",field("Hourly increase · mm/s",`<input type="range" id="speed" min="-0.4" max="1.5" step=".05" value="${s.speed}"><b id="rate"></b>`)+
    '<div id="risk"></div>'+actions(btn("service","Schedule maintenance"),btn("hour","Advance one hour")))));
  const rate=()=>$("rate").textContent=Number($("speed").value).toFixed(2);
  $("speed").oninput=rate;rate();
  function draw(){
    const {sensor,plant:p}=state(),due=forecast(sensor);
    chart($("series"),sensor,9);
    $("risk").innerHTML=metrics([["Latest",sensor.at(-1).toFixed(2)+" mm/s"],["Threshold",due===null?"Stable":due+" h"],["Machine",p.repair?"Repair · "+p.repair+" h":p.broken?"Stopped":"Running"],["Downtime",p.downtime+" h"]]);
  }
  async function sample(){
    if(pending)return;
    pending=true;
    try{
      const speed=Number($("speed").value);
      const err=await modify("SENSOR",async x=>{
        if(x.plant.broken)return "Pump stopped. Schedule maintenance and advance two hours.";
        x.speed=speed;
        x.sensor.push(clamp(x.sensor.at(-1)+speed+Math.sin(x.sensor.length)*.07,0,14));
        x.sensor=x.sensor.slice(-36);
        await execute(x,"STEP");
        if(x.sensor.at(-1)>=9){await execute(x,"LEAK");running=false;u.actionLabel("run","Run sensor");}
      });
      if(err){running=false;u.say(err);}
    }finally{pending=false;}
  }
  act.run=()=>{running=!running;u.actionLabel("run",running?"Pause":"Run sensor");};
  act.read=sample;
  act.service=async()=>{running=false;u.actionLabel("run","Run sensor");return await post("SERVICE")||"Pump stopped for two hours. Advance the shift twice.";};
  act.hour=()=>post("STEP",0,x=>{if(!x.plant.broken&&x.sensor.at(-1)>=5)x.sensor=[1.8,1.9,2,2.1];});
  u.every(()=>{if(running)sample();},950);u.changed=draw;draw();
}

async function camera(u){
  const stream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:"environment"}},audio:false});
  const stop=()=>stream.getTracks().forEach(t=>t.stop());
  if(u.signal.aborted){stop();return;}
  u.signal.addEventListener("abort",stop,{once:true});
  const v=u.$("video");v.srcObject=stream;v.classList.add("active");await v.play();
  return v;
}
const video='<video id="video" muted playsinline></video>';
export function AR(u){
  const {s,$,act}=u;
  const bins=s.layout.flatMap((v,i)=>v==="rack"?[i]:[]);
  let selected=bins[0],stream,anchor,scanning=false;
  u.view(columns(box("Rack scanner · W100",video+canvas("rack","Camera with registered bin overlay","flat")+
    actions(btn("camera","Start camera",true),btn("sample","Use sample rack"),btn("pick","Pick 2 units"))),
    box("Locate a rack",field("Bin or printed QR code",'<input id="code" maxlength="12">')+actions(btn("find","Locate"))+
    '<div id="overlay"></div><small>Camera images stay on this device. Use QR labels such as C04 in supporting browsers. Otherwise tap the picture to anchor the selected bin.</small>')));
  const el=$("rack");
  function info(){
    const x=state(),p=x.plant;
    const qty=Math.floor(p.stock/bins.length)+(bins.indexOf(selected)<p.stock%bins.length?1:0);
    $("overlay").innerHTML=metrics([["Bin",bin(selected)],["Assigned",qty+" PC"],["Lot",p.sku],["W100",p.stock+" PC"]]);
    if(u.root.activeElement!==$("code"))$("code").value=bin(selected);
    return qty;
  }
  function draw(){
    const qty=info();
    if(!stream)drawFloor(el,state(),[],selected);
    else{
      const c=surface(el,720,405);c.drawImage(stream,0,0,720,405);
      const [x,y]=anchor||[360,202];
      c.strokeStyle="#4effde";c.lineWidth=4;c.strokeRect(x-48,y-42,96,84);
      c.fillStyle="#082b53ea";c.fillRect(clamp(x-75,0,570),clamp(y-81,0,376),150,30);
      c.fillStyle="white";c.fillText(bin(selected)+" · "+qty+" PC",clamp(x-62,12,580),clamp(y-61,20,395));
    }
  }
  function locate(value){
    const i=bins.find(i=>bin(i)===value.toUpperCase().split("-")[0]);
    if(i===undefined)return "Unknown bin. Try "+bin(bins[0])+".";
    selected=i;draw();return "";
  }
  act.find=()=>locate($("code").value.trim());$("code").onkeydown=e=>{if(e.key==="Enter")u.say(act.find());};
  el.onpointerdown=e=>{
    if(stream)anchor=point(el,e,720,405);
    else{const [x,y]=point(el,e,W,14).map(Math.floor);if(bins.includes(x+y*W))selected=x+y*W;}
    draw();
  };
  act.pick=async()=>{
    const before=state().plant.picked;
    return await post("PICK")||"Picked "+(state().plant.picked-before)+" PC from W100.";
  };
  act.sample=()=>{if(stream)stream.srcObject.getTracks().forEach(t=>t.stop());stream=null;draw();};
  let detector;
  act.camera=async()=>{
    if(stream)return;
    stream=await camera(u);if(!stream)return;
    stream.classList.remove("active");
    if(window.BarcodeDetector)detector=new BarcodeDetector({formats:["qr_code"]});
    return detector?"Point at a rack QR code.":"Select a bin and tap its position to attach the overlay.";
  };
  u.every(async()=>{
    if(!stream||scanning)return;
    if(detector){
      scanning=true;
      try{
        const hit=(await detector.detect(stream))[0];
        if(hit&&!locate(hit.rawValue)){
          const b=hit.boundingBox;anchor=[(b.x+b.width/2)*720/stream.videoWidth,(b.y+b.height/2)*405/stream.videoHeight];
        }
      }catch{detector=null;}finally{scanning=false;}
    }
    if(stream)draw();
  },160);
  u.changed=draw;draw();
}
