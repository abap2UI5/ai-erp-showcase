# EWM

| Area | App | Simulation | Class |
|---|---|---|---|
| Control center | Bin occupancy | A block storage on one screen: key figures, hall plan, aisles, recommendations | `ZCERP_CL_EWM_WHM_APP` |
| Control center | Wall screen | The plan in large, moves on by itself | `ZCERP_CL_EWM_WHM_APP_WALL` |
| Control center | 3D high-bay rack | Shelves colored by fill level, a click shows what lies on them | `ZCERP_CL_EWM_RACK_APP` |
| Control center | Lift monitor | The vertical lifts from the side, trays that give room away, open orders of the lifts | `ZCERP_CL_EWM_LIFT_MON_APP` |
| Control center | Workload | Open warehouse orders and warehouse tasks per queue | `ZCERP_CL_EWM_QUEUE_APP` |
| Control center | Resources | Who works on what, forklifts in the plan | `ZCERP_CL_EWM_RSRC_APP` |
| Control center | Warehouse shift plan | Who works in which shift on which resource, with a rest-time check | `ZCERP_CL_EWM_SHIFT_APP` |
| Control center | Goods receipt | Expected and arrived deliveries | `ZCERP_CL_EWM_INB_APP` |
| Control center | Goods issue | Deliveries and waves by progress | `ZCERP_CL_EWM_OUTB_APP` |
| Control center | Exceptions | Differences, stuck queues, posting errors | `ZCERP_CL_EWM_EXC_APP` |
| Control center | Warehouse network | Sites on the map, transfers between them, open work per warehouse | `ZCERP_CL_EWM_NET_APP` |
| Control center | Physical inventory | Counting progress, differences, uncounted bins | `ZCERP_CL_EWM_PI_APP` |
| Working in the warehouse | Scanner app | Every warehouse process on the handheld: confirm, goods receipt, move, repack, stock, physical inventory, goods issue, consumption, shipping - with camera, voice and new work by push | `ZCERP_CL_99_MOB_APP` |
| Working in the warehouse | Scanner app in the sample warehouse | The same app without an EWM system, every process posts | `ZCERP_CL_99_MOB_APP` |
| Working in the warehouse | Forklift screen | Scan the aisle, the answer in large type | `ZCERP_CL_EWM_WHM_APP_MOBILE` |
| Working in the warehouse | Packing station | Check, weigh, close the package, print the label | `ZCERP_CL_EWM_PACK_APP` |
| Working in the warehouse | Lift workplace | Pick and put away at the opening of a vertical lift: the tray from above, scan, confirm | `ZCERP_CL_EWM_LIFT_APP` |
| Working in the warehouse | Warehouse stock | Search by product, batch, HU and bin; post out | `ZCERP_CL_EWM_STK_APP` |
| Shipping | Signed delivery note | Show the document and have it signed | `ZCERP_CL_EWM_SIGN_APP` |
| Shipping | External warehouse | Inbound and outbound deliveries for a logistics provider | `ZCERP_CL_EWM_EXT_APP` |
| Analysis and optimization | Performance and key figures | Tasks per resource and hour, differences, waiting times, flow of goods | `ZCERP_CL_EWM_KPI_APP` |
| Analysis and optimization | Warehouse analysis | Stock age, empty bins, picks per bin, relocation proposals | `ZCERP_CL_EWM_ANA_APP` |
| Master data and setup | Maintain storage bins | Create, block, coordinates from spreadsheet, mass maintenance in a grid | `ZCERP_CL_EWM_BIN_APP` |
| Master data and setup | Trays and compartments | Lay out the trays of the vertical lifts, templates, a tray for new goods | `ZCERP_CL_EWM_LIFT_TRAY_APP` |
| Master data and setup | Setup | Verification profile, scan rules, values and authorization of the mobile processes, profiles of the devices | `ZCERP_CL_EWM_CFG_APP` |
| Master data and setup | Reprint labels | Labels for bins and handling units as PDF, print an HU label at the work center | `ZCERP_CL_EWM_LBL_APP` |
| Master data and setup | Duplicate inventory document | Read and copy an inventory document | `ZCERP_CL_EWM_WHM_APP_INVENTORY` |
| Operations | Operations | Logged-on devices, a message to a device, log of the postings | `ZCERP_CL_EWM_OPS_APP` |
