import {buyers} from "./quote.mjs";

const money=n=>"€ "+Number(n).toLocaleString("en");

// Use the order snapshot, never cumulative shift counters. Shipment is the
// most recent dispatch. Outstanding demand also accounts for partial loads.
export function records(o){
  const shipped=o.ordered-o.demand,produced=o.ordered-o.pending;
  const customer=buyers[Number(o.buyer?.slice(-2))/10-1]||o.buyer;
  const pick=Math.max(0,o.demand-o.loaded-o.picked);
  const shipment=o.shipment;
  return [
    {title:"Sales order",id:o.sales,stage:0,action:"Sales orders",status:"Released",done:true,
      text:"The customer reference ties this order to the production order and outbound delivery.",
      fields:{"Customer":customer,"Reference":o.po_ref,"Quantity":o.ordered+" × "+o.sku,"Order value":money(o.net_value)}},
    {title:"Production order",id:o.production,stage:1,action:"Production",done:!o.pending,
      status:o.pending?produced?"In production":"Planned":"Completed",
      text:"Production confirmations add finished pumps to stock. The inspection lot records the quality decision.",
      fields:{"Sales order":o.sales,"Motor":o.motor+" kW","Confirmed":produced+" of "+o.ordered,"Remaining":o.pending}},
    {title:"Inspection lot",id:o.lot,stage:2,action:"Quality check",done:!!o.inspected&&!o.hold,hold:!!o.hold,
      status:o.hold?"On hold":o.inspected?"Released":"Pending",
      text:o.hold?"Picking and loading are blocked. Inspect a clean part and release this lot.":"The usage decision links the production order to the release of goods for delivery.",
      fields:{"Production order":o.production,"Material":o.sku,"Lot size":o.ordered,"Delivery":o.delivery}},
    {title:"Outbound delivery",id:o.delivery,stage:4,action:"Dispatch",done:!o.demand,
      status:!o.demand?"Shipped":o.loaded?"Staged":shipped?"Partly shipped":o.picked?"Picking":"Open",
      text:"Picking reserves units for the delivery. Dispatch posts goods issue and reduces the outstanding quantity.",
      fields:{"Sales order":o.sales,"Still to pick":pick,"Picked, not loaded":o.picked,"On truck":o.loaded,"Shipped":shipped+" of "+o.ordered}},
    {title:"Goods issue",id:shipped?shipped+" of "+o.ordered+" shipped":"Awaiting dispatch",stage:5,action:"Tracking",
      done:!o.demand,status:!shipped?"Pending":o.demand?"Partial":"Posted",
      text:"Goods issue records what left the warehouse. Tracking follows the shipment after dispatch.",
      fields:{"Delivery":o.delivery,"Outstanding":o.demand,"Last route":shipment?.via,"Vehicle":shipment?.vehicle,"Tracking":o.tracked?"Reviewed":"Pending"}},
    {title:"Order costs",id:"W100-"+o.sequence,stage:6,action:"Controlling",done:!!o.reviewed&&!o.demand,
      status:o.reviewed&&!o.demand?"Reviewed":"For review",
      text:"The warehouse reference groups costs for this order. The order value and costs are separate amounts.",
      fields:{"Sales order":o.sales,"Delivery":o.delivery,"Order value":money(o.net_value),"Recorded costs":money(o.order_cost)}}
  ];
}
