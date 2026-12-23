import {W,H,aisle,bin,vehicles,balance,clamp} from "./engine.mjs";
const blue="#0070f2",mint="#00b6a8",deep="#174477",gold="#e87b00",red="#d13550";
export const colors=[blue,mint,"#6757d6","#0e8cc4",gold,deep];
export function surface(canvas,w,h){
  if(canvas.width!==w*2 || canvas.height!==h*2){canvas.width=w*2;canvas.height=h*2;}
  const c=canvas.getContext("2d",{willReadFrequently:true});c.setTransform(2,0,0,2,0,0);c.clearRect(0,0,w,h);
  c.font="bold 13px system-ui";c.lineJoin="round";c.lineCap="round";
  return c;
}
export function point(canvas,e,w,h){
  const r=canvas.getBoundingClientRect();
  return [(e.clientX-r.left)*w/r.width,(e.clientY-r.top)*h/r.height];
}
function rect(c,x,y,w,h,color,r=0){
  c.fillStyle=color;c.beginPath();c.roundRect(x,y,w,h,r);c.fill();
}
function label(c,s,x,y,color=deep){c.fillStyle=color;c.fillText(s,x,y);}
function line(c,a,b,color,width=1){
  c.strokeStyle=color;c.lineWidth=width;c.beginPath();c.moveTo(...a);c.lineTo(...b);c.stroke();
}
export function drawFloor(canvas,s,bots=[],selected=-1){
  const u=32,c=surface(canvas,W*u,H*u);
  c.fillStyle="#eaf3fc";c.fillRect(0,0,W*u,H*u);
  s.layout.forEach((v,i)=>{
    const x=i%W*u,y=Math.floor(i/W)*u,block=i===aisle && s.plant.blocked;
    rect(c,x+1,y+1,30,30,block?red:({rack:deep,door:mint,charger:"#6757d6"})[v]||"#fff",3);
    if(v==="rack"){
      for(let j=0;j<3;j++)rect(c,x+5+8*j,y+6,6,20,colors[(i+j)%4],1);
      rect(c,x+3,y+22,26,2,"#fdb543");
    }
    if(i===aisle||v==="door"||v==="charger") label(c,i===aisle?"A12":v==="door"?"D":"+",
      x+(i===aisle?3:11),y+21,block||v?"white":blue);
    if(i===selected){c.strokeStyle=gold;c.lineWidth=3;c.strokeRect(x+2,y+2,28,28);}
  });
  const xy=i=>[(i%W+.5)*u,(Math.floor(i/W)+.5)*u];
  for(const b of bots){
    let prev=xy(b.at);
    for(const n of b.path){const to=xy(n);line(c,prev,to,"#009e9940",3);prev=to;}
  }
  for(const b of bots){
    const [x,y]=xy(b.at);
    rect(c,x-13,y-12,26,24,b.battery<18?red:b.job==="deliver"?gold:blue,8);
    label(c,String(b.id+1),x-(b.id<9?4:8),y+4,"white");
    rect(c,x-9,y+7,18*b.battery/100,2,"white");
  }
}

