import {task} from "./operations.mjs";

export const parentStage={COPILOT:"CONFIG",AUTO:"TWIN",COUNT:"VISION",VOICE:"FLEET",TEAM:"FLEET",PACK3D:"TRUCK",WHATIF:"TRUCK"};

export function tourPrompt(scene,s){
  const p=s.plant;
  const open=Math.max(0,p.demand-p.picked-p.loaded);
  const route=p.detour?"Rotterdam":"Hamburg";
  if(!p.configured)return scene==="CONFIG"
    ?"Keep the 12 pumps and choose Release order. Sales creates a production order, inspection lot and delivery. Then ask the copilot what is still missing."
    :"Start in Sales orders and release 12 pumps. Every station will use the same order.";
  if(!p.demand&&scene==="CONFIG"&&p.reviewed&&p.tracked)return "Order "+p.sales+" is complete. Release a new order here to repeat the tour.";
  if(!p.demand&&scene!=="BI"&&scene!=="GLOBE")return "All "+p.ordered+" pumps shipped. Open Tracking to follow delivery "+p.delivery+", then check the cost in Controlling.";
  switch(scene){
    case "CONFIG":return "Order "+p.sales+" created production order "+p.production+", lot "+p.lot+" and delivery "+p.delivery+". Ask the copilot why it has not shipped, then follow the order guide.";
    case "COPILOT":return "Choose “Why has my order not shipped?” to see the next action for "+p.sales+". Return to Sales orders or go straight to the suggested step.";
    case "TWIN":return p.pending?"Advance one hour to turn production into available stock. For a single automatic posting try One cycle in Autonomous factory. Start line can ship the entire order.":"Production complete. The "+p.stock+" available units include your output. Next check the lot before picking.";
    case "AUTO":return p.hold?"The line is paused. Release the lot in Quality check.":p.broken?"Schedule service once, then use One cycle for each repair hour.":"Choose One cycle to post just the next action. Return to Production for the manual tour. Start line automates the remaining steps through dispatch.";
    case "VISION":return p.hold?"Lot "+p.lot+" blocks picking and shipping. Choose Clean part, Inspect and Release lot to let the robots continue.":p.inspected?"Lot "+p.lot+" is released. Picking moves available stock to delivery "+p.delivery+".":"Try Parcel inspection to create a notification. Then return here to inspect a clean part and release the lot.";
    case "COUNT":return p.hold?"The lot is on hold. Scanning a clean sample cannot lift it. Return to Quality check for a manual decision.":"Scan the marked sample. A red sticker creates a quality notification and stops picking for this order.";
    case "FLEET":return open?"Pick one task by voice or pair a second browser in Multiplayer ERP. Start the fleet to finish. Each pick reduces available stock and fills delivery "+p.delivery+".":"Picking complete. The packing station uses these units first, so staging them will not deduct stock twice.";
    case "VOICE":{
      const t=task(s);
      return t?"Say or type "+t.location+", then "+t.qty+", then confirm. Submit each answer separately. Return to Picking to see the same quantity in the fleet.":"Return to Picking to check the delivery or follow the next step above.";
    }
    case "TEAM":return "Optional with two browsers. Pair a guest, then choose Pick on host there. Watch the count here or return to Picking and finish with the robots.";
    case "TRUCK":return p.loaded?"The truck has "+p.loaded+" pallets. Compare routes in What-if simulation before dispatch. The chosen port determines the freight posted to Controlling.":"Open 3D packing station, choose Auto pack and stage the pallets. Return here to compare routes. For a quick load use Auto-load and Stage load below.";
    case "PACK3D":return p.loaded?"Return to Dispatch to see the saved manifest and choose a route.":"Drag a pump into the carton. Auto pack arranges the batch. Stage on truck saves the pallet positions for delivery "+p.delivery+".";
    case "WHATIF":return "Compare an eight-hour delay with the Rotterdam detour. The slider only previews. Choose a route to update the port, then return to Dispatch.";
    case "GLOBE":return p.demand?"Check the port before shipping. Rerouting changes the rate for future loads.":"Delivery "+p.delivery+" shipped via "+(s.shipment?.via||route)+". Open Document flow to trace the shipment, then check its cost in Controlling.";
    case "BI":return "Compare €"+p.order_cost+" in order costs with the shipment and maintenance events. Open Document flow and choose Replay to see the order again. Finish tour returns home.";
  }
}

export function tourNote(host,scene,index,inspect){
  const note=host.closest(".erpWrap")?.querySelector(".whTour");
  if(!note||index<0)return;
  // The generic truck tip starts with an empty deck. A tour may already
  // have staged a complete load at the packing station.
  if(scene==="TRUCK")host.closest(".erpWrap").querySelector(".erpAppTip")?.style.setProperty("display","none","important");
  const title=document.createElement("strong"),message=document.createElement("span");
  title.textContent="Guided tour · "+(index+1)+" of 7";
  note.replaceChildren(title,message);
  if(["CONFIG","BI"].includes(scene)){
    const button=document.createElement("button");
    button.type="button";button.textContent="Live ABAP Inspector";button.onclick=inspect;
    note.append(" See the data and code in ",button,".");
  }
  return s=>{
    const text=tourPrompt(scene,s);
    if(message.textContent!==text)message.textContent=text;
  };
}
