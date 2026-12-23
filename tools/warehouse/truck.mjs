import {vehicles} from "./engine.mjs";

// Convex faces with a per-pixel depth test. A long deck and a near wheel
// can overlap in projection even when their centres are far apart.
const buffers=new WeakMap();
function renderer(canvas,yaw,length,width,front,roof,ground){
  const W=1760,H=840;
  const ctx=canvas.getContext("2d");
  let buf=buffers.get(canvas);
  if(!buf){
    canvas.width=W;canvas.height=H;
    buf={ids:new Uint8Array(W*H),image:ctx.createImageData(W,H),depth:new Float32Array(W*H)};
    buffers.set(canvas,buf);
  }
  let id=0;
  const {image,depth,ids}=buf,pixels=new Uint32Array(image.data.buffer);
  ids.fill(0);pixels.fill(0);depth.fill(-Infinity);
  const c=Math.cos(yaw),s=Math.sin(yaw),pitch=.36,cp=Math.cos(pitch),sp=Math.sin(pitch);
  const L=length-front,B=width+1;
  const scale=Math.min(1640/(L*Math.abs(c)+B*Math.abs(s)),
    756/((L*Math.abs(s)+B*Math.abs(c))*sp+(roof-ground)*cp));
  function project([x,y,z]){
    x-=(length+front)/2;y-=width/2;z-=(roof+ground)/2;
    const d=x*s+y*c;
    return [W/2+(x*c-y*s)*scale,H/2+(d*sp-z*cp)*scale,d*cp+z*sp];
  }
  // Invert the orthographic projection on the load floor (z = 0).
  const [ox,oy]=project([0,0,0]);
  function deck(px,py){
    const a=(px-ox)/scale,b=(py-oy)/(scale*sp);
    return [a*c+b*s,b*c-a*s];
  }
  const picker=map=>(x,y)=>x>=0&&y>=0&&x<W&&y<H?map[Math.floor(y)*W+Math.floor(x)]:0;
  const rgba=new Uint8ClampedArray(4),packed=new Uint32Array(rgba.buffer);
  function face(points,color,light=1,alpha=255){
    const verts=points.map(project);
    const rgb=parseInt(color.slice(1),16);
    rgba[0]=(rgb>>16)*light;rgba[1]=((rgb>>8)&255)*light;rgba[2]=(rgb&255)*light;rgba[3]=alpha;
    const ink=packed[0];
    const y0=Math.max(0,Math.ceil(Math.min(...verts.map(p=>p[1]))));
    const y1=Math.min(H,Math.ceil(Math.max(...verts.map(p=>p[1]))));
    for(let y=y0;y<y1;y++){
      let left=Infinity,right=-Infinity,z0,z1;
      for(let i=0,j=verts.length-1;i<verts.length;j=i++){
        const a=verts[j],b=verts[i];
        if((a[1]>y)===(b[1]>y))continue;
        const t=(y-a[1])/(b[1]-a[1]),x=a[0]+t*(b[0]-a[0]),z=a[2]+t*(b[2]-a[2]);
        if(x<left){left=x;z0=z;}
        if(x>right){right=x;z1=z;}
      }
      if(right<=left)continue;
      const start=Math.max(0,Math.ceil(left)),end=Math.min(W,Math.ceil(right)),dz=(z1-z0)/(right-left);
      let z=z0+(start-left)*dz;
      for(let k=y*W+start,stop=y*W+end;k<stop;k++,z+=dz){
        if(z>depth[k]){depth[k]=z;pixels[k]=ink;ids[k]=id;}
      }
    }
  }
  // Extrude an x/z profile along the axle direction.
  function profile(points,y,span,color){
    const near=points.map(([x,z])=>[x,y+(c>=0?span:0),z]);
    face(near,color,.89);
    for(let i=0;i<points.length;i++){
      const [x,z]=points[i],[u,v]=points[(i+1)%points.length];
      const dx=u-x,dz=v-z,n=Math.hypot(dx,dz);
      if(dz*s*cp-dx*sp<=0)continue;
      face([[x,y,z],[u,y,v],[u,y+span,v],[x,y+span,z]],color,.74-.33*dx/n-.11*dz/n);
    }
  }
  const box=(x,y,z,w,h,d,color)=>profile([[x,z],[x+w,z],[x+w,z+d],[x,z+d]],y,h,color);
  function round(x,y,z,r,span,color,n=36){
    profile(Array.from({length:n},(_,i)=>[x+r*Math.cos(i*2*Math.PI/n),z+r*Math.sin(i*2*Math.PI/n)]),y,span,color);
  }
  return {box,face,profile,round,identify:n=>{id=n;},project,deck,hit:picker(ids),snapshot:()=>picker(ids.slice()),finish:()=>ctx.putImageData(image,0,0)};
}

