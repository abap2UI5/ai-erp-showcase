# Digital Warehouse

Choose **Digital Warehouse** on the start page. Open any station from its business module or use the [W100 walkthrough](connected-warehouse.md) to follow an order. Use **Reset warehouse** to restore the initial values. Shipping labels opens the SD app.

| Scene | Try it |
|---|---|
| Shipping labels | On delivery 80013001, move a field on the 102 × 152 mm canvas. Preview or download a test PDF. Go back to the delivery and register it with the simulated carrier. Choose the pencil beside one parcel, edit and apply the result. The PDF button now downloads that parcel’s custom label. Reopening the delivery clears the session layout. Export the packing list from the package table. |
| 360° inspection | Click the warehouse hotspot, select the seal on the pump drawing and schedule a two-hour repair. Advance twice. |
| Digital twin | Run a shift and block A12. Each tick represents an hour. The forklift, pallet, stock, costs and picking route change with the plant state. |
| Supply chain | Close Hamburg, advance time and compare the backlog and freight cost after rerouting to Rotterdam. |
| Time machine | Rewind and replay plant decisions. A new decision after rewinding replaces subsequent frames. Orders and form drafts have separate state. |
| Control room | Start the tour, enter `block A12` and `step`, or press F8. Only predefined simulation commands run. |
| Voice picking | Press Listen once before each answer or type `A12`, `two`, `confirm`. Recognition depends on browser permissions and may use a browser speech provider. Use only sample phrases. |
| Workflow designer | Edit `limit: 5000`, reconnect the graph and compare the two orders. Each successful path adds a case. Only the integer threshold is interpreted. |
| Process mining | Compare the latest case with all cases. Stage totals and paths are calculated from the sample event log using simulated durations. |
| Order inbox | Review the local English entity extraction, correct the quantity, enter P-100 and edit the reply. The order and confirmation stay in memory. |
| App builder | Add and rename fields, drag cards to change their order, run the generated form and submit locally. No executable source is generated. |
| Companion clients | Load sample rows and scan HU-4711. Reading a selection requires a spreadsheet add-in. The native scan action requires the mobile shell. The browser provides browser camera, sample and manual paths. |

## Direct render calls

All 51 builders in [custom-controls 6d4915d](https://github.com/abap2UI5-addons/custom-controls/tree/6d4915dd1d15ca9411ae0ba860b1c5729f6bc92f) and the three the Digital Warehouse stations added to custom-controls (`scene_3d`, `cargo_load`, `img_inspect`) have direct calls in ABAP classes under `src`, including the embedded mobile SDK. Tests and comments are excluded. Static usage cannot establish runtime availability on every device. Class names omit `z2ui5_cl_cci_`.

| Builder | Calls | First location |
|---|---:|---|
| `animate_css` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1692` |
| `barcode` | 2 | `src/02/01/zcerp_cl_sd_prt_app.clas.abap:295` |
| `barcode_scan` | 3 | `src/98/03/z2ui5_cl_mob_app.clas.abap:949` |
| `cargo_load` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:2100` |
| `chartjs` | 36 | `src/01/01/03/zcerp_cl_ewm_outb_app.clas.abap:230` |
| `clock` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1633` |
| `code_editor` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1691` |
| `data_grid` | 15 | `src/01/03/03/zcerp_cl_ewm_bin_app.clas.abap:302` |
| `diagram` | 1 | `src/99/02/zcerp_cl_99_app_module.clas.abap:203` |
| `diff_view` | 1 | `src/99/04/zcerp_cl_99_menu_app.clas.abap:233` |
| `doc_flow` | 3 | `src/02/01/zcerp_cl_sd_dlv_app.clas.abap:745` |
| `doc_preview` | 6 | `src/01/02/04/zcerp_cl_ewm_sign_app.clas.abap:444` |
| `driverjs` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1673` |
| `excel_bridge` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1762` |
| `fill_level` | 2 | `src/01/04/zcerp_cl_ewm_ana_app.clas.abap:396` |
| `floor_plan` | 9 | `src/01/01/02/zcerp_cl_ewm_rsrc_app.clas.abap:264` |
| `flow_editor` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1694` |
| `font_awesome` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1670` |
| `formula` | 1 | `src/09/01/zcerp_cl_co_val_app.clas.abap:330` |
| `gantt` | 1 | `src/06/01/zcerp_cl_pp_ord_app.clas.abap:318` |
| `gauge` | 1 | `src/01/04/zcerp_cl_ewm_kpi_app.clas.abap:418` |
| `gridstack` | 2 | `src/01/01/10/zcerp_cl_ewm_lift_tray_app.clas.abap:329` |
| `hall_3d` | 3 | `src/01/01/09/zcerp_cl_ewm_rack_app.clas.abap:256` |
| `heatmap` | 2 | `src/01/04/zcerp_cl_ewm_ana_app.clas.abap:415` |
| `image_crop` | 2 | `src/01/01/05/zcerp_cl_ewm_exc_app.clas.abap:306` |
| `image_markup` | 2 | `src/01/01/05/zcerp_cl_ewm_exc_app.clas.abap:336` |
| `imagemapster` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1637` |
| `img_inspect` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:3785` |
| `kanban` | 7 | `src/01/01/03/zcerp_cl_ewm_outb_app.clas.abap:263` |
| `key_press` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1672` |
| `markdown` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1677` |
| `micro_chart` | 3 | `src/01/04/zcerp_cl_ewm_kpi_app.clas.abap:350` |
| `mind_map` | 1 | `src/07/02/zcerp_cl_pm_cause_app.clas.abap:350` |
| `model_viewer` | 1 | `src/07/01/zcerp_cl_pm_equi_app.clas.abap:320` |
| `native_scan` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1764` |
| `net_status` | 2 | `src/98/03/z2ui5_cl_mob_app.clas.abap:2479` |
| `nlp` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1732` |
| `ocr` | 1 | `src/98/03/z2ui5_cl_mob_app.clas.abap:983` |
| `org_chart` | 4 | `src/04/02/zcerp_cl_mm_mat_app.clas.abap:1004` |
| `panorama` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1635` |
| `pdf_designer` | 1 | `src/02/01/zcerp_cl_sd_car_app.clas.abap:922` |
| `proj_gantt` | 1 | `src/09/01/zcerp_cl_co_order_app.clas.abap:474` |
| `rich_text` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1738` |
| `scan_input` | 16 | `src/01/01/07/zcerp_cl_ewm_stk_app.clas.abap:256` |
| `scene_3d` | 3 | `src/99/02/zcerp_cl_99_lab.clas.abap:2395` |
| `scheduler` | 5 | `src/01/01/02/zcerp_cl_ewm_shift_app.clas.abap:298` |
| `signature` | 1 | `src/01/02/04/zcerp_cl_ewm_sign_app.clas.abap:401` |
| `speech` | 2 | `src/98/03/z2ui5_cl_mob_app.clas.abap:2500` |
| `spreadsheet` | 1 | `src/02/01/zcerp_cl_sd_car_app.clas.abap:450` |
| `survey` | 1 | `src/08/01/zcerp_cl_qm_lot_app.clas.abap:550` |
| `terminal` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1675` |
| `validator` | 1 | `src/99/02/zcerp_cl_99_lab.clas.abap:1736` |
| `wake_lock` | 3 | `src/01/01/zcerp_cl_ewm_whm_app_mobile.clas.abap:179` |
| `world_map` | 4 | `src/01/01/08/zcerp_cl_ewm_net_app.clas.abap:163` |
