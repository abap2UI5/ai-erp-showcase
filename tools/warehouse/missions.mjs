// Challenge metadata belongs to one sales order. Stock, operational incidents
// and the simulation clock still belong to the shared shift.
export const missions=[
  {id:"quality",title:"Quality rescue",level:"Starter",qty:6,ref:"QA",hold:true,
   brief:"Six pumps are on hold. Finish production, release a clean sample and pick the entire order.",
   goal:"6 units picked"},
  {id:"port",title:"Port diversion",level:"Intermediate",qty:12,ref:"PORT",port:true,
   brief:"Hamburg is closed. Produce and inspect twelve pumps, then ship every unit via Rotterdam.",
   goal:"12 units via Rotterdam"},
  {id:"rush",title:"Rush order",level:"Expert",qty:12,ref:"RUSH",hold:true,port:true,repair:true,limit:4,
   brief:"The line is down, the lot is on hold and Hamburg is closed. Repair the machine and ship via Rotterdam within four shift hours.",
   goal:"12 shipped in 4 h"}
];

export function challengeState(s){
  const p=s.plant,run=s.challenges?.[p.sales];
  const mission=missions.find(m=>m.id===run?.id);
  if(!mission||!p.configured)return null;
  const shipped=p.ordered-p.demand,covered=p.picked+p.loaded+shipped;
  const hours=Math.max(0,(run.end??p.step)-run.start);
  const goals=[];
  const goal=(title,done,stage,hint,localHint)=>goals.push({title,done,stage,hint,localHint});
  if(mission.repair||p.broken&&!run.won)goal("Restart the line",!p.broken,1,p.repair?
    "Advance "+p.repair+" more shift hour"+(p.repair===1?"":"s")+" to finish the repair.":
    "In the factory, open Maintenance and choose Schedule maintenance.",
    p.repair?null:"Choose Schedule maintenance, then advance two hours.");
  goal("Produce "+p.ordered+" pumps",!p.pending,1,"Advance one hour to produce up to six pumps. "+p.pending+" left.");
  goal("Release the lot",!!p.inspected&&!p.hold,2,"Choose Clean part, Inspect, then Release lot.");
  if(mission.port)goal("Route via Rotterdam",!!p.detour||shipped===p.ordered&&!run.wrongPort,5,"Choose Via Rotterdam in Port operations.");
  if(!mission.port&&p.loaded&&!run.won)goal("Return the staged load",false,4,"Choose Clear deck, then Stage load to release reserved stock.");
  goal("Pick "+p.ordered+" units",mission.port?covered>=p.ordered:p.picked===p.ordered,3,
    "Start the fleet. Let it pick all "+p.ordered+" units.");
  if(mission.port)goal("Dispatch the order",!p.demand&&!run.wrongPort,4,
    p.loaded?"Choose Dispatch to ship the staged load.":"Choose Auto-load, Stage load and Dispatch.");
  if(run.won)for(const g of goals)g.done=true;
  const issue=run.early?"The order shipped before the required checks.":run.wrongPort?"Part of the order went through Hamburg.":mission.limit&&hours>mission.limit?"The four-hour shipping window closed.":"";
  const next=goals.find(g=>!g.done);
  return {mission,run,goals,next,hours,issue,complete:!!run.won||(!next&&!issue)};
}

export function recordChallenge(s,before){
  const p=s.plant,run=s.challenges?.[p.sales];
  // Shift hours continue for an unfinished rush order even while another
  // sales order is active. Close expired attempts without changing that order.
  for(const [sales,attempt] of Object.entries(s.challenges||{})){
    if(attempt.end!=null)continue;
    const limit=missions.find(m=>m.id===attempt.id)?.limit;
    if(limit&&p.step-attempt.start>limit){
      attempt.end=p.step;
      attempt.won=false;
      attempt.cost=s.orders.find(o=>o.sales===sales)?.order_cost??0;
    }
  }
  if(!run||run.end!=null)return;
  if(before.sales===p.sales&&before.demand>p.demand){
    if(run.id==="quality"||p.pending||!p.inspected||p.hold)run.early=true;
    else if(!p.detour)run.wrongPort=true;
  }
  const result=challengeState(s);
  if(result&&(result.complete||result.issue)){
    run.end=p.step;
    run.won=result.complete;
    run.cost=p.order_cost;
    run.picked=p.picked;
    run.shipped=p.ordered-p.demand;
  }
}