export function truck(canvas,{vehicle,cargo},angle,selected,preview){
  // One grid cell is 40 cm. The top of the usable load floor is z=0.
  const [w,h]=vehicles[vehicle],van=vehicle==="Van",container=vehicle==="Container";
  const front=van?-5.7:-7.5,roof=van?4.65:6.25,ground=van?-2.65:-3.55;
  const {box,face,profile,round,finish,identify,project,deck,hit,snapshot}=renderer(canvas,angle,w,h,front,10.8,ground);
  const navy="#16345a",steel="#7691ab",silver="#c2d6e5",white="#f5fbff",blue="#0675ec",glass="#123450",tire="#202d40";
  const radius=van?.94:1.26,axles=van?[front+2.35,w-2.7]:[front+2.85,2.1,w-9.6,w-6.3,w-3];
  // Soft contact shadows on the ground, independent of the canvas background.
  for(let i=10;i>=0;i--){
    const r=i*.115,floor=ground-.002*i;
    face([[front-r,-r,floor],[w+r,-r,floor],[w+r,h+r,floor],[front-r,h+r,floor]],navy,1,48-i*4);
  }
  box(front+.3,.7,-1.34,w-front-.65,h-1.4,.84,navy);
  box(0,0,-.52,w,h,.45,container?"#127e90":"#34567a");
  for(let x=0;x<w;x++){
    box(x,.105,-.06,.975,h-.21,.06,x%2?"#b7ccdc":"#c3d6e3");
  }
  for(const side of [0,h-.1]){
    box(0,side,-.16,w,.1,.18,silver);
    for(let x=.35;x<w-.5;x+=1.55)
      box(x,side-.014,-.4,1.04,.128,.13,x%3.1<1.55?white:"#ff8134");
  }
  box(w-.24,.12,-1.55,.22,h-.24,.75,navy);
  for(const y of [.24,h-1.46])box(w-.05,y,-1.35,.1,1.22,.37,"#ff4046");
  box(w-.08,h/2-.5,-1.33,.14,1,.34,"#ffe281");
  if(!van){
    box(-1.6,.18,-2.62,2.12,h-.36,1.56,steel);
    box(5,.4,-2.25,4.2,h-.8,1.26,"#486580");
    for(const y of [.16,h-.29]){
      for(const z of [-2.4,-1.76])box(4.5,y,z,w-16,.13,.26,silver);
      for(const x of [5,w-12])box(x,y-.01,-2.45,.21,.15,1.96,steel);
    }
  }
  for(const x of axles){
    const z=ground+radius;
    box(x-.24,.38,z-.22,.48,h-.76,.48,navy);
    box(x-.48,.6,z,.96,h-1.2,-1-z,navy);
    for(const sign of [-1,1]){
      const y=sign>0?h-.04:.04;
      const disc=(r,offset,thick,color,n=36,dx=0,dz=0)=>
        round(x+dx,y+sign*offset-(sign<0?thick:0),z+dz,r*radius,thick,color,n);
      disc(1,-.89,.9,tire);
      disc(.91,.01,.04,"#303f52");
      disc(.67,.05,.04,"#111f31");
      disc(.59,.09,.055,silver);
      disc(.46,.145,.03,steel);
      disc(.26,.175,.06,white);
      disc(.17,.235,.03,navy);
      for(let j=0;j<8;j++){
        const a=j*Math.PI/4;
        disc(.065,.175,.012,navy,8,Math.cos(a)*radius*.376,Math.sin(a)*radius*.376);
      }
    }
  }
  // Cab, sloping windscreen and side glazing.
  const f=front,back=-.5,base=ground+radius+.12,top=roof-1.25;
  profile([[f,base],[back,base],[back,roof-.25],[back-.25,roof],[f+1,roof],
    [f+.48,roof-.38],[f,1.65]],.08,h-.16,blue);
  const nose=z=>f+(z-1.65)*.48/(roof-.38-1.65)-.035;
  function windshield(lo,hi,y0,y1,color,offset=0){
    if(Math.sin(angle)<0)face([[nose(lo)-offset,y0,lo],[nose(lo)-offset,y1,lo],[nose(hi)-offset,y1,hi],[nose(hi)-offset,y0,hi]],color);
  }
  windshield(1.7,top,.26,h-.26,glass);
  windshield(top-.65,top-.05,.3,h-.3,"#2d638b",.018);
  box(f+.26,.12,top,.65,h-.24,.19,navy);
  box(f-.1,.22,base-.12,.36,h-.44,.55,silver);
  box(f-.13,1.22,base+.52,.16,h-2.44,1.42-base-.52,glass);
  for(let z=base+.71;z<1.37;z+=.39)box(f-.17,1.34,z,.06,h-2.68,.083,steel);
  box(f-.18,h/2-.49,base+.59,.065,.98,.28,"#ffe490");
  box(f-.07,.26,.24,.1,h-.52,.16,"#77d5fa");
  for(const sign of [-1,1]){
    const y=sign>0?h:0;
    const edge=(x,z,l,d,color,depth=.12)=>box(x,y-depth/2,z,l,depth,d,color);
    const windowShape=[[f+.32,1.86],[f+3.68,1.86],[f+3.68,top],[f+.71,top]];
    profile(windowShape,y-.04,.08,glass);
    profile([[f+.73,top-.75],[f+3.5,top-.28],[f+3.5,top-.07],[f+.82,top-.07]],y-.05,.1,"#35698c");
    edge(f+3.9,.18,.07,top-.14,"#0253af");
    edge(f+3.05,1.21,.57,.15,navy);
    edge(f+.12,.23,back-f-.2,.17,"#77d5fa",.14);
    edge(f+.58,top-.31,.22,.18,navy,1.28);
    box(f+.18,y+sign*.69-.12,top-1.45,.51,.24,1.2,navy);
    box(f-.18,sign<0?.24:h-1.15,base+.58,.23,.91,.46,white);
    box(f-.19,sign<0?.27:h-.5,base+1.06,.24,.23,.17,"#ffaf31");
    for(let i=0;i<3;i++)edge(back-1.04,top-1.45+i*.36,.76,.14,"#064a9e");
    for(let i=0;i<2;i++)edge(f+.28,base+.05+i*.46,1.04,.18,silver);
    const x=axles[0],z=ground+radius;
    for(let i=0;i<18;i++){
      const a=i*Math.PI/18,b=(i+1)*Math.PI/18;
      const arc=(t,r)=>[x+r*Math.cos(t),z+r*Math.sin(t)];
      profile([arc(a,radius+.03),arc(a,radius+.22),arc(b,radius+.22),arc(b,radius+.03)],y-.09,.18,navy);
    }
  }
  if(preview){
    for(let i=1;i<h;i++)box(0,i-.015,0,w,.03,.01,"#effaff");
  }
  for(const p of cargo){
    identify(p.id);
    const color=preview?.id===p.id?(preview.valid?"#069967":"#df374d"):
      p.id===selected?"#f49320":["#126fdf","#0ab4aa","#7161d7","#168dcc"][p.id%4];
    const base=p.on&&cargo.find(q=>q.id===p.on);
    const z=base?base.z+.375:0;
    const x=p.x+.055,y=p.y+.055,l=p.w-.11,b=p.h-.11;
    for(const dx of [0,l/2-.14,l-.28])box(x+dx,y,z,.28,b,.22,"#996133");
    box(x,y,z+.22,l,b,.13,"#edbc7e");
    box(x+.03,y+.03,z+.35,l-.06,b-.06,p.z,color);
    for(const dx of [.22,.78])box(x+dx*l-.05,y+.015,z+.35,.1,b-.03,p.z+.02,white);
    box(x+.015,y+b/2-.05,z+.35,l-.03,.1,p.z+.025,white);
  }
  finish();
  return {project,deck,hit,snapshot};
}
