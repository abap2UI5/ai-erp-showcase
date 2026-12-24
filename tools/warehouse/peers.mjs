import {state,execute,modify,owner} from "./store.mjs";
import {actions,btn,metrics,box,field} from "./ui.mjs";
import {monitor} from "./automation.mjs";

// A host keeps the sole writable order. Guests receive a small scene snapshot,
// never the host's document database. Signalling is an explicit manual exchange.
const peers=new Set(),updates=new EventTarget();
let pending,remote,notice="",outgoing="";
function notify(text){
  if(text!==undefined)notice=text;
  updates.dispatchEvent(new Event("change"));
}
function snapshot(){
  const {revision,plant,layout,cargo,vehicle,product}=state();
  return {revision,plant,layout,cargo,vehicle,product};
}
function send(peer,data){
  if(peer.channel?.readyState==="open")peer.channel.send(JSON.stringify(data));
}
function broadcast(){
  if(!peers.size)return;
  const frame=snapshot();
  for(const peer of peers){
    if(peer.host&&peer.channel?.readyState==="open"&&peer.revision!==frame.revision){
      send(peer,{frame});peer.revision=frame.revision;
    }
  }
}
function wire(peer,channel){
  peer.channel=channel;
  channel.onopen=()=>{
    if(peer.host){
      broadcast();
      window.addEventListener("warehouse-change",broadcast);
    }
    if(peer===pending){pending=null;outgoing="";}
    notify("Connected");
  };
  channel.onclose=()=>disconnect(peer);
  channel.onmessage=async({data})=>{
    if(!peers.has(peer)||typeof data!=="string"||data.length>32000)return;
    let msg;
    try{msg=JSON.parse(data);}catch{return;}
    if(!msg)return;
    if(!peer.host){
      const f=msg.frame;
      if(f&&Array.isArray(f.layout)&&f.layout.length===336&&Array.isArray(f.cargo)&&f.cargo.length<=35&&f.plant&&f.product)remote=f;
      notify(typeof msg.result==="string"?msg.result:undefined);
      return;
    }
    if(msg.command!=="PICK"||peer.busy)return;
    peer.busy=true;
    try{
      const result=await modify("PICK",s=>{
        if(!peers.has(peer)||s.revision!==msg.revision||s.plant.sales!==msg.sales)return "Order changed. Review before retrying.";
        if(!s.plant.configured||s.plant.pending||!s.plant.inspected||owner(s))return "Complete production, release quality and remove operator locks first.";
        return execute(s,"PICK");
      });
      broadcast();
      send(peer,{result:result||"Pick posted on host.",frame:snapshot()});
    }catch{send(peer,{result:"Posting failed. Check host."});}
    finally{peer.busy=false;}
  };
}
function disconnect(peer){
  if(!peers.delete(peer))return;
  if(pending===peer){pending=null;outgoing="";}
  if(!peer.host)remote=null;
  if(!peers.size)window.removeEventListener("warehouse-change",broadcast);
  peer.pc.close();notify("Disconnected");
}
function create(host){
  const pc=new RTCPeerConnection({iceServers:[]}),peer={pc,host};
  pending=peer;peers.add(peer);
  pc.onconnectionstatechange=()=>{if(["failed","closed"].includes(pc.connectionState))disconnect(peer);};
  if(host)wire(peer,pc.createDataChannel("W100"));
  else pc.ondatachannel=e=>wire(peer,e.channel);
  return pc;
}
async function describe(pc){
  await pc.setLocalDescription();
  if(pc.iceGatheringState!=="complete")await new Promise(resolve=>{
    const timeout=setTimeout(resolve,4500);
    pc.onicegatheringstatechange=()=>{if(pc.iceGatheringState==="complete"){clearTimeout(timeout);resolve();}};
  });
  if(pending?.pc!==pc)return;
  outgoing=btoa(JSON.stringify(pc.localDescription));
  notify(pc.localDescription.type==="offer"?"Send your offer to a guest.":"Return your answer to the host.");
}
export function multiplayer(u){
  const {$,act}=u;
  $("peers").innerHTML=box("Pair devices · local network",
    "<p>Use a trusted Wi-Fi network. The host creates an offer. Paste it on the guest and choose Join. Paste the guest’s answer on the host and connect. Repeat for another guest. Guests can see the live order and post picks. Reloading ends the connection.</p>"+
    actions(btn("offer","Create offer",true),btn("join","Join"),btn("connect","Connect"),btn("disconnect","Disconnect all"))+
    field("Received code",'<input id="received" autocomplete="off" maxlength="16000">')+
    field("Your code",'<input readonly id="outgoing">')+actions(btn("copy","Copy code"))+
    '<p role="status" id="network"></p><div id="mirror" hidden><div id="remote"></div><canvas id="line" style="height:320px" aria-label="Host factory"></canvas>'+
    actions(btn("guestPick","Pick on host",true))+"</div>");
  let sync;
  function refresh(){
    $("network").textContent=peers.size+" peer(s) · "+notice;
    $("outgoing").value=outgoing;
    $("mirror").hidden=!remote;
    if(remote){
      const p=remote.plant;
      $("remote").innerHTML=metrics([["Host sales",p.sales],["To produce",p.pending],["Picked",p.picked],["Loaded",p.loaded],["To ship",p.demand]]);
      sync??=monitor(u,()=>remote);sync();
    }
  }
  function received(type){
    const desc=JSON.parse(atob($("received").value.trim()));
    if(desc.type!==type||!desc.sdp.includes("m=application")||/m=(audio|video)/.test(desc.sdp))throw Error();
    return desc;
  }
  act.offer=async()=>{
    if(pending||remote)return "Finish the current pairing first.";
    try{await describe(create(true));}catch{if(pending)disconnect(pending);return "WebRTC unavailable.";}
  };
  act.join=async()=>{
    if(peers.size)return "Disconnect first.";
    try{const offer=received("offer"),pc=create(false);await pc.setRemoteDescription(offer);await describe(pc);}
    catch{if(pending)disconnect(pending);return "Check the offer code and WebRTC support.";}
  };
  act.connect=async()=>{
    if(!pending?.host)return "Create an offer first.";
    try{await pending.pc.setRemoteDescription(received("answer"));$("received").value="";}
    catch{return "Check the answer code.";}
  };
  act.disconnect=()=>{for(const peer of peers)disconnect(peer);};
  act.copy=async()=>{if(outgoing){$("outgoing").select();await navigator.clipboard.writeText(outgoing);}};
  act.guestPick=()=>{
    if(remote)send([...peers][0],{command:"PICK",sales:remote.plant.sales,revision:remote.revision});
  };
  updates.addEventListener("change",refresh,{signal:u.signal});refresh();
}
