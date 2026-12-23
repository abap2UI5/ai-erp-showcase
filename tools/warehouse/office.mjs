import {state,post,modify,execute,owner,operator,esc,stationUrl} from "./store.mjs";
import {canvas,actions,btn,select,field,columns,metrics,box,table,link} from "./ui.mjs";
import {chart} from "./graphics.mjs";

export function ledger(s){
  const events=s.log.slice(0,24);
  return events.length?table(["Order","Hour","Action","Operator","Stock","Shipped","Cost"],events.map(e=>[e.order||"—",e.hour,e.action,e.operator,e.stock,e.shipped,"€ "+e.cost])):"<p>No events yet. Run production or pick two units to start your shift.</p>";
}
export function HOME(u){
  u.view('<div id="detail"></div>');
  u.changed=()=>{
    const s=state(),p=s.plant;
    u.$("detail").innerHTML=columns(box("Sales "+esc(p.sales||"—")+" · "+esc(p.sku),metrics([["Demand",p.demand],["Production",p.broken?"Stopped":p.configured?p.pending+" pending":"Ready"],["Lot",p.hold?"On hold":"Released"],["In truck",p.loaded],["Destination",p.detour?"Rotterdam":p.closed?"Closed":"Hamburg"]])+
      actions(btn("pick","Pick 2 units"),btn("shift","Run one hour"))),
      box("Handover",`<p>${esc(p.last_doc||"Start with Product configurator. Use Next to follow the order.")}</p><small>${s.queued.length} pending offline · ${p.documents} business updates</small>`))+
      (s.log.length?box("Recent activity",ledger({...s,log:s.log.slice(0,4)})):"");
  };
  u.act.pick=()=>post("PICK");u.act.shift=()=>post("STEP");u.changed();
}
export function BI(u){
  const {act,$}=u;
  const dims=["action","order","hour","port","operator"],values=["units","cost","shipped","events"];
  u.view('<div id="costs"></div>'+actions(field("Group by",select("dimension",dims)),field("Measure",select("metric",values)),btn("add","Add chart",true),btn("shift","Advance an hour"),btn("export","Export CSV"))+
    '<div class="list" id="charts"></div><div id="events"></div>');
  function draw(){
    const s=state();
    $("costs").innerHTML=s.orders.length?box("Order controlling · EUR",table(
      ["Sales order","Reference","Delivery","Shipped","Order value","Operating costs","CO line item"],
      s.orders.map(o=>[o.sales+(o.sequence===s.plant.sequence?" · active":""),o.po_ref,o.delivery,
        (o.ordered-o.demand)+" / "+o.ordered,o.net_value,o.order_cost,"W100-"+o.sequence]))+
        "<small>CO 400102 includes dispatch and maintenance. Order value is the full quote, not invoiced revenue.</small>"):"";
    $("charts").innerHTML=s.charts.map(([dim,value],i)=>{
      if(!dims.includes(dim)||!values.includes(value))return "";
      const groups=new Map();
      for(const row of s.log)groups.set(row[dim],(groups.get(row[dim])||0)+(value==="events"?1:row[value]));
      const scale=Math.max(1,...groups.values());
      const bars=[...groups].sort((a,b)=>b[1]-a[1]).slice(0,12).map(([name,n])=>`<div>${esc(name)} · <b>${n}</b></div><div class="bar" style="width:${Math.abs(n)*100/scale}%"></div>`).join("");
      act["delete"+i]=()=>modify("",x=>{x.charts.splice(i,1);});
      return box(value+" by "+dim,(bars||"<p>Advance an hour to create data.</p>")+btn("delete"+i,"Remove"));
    }).join("");
    $("events").innerHTML=box("Stock history",canvas("trend","Stock by event"))+box("Last 24 events",ledger(s));
    chart($("trend"),s.log.slice(0,50).reverse().map(e=>e.stock));
  }
  act.shift=()=>post("STEP");
  act.add=()=>modify("",s=>{if(s.charts.length>=6)return "Remove a chart first.";s.charts.push([$("dimension").value,$("metric").value]);});
  act.export=()=>{
    const a=document.createElement("a");
    const rows=state().log.map(e=>[e.order||"—",e.hour,e.action,e.operator,e.stock,e.shipped,e.cost].map(v=>String(v).replace(/[^a-zA-Z0-9 ._]/g,"")).join(","));
    a.href=URL.createObjectURL(new Blob([["order,hour,action,operator,stock,shipped,cost",...rows].join("\n")],{type:"text/csv"}));a.download="W100.csv";a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1000);
  };
  u.changed=draw;draw();
}
export function OFFLINE(u){
  const {$,act}=u;
  let offline=sessionStorage.getItem("w100.offline")==="yes"||!navigator.onLine;
  u.view(columns(box("Mobile picking",'<div id="net"></div>'+actions(btn("net","Disconnect"),btn("queue","Queue pick",true),btn("other","Competing pick"))+
    "<p>Use Disconnect to simulate a scanner without a connection. Picks remain on this device after a reload. A competing pick represents a second operator.</p>"),
    box("Reconciliation",'<div id="queue"></div>'+actions(btn("sync","Sync"),btn("rebase","Accept current stock & retry"),btn("drop","Discard first")))));
  function draw(){
    const x=state(),first=x.queued[0];
    u.actionLabel("net",offline?"Reconnect":"Disconnect");
    u.actionLabel("queue",offline?"Queue pick":"Pick 2 now");
    $("net").innerHTML=metrics([["Scanner",offline?"Offline":"Online"],["System stock",x.plant.stock],["Pending",x.queued.length]]);
    $("queue").innerHTML=first?(!offline&&first.stock!==x.plant.stock?'<p class="warn">Conflict. Stock changed after the pick was queued.</p>':"")+table(["Pick","Units","Expected stock"],x.queued.map(q=>[q.id,2,q.stock])):"<p>All picks synchronized.</p>";
  }
  async function sync(rebase=false){
    if(offline)return "Reconnect first.";
    let problem="";
    await modify("SYNC",async x=>{
      if(!x.queued.length)return "Nothing queued.";
      if(rebase)x.queued.forEach((q,i)=>{q.stock=x.plant.stock-i*2;});
      while(x.queued.length){
        if(x.queued[0].stock!==x.plant.stock){problem="Conflict. Review stock before retrying.";break;}
        problem=await execute(x,"PICK");if(problem)break;
        x.queued.shift();
      }
    });
    return problem||"Queue synchronized.";
  }
  act.net=async()=>{
    offline=!offline;sessionStorage.setItem("w100.offline",offline?"yes":"no");draw();
    if(!offline)return sync();
  };
  act.queue=()=>offline?modify("QUEUE",x=>{
    const expected=x.plant.stock-2*x.queued.length;
    if(expected<2)return "Insufficient local stock.";
    x.queued.push({id:crypto.randomUUID().slice(0,6),stock:expected});
  }):post("PICK");
  act.other=()=>post("PICK");act.sync=()=>sync();act.rebase=()=>sync(true);
  act.drop=()=>modify("DISCARD",x=>{x.queued.shift();});
  window.addEventListener("offline",()=>{offline=true;draw();},{signal:u.signal});
  window.addEventListener("online",()=>{offline=false;draw();sync().then(u.say);},{signal:u.signal});
  u.changed=draw;draw();
}
export function TEAM(u){
  const {$,act}=u;
  u.view(box("Shared work order · "+esc(u.s.plant.sales||"W100"),'<div id="lock"></div>'+actions(btn("claim","Claim order",true),btn("pick","Pick 2 units"),btn("free","Release order"),link("TEAM","Open second operator"))+
    "<small>Two tabs on this browser share one order. Ownership expires after 90 seconds of inactivity.</small>")+'<div id="ledger"></div>');
  function draw(){
    const s=state(),who=owner(s);
    $("lock").innerHTML=metrics([["This operator",operator],["Assigned",who||"Unclaimed"],["Lock",who?Math.ceil((s.lock.until-Date.now())/1000)+" s":"Free"],["Picks",s.plant.picked]]);
    $("ledger").innerHTML=box("Handover history",ledger(s));
  }
  act.claim=()=>modify("CLAIM",s=>{
    if(owner(s)&&owner(s)!==operator)return "Already claimed in the other tab.";
    s.lock={by:operator,until:Date.now()+90000};
  });
  act.free=()=>modify("UNLOCK",s=>{if(owner(s)!==operator)return "Only the owner can release.";s.lock=null;});
  act.pick=()=>modify("PICK",async s=>{
    if(owner(s)!==operator)return "Claim the order in this tab first.";
    s.lock.until=Date.now()+90000;return execute(s,"PICK");
  });
  u.changed=draw;draw();u.every(draw,1000);
}
export function COPILOT(u){
  const {$,act}=u;
  let proposal;
  const choices=["How much stock is left?","Pick 2","Block A12","Open A12","Close Hamburg","Reroute","Run one hour"];
  u.view(columns(box("Ask about W100",'<p>Local command assistant · deterministic rules · no external service</p>'+
    field("Question or action",'<input id="ask" value="How much stock is left?" maxlength="128">')+
    actions(btn("send","Ask",true))+ '<div id="response" role="status"></div>'),
    box("Try a prompt",actions(...choices.map((v,i)=>btn("q"+i,v))))));
  const answer=(msg)=>{$("response").innerHTML='<p>'+esc(msg)+'</p>';};
  function ask(){
    proposal=null;
    const text=$("ask").value.trim().toLowerCase(),s=state(),p=s.plant;
    if(/stock|available|bestand/.test(text))return answer("W100 has "+p.stock+" available, "+p.picked+" picked and "+p.loaded+" staged. "+(p.hold?"Quality hold active.":"Quality released."));
    const rules=[[/^(pick 2|pick two|kommissioniere 2)$/,"PICK"],[/^block a12$/,"BLOCK A12"],[/^open a12$/,"OPEN A12"],[/^close hamburg$/,"CLOSE PORT"],[/^reroute$/,"REROUTE"],[/^run one hour$/,"STEP"]];
    const cmd=rules.find(([re])=>re.test(text))?.[1];
    if(!cmd)return answer("Choose a supported prompt. No changes were made.");
    proposal={cmd,rev:s.revision};
    answer("Preview · "+cmd+(cmd==="PICK"?" · "+p.stock+" → "+(p.stock-2)+" units":"")+" · "+(p.sales||"W100"));
    $("response").insertAdjacentHTML("beforeend",actions(btn("confirm","Confirm",true),btn("cancel","Cancel")));
  }
  act.send=ask;$("ask").onkeydown=e=>{if(e.key==="Enter")ask();};
  $("ask").oninput=()=>{proposal=null;answer("");};
  choices.forEach((v,i)=>act["q"+i]=()=>{$("ask").value=v;ask();});
  act.cancel=()=>{proposal=null;answer("Cancelled.");};
  act.confirm=async()=>{
    const current=proposal;if(!current)return;proposal=null;
    const err=await modify(current.cmd,s=>s.revision===current.rev?execute(s,current.cmd):"Warehouse changed. Preview the action again.");
    answer(err||"Confirmed · "+current.cmd+" · Stock "+state().plant.stock);
  };
  ask();
}
