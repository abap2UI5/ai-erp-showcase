# A shift in warehouse W100

[Open W100](https://abap2ui5.github.io/ai-erp-showcase/?app_start=ZCERP_CL_99_LAB) and choose **Reset warehouse** for a fresh shift. This clears the shared browser simulation, including pending picks. The sample starts with 120 units and demand for 12. Use the **Order guide** to follow the order or **Warehouse overview** to change stations. All 27 stations are also searchable from Business apps.

## Play a warehouse challenge

Select **Challenges** on the home page. Each attempt creates a sales order for Customer 002 in W100. Expand the challenge line in the order guide to inspect your goals. Use **Document flow** to follow the related records. Return to the challenge list with Back and choose **Resume** to continue an existing attempt.

| Challenge | What to do | Success condition |
| --- | --- | --- |
| Quality rescue | Advance production by one hour. Inspect a clean part and release the held lot. Start the robot fleet. | Six finished pumps picked for this order |
| Port diversion | Produce twelve pumps, release the lot and choose **Via Rotterdam** in Tracking. Pick, load and dispatch the order. | All twelve units shipped via Rotterdam |
| Rush order | Open **Maintenance** in the factory, schedule service and advance two hours. Return to the factory and produce twelve pumps in two hours. Release the lot, reroute, pick and dispatch. | Ship the entire order via Rotterdam by the end of the fourth simulated hour |

Only simulated shift hours count. Reading the instructions never costs time. Working on another order can advance the shared clock, and starting a challenge can stop the shared machine or close the port for other orders. The lot and delivery belong to the individual order. A missed deadline or a shipment through the wrong port ends the attempt. A new attempt keeps the previous orders and creates a new one. **Reset warehouse** clears attempts along with the local simulation.

Run `node tools/check-challenges.cjs <site URL>` with Playwright available to exercise all three challenges in an isolated browser profile.

## Replay a sales order

Choose **Order replay** in the 3D factory or **Replay** in **Document flow** or **Your attempts**. Select an order and press **Play**. The camera follows production, maintenance, inspection, picking and dispatch. Drag to take control of the camera and use **Reset view** to return to automatic framing. Select a timeline entry, drag the slider or step through individual events. The speed selector changes playback speed only.

Try the rush order. Compare the maintenance cost with the additional freight cost at goods issue. Select **Truck loaded** to inspect the saved pallet layout. The stock figure belongs to the warehouse, while quantities shipped and costs belong to the selected order. A change in warehouse stock between snapshots may include work on other orders.

Replay reads saved states without resuming an order or posting actions. The live factory controls **Rewind** and **Redo** still change the simulation. Playback pauses local station timers while open. Other tabs can keep working. Reopen the player to see their new events.

The browser keeps the latest 300 events across the warehouse. Playback skips unchanged frames. Events from before replay was introduced have no 3D snapshots. Use **Recent order activity** to inspect retained log entries. Robot motion illustrates the saved layout and aisle conditions. Devices without WebGL show a floor plan.

## Understand an app and follow its documents

In the browser demo, select **How it works** in the order guide for a task, a concrete example and a description of the underlying logic. **View ABAP code** opens the corresponding class. For shared apps such as the mobile scanner, the example follows the selected process.

Open **Document flow** to follow the current sales order. Select a record or a linked number to see quantities, status and related documents. Try putting a scratched part on hold, then open its inspection lot. The detail panel explains how to release it. Use the action button to jump into the corresponding order step.

With multiple orders, the selector previews another order without switching your work. **Resume** makes it active. Shipped quantities and recorded costs belong to the selected order. **Recent order activity** shows up to ten matching events from the local shift history.

## Explore the 3D factory

Open **3D factory** from Home or select **Production** in the order guide. Drag to rotate, pinch to zoom and use ↺ to reset the camera. With the default twelve-pump order, **Advance one hour** produces six pumps. Select **Storage** to check the 126 available units in the warehouse monitor, then go back. **Run shift** advances the simulation repeatedly until you pause it or production for your order finishes.

Select **Quality** to put a scratched part on hold. Return to see the inspection light change and the robots stop. **Robot fleet** handles picking. **Dispatch** opens the loading bay. Choose **Stage load** there to see your saved pallet positions on the truck in the factory. Robot motion illustrates routes through the saved layout. Watching it does not post picks. The links below the scene also work without WebGL.

## Run your own orders

Choose **Create your first order** on the start page or **Create or resume sales order** in the SD sales order overview. Select a customer, enter a purchase order reference, choose the planned shipping offset in days and configure one P-100 line. Try three pumps for Customer 002 with reference PO-2048. The 11 kW motor requires stainless steel. Check the quote and choose **Release order** once per new order.

The active order appears above the form. Use the **Order guide** to run its production, inspect the lot, pick, load and dispatch. Repeat loading for quantities larger than one truck. Open **Sales orders** from a station to switch orders. **Resume** restores the selected order, including a quality hold, picks and staged cargo. Select any completed step in the guide to revisit it without posting it again. The warehouse stock, clock, equipment, port and active selection are shared across tabs in one browser profile.

In the last step compare each order’s quoted value with its operating costs. Group by order and measure cost to compare events. The CO line item key identifies the order on shared internal order 400102. Three units via Hamburg add EUR 24 freight. This exercise does not post an invoice or calculate profit.

## Jump between stations

In the browser demo, the strip above each app follows the active order. An underline marks the view, green checks mark completed steps and blue highlights the next action. A quality hold appears in red. Select any step to explore it or use **Go to** to resume work. Opening a step does not post production, release a lot or dispatch goods. Tracking and controlling count as viewed after full dispatch. On phones, swipe the strip sideways for more steps. Use **Hide steps** to keep only the order status and suggested action above the app.

## Follow the guided tour

On the start page choose **Start guided tour**. The seven steps follow one training order. Choose the business app on a step to check its document. Use Back to return, the **Order guide** to review a station and **Finish tour** to return to the start page. The tour continues the shared shift, so reset first if you want the exact figures below.

| Step | Try it | Check the result |
|---|---|---|
| 1. Sell | Release 12 pumps with the default 5 kW motor | SD order 10004717, PP order 1000117, QM lot 040000000117 and delivery 80012117 |
| 2. Build | Advance two hours | Two confirmations of six. Unrestricted stock rises from 120 to 132 |
| 3. Inspect | Hold the scratched part, inspect a clean part and release it | The lot changes from rejected to accepted. Picking resumes |
| 4. Pick | Start the fleet and wait for 12 picks | 120 available and 12 picked. EWM can also include blocked stock |
| 5. Load | Auto-load, stage, visit Packing desk, then return and dispatch | 12 loaded replaces 12 picked. Available stock stays at 120 |
| 6. Track | Follow the shipment before trying a port closure | 12 shipped via Hamburg at EUR 8 per unit |
| 7. Reconcile | Compare the BI event log with internal order 400102 | EUR 96 freight in the default run. Search for W100-17 in actual costs |

### Explore all eight tools on one order

Use the blue **Guided tour** section for optional tools. The seven steps stay visible while you explore. Use the return button to get back to the same step. Keep the default order and use a fresh shift for this example.

1. Release the order. Open **Live ABAP Inspector** to see the CONFIGURE event, data, generated XML and class. Ask **ERP copilot** why the order has not shipped.
2. In Production choose **Autonomous factory** and **One cycle**. Return and advance one more hour. **Start line** can complete the remaining steps automatically, so use a single cycle for the manual tour.
3. In Quality check open **Parcel inspection** and scan the marked sample. The hold blocks shipping. Return and inspect a clean part, then release the lot.
4. In Picking open **Voice picking**. Submit the displayed bin, quantity and confirmation separately. A standard layout starts with C04, 2 and confirm. Check the same picks in **Multiplayer ERP**. Optionally pair a guest. Return to Picking and start the robots to complete the remaining units.
5. In Dispatch choose **3D packing station**, **Auto pack** and **Stage on truck**. Check the saved pallets in Dispatch. Open **What-if simulation** and compare Hamburg with Rotterdam. Choose Rotterdam, return to Dispatch and dispatch the staged truck.
6. In Tracking check the port and delivery. Use **Document flow** to follow the same records back to the customer order.
7. In Controlling compare EUR 156 with the EUR 96 Hamburg example. Twelve pumps at EUR 5 extra each account for the difference. Use **Replay** in Document flow to review the postings, then **Finish tour**.

## Check a scanner posting in other apps

From a fresh shift, choose **Transfer between storage locations** under MM. Select **Transfer to storage location**, then enter 0002, P-100 and 5. Confirm with OK and **Post (F4)**. Note the material document. Reopen other apps from the catalog.

- **IM / Stock overview** shows 115 unrestricted units at 1000 / 0001 and 40 at 1000 / 0002.
- **WM / Stock display** shows 115 unrestricted units and 10 in inspection after scanning P-100.
- **IM / Material documents** shows movement 311. Open the document number from the scanner.
- **EWM / Warehouse stock** includes the five blocked units in its total. Filter by P-100 and check the stock types.

## Try a different route

1. **Product configurator**. Select the 11 kW motor. The quote requires a stainless housing. Select it, review the parts list and release the order. The print dialog can save a PDF.
2. **Digital twin**. Advance one hour. The 11 kW assembly produces three units per hour, so stock rises to 123 and nine remain to produce. Advance three more hours to complete the order. A configured order waits for manual dispatch. The standard unconfigured shift simulates ongoing production and outbound traffic.
3. **Visual quality inspection**. Select the scratched part, inspect it and hold the lot. Try staging a load. Picking and staging should stop. Return to inspection, inspect a clean part and release the lot.
4. **Warehouse layout designer**. Add racks away from the doors, inspect the 3D view and apply the layout. **Augmented reality warehouse** uses the saved bins. Locate C04 in the default layout or tap a rack. Pick two units. Camera access is optional. QR detection depends on the browser.
5. **Robot Fleet**. Start the fleet and block A12. Watch 20 vehicles replan around occupied cells and visit chargers. Completed trips post picks in pairs while the order needs stock. Reopen A12.
6. **3D truck loading**. Choose Auto-load. Drag pallets in the plan and inspect the weight distribution. Stage the load. Each pallet consumes one unit, using picks before available stock. To test a blocked dispatch, close Hamburg in **Global control tower**, return to the truck and try Dispatch. Route via Rotterdam, then dispatch. The globe shows the last shipment.
7. **Interactive BI studio**. Group events by port or action, add a chart and export the log as CSV.

## Try a disruption

- **Predictive maintenance**. Increase the vibration trend and run the sensor. Schedule maintenance and advance two hours. Compare downtime with the digital twin.
- **Offline warehouse**. Disconnect, queue a pick, then choose Competing pick. Reconnect and review the conflict. Retry using the latest stock or discard the queued entry.
- **Autonomous factory**. Release five pumps and select Start line. Trigger a leak, schedule service and restart. The line accepts clean lots automatically, picks in pairs and dispatches loads of up to 35 pallets. A quality hold requires manual release. Leaving the station stops automation.
- **What-if simulation**. Slide the Hamburg delay past four hours. Rotterdam becomes faster and costs five euros more per unit. Only the route buttons update the shared port.
- **Voice picking**. Read the indicated rack, quantity and confirmation in separate steps. Typing works locally. Browser speech recognition may use a remote service. Select English or German before starting the microphone.
- **3D packing station**. Drag the pump into the box. Select a carton to rotate it. Stack lighter cartons on compatible bases or use Auto pack. One pump occupies one pallet. Stage on truck saves the manifest for Load truck. The desk assumes a trailer and replaces any prior staged plan.
- **Parcel inspection**. Release an order and scan the marked sample. The red sticker creates one Q3 notification per lot and blocks shipping. Inspect a clean part in Visual inspection to release it. Camera mode detects isolated brown rectangles with red markers on a light background. It cannot diagnose physical damage.
- **Live ABAP Inspector**. Open How it works in a catalog app. Inspect recent control clicks, committed events, the active data and generated view XML. The source tab loads the ABAP class for this build on demand.
- **Multiplayer ERP**. Open a second operator in another tab of this browser. Claim the order in one tab. Try claiming it in the other, then release it and switch operators.

  For separate browsers, keep the host tab open and exchange an offer and answer for each trusted guest. Use devices on a network that permits direct WebRTC connections. No signaling server or relay is used. Guests see the current order and the live 3D scene in Multiplayer ERP. Complete production and release the lot on the host. A guest can then post a pick on the host. An outdated request or active operator lock prevents the pick. Disconnect all or reload to end sharing. Guest databases stay separate.
- **ERP copilot**. Choose Pick 2. Compare the preview with available stock and confirm or cancel. Changes in another tab invalidate the proposal. Ask why the order has not shipped, compare the recorded maintenance and total order costs or preview a balanced load. On-device AI requires browser support and may need a model download. Its text cannot post transactions.

## What is shared

The [shared mock](../src/98/02/zabaputil_cl_bus_mock.clas.abap) holds the business documents, master data and stock. The [shift](../src/99/02/zcerp_cl_99_lab.clas.abap) tracks production, picking, quality, machine state, dispatch and costs. The 91 original catalog entries and 27 stations use one shift. The 53 services still distinguish materials, batches, storage locations and stock types. Unrelated documents keep their own identifiers. A quality notification for a shaft does not block the pump delivery.

The [browser adapter](../tools/warehouse/business.mjs) persists changed service data in IndexedDB and coordinates tabs with the same origin and browser profile. WM and EWM are alternative bin views of matching inventory balances. Avoid adding the two views together. The status strip tracks P-100 at plant 1000, storage location 0001. It is not the total of every material displayed in a report.

Each release adds a sales order, production order, inspection lot and delivery. The browser keeps the order list and linked business documents until reset. The time machine navigates local simulation frames only. Use **Reset warehouse** for a fresh business dataset. App-local filters, unsaved forms, camera streams and active simulation timers remain local to the view. A separate browser profile starts an independent shift.

The [browser modules](../tools/warehouse) add interactive stations to the static build. On an ABAP system these stations link to the public browser demo, with a separate session. The browser stores simulation data on this origin and shares it between tabs of the same profile. Offline mode simulates a disconnected scanner and persists the queue. Loading the site still requires connectivity. Use fictional data only.

The assistant uses local rules and can request advice from an optional on-device language model. Inspection compares image regions with a reference. Vibration forecasts extrapolate a linear trend. Vehicle weights, supports and routes are illustrative. No live machines, carriers, external AI or enterprise systems are connected.