// Orthographic projection. Each mesh is made from convex polygons with
// back-face culling and depth ordering. Dragging rotates the scene in space.
function scene(canvas,yaw,pitch,size,center){
  const c=surface(canvas,880,420),faces=[];
  const co=Math.cos(yaw),si=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch);
  const project=([x,y,z])=>{
    x-=center[0];y-=center[1];z-=center[2];
    const d=y*co+x*si;
    return [440+(x*co-y*si)*size,213+(d*sp-z*cp)*size,d*cp+z*sp];
  };
  function face(points,color,light){
    const verts=points.map(project);
    faces.push({verts,color,light,depth:verts.reduce((n,p)=>n+p[2],0)/verts.length});
  }
  function box(x,y,z,w,h,d,color){
    const a=[x,y,z],b=[x+w,y,z],e=[x+w,y+h,z],f=[x,y+h,z];
    const up=p=>[p[0],p[1],p[2]+d];
    const sides=si>=0?[[b,e]]:[[f,a]];
    sides.push(co>=0?[e,f]:[a,b]);
    for(const [p,q] of sides)face([p,q,up(q),up(p)],color,p[0]===q[0]?.32:.16);
    face([a,b,e,f].map(up),color,0);
  }
  function cylinder(x,y,z,l,r,color){
    const ring=Array.from({length:28},(_,i)=>[x,y+Math.cos(i*Math.PI/14)*r,z+Math.sin(i*Math.PI/14)*r]);
    const end=ring.map(p=>[p[0]+l,p[1],p[2]]);
    for(let i=0;i<28;i++){
      const n=(i+1)%28;face([ring[i],ring[n],end[n],end[i]],color,.23-.21*Math.sin(i*Math.PI/14));
    }
    face(si>=0?end:ring,color,.24);
  }
  function finish(){
    faces.sort((a,b)=>a.depth-b.depth);
    for(const {verts,color,light} of faces){
      c.beginPath();for(const [x,y] of verts)c.lineTo(x,y);c.closePath();
      c.fillStyle=color;c.fill();
      if(light){c.fillStyle="rgba(4,26,63,"+light+")";c.fill();}
      c.strokeStyle="#fff6";c.lineWidth=.55;c.stroke();
    }
  }
  return {c,box,cylinder,finish,project};
}
export function hall(canvas,s,angle){
  const {box,finish}=scene(canvas,angle,.64,28,[12,7,1]);
  for(let i=0;i<W*H;i++){
    const x=i%W,y=Math.floor(i/W),v=s.layout[i];
    box(x,y,-.15,1,1,.15,i===aisle&&s.plant.blocked?red:"#d3e6fb");
    if(v==="rack"){
      for(let j=0;j<3;j++){
        box(x+.05,y+.03,j*.83,.9,.94,.12,deep);
        box(x+.11,y+.08,j*.83+.12,.78,.84,.64,colors[(i+j)%4]);
      }
    }else if(v)box(x+.05,y+.05,0,.9,.9,.5,v==="door"?mint:"#6757d6");
  }
  finish();
}
export function pump(canvas,p,angle,split){
  const {box,cylinder,finish}=scene(canvas,angle,.4,split?40:54,[6,2,2.4]);
  const m=split?2.3:0,r=1.36+p.motor*.047,metal=p.steel?"#acc5d5":"#365b83";
  box(-.1,-.35,-.3,12.5,4.7,.44,deep);
  for(const y of [0,3.55])box(.25,y,.15,11.7,.48,.25,metal);
  for(const x of [1,4,8,10])box(x,.25,.37,.57,3.5,1.05,metal);
  cylinder(.4-m,2,2.7,4.9,r,p.color);
  for(let j=0;j<12;j++){
    const a=j*Math.PI/6;box(1-m,1.9+r*Math.cos(a),2.6+r*Math.sin(a),3.7,.19,.19,p.color);
  }
  box(2-m,1.1,2.7+r,1.8,1.8,.74,metal);
  cylinder(5.3-m,2,2.7,2.75+m*2,.4,"#9baabb");
  cylinder(5.8,2,2.7,1.1,.94,gold);
  cylinder(7.5+m,2,2.7,2.8,2.1,metal);
  cylinder(8+m,2,2.7,1.9,2.29,p.color);
  cylinder(10.3+m,2,2.7,1.5,.87,metal);
  cylinder(11.8+m,2,2.7,.32,1.42,p.color);
  cylinder(12.12+m,2,2.7,.1,.79,"#09284d");
  box(8.35+m,1.38,4,1.25,1.25,1.9,metal);
  box(8+m,1,5.9,2,2,.22,p.color);
  finish();
}
export function truck(canvas,s,angle,selected){
  const [w,h]=vehicles[s.vehicle],scale=Math.min(36,790/(w+9));
  const {box,cylinder,finish}=scene(canvas,angle,.49,scale,[(w-5)/2,h/2,1.5]);
  box(-6,0,-1,w+6,h,1,deep);
  box(-5.95,.08,0,5.4,h-.16,5.3,blue);
  box(-5.1,.01,2.6,3,h-.02,1.95,"#062e57");
  box(-6.02,.04,2.55,.18,h-.08,2,"#8acfff");
  box(-6.18,.2,.4,.25,h-.4,.65,"#b6d6ee");
  for(const x of [-4,w*.7,w*.88]){
    for(const y of [-.35,h-.35]){
      box(x-1,y,-2.1,2,.7,2,"#192e48");
      box(x-.5,y-.1,-1.7,1,.9,1,"#809ab4");
    }
  }
  for(let x=0;x<w;x++)box(x,0,0,1,h,.13,"#abc9db");
  for(const p of s.cargo){
    const color=p.id===selected?gold:colors[p.id%4];
    box(p.x+.04,p.y+.04,.14,p.w-.08,p.h-.08,.3,"#bd894c");
    box(p.x+.08,p.y+.08,.44,p.w-.16,p.h-.16,p.z,color);
    box(p.x+p.w/2-.08,p.y+.07,.44,.16,p.h-.14,p.z+.02,"#ffffff");
  }
  finish();
}
export function plan(canvas,s,selected){
  const [w,h]=vehicles[s.vehicle],u=800/w,c=surface(canvas,800,u*h);
  rect(c,0,0,800,h*u,"#dbeaf8");
  for(let x=0;x<w;x++)for(let y=0;y<h;y++)rect(c,x*u+1,y*u+1,u-2,u-2,"#fff");
  for(const p of s.cargo){
    rect(c,p.x*u+1,p.y*u+1,p.w*u-2,p.h*u-2,p.id===selected?gold:colors[p.id%4],4);
    label(c,"P"+p.id,(p.x+p.w/2)*u-12,(p.y+p.h/2)*u+4,"white");
  }
  const b=balance(s.cargo,s.vehicle);
  if(b.kg){c.strokeStyle="white";c.lineWidth=3;c.beginPath();c.arc(b.x*u,b.y*u,8,0,7);c.fillStyle=red;c.fill();c.stroke();}
}
export function chart(canvas,values,limit){
  const c=surface(canvas,720,240),top=Math.max(10,...values)*1.12;
  const xy=(v,i)=>[35+i*658/Math.max(1,values.length-1),211-v*190/top];
  for(let i=0;i<=4;i++){
    const y=211-i*47.5;line(c,[35,y],[700,y],"#d6e4f0");label(c,(top*i/4).toFixed(1),2,y+3);
  }
  if(limit)line(c,xy(limit,0),[700,xy(limit,0)[1]],red,2);
  values.forEach((v,i)=>{
    const a=xy(v,i);if(i)line(c,xy(values[i-1],i-1),a,blue,3);
    rect(c,a[0]-4,a[1]-4,8,8,limit&&v>=limit?red:blue,4);
  });
}

