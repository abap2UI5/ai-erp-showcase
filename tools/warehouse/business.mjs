// The generated ABAP runtime keeps one typed structure per business service
// group. Persist only groups written by the mock. References stay in ABAP.
import {pack,unpack} from "../warehouse.mjs";

const areas=["ewm","mm_inv","pp","mm","sd","mm_pur","mm_md","pm","qm","co","wm","ca","table"];
const request=req=>new Promise((resolve,reject)=>{
  req.onsuccess=()=>resolve(req.result);
  req.onerror=()=>reject(req.error);
});
function openDatabase(key){
  const open=indexedDB.open(key,1);
  open.onupgradeneeded=()=>open.result.createObjectStore("domains");
  return request(open);
}
const rows=table=>table.array().map(row=>row.get());
const code=v=>v.get().trim();
// A bin balance and the IM ledger can only be joined with matching units,
// batch, ownership, plant and stock type. Never add a WM view to an EWM view.
function inventory(mock,area){
  const wm=area==="wm",byKey=new Map();
  const id=(r,loc,kind)=>[code(r.matnr),code(r.charg),code(r.meins),loc,kind].join("|");
  for(const row of rows(mock.ms_mm.get().t_stock)){
    if(code(row.werks)!=="1000"||code(row.sobkz))continue;
    for(const field of ["labst","insme","speme"]){
      const k=id(row,code(row.lgort),field);
      byKey.set(k,{ledger:row[field],bins:[]});
    }
  }
  const quants=wm?mock.ms_wm.get().t_lqua:mock.ms_ewm.get().t_quant;
  for(const item of quants.array()){
    const r=item.get();
    if(wm?(code(r.werks)!=="1000"||code(r.sobkz)):(code(r.lgnum)!=="W100"||code(r.stock_usage)))continue;
    const field=wm?({"":"labst",Q:"insme",S:"speme"})[code(r.bestq)]:({F2:"labst",Q4:"insme",B6:"speme"})[code(r.cat)];
    if(!field)continue;
    // W100 has two assigned locations. BLOCK-01 holds the five blocked
    // pumps in 0002. Its balance must never be treated as available in 0001.
    const loc=wm?code(r.lgort):code(r.lgpla)==="BLOCK-01"?"0002":"0001";
    const entry=byKey.get(id(r,loc,field));
    if(!entry)continue;
    entry.bins.push(wm?[r.gesme,r.verme]:[r.quan,r.quana]);
  }
  return byKey;
}
const sum=items=>items.reduce((n,[v])=>n+Number(v.get()),0);
function distribute({bins,ledger}){
  let delta=Number(ledger.get())-sum(bins);
  // Preserve bin identifiers and open task reservations. Leave a unit per
  // populated bin where possible, then allow depletion if the stock runs out.
  for(const keep of [1,0])for(const [total,available] of bins){
    if(Math.abs(delta)<1e-7)return;
    const move=Math.max(delta,-Math.max(0,Number(available.get())-keep));
    if(!move)continue;
    total.set(Number(total.get())+move);
    available.set(Number(available.get())+move);
    delta-=move;
  }
}
function delivery(m){
  const sd=m.ms_sd.get(),id=code(m.active.get().delivery);
  const head=rows(sd.t_likp).find(r=>code(r.vbeln)===id);
  if(!head)return null;
  const picked=rows(sd.t_vbfa).filter(r=>code(r.vbelv)===id&&code(r.vbtyp_n)==="Q")
    .reduce((n,r)=>n+Number(r.rfmng.get()),0);
  return {picked,issued:code(head.wbstk)==="C"};
}
export function business(key){
  const C=abap.Classes,m=C.ZABAPUTIL_CL_BUS_MOCK,lab=C.ZCERP_CL_99_LAB;
  const dirty=new Set(),seen={},loaded=a=>m["mv_"+a+"_loaded"],value=a=>a==="table"?m.mt_table:m["ms_"+a];
  let generation,db,reset=false,writing=false;
  const source=C.ZCERP_CL_99_APP_SOURCE;
  source.shared.set("X");
  m.warehouse_pristine.set("X");
  const clear=m.reset;
  m.reset=async function(...args){
    await clear.apply(this,args);
    dirty.clear();reset=true;
  };
  function align(area){
    if(loaded(area).get()!=="X")return;
    for(const group of inventory(m,area).values())distribute(group);
  }
  const groups=area=>inventory(m,area);
  const balances=area=>new Map([...groups(area)].map(([k,g])=>[k,sum(g.bins)]));
  let projecting=false;
  for(const method of ["shift_delivery","shift_order"]){
    const original=m[method];
    m[method]=async function(...args){
      projecting=true;
      try{return await original.apply(this,args);}finally{projecting=false;}
    };
  }
  for(const area of areas){
    const setter=area==="table"?"table_rows_set":area+"_set",save=m[setter];
    m[setter]=async function(...args){
      const inventory=area==="ewm"||area==="wm";
      const before=inventory?balances(area):null;
      const previous=area==="sd"?delivery(m):null;
      const docCount=area==="mm"?m.ms_mm.get().t_mkpf.array().length:0;
      const result=await save.apply(this,args);
      dirty.add(area);
      if(inventory&&!writing){
        let changed=false;
        for(const [id,group] of groups(area)){
          const delta=sum(group.bins)-(before.get(id)||0);
          if(Math.abs(delta)<1e-7)continue;
          group.ledger.set(Math.max(0,Number(group.ledger.get())+delta));
          changed=true;
        }
        if(changed){
          writing=true;
          try{await m.mm_set({is_mm:m.ms_mm,iv_commit:abap.builtin.abap_true});}
          finally{writing=false;}
          align(area==="wm"?"ewm":"wm");
        }
      }
      if(area==="sd"&&previous&&!projecting){
        const next=delivery(m),p=lab.plant.get();
        if(next&&next.picked!==previous.picked&&!next.issued){
          const delta=next.picked-previous.picked;
          const available=Math.max(0,p.stock.get()-delta);
          p.picked.set(Math.max(0,p.picked.get()+delta));
          await m.shift_stock({quantity:new abap.types.Integer().set(available)});
        }
        if(next&&previous.issued!==next.issued){
          const delta=next.issued?p.demand.get():-p.ordered.get();
          const cost=delta*(code(p.detour)?13:8);
          p.demand.set(p.demand.get()-delta);p.tracked.set(" ");p.reviewed.set(" ");
          p.shipped.set(Math.max(0,p.shipped.get()+delta));
          p.loaded.set(0);
          p.picked.set(next.issued?0:next.picked);
          p.cost.set(p.cost.get()+cost);p.billed_cost.set(p.cost);p.order_cost.set(p.order_cost.get()+cost);
          await m.shift_cost({cost:new abap.types.Integer().set(cost)});
          const order=rows(m.ms_sd.get().t_vbak).find(r=>code(r.vbeln)===code(m.active.get().sales));
          order?.gbstk.set(next.issued?"C":"B");
          p.activity.set(next.issued?"SD ISSUE":"SD REVERSAL");
        }
      }
      if(area==="qm"){
        const decision=rows(m.ms_qm.get().t_qave).find(r=>code(r.prueflos)===code(m.active.get().lot));
        if(decision){
          lab.plant.get().hold.set(code(decision.vbewertung)==="R"?"X":" ");
          lab.plant.get().inspected.set(code(decision.vbewertung)==="A"?"X":" ");
        }
      }
      if(area==="mm"){
        const headers=m.ms_mm.get().t_mkpf.array();
        if(headers.length>docCount){
          const p=lab.plant.get();
          p.last_doc.set("Material document "+code(headers.at(-1).get().mblnr));
          p.documents.set(p.documents.get()+1);
        }
        const row=rows(m.ms_mm.get().t_stock).find(r=>code(r.matnr)==="P-100"&&code(r.werks)==="1000"&&code(r.lgort)==="0001"&&!code(r.sobkz));
        if(row){
          lab.plant.get().stock.set(row.labst);
          if(!writing){align("wm");align("ewm");}
        }
      }
      return result;
    };
  }
  for(const [area,method] of [["ewm","ensure_ewm"],["wm","wm_get"]]){
    const get=m[method];
    m[method]=async function(...args){
      const initial=loaded(area).get()!=="X";
      const result=await get.apply(this,args);
      if(initial){
        if(loaded("mm").get()!=="X")await m.mm_get();
        align(area);
        if(area==="wm")result.set(m.ms_wm);
      }
      return result;
    };
  }
  function flags(p){
    m.shift_hold.set(p.hold||" ");
    m.shift_closed.set(p.closed&&!p.detour?"X":" ");
  }
  async function prepare(s){
    if(generation!==undefined&&generation!==s.plant.generation){
      await clear.call(m);
      lab.history.clear();lab.cursor.clear();lab.orders.clear();lab.events.clear();
      for(const a of areas)delete seen[a];
    }
    generation=s.plant.generation;
    flags(s.plant);
    await m.select_shift({number:new abap.types.Integer().set(s.plant.sequence||17)});
    if(!s.domains)return;
    const changed=areas.filter(a=>s.domains[a]&&seen[a]!==s.domains[a]);
    if(!changed.length)return;
    db??=await openDatabase(key);
    const store=db.transaction("domains").objectStore("domains");
    await Promise.all(changed.map(async a=>{
      const data=await request(store.get(a));
      if(data?.revision!==s.domains[a])return;
      unpack(value(a),data.body,0);
      loaded(a).set("X");
      seen[a]=data.revision;
      if(["mm","ewm","sd","mm_md","table"].includes(a))m.warehouse_pristine.set(" ");
    }));
    if(loaded("mm").get()!=="X"&&(loaded("ewm").get()==="X"||loaded("wm").get()==="X"))await m.mm_get();
    align("ewm");align("wm");
  }
  async function flush(s){
    if(dirty.has("qm")&&s.orders?.length){
      const decisions=new Map(rows(m.ms_qm.get().t_qave).map(r=>[code(r.prueflos),code(r.vbewertung)]));
      for(const order of s.orders){
        if(decisions.has(order.lot)){
          order.hold=decisions.get(order.lot)==="R"?"X":"";
          order.inspected=decisions.get(order.lot)==="A"?"X":"";
        }
      }
    }
    flags(s.plant);
    if(!reset&&!dirty.size)return "";
    const action=[...dirty].map(a=>a.toUpperCase()).join(" + ");
    if(reset){s.domains={};generation=s.plant.generation;}
    s.domains??={};
    const revision=s.revision+1;
    try{
      db??=await openDatabase(key);
      const tx=db.transaction("domains","readwrite"),store=tx.objectStore("domains");
      const done=new Promise((resolve,reject)=>{tx.oncomplete=resolve;tx.onabort=()=>reject(tx.error);});
      if(reset)store.clear();
      for(const a of dirty)store.put({revision,body:pack(value(a))},a);
      await done;
      for(const a of dirty)s.domains[a]=seen[a]=revision;
    }catch(error){
      console.warn("Business documents are available in this tab only",error);
      s.volatile=true;
    }
    dirty.clear();reset=false;
    return action;
  }
  return {prepare,flush,pending:()=>dirty.size||reset};
}
