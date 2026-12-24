import {actions,btn,box,canvas,metrics,table,printSheet,link} from "./ui.mjs";
import {state,esc,modify,execute} from "./store.mjs";
import {balance,covered,freight,stackOn,fits} from "./engine.mjs";
import {compact} from "./operations.mjs";
import {factoryLibrary} from "./three.mjs";

export function PACK3D(u){
  const {$,s,act}=u;
  const count=Math.min(35,s.plant.configured?s.plant.demand:12);
  let items=s.vehicle==="Trailer"?structuredClone(s.cargo):[],selected=items.at(-1)?.id,draw;
  u.view(box("Packing bench · "+esc(s.plant.delivery),'<div id="totals"></div>'+
    canvas("bench","Loose pump on the left and packing cartons on the right")+
    "<p>Drag the blue pump into the open carton, or onto a packed carton to stack it. Select a carton to turn or unpack it. One pump per pallet.</p>"+
    actions(btn("add","Pack one"),btn("rotate","Rotate 90°"),btn("stack","Stack"),btn("undo","Unpack"),btn("auto","Auto pack"),btn("labels","Print labels"),btn("stage","Stage on truck",true),link("TRUCK","Open truck"))+
    '<div id="manifest"></div>'));
  const current=()=>items.find(r=>r.id===selected);
  const next=()=>freight.slice(0,count).find(r=>!items.some(q=>q.id===r.id));
  function refresh(){
    const b=balance(items,"Trailer");
    const volume=items.reduce((v,r)=>v+r.w*r.h*r.z*.064,0);
    $("totals").innerHTML=metrics([["Packed",items.length+" / "+count],["Volume",volume.toFixed(2)+" m³"],["Payload",b.kg+" kg"],["Trailer floor",b.fill+"%"],["Selected",selected?"P"+selected:"—"]]);
    $("manifest").innerHTML=table(["Pallet","Position","Size (cm)","Weight"],items.map(r=>["P"+r.id,r.on?"On P"+r.on:"Floor",[r.w,r.h,r.z].map(d=>40*d).join(" × "),r.kg+" kg"]));
    $("manifest").querySelectorAll("tbody tr").forEach((row,i)=>{
      row.style.cursor="pointer";if(items[i].id===selected)row.style.background="var(--soft)";
      row.onclick=()=>{selected=items[i].id;refresh();};
    });
    draw?.();
  }
  function put(job,base){
    if(!job)return "No more units to pack.";
    const rest=items.filter(q=>q.id!==job.id);
    let pos;
    if(base){
      pos=stackOn(job,base);
      if(job.kg>base.kg||!fits(rest,pos,"Trailer"))return "Use an uncovered, heavier base with enough surface.";
    }else{
      const positions=[];
      for(let x=0;x+job.w<=34;x++)for(let y=0;y+job.h<=6;y++)positions.push({...job,on:0,x,y});
      const score=q=>Math.abs(q.x+q.w/2-17)+Math.abs(q.y+q.h/2-3);
      pos=positions.sort((a,b)=>score(a)-score(b)).find(q=>fits(rest,q,"Trailer"));
      if(!pos)return "Clear the top carton or use Auto pack.";
    }
    items=[...rest,pos];selected=pos.id;refresh();
  }
  act.add=()=>put(next());
  act.rotate=()=>current()?put({...current(),w:current().h,h:current().w},items.find(q=>q.id===current().on)):"Select a carton.";
  act.stack=()=>{
    const r=current(),base=items.find(q=>r&&q.id!==r.id&&!q.on&&!covered(items,q.id)&&q.kg>=r.kg&&q.w>=r.w);
    return base?put(r,base):"Select a lighter carton or try Auto pack.";
  };
  act.undo=()=>{
    if(covered(items,selected))return "Remove the upper carton first.";
    items=items.filter(q=>q.id!==selected);selected=items.at(-1)?.id;refresh();
  };
  act.auto=()=>{items=compact(count);selected=items.at(-1)?.id;refresh();};
  act.labels=()=>items.length?printSheet("Delivery "+s.plant.delivery,items.map(r=>`<article style="border:2px solid;padding:14px;break-inside:avoid"><h2>W100 · P${r.id} · ${esc(s.plant.sku)}</h2>SO ${esc(s.plant.sales)} · ${r.kg} kg · ${r.on?"On P"+r.on:"Floor"} · ${r.w*40} × ${r.h*40} × ${r.z*40} cm</article>`).join("")):"Pack a pump first.";
  act.stage=async()=>{
    if(!items.length)return "Pack a pump first.";
    const cargo=structuredClone(items);
    const error=await modify("LOAD",async x=>{
      if(JSON.stringify(x.cargo)!==JSON.stringify(s.cargo)||x.plant.demand!==s.plant.demand)return "Delivery changed. Reopen this station.";
      const msg=await execute(x,"LOAD",cargo.length);
      if(msg)return msg;
      x.vehicle="Trailer";x.cargo=cargo;
    });
    if(!error)s.cargo=cargo;
    return error||"Staged "+cargo.length+" pallets. Open truck to inspect and dispatch.";
  };
  refresh();
  factoryLibrary().then(T=>{
    if(u.signal.aborted)return;
    const c=$("bench"),renderer=new T.WebGLRenderer({canvas:c,antialias:true}),scene=new T.Scene();
    const camera=new T.PerspectiveCamera(36,2.4,.1,100);
    camera.position.set(6,9,13);camera.lookAt(0,0,0);
    renderer.setSize(1440,600,false);scene.background=new T.Color(0xeaf4ff);
    scene.add(new T.HemisphereLight(0xffffff,0x8298bf,2));
    const sun=new T.DirectionalLight(0xffffff,2);sun.position.set(4,8,2);scene.add(sun);
    const cube=new T.BoxGeometry(),cylinder=new T.CylinderGeometry(.5,.5,1,32),paints=new Map(),parts=new T.Group();
    scene.add(parts);
    function solid(id,color,x,y,z,w,h,d,round=false){
      if(!paints.has(color))paints.set(color,new T.MeshLambertMaterial({color}));
      const mesh=new T.Mesh(round?cylinder:cube,paints.get(color));
      mesh.scale.set(w,h,d);mesh.position.set(x,y,z);mesh.userData.id=id;parts.add(mesh);
      if(round)mesh.rotation.z=Math.PI/2;
    }
    const render=()=>renderer.render(scene,camera);
    draw=()=>{
      parts.clear();
      solid(null,0x244978,0,-.24,0,14,.45,6);
      solid(null,0xbad5ea,0,0,0,14,.1,6);
      if(next()){
        solid(-1,0x14375d,-5,.22,0,2.9,.32,1.8);
        solid(-1,0x0070f2,-5,.98,0,1.25,2,1.25,true);
        solid(-1,0x034995,-4,.98,0,1.58,.4,1.58,true);
        solid(-1,0x0070f2,-4,1.8,0,.54,.66,.54);
        solid(-1,0x034995,-4,2.15,0,.8,.18,.8);
        for(const z of [-1,1])solid(0,0xc58244,-1,.55,z,2.6,1,.09);
        for(const x of [-2.25,.25])solid(0,0xefaf67,x,.55,0,.09,1,2);
        solid(0,0x94603c,-1,.12,0,2.4,.12,2);
      }
      const bases=items.filter(q=>!q.on),cols=Math.max(2,Math.ceil(Math.sqrt(bases.length*1.3)));
      const size=Math.min(1.7,5.4/cols,5/Math.ceil(bases.length/cols));
      items.forEach(r=>{
        const i=bases.findIndex(q=>q.id===(r.on||r.id)),x=1.6+size*(i%cols),z=-1.7+size*Math.floor(i/cols),y=.07+(r.on?size*.82:0);
        const w=size*r.w*.29,d=size*r.h*.29;
        solid(r.id,r.id===selected?0x0070f2:0x274771,x,y+.07*size,z,w,.14*size,d);
        solid(r.id,0xd99752,x,y+.47*size,z,w*.94,size*.65,d*.94);
        solid(r.id,0xffe6a1,x,y+.48*size,z,w*.18,size*.65,d*.95);
        solid(r.id,0xffffff,x+w*.24,y+.44*size,z+d*.48,w*.22,size*.22,.02);
      });
      render();
    };
    const ray=new T.Raycaster();
    function hit(e){
      const b=c.getBoundingClientRect();
      ray.setFromCamera(new T.Vector2((e.clientX-b.left)/b.width*2-1,1-(e.clientY-b.top)/b.height*2),camera);
      return ray.intersectObjects(parts.children)[0]?.object.userData.id;
    }
    let drag,start,moving=[];
    function point(e){
      const b=c.getBoundingClientRect();
      const p=new T.Vector3((e.clientX-b.left)/b.width*2-1,1-(e.clientY-b.top)/b.height*2,.5).unproject(camera);
      const dir=p.sub(camera.position);
      return camera.position.clone().addScaledVector(dir,-camera.position.y/dir.y);
    }
    function clear(){
      for(const [mesh,origin] of moving)mesh.position.copy(origin);
      moving=[];render();
    }
    c.onpointerdown=e=>{drag=hit(e);start=point(e);
      if(drag&&!covered(items,drag))moving=parts.children.filter(m=>m.userData.id===drag).map(m=>[m,m.position.clone()]);
      c.setPointerCapture(e.pointerId);};
    c.onpointermove=e=>{
      if(moving.length){
        const delta=point(e).sub(start);
        for(const [mesh,origin] of moving)mesh.position.copy(origin).add(delta);
        render();
      }
      c.style.cursor=drag?"grabbing":hit(e)?"grab":"default";};
    c.onpointercancel=()=>{clear();drag=null;};
    c.onpointerup=e=>{
      clear();
      const id=hit(e),from=drag;drag=null;
      if(!from||id==null||id===-1)return;
      if(from===id){selected=id;refresh();return;}
      u.say(put(from===-1?next():items.find(q=>q.id===from),items.find(q=>q.id===id)));
    };
    u.signal.addEventListener("abort",()=>{cube.dispose();cylinder.dispose();paints.forEach(m=>m.dispose());renderer.dispose();},{once:true});
    draw();
  }).catch(()=>{u.$("bench").hidden=true;u.say("3D unavailable. Use the packing controls and select rows below.");});
}
