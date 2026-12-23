import {esc,stationUrl} from "./store.mjs";
export const btn=(key,text,primary=false)=>`<button data-do="${key}" class="${primary?"primary":""}" type="button">${esc(text)}</button>`;
export const actions=(...a)=>`<div class="actions">${a.join("")}</div>`;
export const field=(label,content)=>`<label class="field"><span>${label}</span>${content}</label>`;
export const select=(name,options,current)=>`<select id="${name}">${options.map(v=>`<option ${String(current)===String(v)?"selected":""}>${esc(v)}</option>`).join("")}</select>`;
export const box=(title,body)=>`<section><h3>${title}</h3>${body}</section>`;
export const columns=(left,right)=>`<div class="columns"><div>${left}</div><aside>${right}</aside></div>`;
export const canvas=(id,desc,kind="")=>`<canvas aria-label="${desc}" id="${id}" class="${kind}"></canvas>`;
export const metrics=items=>`<div class="metrics">${items.map(([a,b])=>`<div><small>${esc(a)}</small><b>${esc(b)}</b></div>`).join("")}</div>`;
export const link=(code,title)=>`<a href="${esc(stationUrl(code))}" target="_blank" rel="noopener">${esc(title)} ↗</a>`;
export const table=(headers,rows)=>`<div class="table"><table><thead><tr>${headers.map(x=>`<th>${esc(x)}</th>`).join("")}</tr></thead><tbody>${rows.map(r=>`<tr>${r.map(x=>`<td>${esc(x)}</td>`).join("")}</tr>`).join("")}</tbody></table></div>`;
export function orbit(ui,el,draw,angle=-.42){
  let x;
  const render=()=>draw(angle);
  el.onpointerdown=e=>{x=e.clientX;el.setPointerCapture(e.pointerId);};
  el.onpointermove=e=>{if(x!=null){angle+=(e.clientX-x)*.009;x=e.clientX;render();}};
  el.onpointerup=el.onpointercancel=()=>{x=null;};
  el.tabIndex=0;
  el.onkeydown=e=>{if(["ArrowLeft","ArrowRight"].includes(e.key)){angle+=e.key==="ArrowRight"?.25:-.25;render();e.preventDefault();}};
  render();return render;
}
export function printSheet(title,content){
  const w=window.open("","_blank");
  if(!w)return "Allow the print window to save a PDF.";
  w.opener=null;
  w.document.write(`<!doctype html><title>${esc(title)}</title><style>body{font:14px system-ui;color:#123456}table{width:100%;border-collapse:collapse}td,th{padding:5px;text-align:left;border-bottom:1px solid #ccc}img{width:100%}.metrics{display:flex;gap:24px}b{display:block}</style><h1>${esc(title)}</h1>${content}<p>W100 · Simulated data · For demonstration only</p>`);
  w.onload=()=>w.print();w.document.close();
}
export const style=`
:host{display:block;font:normal .94rem/1.45 var(--sapFontFamily,system-ui);color:var(--sapTextColor,#13273c);--line:var(--sapList_BorderColor,#dce5ed);--blue:var(--sapLinkColor,#0064d9);--paper:var(--sapGroup_ContentBackground,#fff);--soft:var(--sapBackgroundColor,#f4f7fa)}
*{box-sizing:border-box}section,.metrics,.status{border:1px solid var(--line);border-radius:1rem;background:var(--paper);padding:1rem;margin:0 0 .85rem}
h2,h3,p{margin:0 0 .65rem}h2{font-size:1.55rem}h3{font-size:1.125rem}small,.field span{font-size:.82rem;color:var(--sapContent_LabelColor,#526a83)}
b{font-variant-numeric:tabular-nums}.metrics{display:flex;flex-wrap:wrap;gap:.7rem 1.6rem;align-items:center}.metrics>div{flex:1 0 auto;max-width:100%}.metrics b{display:block;font-size:1.18rem;overflow-wrap:anywhere}
.columns{display:grid;grid-template-columns:minmax(0,2fr) minmax(17rem,1fr);gap:1rem}.columns>*{min-width:0}
.actions{display:flex;gap:.45rem;flex-wrap:wrap;align-items:center;margin:.55rem 0}.field{display:grid;gap:.25rem;margin:.5rem 0}
button,input,select{font:inherit;color:inherit;min-height:2.2rem;border:1px solid var(--line);border-radius:.55rem;background:var(--paper);padding:.35rem .7rem;max-width:100%}input[type=range]{accent-color:var(--blue);padding:0}
a,button{color:var(--blue);font-weight:600;cursor:pointer;text-decoration:none}a:hover{text-decoration:underline}button:hover{background:var(--soft);border-color:var(--blue)}button:active{transform:translateY(1px)}.primary{background:var(--sapButton_Emphasized_Background,#0064d9);color:var(--sapButton_Emphasized_TextColor,white)}.primary:hover{background:#014fa9;color:white}
#truck{max-height:none}
#returnZone{border:2px dashed #9ab6cf;border-radius:.65rem;margin:.5rem 0;padding:.4rem;text-align:center;color:#365b80;font-size:.85rem}
#returnZone.ready{border-color:#0070f2;background:#e6f4ff}
#returnZone.active{border-color:#058461;background:#d9f9ee}
#dock{display:grid;grid-template-columns:repeat(4,1fr);gap:.35rem;margin:.5rem 0}
#dock button{display:flex;align-items:center;justify-content:center;flex-wrap:wrap;gap:.3rem;min-width:0;padding:.4rem;touch-action:none;user-select:none;cursor:grab}
#dock svg{width:2rem}
#dock small{display:block;font-size:.73rem}
#bay{position:relative}
#dragTag{position:absolute;pointer-events:none;background:#16345a;color:white;padding:.25rem .55rem;border-radius:.45rem;transform:translate(-50%,-125%);white-space:nowrap;font-size:.8rem}
canvas{display:block;width:100%;height:auto;max-height:34rem;object-fit:contain;touch-action:none;border-radius:.72rem;background:radial-gradient(ellipse at 50% 70%,#d1e6fb,#f7fbff);cursor:grab}canvas:active{cursor:grabbing}.space{background:radial-gradient(ellipse,#163f74,#05182e)}.flat{cursor:crosshair;max-height:none}
.status{background:var(--soft);padding:.65rem 1rem;overflow-wrap:anywhere}.warn{color:var(--sapNegativeTextColor,#b00)}.good{color:var(--sapPositiveTextColor,#007e66)}
.table{overflow:auto;max-height:22rem}table{border-collapse:collapse;width:100%;text-align:left;font-size:.88rem}th,td{border-bottom:1px solid var(--line);padding:.5rem .4rem}th{position:sticky;top:0;background:var(--soft)}.bar{background:linear-gradient(90deg,#0064d9,#08b8ad);height:.65rem;border-radius:.5rem;margin:.25rem 0 .75rem}.mini{display:flex;align-items:center;justify-content:space-between;gap:.4rem 1rem;flex-wrap:wrap;border-block:1px solid var(--line);padding:.6rem 0;margin:.3rem 0 .8rem;font-size:.88rem}
video{width:100%;max-height:20rem}video:not([src]){display:none}video.active{display:block}.list{display:grid;grid-template-columns:repeat(auto-fit,minmax(14rem,1fr));gap:.8rem}input[type=file]{font-size:.8rem}
@media(max-width:740px){.columns{display:block}section,.metrics{padding:.75rem}.metrics{gap:.5rem 1rem}.metrics b{font-size:1rem}button{min-height:2.55rem}.actions button{flex-grow:1}}
`;
