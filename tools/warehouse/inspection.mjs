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
export function VISION(u){
  const {$,act}=u;
  u.view(columns(box("Surface inspection",video+canvas("image","Flange and highlighted deviations","flat")+
    actions(btn("scratch","Scratched part",true),btn("clean","Clean part"),btn("inspect","Inspect"))),
    box("Reference comparison",'<div id="finding"></div>'+
    actions(btn("hold","Hold lot"),btn("release","Release lot"))+
    "<p>Use aligned images at the same scale. The detector flags differences in 10 × 10 pixel regions.</p>"+
    actions(btn("camera","Start camera"),btn("capture","Capture frame"),btn("reference","Set reference"))+
    field("Or select an image",'<input id="upload" type="file" accept="image/*">')+
    "<small>No uploads to a server. Images clear when you leave.</small>")));
  const el=$("image"),w=480,h=270;el.width=w;el.height=h;
  const c=el.getContext("2d",{willReadFrequently:true});
  let reference,sample,found=null,stream;
  function samplePart(bad){
    c.fillStyle="#e9f2fb";c.fillRect(0,0,w,h);
    for(const [r,color] of [[116,"#334966"],[111,"#839bb4"],[102,"#b6cbda"],[67,"#7896ad"],[59,"#394f61"],[49,"#e9f2fb"]]){
      c.fillStyle=color;c.beginPath();c.arc(240,135,r,0,7);c.fill();
    }
    for(let n=0;n<8;n++){
      c.fillStyle="#284260";c.beginPath();c.arc(240+85*Math.cos(n*Math.PI/4),135+85*Math.sin(n*Math.PI/4),9,0,7);c.fill();
    }
    reference=c.getImageData(0,0,w,h);
    if(bad){c.strokeStyle="#111";c.lineWidth=4;c.beginPath();c.moveTo(277,38);c.lineTo(272,76);c.lineTo(292,70);c.lineTo(281,96);c.stroke();}
    read();inspect();
  }
  function read(){sample=c.getImageData(0,0,w,h);found=null;$("finding").textContent="Image ready. Choose Inspect.";}
  function inspect(){
    found=defects(reference.data,sample.data,w,h);
    c.putImageData(sample,0,0);c.lineWidth=1.5;c.strokeStyle="#de153c";
    for(const [x,y] of found)c.strokeRect(x,y,10,10);
    $("finding").innerHTML=metrics([["Changed regions",found.length],["Result",found.length?"Review":"Pass"]]);
  }
  act.inspect=inspect;act.scratch=()=>samplePart(true);act.clean=()=>samplePart(false);
  act.reference=()=>{reference=sample;inspect();return "Current image set as reference.";};
  act.camera=async()=>{if(!stream)stream=await camera(u);};
  act.capture=()=>{if(!stream)return "Start the camera first.";c.drawImage(stream,0,0,w,h);read();};
  $("upload").onchange=async e=>{
    const f=e.target.files[0];if(!f)return;
    try{const img=await createImageBitmap(f);c.drawImage(img,0,0,w,h);img.close();read();}
    catch{u.say("Choose a supported image.");}
  };
  act.hold=async()=>await post("HOLD")||"Lot held. Picking and dispatch are blocked.";
  act.release=async()=>found?.length===0?(await post("RELEASE")||"Inspection passed. The lot is released."):"Inspect a clean part before releasing.";
  samplePart(true);
}

export function COUNT(u){
  const {$,act}=u;
  u.view(box("Parcel check · W100",video+canvas("parcels","Parcels with red damage stickers")+
    actions(btn("sample","Marked sample"),btn("clear","Clean sample"),btn("camera","Start camera"),btn("scan","Scan and flag damage",true),link("VISION","Review lot"))+
    '<p>Separate brown boxes on a light surface. Red stickers simulate damage. Scanning posts a quality notification and holds the lot if marked boxes are found. Images stay on this device.</p><div id="result"></div>'));
  const c=$("parcels"),ctx=c.getContext("2d",{willReadFrequently:true});
  c.width=640;c.height=320;
  let frame;
  function stop(){
    const v=$("video");v.srcObject?.getTracks().forEach(t=>t.stop());v.srcObject=null;v.classList.remove("active");
  }
  function sample(marked){
    stop();$("result").textContent="";
    ctx.fillStyle="#eff5fc";ctx.fillRect(0,0,640,320);
    for(let i=0;i<6;i++){
      const x=35+i%3*200,y=28+Math.floor(i/3)*146;
      ctx.fillStyle="#b0763e";ctx.fillRect(x,y,166,112);
      ctx.fillStyle="#da9c5e";ctx.fillRect(x,y,166,102);
      ctx.fillStyle="#f1ca94";ctx.fillRect(x+70,y,26,102);
      ctx.fillStyle="white";ctx.fillRect(x+12,y+62,42,26);
      if(marked&&i===1){ctx.fillStyle="#d51a30";ctx.fillRect(x+108,y+16,40,40);}
    }
    frame=ctx.getImageData(0,0,640,320);
  }
  act.camera=async()=>{stop();await camera(u);};
  act.sample=()=>sample(true);act.clear=()=>sample(false);
  act.scan=async()=>{
    if($("video").srcObject){
      ctx.drawImage($("video"),0,0,640,320);stop();frame=ctx.getImageData(0,0,640,320);
    }
    ctx.putImageData(frame,0,0);
    const list=parcels(frame),bad=list.filter(r=>r.damaged).length;
    list.forEach(({left,top,width,height,damaged},i)=>{
      ctx.strokeStyle=ctx.fillStyle=damaged?"#ba0023":"#00745d";ctx.lineWidth=4;
      ctx.strokeRect(left,top,width,height);ctx.font="bold 17px sans-serif";
      ctx.fillText((i+1)+(damaged?" · HOLD":" · OK"),left,Math.max(18,top-5));
    });
    $("result").innerHTML=metrics([["Parcels",list.length],["Marked",bad],["Inspection lot",state().plant.lot||"W100"]]);
    if(!bad)return list.length?"No red markers. Existing holds require manual review.":"No parcels detected. Improve lighting or try the sample.";
    if(!state().plant.configured)return "Markers detected. Release a sales order before creating a notification.";
    return await post("HOLD",bad)||"Quality notification recorded for this lot. Shipping blocked until manual release.";
  };
  sample(true);
}
