# A shift in warehouse W100

[Open W100](https://abap2ui5.github.io/ai-erp-showcase/?app_start=ZCERP_CL_99_LAB) and choose **Reset warehouse** for a fresh shift. This clears the shared browser simulation, including pending picks. The sample starts with 48 units and demand for 12. Use **Next** to follow the order or **Warehouse overview** to change stations. All 23 stations are also searchable from Business apps.

## Get twelve pumps out the door

1. **Product configurator**. Select the 11 kW motor. The quote requires a stainless housing. Select it, review the parts list and release the order. The print dialog can save a PDF.
2. **Digital twin**. Advance one hour. The 11 kW assembly produces three units per hour, so stock rises to 51 and nine remain to produce. Advance three more hours to complete the order. A configured order waits for manual dispatch. The standard unconfigured shift simulates ongoing production and outbound traffic.
3. **Visual quality inspection**. Select the scratched part, inspect it and hold the lot. Try staging a load. Picking and staging should stop. Return to inspection, inspect a clean part and release the lot.
4. **Warehouse layout designer**. Add racks away from the doors, inspect the 3D view and apply the layout. **Augmented reality warehouse** uses the saved bins. Locate C04 in the default layout or tap a rack. Pick two units. Camera access is optional. QR detection depends on the browser.
5. **Autonomous warehouse**. Start the fleet and block A12. Watch 20 vehicles replan around occupied cells and visit chargers. Completed trips post picks in pairs while the order needs stock. Reopen A12.
6. **3D truck loading**. Choose Auto-load. Drag pallets in the plan and inspect the weight distribution. Stage the load. Each pallet consumes one unit, using picks before available stock. To test a blocked dispatch, close Hamburg in **Global control tower**, return to the truck and try Dispatch. Route via Rotterdam, then dispatch. The globe shows the last shipment.
7. **Interactive BI studio**. Group events by port or action, add a chart and export the log as CSV.

## Try a disruption

- **Predictive maintenance**. Increase the vibration trend and run the sensor. Schedule maintenance and advance two hours. Compare downtime with the digital twin.
- **Offline warehouse**. Disconnect, queue a pick, then choose Competing pick. Reconnect and review the conflict. Retry using the latest stock or discard the queued entry.
- **Multiplayer ERP**. Open a second operator in another tab of this browser. Claim the order in one tab. Try claiming it in the other, then release it and switch operators.
- **ERP copilot**. Choose Pick 2. Compare the preview with available stock and confirm or cancel. Changes in another tab invalidate the proposal.

## What is shared

The [ABAP simulation](../src/99/02/zcerp_cl_99_lab.clas.abap) holds stock, picking, quality, production, machine condition, freight and costs. Business actions feed the simulation. PP confirmations add yield, PM notifications stop the machine, QM notifications hold the lot, and SD packing and shipment progression record document references. To see the handover, open Packing desk from the truck, open delivery 80012007 and pack item 10. Return to the overview to see the delivery and handling unit.

The original 91 entries retain their own sample documents and units. A reference in W100 does not convert an unrelated sample delivery into the pump order. The time machine rewinds ABAP plant frames in the current session. It cannot undo separate business documents or browser settings.

The [browser modules](../tools/warehouse) add twelve interactive stations to the static build. On an ABAP system these stations link to the public browser demo, with a separate session. The browser stores simulation data on this origin and shares it between tabs of the same profile. Offline mode simulates a disconnected scanner and persists the queue. Loading the site still requires connectivity. Use fictional data only.

The assistant uses fixed commands. Inspection compares image regions with a reference. Vibration forecasts extrapolate a linear trend. Vehicle weights, supports and routes are illustrative. No live machines, carriers, external AI or enterprise systems are connected.
