import {state,execute,modify,stationUrl} from "./store.mjs";
import {actions,btn,field,box,metrics,link,select} from "./ui.mjs";
import {task} from "./operations.mjs";

export function VOICE(u){
  const {$,act}=u;
  const Recognition=globalThis.SpeechRecognition||globalThis.webkitSpeechRecognition;
  let step=0,revision,recognition,busy=false;
  u.view(box("Hands-free picking",'<div id="task"></div><h3 id="prompt"></h3>'+
    field("Say or type your answer",'<input id="speech" autocomplete="off">')+
    actions(btn("reply","Submit",true),btn("listen","Listen"),btn("restart","Restart task"),select("lang",["en-US","de-DE"]))+
    "<p>Use Listen for each answer. Speech recognition may use your browser provider’s servers. Typing works locally. Say “repeat”, “cancel”, “packing” or “truck” at any step.</p>"+
    actions(link("PACK3D","Packing station"),link("TRUCK","Truck"))));
  function draw(){
    const s=state(),p=s.plant,t=task(s);
    if(revision!==s.revision){step=0;revision=s.revision;}
    $("task").innerHTML=metrics([["Sales",p.sales||"W100"],["Bin",t?.location||"—"],["Quantity",t?.qty||0],["Picked",p.picked],["Available",p.stock]]);
    $("prompt").textContent=t?["1 / 3 · Confirm bin "+t.location,"2 / 3 · Confirm "+t.qty+" units","3 / 3 · Say confirm to post"][step]:p.hold?"Quality hold. Release the lot first.":s.layout.includes("rack")?"Picking complete. Continue to packing.":"Add a rack in Warehouse layout.";
  }
  act.restart=()=>{step=0;draw();};
  async function answer(text){
    if(busy||u.signal.aborted)return;
    const value=text.toLowerCase().replace(/[\s.,-]/g,""),t=task(state());
    $("speech").value="";
    if(["packing","packen","truck","lkw"].includes(value)){location.assign(stationUrl(["truck","lkw"].includes(value)?"TRUCK":"PACK3D"));return;}
    if(["repeat","wiederholen"].includes(value))return $("prompt").textContent;
    if(["cancel","abbrechen"].includes(value))return act.restart();
    if(!t)return $("prompt").textContent;
    if(step===0&&[t.location.toLowerCase(),t.location.toLowerCase().replace("0","")].includes(value))step++;
    else if(step===1&&(t.qty===1?["1","one","eins"]:["2","two","zwei"]).includes(value))step++;
    else if(step===2&&["confirm","bestätigen","bestätigt"].includes(value)){
      const expected=revision;busy=true;
      try{
        const error=await modify("PICK",s=>s.revision===expected?execute(s,"PICK"):"Task changed. Repeat the bin.");
        act.restart();return error||"Picked "+t.qty+" from "+t.location+".";
      }finally{busy=false;}
    }else return "Please retry. "+$("prompt").textContent;
    draw();
  }
  act.reply=()=>answer($("speech").value);
  $("speech").onkeydown=e=>{if(e.key==="Enter")u.root.querySelector("[data-do=reply]").click();};
  act.listen=()=>{
    if(!Recognition)return "Speech unavailable. Type the highlighted value.";
    if(recognition)return "Listening…";
    const r=new Recognition(),expected=revision;
    recognition=r;r.lang=$("lang").value;
    r.onresult=async e=>{if(expected===revision&&!u.signal.aborted)u.say(await answer(e.results[0][0].transcript));};
    r.onerror=()=>u.say("Speech unavailable. Use typed input.");
    r.onend=()=>{recognition=null;u.actionLabel("listen","Listen");};
    r.start();u.actionLabel("listen","Listening…");
  };
  u.signal.addEventListener("abort",()=>recognition?.abort(),{once:true});
  u.changed=draw;draw();
}
