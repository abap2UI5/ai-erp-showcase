import {state} from "./store.mjs";

const events=[];
globalThis.document?.addEventListener("click",event=>{
  const button=event.composedPath().find(node=>node.dataset?.do||node.classList?.contains("sapMBtn"));
  if(!button)return;
  events.unshift({time:new Date().toLocaleTimeString(),control:button.dataset.do||button.id});
  events.length=Math.min(20,events.length);
},true);

export function inspect(dialog,host,g,signal){
  let view=globalThis.sap?.ui.require("sap/ui/core/Element")?.getElementById(host.closest(".sapMPage")?.id);
  while(view&&!view.isA("sap.ui.core.mvc.XMLView"))view=view.getParent();
  dialog.classList.add("flow");
  dialog.querySelector("h1").textContent="Live ABAP Inspector";
  dialog.querySelector("footer").remove();
  const main=dialog.querySelector("main");
  main.innerHTML='<small></small><div class="row" style="margin:12px 0"></div><pre tabindex="0" style="background:var(--tint);white-space:pre-wrap;overflow-wrap:anywhere;max-height:53dvh;overflow:auto;padding:16px;border-radius:12px;font:13px/1.6 monospace"></pre>';
  main.querySelector("small").textContent=g.name;
  const output=main.querySelector("pre");
  let source,tab;
  function refresh(){
    const s=state();
    if(tab==="ABAP")output.textContent=source||"Loading source…";
    if(tab==="Events")output.textContent=JSON.stringify({clicks:events,postings:s.log.slice(0,12).map(({action,order,hour,units,cost})=>({action,order,hour,units,cost}))},null,2);
    if(tab==="Data")output.textContent=JSON.stringify({plant:s.plant,cargo:s.cargo,view:view?.getModel()?.getData?.()},null,2);
    if(tab==="UI5 XML")output.textContent=view?._xContent?.outerHTML?.replaceAll("><",">\n<")||"View XML unavailable in this runtime.";
  }
  for(const name of ["Events","Data","UI5 XML","ABAP"]){
    const button=document.createElement("button");
    button.textContent=name;main.querySelector(".row").append(button);
    button.onclick=async()=>{
      tab=name;
      for(const b of main.querySelectorAll("button"))b.classList.toggle("primary",b===button);
      output.scrollTop=0;refresh();
      if(tab==="ABAP"&&!source){
        try{
          const r=await fetch("./controls/"+encodeURIComponent(g.name)+".txt",{signal});
          if(!r.ok)throw Error();
          source=await r.text();
        }catch{source="Source unavailable offline.";}
        refresh();
      }
    };
  }
  main.querySelector("button").click();
  window.addEventListener("warehouse-change",refresh,{signal});
}