// Spherical projection with a clipped back hemisphere. The outlines are
// intentionally schematic, routes interpolate between points on the sphere.
const land=[
  [[-168,65],[-142,71],[-116,69],[-85,73],[-59,54],[-76,44],[-82,26],[-99,17],[-79,9],[-91,12],[-108,21],[-125,42],[-131,55]],
  [[-81,9],[-62,11],[-48,1],[-34,-7],[-48,-27],[-67,-55],[-75,-40],[-71,-18]],
  [[-17,15],[-7,36],[12,37],[34,30],[43,11],[51,11],[41,-12],[35,-26],[19,-35],[12,-12],[8,4],[-14,6]],
  [[-9,36],[-9,44],[1,51],[11,55],[6,61],[26,71],[41,66],[64,72],[104,76],[168,66],[179,55],[138,48],[128,37],[119,25],[103,10],[99,20],[80,9],[68,25],[56,25],[44,12],[32,33],[21,40],[14,45]],
  [[113,-22],[128,-12],[141,-16],[147,-11],[154,-29],[145,-39],[133,-32],[115,-35]],
  [[-53,60],[-72,76],[-37,83],[-16,77],[-42,60]]
];
export function globe(canvas,s,angle,phase){
  const c=surface(canvas,780,430),R=189,rad=Math.PI/180;
  const project=([lon,lat])=>{
    const a=lon*rad+angle,b=lat*rad,x=Math.cos(b)*Math.sin(a),z=Math.cos(b)*Math.cos(a);
    return [390+R*x,215-R*(Math.sin(b)*.92-z*.39),z*.92+Math.sin(b)*.39];
  };
  const g=c.createRadialGradient(320,130,5,390,215,R);
  g.addColorStop(0,"#1586d9");g.addColorStop(.9,"#024285");g.addColorStop(1,"#081e45");
  c.fillStyle=g;c.beginPath();c.arc(390,215,R,0,7);c.fill();
  function stroke(points,color,width=1){
    let prev;for(const p of points){const next=project(p);if(prev&&prev[2]>=0&&next[2]>=0)line(c,prev,next,color,width);prev=next;}
  }
  for(let i=-180;i<180;i+=15)stroke(Array.from({length:91},(_,j)=>[i,j*2-90]),"#72d4ff46");
  for(let i=-75;i<=75;i+=15)stroke(Array.from({length:181},(_,j)=>[j*2-180,i]),"#72d4ff46");
  for(const poly of land){
    const ps=[...poly,poly[0]].flatMap((a,i)=>i===poly.length?[]:Array.from({length:20},(_,n)=>a.map((v,k)=>v+(poly[(i+1)%poly.length][k]-v)*n/20)));
    stroke(ps,"#70efe8",2);
  }
  const start=s.plant.detour?[4.5,51.9]:[10,53.55];
  for(const [name,lon,lat] of [["New York",-74,40],["São Paulo",-46,-23],["Singapore",104,1],["Dubai",55,25]]){
    const path=Array.from({length:101},(_,i)=>[start[0]+(lon-start[0])*i/100,start[1]+(lat-start[1])*i/100+11*Math.sin(i*Math.PI/100)]);
    const closed=s.plant.closed&&!s.plant.detour;
    stroke(path,closed?"#ff7993":"#fdc75c",2.4);
    const [x,y,z]=project(path.at(-1));if(z>0){rect(c,x-4,y-4,8,8,"white",4);label(c,name,x-20,y+20,"#fff");}
    if(!closed){const [a,b,d]=project(path[Math.floor(phase%100)]);if(d>0)rect(c,a-5,b-5,10,10,"white",5);}
  }
  const [x,y,z]=project(start);if(z>0){rect(c,x-6,y-6,12,12,"#ffbd36",6);label(c,s.plant.detour?"Rotterdam":"Hamburg",x-20,y-12,"white");}
}
