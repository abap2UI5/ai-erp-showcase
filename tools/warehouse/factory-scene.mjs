import {W,aisle,robots,advance,clamp} from "./engine.mjs";

// A cutaway in metres. The warehouse grid is shared with the layout editor,
// not a second list of storage locations.
export function buildFactory(T,canvas,pin,open,signal,playback){
  const scene=new T.Scene(),camera=new T.PerspectiveCamera(29,1,.1,320);
  const renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true});
  renderer.setPixelRatio(Math.min(window.devicePixelRatio,1.65));
  renderer.shadowMap.enabled=true;
  const sun=new T.DirectionalLight(0xfff6e5,2.1);
  sun.position.set(-14,32,14);
  Object.assign(sun.shadow.camera,{left:-27,right:27,top:25,bottom:-25,near:1,far:90});
  sun.shadow.camera.updateProjectionMatrix();
  sun.shadow.mapSize.set(1024,1024);
  sun.shadow.bias=-.00035;sun.shadow.normalBias=.036;sun.castShadow=true;
  scene.add(sun,new T.HemisphereLight(0xeaf6ff,0xa7c3e3,1.85));
  const controls=new T.OrbitControls(camera,canvas);
  controls.enablePan=false;controls.minPolarAngle=.25;controls.maxPolarAngle=1.42;
  controls.target.set(0,1.5,0);
  const blue=0x0368df,night=0x102e52,navy=0x174675,steel=0x7596b5,ice=0xcaddef,white=0xf5fbff,
    ink=0x122336,teal=0x00b8a4,yellow=0xffbd22,orange=0xfd7415,red=0xe73545,glass=0x318abe;
  const cube=new T.BoxGeometry(),round=new T.CylinderGeometry(.5,.5,1,16);
  const paint=new T.MeshLambertMaterial();
  const colors=new Map(),parts=[],batches=[],labels=[];
  const point=new T.Vector3(),up=new T.Vector3(0,1,0);
  let region="",plant,layout,product,cargo,stockGroup,vehicles,agents,flowTime=0;
  let previous=[],tick=0,moveTime=0,lastDraw=0,frame,visible=true;
  const group=(x=0,y=0,z=0,parent)=>{
    const g=new T.Group();g.position.set(x,y,z);parent?.add(g);return g;
  };
  // Only the two primitive geometries are sent to the GPU per batch. A
  // separate region per instance lets the raycaster pick an entire machine.
  function part(geometry,x,y,z,w,h,d,color,parent){
    const node=new T.Object3D();
    node.position.set(x,y,z);node.scale.set(w,h,d);
    parent?.add(node);
    parts.push({node,geometry,color,region});
    return node;
  }
  const box=(x,y,z,w,h,d,c,g)=>part(cube,x,y,z,w,h,d,c,g);
  const cylinder=(x,y,z,d,h,c,g)=>part(round,x,y,z,d,h,d,c,g);
  function axle(x,y,z,d,len,c,g){
    const n=cylinder(x,y,z,d,len,c,g);n.rotation.x=Math.PI/2;return n;
  }
  function beam(a,b,w,c,g){
    const v=new T.Vector3(...a),d=new T.Vector3(...b).sub(v);
    v.addScaledVector(d,.5);
    const n=box(v.x,v.y,v.z,w,d.length(),w,c,g);
    n.quaternion.setFromUnitVectors(up,d.normalize());return n;
  }
  function batch(dynamic=false){
    const meshes=[];
    for(const shape of [cube,round]){
      const entries=parts.filter(p=>p.geometry===shape);
      if(!entries.length)continue;
      const mesh=new T.InstancedMesh(shape,paint,entries.length);
      mesh.castShadow=mesh.receiveShadow=true;
      mesh.frustumCulled=false;
      mesh.userData.keys=entries.map(p=>p.region);
      if(dynamic)mesh.instanceMatrix.setUsage(T.DynamicDrawUsage);
      function update(){
        entries.forEach(({node},i)=>{
          node.updateWorldMatrix(true,false);
          mesh.setMatrixAt(i,node.matrixWorld);
        });
        mesh.instanceMatrix.needsUpdate=true;
        mesh.boundingSphere=null;
      }
      entries.forEach(({color},i)=>{
        if(!colors.has(color))colors.set(color,new T.Color(color));
        mesh.setColorAt(i,colors.get(color));
      });
      update();scene.add(mesh);meshes.push({mesh,update,entries});
    }
    parts.length=0;
    const batch={repaint(nodes,color){
      for(const {mesh,entries} of meshes){
        entries.forEach(({node},i)=>{if(nodes.has(node))mesh.setColorAt(i,color);});
        mesh.instanceColor.needsUpdate=true;
      }
    },update:()=>meshes.forEach(item=>item.update()),dispose(){
      for(const {mesh} of meshes){scene.remove(mesh);mesh.dispose();}
      batches.splice(batches.indexOf(batch),1);
    }};
    batches.push(batch);return batch;
  }
  function sign(text,x,y,z,w,h,background="#123c70"){
    const surface=document.createElement("canvas");
    surface.width=512;surface.height=128;
    const ctx=surface.getContext("2d");
    ctx.fillStyle=background;ctx.fillRect(0,0,512,128);
    ctx.font="800 85px system-ui";ctx.fillStyle="white";ctx.textAlign="center";ctx.textBaseline="middle";
    ctx.fillText(text,256,61,455);
    const texture=new T.CanvasTexture(surface);texture.colorSpace=T.SRGBColorSpace;
    const mesh=new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map:texture}));
    mesh.position.set(x,y,z);scene.add(mesh);labels.push(mesh);
  }
  function crate(x,y,z,w,h,d,color,g){
    box(x,y+.055,z,w,.11,d,0xc1894f,g);
    box(x,y+.11+h/2,z,w*.94,h,d*.94,color,g);
    box(x,y+.12+h/2,z,w*.12,h+.018,d*.95,0xffebbe,g);
    box(x+w*.26,y+.11+h*.65,z+d*.478,w*.22,h*.27,.018,white,g);
  }
  function bollard(x,z){
    cylinder(x,.46,z,.19,.92,yellow);
    for(const y of [.35,.67])cylinder(x,y,z,.2,.13,ink);
  }
  function stripes(x,z,width){
    box(x,.014,z,width,.021,.57,ink);
    for(let i=.28;i<width-.18;i+=.57)box(x-width/2+i,.031,z,.28,.018,.55,yellow).rotation.y=-.36;
  }
  // Structural shell, raised foundation, clerestory and skylight trusses.
  box(0,-.55,0,39.5,.9,23.5,night);
  box(0,-.29,0,39.6,.12,23.6,blue);
  box(0,-.085,0,39.2,.16,23.2,0xc2d5e5);
  for(let i=-18;i<20;i+=2)box(i,.002,0,.022,.005,23,0xa2b8cc);
  for(let i=-10;i<12;i+=2)box(0,.002,i,39,.005,.022,0xa2b8cc);
  for(let i=-18;i<=18;i+=3){
    box(i,2.9,-11.24,2.99,5.8,.22,0xe4eff7);
    box(i,4.1,-11.1,2.79,1.98,.17,0x71b7de);
    for(const dx of [-.49,.49])box(i+dx,4.1,-11,.06,2,.075,white);
    box(i,4.12,-10.98,2.8,.085,.075,white);
    box(i,1.8,-11.04,2.76,.24,.14,blue);
    box(i-1.48,3,-11,.15,6,.47,navy);
    box(i,5.46,-10.85,1.92,.1,.54,white);
  }
  box(0,5.96,-11.16,39,.25,.6,navy);
  box(0,.6,-11.03,39,1.2,.23,navy);
  sign("W100",-13,3.98,-10.72,5.4,1.95,"#0067d6");
  sign("STORAGE",9,4.5,-10.72,5.2,1.46);
  for(const z of [-8,-3,2]){
    box(-19.33,1.48,z,.32,2.96,5,white);
    box(-19.1,1.1,z,.19,.35,5,blue);
    box(-19.12,1.64,z-2.37,.54,3.28,.25,navy);
    box(-19.33,2.98,z,.48,.14,5,steel);
  }
  // Segregated lanes and pedestrian crossings.
  box(0,.015,8.35,39.15,.023,6.16,0x647d97);
  for(const z of [5.4,11.3])box(0,.04,z,39,.02,.1,white);
  for(let x=-18;x<19;x+=2)box(x,.04,8.45,1.06,.02,.105,white);
  for(let z=5.75;z<11.2;z+=.55)box(-12,.053,z,2.06,.018,.29,white);
  for(const x of [-18,-16,-14,-10,-8,-6]){bollard(x,5);box(x+.92,.67,5,1.9,.096,.105,yellow);}
  for(const z of [.48,4.3])box(2,.019,z,31,.026,.13,yellow);
  for(let x=-12;x<18;x+=2)box(x,.028,2.5,1,.016,.075,white);
  region="LINE";
  box(-10.1,.018,-5.22,17.4,.035,10.06,0x97b6ce);
  stripes(-10.1,-.28,17.4);
  // Overhead travelling crane with a two-leg hook.
  for(const x of [-18,-2]){
    box(x,3.1,-8.6,.34,6.2,.45,navy);
    box(x,.63,-8.6,.51,1.26,.59,yellow);
    beam([x,4.85,-8.6],[x+(x<-10?1:-1),6,-8.6],.18,navy);
  }
  box(-10,6.25,-8.6,16.9,.6,.58,yellow);
  box(-10,6.57,-8.6,16.9,.075,.67,orange);
  for(let i=0;i<5;i++)box(-5+i*.32,6.26,-8.29,.15,.55,.05,ink).rotation.z=-.42;
  box(-10,6,-8.28,1.4,.79,.72,night);
  for(const dx of [-.29,.29])cylinder(-10+dx,5,-8.17,.045,2,ink);
  box(-10,4,-8.17,.9,.52,.52,yellow);
  for(const x of [-17,-12,-7,-3]){
    box(x,1.3,-9.6,1.96,2.6,1.37,white);
    box(x,1.5,-8.88,1.6,1.43,.075,navy);
    for(let j=0;j<4;j++)box(x,1.18+j*.22,-8.82,1.31,.1,.06,steel);
  }
  // Roller bed, guides, drive housings and four rotating pump assemblies.
  for(let i=-17;i<=-2;i+=1.5)for(const z of [-3.88,-2.36])box(i,.54,z,.15,1.08,.16,night);
  for(const z of [-4,-2.2]){
    box(-9.45,1.09,z,17.2,.39,.17,blue);
    box(-9.45,1.3,z,17.2,.065,.185,ice);
  }
  for(let i=0;i<60;i++)axle(-17.8+i*.282,1.12,-3.1,.24,1.77,i%3?steel:ice);
  for(const x of [-16,-10.7,-6.8]){
    box(x,.87,-1.47,1.38,1.74,1.05,white);
    box(x,1.6,-.93,1.09,.92,.16,night);
    box(x,1.6,-.83,.87,.61,.06,glass);
    for(let j=0;j<3;j++)box(x-.22+j*.21,1.54,-.784,.12,.17+j*.09,.037,0x5ef3d8);
    cylinder(x+.48,2.18,-1.46,.11,.95,night);
    cylinder(x+.48,2.76,-1.46,.18,.39,teal);
  }
  region="VISION";
  for(const z of [-4.26,-1.94]){
    box(-3.6,1.73,z,1.77,3.4,.44,white);
    box(-3.6,1.69,z,1.34,2.9,.49,teal);
    box(-3.6,2.79,z+.27,.94,.46,.12,ink);
  }
  box(-3.6,3.68,-3.1,1.85,.56,2.92,white);
  box(-3.6,4.01,-3.1,1.58,.12,2.37,teal);
  sign("QC 01",-3.6,2.8,-1.589,1.1,.39);
  region="HEALTH";
  // Maintenance skid with twin pressure tanks and a flanged pump.
  box(-16,.15,2.48,5.7,.3,4.42,navy);
  for(const x of [-17.62,-15.78]){
    cylinder(x,1.95,1.63,1.6,3.45,ice);
    for(const y of [.5,2.83,3.58])cylinder(x,y,1.63,1.66,.19,blue);
    cylinder(x,3.81,1.63,.43,.42,steel);
    cylinder(x,4.05,1.63,.58,.1,ink);
    cylinder(x,2.32,2.48,.21,2.95,teal);
    axle(x,3.8,2.1,.21,.9,teal);
  }
  for(const x of [-14.45,-13.75]){
    cylinder(x,1.31,1.8,.31,2.4,steel);
    axle(x,2.56,2.49,.34,1.77,teal);
    cylinder(x,1.65,3.32,.34,1.85,teal);
    cylinder(x,1.43,3.32,.61,.18,white);
  }
  axle(-15.53,1.17,3.48,1.48,1.32,blue);
  axle(-15.53,1.17,4.22,1.12,.24,night);
  axle(-15.53,1.17,4.39,.57,.17,steel);
  sign("P17",-15.53,1.2,4.5,.8,.31);
  region="TRUCK";
  stripes(10,5.25,16);
  for(const x of [2,6,10,14,18])bollard(x,4.74);
  batch();
  // Pose articulated arms relative to their shoulder joints.
  region="LINE";
  const arms=[-14.4,-8.25].map(x=>{
    const base=group(x,0,-6.1);
    cylinder(0,.27,0,2.1,.54,night,base);
    cylinder(0,.72,0,1.66,.47,orange,base);
    const turret=group(0,1,0,base);
    cylinder(0,.3,0,1.33,.68,orange,turret);
    const upper=group(0,.74,0,turret);
    const elbow=group(0,2.72,0,upper),wrist=group(0,2.62,0,elbow);
    for(const [joint,len] of [[upper,2.72],[elbow,2.62],[wrist,0]]){
      const size=len?1.14:.69;
      cylinder(0,0,0,size,size,orange,joint).rotation.z=Math.PI/2;
      for(const side of [-1,1]){
        cylinder(side*size*.53,0,0,size*.74,.13,night,joint).rotation.z=Math.PI/2;
        cylinder(side*size*.61,0,0,size*.43,.08,steel,joint).rotation.z=Math.PI/2;
      }
      if(len){
        box(0,len/2,0,.74,len,.68,orange,joint);
        box(0,len/2,-.37,.35,len*.68,.12,night,joint);
        box(.39,len/2,0,.055,len*.46,.26,yellow,joint);
      }
    }
    cylinder(0,-.52,0,.47,.71,ink,wrist);
    box(0,-.92,0,.99,.23,.55,night,wrist);
    for(const side of [-1,1])box(.45*side,-1.23,0,.14,.53,.42,steel,wrist);
    return {turret,upper,elbow,wrist};
  });
  const finish=new Set();
  const pumps=Array.from({length:4},()=>{
    const g=group(0,1.26,-3.1);
    box(0,.11,0,1.72,.22,1.33,night,g);
    finish.add(axle(0,.67,0,1.02,1.01,blue,g));
    axle(0,.67,.54,.73,.11,ice,g);
    axle(0,.67,.64,.43,.21,navy,g);
    cylinder(0,1.26,0,.36,.48,steel,g);
    finish.add(cylinder(0,1.5,0,.63,.1,blue,g));
    return g;
  });
  region="VISION";
  const scanner=box(-3.6,2.75,-3.1,.06,.062,2.14,0x24fce8);
  region="TRUCK";
  const lorry=group(0,0,8.35);
  box(9,1.2,0,16.9,.38,3.54,night,lorry);
  box(7.21,1.48,0,13.43,.25,3.84,ice,lorry);
  for(const x of [2.4,4,5.6,12.7,16.6]){
    for(const side of [-1,1]){
      axle(x,.79,side*1.6,1.48,.65,ink,lorry);
      axle(x,.79,side*1.94,.97,.06,steel,lorry);
      axle(x,.79,side*1.99,.64,.08,ice,lorry);
      axle(x,.79,side*2.045,.35,.08,navy,lorry);
    }
  }
  box(16.05,2.7,0,3.7,2.56,3.66,blue,lorry);
  box(16.3,3.12,0,3.34,1.15,3.75,night,lorry);
  box(16,3.16,0,1.98,.97,3.81,glass,lorry);
  box(16.7,3.18,0,.12,1.15,3.84,night,lorry);
  box(15.85,3.92,0,3.7,.42,3.87,blue,lorry);
  box(15.56,4.24,0,2.94,.34,3.61,blue,lorry);
  box(17.91,1.87,0,.17,1.18,2.18,ink,lorry);
  box(18,1.13,0,.27,.39,3.71,steel,lorry);
  for(let i=0;i<4;i++)box(18.01,1.5+i*.25,0,.12,.06,2.08,steel,lorry);
  for(const side of [-1,1]){
    box(17.95,1.69,1.41*side,.15,.45,.58,white,lorry);
    box(17.35,3.06,side*2.1,.31,.8,.25,night,lorry);
    for(let i=0;i<13;i++)box(1+i,1.45,side*1.93,.62,.14,.035,i%2?orange:white,lorry);
    box(9,.88,side*1.52,4.18,.74,.5,steel,lorry);
  }
  // An electric forklift on the outbound road.
  const fork=group(-6.3,0,8.1);
  box(0,.77,0,3.24,1.12,1.84,yellow,fork);
  box(-1.37,1.38,0,.78,.7,1.78,orange,fork);
  box(-.34,1.5,0,.89,.45,.98,night,fork);
  for(const side of [-1,1]){
    for(const x of [-1.04,1.02]){
      axle(x,.56,side*.86,.98,.44,ink,fork);
      axle(x,.56,side*1.11,.57,.09,ice,fork);
      box(x,2.17,side*.76,.13,2.3,.14,ink,fork);
    }
    box(1.7,1.81,side*.64,.21,3.48,.18,navy,fork);
    box(2.77,.46,side*.57,2.15,.12,.19,navy,fork);
  }
  box(0,3.37,0,2.52,.23,1.97,yellow,fork);
  cylinder(-.81,3.62,.35,.26,.31,orange,fork);
  crate(2.91,.54,0,1.88,1.4,1.68,0xd39853,fork);
  const machines=batch(true);
  const cell=i=>[.5+i%W*.75,-9.87+Math.floor(i/W)*.8];
  function racks(s){
    stockGroup?.dispose();
    region="STOCK";
    const racks=s.layout.flatMap((v,i)=>v==="rack"?[i]:[]);
    for(const [slot,i] of racks.entries()){
      const [x,z]=cell(i);
      for(const dx of [-.35,.35])for(const dz of [-.372,.372])box(x+dx,1.68,z+dz,.052,3.36,.052,navy);
      for(let j=0;j<3;j++){
        const y=.32+j*1.07;
        box(x,y,z,.77,.12,.8,orange);
        if(slot+j*racks.length<s.plant.stock){
          crate(x,y+.06,z,.669,.73,.691,[0xd6974d,0xefbc73,0x2d99ca,0xd88d40,0x00a196][(i+j)%5]);
        }
      }
    }
    region="FLEET";
    s.layout.forEach((v,i)=>{
      const [x,z]=cell(i);
      if(v==="charger"||v==="door")box(x,.09,z,.7,.15,.77,v==="door"?teal:blue);
    });
    if(s.plant.blocked){
      const [x,z]=cell(aisle);
      box(x,.49,z,.75,.9,.72,red);box(x,.67,z,.76,.18,.74,white);
    }
    region="VISION";
    box(-3.6,4.23,-3.1,.96,.29,.45,s.plant.hold?red:teal);
    region="HEALTH";
    cylinder(-14,3.02,2.04,.34,.64,s.plant.broken?red:teal);
    region="LINE";
    for(const x of [-14,-8])box(x,6.65,-8.6,1.38,.22,.33,s.plant.broken?red:teal);
    region="TRUCK";
    for(let i=0;i<Math.min(s.plant.picked,14);i++){
      crate(3.82+(i%7)*1.76,.03,3.44+Math.floor(i/7)*1.14,1.43,.98,.96,0xf0af57);
    }
    stockGroup=batch();
  }
  let truckLoad,departure=-1;
  function load(s){
    truckLoad?.dispose();
    region="TRUCK";
    const [w,h]=s.vehicle==="Van"?[10,5]:s.vehicle==="Container"?[30,5]:[34,6];
    const manifest=s.cargo.length?s.cargo:Array.from({length:Math.min(33,s.plant.loaded)},(_,i)=>({x:i%11*3,y:Math.floor(i/11)*2,w:3,h:2,z:3,id:i}));
    for(const p of manifest){
      const base=manifest.find(q=>q.id===p.on);
      const dx=s.cargo.length?13.25/w:.4,dz=s.cargo.length?3.7/h:.62;
      crate(13.81-(p.x+p.w/2)*dx,1.61+(base?base.z*.4+.11:0),(p.y+p.h/2)*dz-1.85,
        p.w*dx-.04,p.z*.4,p.h*dz-.03,[teal,blue,orange,0x8e78ce][p.id%4],lorry);
    }
    truckLoad=batch(true);
  }
  function fleet(cells){
    vehicles?.dispose();
    agents=robots(cells);tick=0;previous=agents.map(b=>b.at);
    region="FLEET";
    for(const b of agents){
      const [x,z]=cell(b.at),g=group(x,.04,z);
      box(0,.17,0,.65,.26,.68,night,g);
      box(0,.34,0,.69,.19,.68,blue,g);
      box(0,.46,0,.54,.1,.56,white,g);
      box(0,.32,.35,.56,.11,.055,0x30ffe1,g);
      b.body=g;b.payload=group(0,.52,0,g);
      crate(0,0,0,.55,.44,.55,yellow,b.payload);
    }
    vehicles=batch(true);
  }
  function sync(s,transition=true){
    if(!transition)departure=-1;
    const changed=!layout||layout.join()!==s.layout.join();
    if(changed){layout=s.layout;fleet(layout);}
    if(!plant||changed||["stock","picked","broken","blocked","hold"].some(k=>plant[k]!==s.plant[k]))racks(s);
    if(transition&&plant&&plant.shipped<s.plant.shipped)departure=0;
    if(departure<0||s.plant.loaded){departure=-1;lorry.position.x=0;load(s);}
    if(product!==s.product.color){
      product=s.product.color;
      machines.repaint(finish,new T.Color({"#00b6a8":teal,"#e87b00":orange}[product]??blue));
    }
    plant=s.plant;cargo=s;
    if(playback&&!transition){
      if(follow&&fit)reset();
      flowTime=plant.step;
      moveTime=0;
      pose(0);
    }
    draw();
  }
  // Project the station anchors with the same camera as the meshes.
  const anchors={LINE:[-13.5,5.5,-5.7],VISION:[-3.6,4.7,-3.1],STOCK:[9,5.1,-7.4],
    HEALTH:[-15.5,4.6,1.9],FLEET:[6,.8,1.67],TRUCK:[13.5,4.3,8.35]};
  let width=0,height=0,fit=0;
  function draw(reposition=true){
    if(!plant||!width||!visible||signal.aborted)return;
    renderer.render(scene,camera);
    if(!reposition||!pin)return;
    const used=[];
    for(const [key,xyz] of Object.entries(anchors)){
      const el=pin(key);
      point.set(...xyz).project(camera);
      const hw=el.offsetWidth/2,x=clamp((point.x+1)*width/2,hw+4,width-hw-4);
      const offset=width<500?({LINE:24,STOCK:20,VISION:3,HEALTH:-8,TRUCK:-21}[key]??9):9;
      const y=(1-point.y)*height/2-offset;
      const hidden=point.z>1||Math.abs(point.x)>1||y<38||y>height-22||
        used.some(([a,b,c])=>Math.abs(a-x)<c+hw+3&&Math.abs(y-b)<(width<500?26:32));
      el.style.visibility=hidden?"hidden":"visible";
      if(!hidden){
        el.style.left=x+"px";el.style.top=y+"px";
        used.push([x,y,hw]);
      }
    }
  }
  // Follow the current operation during playback. Orbiting hands control
  // to the viewer until Reset view. Seeking alone keeps the full cutaway.
  let follow=true;
  const shots={Maintenance:[-10,2,1],Production:[-8,2,-3],Quality:[-4,2,-2],Picking:[6,2,-3],Dispatch:[5,1.5,5]};
  const aim=new T.Vector3(),eye=new T.Vector3();
  if(playback)controls.addEventListener("start",()=>{follow=false;});
  function followStation(dt){
    if(!follow||!fit||reduced)return;
    const target=shots[playback.station];
    aim.set(...(target||[0,1.5,0]));
    eye.set(13,38,58).normalize().multiplyScalar(fit*(target ? 0.73 : 1)).add(aim);
    const blend=1-Math.exp(-dt*2.7);
    controls.target.lerp(aim,blend);
    camera.position.lerp(eye,blend);
    controls.update();
  }
  function reset(){
    follow=true;
    controls.target.set(0,1.5,0);
    camera.position.set(13,40,58);
    camera.lookAt(controls.target);
    controls.update();
    // Fit the initial cutaway including the front edge and station names.
    const delta=camera.position.clone().sub(controls.target).normalize();
    camera.updateMatrixWorld();
    fit=0;
    for(const x of [-19.8,19.8])for(const z of [-11.8,11.8])for(const y of [-1,z<0?7:4]){
      const v=new T.Vector3(x,y,z).sub(controls.target).applyQuaternion(camera.quaternion.clone().invert());
      fit=Math.max(fit,v.z+Math.max(Math.abs(v.x)/camera.aspect/.954,Math.abs(v.y)/.876)/Math.tan(camera.fov*Math.PI/360));
    }
    camera.position.copy(controls.target).addScaledVector(delta,fit);
    controls.minDistance=fit*.32;controls.maxDistance=fit*1.35;
    controls.update();draw();
  }
  function zoom(factor){
    const d=camera.position.clone().sub(controls.target);
    camera.position.copy(controls.target).addScaledVector(d,1/factor);
    controls.update();draw();
  }
  const size=new ResizeObserver(()=>{
    width=canvas.clientWidth;height=canvas.clientHeight;
    if(!width||!height)return;
    renderer.setSize(width,height,false);
    camera.aspect=width/height;camera.updateProjectionMatrix();reset();
  });
  size.observe(canvas);
  const visibility=new IntersectionObserver(([entry])=>{visible=entry.isIntersecting;if(visible)draw();});
  visibility.observe(canvas);
  const ray=new T.Raycaster();
  let pointer;
  canvas.addEventListener("pointerdown",e=>{pointer=e.isPrimary?[e.clientX,e.clientY]:null;},{signal});
  canvas.addEventListener("pointerup",e=>{
    if(!open||!pointer||Math.hypot(e.clientX-pointer[0],e.clientY-pointer[1])>5)return;
    const r=canvas.getBoundingClientRect();
    ray.setFromCamera(new T.Vector2((e.clientX-r.left)*2/r.width-1,1-(e.clientY-r.top)*2/r.height),camera);
    const hit=ray.intersectObjects(scene.children,false).find(h=>h.object.userData.keys);
    const key=hit?.object.userData.keys[hit.instanceId];
    if(key)open(key);
  },{signal});
  const reduced=matchMedia("(prefers-reduced-motion: reduce)").matches;
  function animate(ms){
    frame=requestAnimationFrame(animate);
    if(playback?!playback.playing:document.body.hasAttribute("data-order-replay"))return;
    if(!plant||!visible||document.hidden||ms-lastDraw<(width<600?68:40))return;
    if(reduced&&lastDraw&&departure<0)return;
    const dt=Math.min(.15,(ms-lastDraw)/1000)*(playback?.speed??1);
    lastDraw=ms;
    if(playback)followStation(dt);
    pose(dt);draw(false);
  }
  function pose(dt){
    if(!plant.broken&&(!plant.configured||plant.pending>0))flowTime+=dt;
    arms.forEach(({turret,upper,elbow,wrist},i)=>{
      const t=flowTime*1.6+i*Math.PI;
      turret.rotation.y=Math.sin(t)*.49;
      upper.rotation.x=.09+Math.cos(t)*.105;
      elbow.rotation.x=1.44+Math.cos(t)*.064;
      wrist.rotation.x=-upper.rotation.x-elbow.rotation.x;
    });
    pumps.forEach((g,i)=>{g.position.x=-17.4+(flowTime*1.14+i*3.84)%15.36;});
    scanner.position.y=2.38+Math.sin(flowTime*4)*.68;
    moveTime+=dt;
    if(moveTime>=.57){
      moveTime=0;previous=agents.map(b=>b.at);
      if(!plant.hold)advance(agents,layout,plant.blocked,tick++);
    }
    agents.forEach((b,i)=>{
      const [x,z]=cell(b.at),[fromX,fromZ]=cell(previous[i]);
      b.body.position.set(fromX+(x-fromX)*moveTime/.57,.04,fromZ+(z-fromZ)*moveTime/.57);
      b.payload.scale.setScalar(b.job==="deliver"?.98:0);
    });
    if(departure>=0){
      departure+=dt;
      lorry.position.x=departure*departure*7;
      if(departure>1.8){departure=-1;lorry.position.x=0;load(cargo);}
      truckLoad.update();
    }
    vehicles.update();machines.update();
  }
  controls.addEventListener("change",()=>{if(!playback?.playing||!follow)draw();});
  frame=requestAnimationFrame(animate);
  signal.addEventListener("abort",()=>{
    cancelAnimationFrame(frame);visibility.disconnect();size.disconnect();controls.dispose();
    for(const b of [...batches])b.dispose();
    for(const m of labels){m.material.map.dispose();m.material.dispose();m.geometry.dispose();}
    sun.shadow.dispose();cube.dispose();round.dispose();paint.dispose();renderer.dispose();
  },{once:true});
  return {sync,zoom,reset,draw};
}
