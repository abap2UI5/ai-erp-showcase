"! <p class="shorttext synchronized" lang="en">Start page - the modules and their apps</p>
"!
"! The one list of what this repository offers: every module and, per
"! module, every app - the ones that are built and the ones that are
"! planned. A planned app has no class and is shown greyed out. The start
"! page (<em>zcerp_cl_99_app_start</em>) and the page of a module
"! (<em>zcerp_cl_99_app_module</em>) show nothing but this list.
"!
"! An app is named by its class and created by that name, so the catalogue
"! needs none of them at activation. Whoever builds an app adds its class
"! here. The module pages use the same list.
"!
"! The process of a module (<em>process</em>) is data here as well: which
"! app hands over to which one, in the order of the business process - the
"! page of the module draws it as a flowchart.
CLASS zcerp_cl_99_app_catalog DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_module,
        key         TYPE string,
        " the folder of the module below src
        folder      TYPE string,
        " the name of the module: cloud-ewm, cloud-im ...
        name        TYPE string,
        " the short name the tile carries: EWM, SD, IM ...
        title       TYPE string,
        " the name written out: Extended Warehouse Management ...
        description TYPE string,
        icon        TYPE string,
      END OF ty_s_module.
    TYPES ty_t_module TYPE STANDARD TABLE OF ty_s_module WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_app,
        " the module the app belongs to (ty_s_module-key)
        module      TYPE string,
        " the heading the app is listed under on the page of its module
        topic       TYPE string,
        title       TYPE string,
        description TYPE string,
        icon        TYPE string,
        " the class of the app, in upper case - initial: planned, not built
        class       TYPE string,
        source_dir  TYPE string,
        example     TYPE string,
        " the start parameters the app is opened with, as in the address:
        " area=WM&process=WM_TO_CONFIRM - warehouse scenes and the scanner app
        " (ZCERP_CL_99_MOB_APP) takes them, one entry per area or process
        start       TYPE string,
        " filled by apps( ): what names the app in a process and in a menu -
        " the class, with the start parameters after a ? - initial: planned
        id          TYPE string,
      END OF ty_s_app.
    TYPES ty_t_app TYPE STANDARD TABLE OF ty_s_app WITH EMPTY KEY.

    TYPES:
      "! One step of the process of a module: from one app to the next
      BEGIN OF ty_s_flow,
        " the app the step starts from (ty_s_app-id)
        from  TYPE string,
        " the app it goes on with (ty_s_app-id)
        to    TYPE string,
        " what goes from one to the other - optional
        label TYPE string,
      END OF ty_s_flow.
    TYPES ty_t_flow TYPE STANDARD TABLE OF ty_s_flow WITH EMPTY KEY.

    "! Every module, in the order of its folder
    CLASS-METHODS modules
      RETURNING
        VALUE(result) TYPE ty_t_module.

    "! The apps of one module, built and planned, in the order they are shown
    "! @parameter module | the key of the module - initial: the apps of every module
    CLASS-METHODS apps
      IMPORTING
        module        TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_app.

    "! The process of a module: its built apps in the order of the business
    "! process, one row per step - initial for a module that has none
    "! @parameter module | the key of the module
    CLASS-METHODS process
      IMPORTING
        module        TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_flow.

    "! How many apps of a module are built, and how many it has in all
    CLASS-METHODS app_count
      IMPORTING
        module TYPE clike
      EXPORTING
        built  TYPE i
        total  TYPE i.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_99_app_catalog IMPLEMENTATION.

  METHOD modules.

    result = VALUE #(
      ( key = `MM` folder = `04` name = `cloud-mm`
        title = `MM`
        description = `Materials Management`
        icon = `sap-icon://cart` )
      ( key = `SD` folder = `02` name = `cloud-sd`
        title = `SD`
        description = `Sales and Distribution`
        icon = `sap-icon://sales-order` )
      ( key = `PP` folder = `06` name = `cloud-pp`
        title = `PP`
        description = `Production Planning`
        icon = `sap-icon://factory` )
      ( key = `CO` folder = `09` name = `cloud-co`
        title = `CO`
        description = `Controlling`
        icon = `sap-icon://money-bills` )
      ( key = `EWM` folder = `01` name = `cloud-ewm`
        title = `EWM`
        description = `Extended Warehouse Management`
        icon = `sap-icon://shipping-status` )
      ( key = `IM` folder = `03` name = `cloud-im`
        title = `IM`
        description = `Inventory Management`
        icon = `sap-icon://product` )
      ( key = `WM` folder = `05` name = `cloud-wm`
        title = `WM`
        description = `Warehouse Management`
        icon = `sap-icon://inventory` )
      ( key = `PM` folder = `07` name = `cloud-pm`
        title = `PM`
        description = `Plant Maintenance`
        icon = `sap-icon://wrench` )
      ( key = `QM` folder = `08` name = `cloud-qm`
        title = `QM`
        description = `Quality Management`
        icon = `sap-icon://quality-issue` )
      ( key = `UTIL` folder = `99` name = `util`
        title = `UTIL`
        description = `Utilities`
        icon = `sap-icon://settings` ) ).

  ENDMETHOD.

  METHOD apps.

    DATA(lt_app) = VALUE ty_t_app(
      ( module = `EWM` topic = `Control center`
        title = `Bin occupancy`
        description = `A block storage on one screen: key figures, hall plan, aisles, recommendations`
        icon = `sap-icon://inspection`
        example = `Switch from 2D to 3D. Rotate the warehouse to compare occupied and free positions by color.`
        class = `ZCERP_CL_EWM_WHM_APP` source_dir = `01/01` )
      ( module = `EWM` topic = `Control center`
        title = `Wall screen`
        description = `The plan in large, moves on by itself`
        icon = `sap-icon://sys-monitor`
        example = `Use the forward arrow to cycle through warehouse views and compare fill levels across lanes.`
        class = `ZCERP_CL_EWM_WHM_APP_WALL` source_dir = `01/01` )
      ( module = `EWM` topic = `Control center`
        title = `3D high-bay rack`
        description = `Shelves colored by fill level, a click shows what lies on them`
        icon = `sap-icon://database`
        example = `Keep W100 and 0010. Select a colored shelf to see the products stored there.`
        class = `ZCERP_CL_EWM_RACK_APP` source_dir = `01/01/09` )
      ( module = `EWM` topic = `Control center`
        title = `Lift monitor`
        description = `The vertical lifts from the side, trays that give room away, open orders of the lifts`
        icon = `sap-icon://vertical-bar-chart`
        example = `Refresh W100 and 0030. Look for a tall tray with little stock to spot wasted space.`
        class = `ZCERP_CL_EWM_LIFT_MON_APP` source_dir = `01/01/10` )
      ( module = `EWM` topic = `Control center`
        title = `Workload`
        description = `Open warehouse orders and warehouse tasks per queue`
        icon = `sap-icon://task`
        example = `Read W100 and compare the oldest task in BLOCK with INBOUND. Which queue needs help first?`
        class = `ZCERP_CL_EWM_QUEUE_APP` source_dir = `01/01/01` )
      ( module = `EWM` topic = `Control center`
        title = `Resources`
        description = `Who works on what, forklifts in the plan`
        icon = `sap-icon://employee`
        example = `Choose Hall plan to locate the forklifts. Switch back to List to see which resources are idle.`
        class = `ZCERP_CL_EWM_RSRC_APP` source_dir = `01/01/02` )
      ( module = `EWM` topic = `Control center`
        title = `Warehouse shift plan`
        description = `Who works in which shift on which resource, with a rest-time check`
        icon = `sap-icon://appointment-2`
        example = `Read W100 and look for the highlighted scheduling conflicts. Move a shift and check the warning count.`
        class = `ZCERP_CL_EWM_SHIFT_APP` source_dir = `01/01/02` )
      ( module = `EWM` topic = `Control center`
        title = `Goods receipt`
        description = `Expected and arrived deliveries`
        icon = `sap-icon://inbox`
        example = `Open the overdue delivery card in W100 to see which items still need to arrive.`
        class = `ZCERP_CL_EWM_INB_APP` source_dir = `01/01/04` )
      ( module = `EWM` topic = `Control center`
        title = `Goods issue`
        description = `Deliveries and waves by progress`
        icon = `sap-icon://outbox`
        example = `Choose Waves by progress, then open a delivery card to inspect its items and warehouse tasks.`
        class = `ZCERP_CL_EWM_OUTB_APP` source_dir = `01/01/03` )
      ( module = `EWM` topic = `Control center`
        title = `Exceptions`
        description = `Differences, stuck queues, posting errors`
        icon = `sap-icon://alert`
        example = `Read W100 and compare stuck queues with posting errors to see what is blocking work.`
        class = `ZCERP_CL_EWM_EXC_APP` source_dir = `01/01/05` )
      ( module = `EWM` topic = `Control center`
        title = `Warehouse network`
        description = `Sites on the map, transfers between them, open work per warehouse`
        icon = `sap-icon://map-2`
        example = `Select a site on the map to see its transfers. Compare the number of open tasks with a second site.`
        class = `ZCERP_CL_EWM_NET_APP` source_dir = `01/01/08` )
      ( module = `EWM` topic = `Control center`
        title = `Physical inventory`
        description = `Counting progress, differences, uncounted bins`
        icon = `sap-icon://checklist`
        example = `Read W100 and compare open documents with counted items to find unfinished counts.`
        class = `ZCERP_CL_EWM_PI_APP` source_dir = `01/01/06` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Scanner app`
        description = `Every warehouse process on the handheld: confirm, goods receipt, move, repack, stock, physical inventory, goods issue, consumption, shipping - with camera, voice and new work by push`
        icon = `sap-icon://bar-code`
        example = `Enter FORK1 as the resource in W100 and choose Log on. Open Forklift check to start the safety checklist.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=EWM` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Scanner app in the sample warehouse`
        description = `The same app without an EWM system, every process posts`
        icon = `sap-icon://bar-code`
        example = `Enter HAND1 in W100 and choose Log on. Open Confirm warehouse task to see the next picking step.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=EWM&source=demo` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Forklift screen`
        description = `Scan the aisle, the answer in large type`
        icon = `sap-icon://shipping-status`
        example = `Type 4001 and press Enter to locate the lane. Try 4307 to see how a blocked lane is marked.`
        class = `ZCERP_CL_EWM_WHM_APP_MOBILE` source_dir = `01/01` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Packing station`
        description = `Check, weigh, close the package, print the label`
        icon = `sap-icon://suitcase`
        example = `At PACK in W100, enter 340063810000005013 and choose Read to see what is ready to pack.`
        class = `ZCERP_CL_EWM_PACK_APP` source_dir = `01/02/04` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Warehouse stock`
        description = `Search by product, batch, HU and bin; post out`
        icon = `sap-icon://search`
        example = `Search for P-100 in W100. Compare the quantities available in different bins.`
        class = `ZCERP_CL_EWM_STK_APP` source_dir = `01/01/07` )
      ( module = `EWM` topic = `Shipping`
        title = `Signed delivery note`
        description = `Show the document and have it signed`
        icon = `sap-icon://signature`
        example = `Search W100 and open delivery 80004714. Draw a test signature to see it on the delivery note.`
        class = `ZCERP_CL_EWM_SIGN_APP` source_dir = `01/02/04` )
      ( module = `EWM` topic = `Shipping`
        title = `External warehouse`
        description = `Inbound and outbound deliveries for a logistics provider`
        icon = `sap-icon://factory`
        example = `Open an outbound delivery for carrier 003 to check what the external site still needs to ship.`
        class = `ZCERP_CL_EWM_EXT_APP` source_dir = `01/03/03` )
      ( module = `EWM` topic = `Analysis and optimization`
        title = `Performance and key figures`
        description = `Tasks per resource and hour, differences, waiting times, flow of goods`
        icon = `sap-icon://line-chart`
        example = `Change the period from Last 24 hours and choose Read. Compare the number of tasks per resource.`
        class = `ZCERP_CL_EWM_KPI_APP` source_dir = `01/04` )
      ( module = `EWM` topic = `Analysis and optimization`
        title = `Warehouse analysis`
        description = `Stock age, empty bins, picks per bin, relocation proposals`
        icon = `sap-icon://heatmap-chart`
        example = `Change Old from days from 90 to 30 and choose Analyze to see how much stock now counts as old.`
        class = `ZCERP_CL_EWM_ANA_APP` source_dir = `01/04` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Maintain storage bins`
        description = `Create, block, coordinates from spreadsheet, mass maintenance in a grid`
        icon = `sap-icon://map`
        example = `Search for storage type 0010 in W100. Select a bin to inspect its settings.`
        class = `ZCERP_CL_EWM_BIN_APP` source_dir = `01/03/03` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Trays and compartments`
        description = `Lay out the trays of the vertical lifts, templates, a tray for new goods`
        icon = `sap-icon://grid`
        example = `Load storage type 0030 in W100. Open a tray and select a compartment to inspect its dimensions.`
        class = `ZCERP_CL_EWM_LIFT_TRAY_APP` source_dir = `01/01/10` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Setup`
        description = `Verification profile, scan rules, values and authorization of the mobile processes, profiles of the devices`
        icon = `sap-icon://action-settings`
        example = `Enter 01-01-01|P-100 in the test scan field for W100. Press Enter to see the bin and product recognized together.`
        class = `ZCERP_CL_EWM_CFG_APP` source_dir = `01/03/01` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Reprint labels`
        description = `Labels for bins and handling units as PDF, print an HU label at the work center`
        icon = `sap-icon://print`
        example = `Search for handling units in PACK-01. Select one to preview the label before printing.`
        class = `ZCERP_CL_EWM_LBL_APP` source_dir = `01/03/03` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Duplicate inventory document`
        description = `Read and copy an inventory document`
        icon = `sap-icon://duplicate`
        example = `Read document 100000101 for 2026. Choose Duplicate to create a fresh count from its items.`
        class = `ZCERP_CL_EWM_WHM_APP_INVENTORY` source_dir = `01/03` )
      ( module = `EWM` topic = `Operations`
        title = `Operations`
        description = `Logged-on devices, a message to a device, log of the postings`
        icon = `sap-icon://activity-items`
        example = `Read W100 and find an idle resource. Draft a message such as Please clear door 3.`
        class = `ZCERP_CL_EWM_OPS_APP` source_dir = `01/03/02` )
      ( module = `SD` topic = `Desk`
        title = `Sales order overview`
        description = `Sales order with document flow: deliveries and shipment`
        icon = `sap-icon://sales-order`
        example = `Search with Only open selected. Open an order to trace its items through delivery and shipment.`
        class = `ZCERP_CL_SD_ORD_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Rework delivery`
        description = `Quantity, partners, serial numbers, weight, goods issue`
        icon = `sap-icon://shipping-status`
        example = `Choose Search with Only without goods issue selected. Open a delivery to see what still needs to ship.`
        class = `ZCERP_CL_SD_DLV_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Packing desk`
        description = `Create, pack and repack handling units`
        icon = `sap-icon://suitcase`
        example = `Enter 80012007 and choose Open. Choose Pack on item 10 to move one S-400 onto the pallet.`
        class = `ZCERP_CL_SD_PACK_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Shipment`
        description = `Assign deliveries, set the status`
        icon = `sap-icon://car-rental`
        example = `Keep planning point 1000 and find shipment 1122. Check its status and look for delivery 80012008.`
        class = `ZCERP_CL_SD_SHP_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Carriers`
        description = `Register a shipment with the parcel service, get the label`
        icon = `sap-icon://paper-plane`
        example = `Open delivery 80013001. Edit a parcel, move the address on the label and preview the PDF.`
        class = `ZCERP_CL_SD_CAR_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Sales order board`
        description = `Sales orders as a Kanban board: deliver, goods issue and billing by dragging`
        icon = `sap-icon://process`
        example = `Drag order 10004715 from Open to In picking and check how the column totals change.`
        class = `ZCERP_CL_SD_KAN_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Delivery note and invoice`
        description = `Documents as PDF, invoice with payment QR code`
        icon = `sap-icon://pdf-attachment`
        example = `Select a delivery and preview its delivery note. Choose an invoiced delivery to see the payment QR code.`
        class = `ZCERP_CL_SD_PRT_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Analysis`
        title = `Sales analysis`
        description = `From quotation to billing, revenue bridge, Pareto by customer`
        icon = `sap-icon://bar-chart`
        example = `Change the period and choose Refresh. Compare incoming orders with the value already billed.`
        class = `ZCERP_CL_SD_ANA_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Mobile`
        title = `Load shipment`
        description = `Scan the deliveries of a shipment`
        icon = `sap-icon://bar-code`
        example = `Choose Load shipment. Enter 1122, then scan 112345678000000200 to match a package to its delivery.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=SD` )
      ( module = `IM` topic = `Stock`
        title = `Stock overview`
        description = `Storage location, batch and special stocks in one list, with a view into EWM`
        icon = `sap-icon://product`
        example = `Search plant 1000 for P-100. Compare unrestricted stock and quality stock across locations.`
        class = `ZCERP_CL_IM_STOCK_APP` source_dir = `03/01` )
      ( module = `IM` topic = `Stock`
        title = `Transfer posting`
        description = `Stock transfer, change the stock type, goods issue`
        icon = `sap-icon://move`
        example = `Choose Read stock for P-100 in plant 1000. Select a source row to open the transfer form.`
        class = `ZCERP_CL_IM_MOVE_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Post goods movement`
        description = `Free posting with a movement type`
        icon = `sap-icon://add-document`
        example = `Keep movement 201 and choose Inspect. Check the sample V-500 line before posting any changes.`
        class = `ZCERP_CL_IM_GM_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Material documents`
        description = `Display and reverse`
        icon = `sap-icon://documents`
        example = `Search for P-100 in the displayed date range. Open a document to see which quantities moved.`
        class = `ZCERP_CL_IM_DOC_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Stock monitor`
        description = `Stocks and movements of a storage location at a glance`
        icon = `sap-icon://sys-monitor`
        example = `Change the period from 14 days and choose Refresh to compare recent movements at location 0001.`
        class = `ZCERP_CL_IM_MON_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Stock transfer with purchase requisition`
        description = `Transfer stock and request the demand internally`
        icon = `sap-icon://request`
        example = `Keep P-100 and 5 PC. Choose Inspect to check the transfer from plant 1000 to 2000 before posting.`
        class = `ZCERP_CL_IM_RELOC_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Physical inventory`
        title = `Count physical inventory`
        description = `Count, enter serial numbers, add materials`
        icon = `sap-icon://checklist`
        example = `Search plant 1000. Open document 100000101 and enter 10 in the first count field.`
        class = `ZCERP_CL_IM_CNT_APP` source_dir = `03/03` )
      ( module = `IM` topic = `Physical inventory`
        title = `Create and post inventory document`
        description = `Create the document, post differences`
        icon = `sap-icon://create`
        example = `Choose Create for plant 1000 and location 0001. Review the five stock lines and toggle a row to change your selection.`
        class = `ZCERP_CL_IM_PID_APP` source_dir = `03/03` )
      ( module = `MM` topic = `Desk`
        title = `Purchase order overview`
        description = `Purchase orders with items, schedule lines and texts`
        icon = `sap-icon://cart`
        example = `Choose Search with the sample dates. Open a purchase order to see its items and delivery schedule.`
        class = `ZCERP_CL_MM_PO_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Open purchase orders`
        description = `Report of open purchase orders with dates and blocks`
        icon = `sap-icon://list`
        example = `Set Delay from to 1 day and choose Search to focus on overdue deliveries.`
        class = `ZCERP_CL_MM_OPEN_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Copy purchase order`
        description = `Copy a single purchase order as a template`
        icon = `sap-icon://duplicate`
        example = `Choose Search, select a purchase order as a template and change a quantity in the copy.`
        class = `ZCERP_CL_MM_COPY_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Copy scheduling agreement`
        description = `Copy a scheduling agreement with its items`
        icon = `sap-icon://copy`
        example = `Choose Search and select a scheduling agreement. Compare the proposed dates in the copy with the original.`
        class = `ZCERP_CL_MM_SAC_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Check EDI scheduling agreement`
        description = `Check and post incoming schedule lines`
        icon = `sap-icon://inspection`
        example = `Open the inbound line for agreement 5500000001 and compare its requested quantity with the schedule.`
        class = `ZCERP_CL_MM_EDI_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Release purchase requisitions`
        description = `Edit, release and order requisitions in mass`
        icon = `sap-icon://approvals`
        example = `Keep plant 1000 and Not ordered. Select an open requisition to inspect its release options.`
        class = `ZCERP_CL_MM_PREQ_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Invoice verification`
        description = `Invoice against purchase order and goods receipt, payment by payment QR code`
        icon = `sap-icon://monitor-payments`
        example = `Choose Search and open a flagged invoice. Compare the billed quantity with the purchase order.`
        class = `ZCERP_CL_MM_IV_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Analysis`
        title = `Purchasing analysis`
        description = `Order value by supplier (Pareto), from demand to invoice`
        icon = `sap-icon://bar-chart`
        example = `Choose Evaluate and follow the orange line to 80%. Find the suppliers behind most of the order value.`
        class = `ZCERP_CL_MM_ANA_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Material master`
        description = `Texts, units, valuation, bill of materials`
        icon = `sap-icon://product`
        example = `Search for P-100 and select the pump. Compare its weight and unit with another material.`
        class = `ZCERP_CL_MM_MAT_APP` source_dir = `04/02` )
      ( module = `MM` topic = `Desk`
        title = `Classify material`
        description = `Maintain and pass on characteristics`
        icon = `sap-icon://tags`
        example = `Search for P-100 and open its PUMP class. Change a characteristic to try the value help.`
        class = `ZCERP_CL_MM_CLS_APP` source_dir = `04/02` )
      ( module = `MM` topic = `Mobile`
        title = `Transfer between storage locations`
        description = `Scan the storage location and the materials, post the transfer`
        icon = `sap-icon://bar-code`
        example = `Open Transfer to storage location. Enter 0002 and P-100, pressing Enter after each. Tap 5 and OK to prepare the move.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=MM` )
      ( module = `WM` topic = `Mobile`
        title = `Confirm transfer order`
        description = `Confirm open transfer orders item by item`
        icon = `sap-icon://bar-code`
        example = `Type 501 and press Enter. Follow the prompts to match the source bin and storage unit to this order.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_TO_CONFIRM` )
      ( module = `WM` topic = `Mobile`
        title = `Create transfer requirement`
        description = `Report a requirement and convert it into an order`
        icon = `sap-icon://add-document`
        example = `Type P-100 and press Enter. Tap 6 and OK, then enter SUPPLY-01 and press Enter to prepare the request.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_TR_CREATE` )
      ( module = `WM` topic = `Mobile`
        title = `Move storage unit`
        description = `Put a storage unit onto another bin`
        icon = `sap-icon://move`
        example = `Enter 1000000003 and check the current bin. Scan 01-02-02 as the destination.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_SU_MOVE` )
      ( module = `WM` topic = `Mobile`
        title = `Goods receipt and goods issue`
        description = `For a purchase order, delivery or cost center`
        icon = `sap-icon://inbox`
        example = `Type 4500000111 and then V-500, pressing Enter after each. Tap 12 and OK to see the partial receipt warning for 20 PC.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_GR_PO` )
      ( module = `WM` topic = `Mobile`
        title = `Transfer posting`
        description = `Change the stock type: unrestricted, quality inspection, blocked`
        icon = `sap-icon://synchronize`
        example = `Enter 02-01-02, P-100 and F, pressing Enter after each. Accept the suggested 10 with OK and review the stock change.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_POSTING_CHANGE` )
      ( module = `WM` topic = `Mobile`
        title = `Kanban`
        description = `Report containers empty and full`
        icon = `sap-icon://refresh`
        example = `Enter card 0000010002 and press Enter. Check which container will request replenishment.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_KANBAN_EMPTY` )
      ( module = `WM` topic = `Mobile`
        title = `Count physical inventory`
        description = `Count bins, recount differences`
        icon = `sap-icon://checklist`
        example = `Enter 02-01-02 and P-100, pressing Enter after each. Tap 9 and OK. The system expects 10 and asks for a recount.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_PI_COUNT` )
      ( module = `WM` topic = `Mobile`
        title = `Stock display`
        description = `Stock by bin, material or storage unit`
        icon = `sap-icon://search`
        example = `Type P-100 and press Enter to see stock by bin, starting with 120 PC unrestricted and 10 PC in inspection.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_STOCK_INFO` )
      ( module = `PP` topic = `Work center`
        title = `Production orders`
        description = `Orders of a work center with components`
        icon = `sap-icon://factory`
        example = `Search plant 1000 for open orders. Open 1000101 to see how many of the 50 pumps have been delivered.`
        class = `ZCERP_CL_PP_ORD_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Confirmation`
        description = `With proposed values, reversal`
        icon = `sap-icon://complete`
        example = `Enter 1000101 and choose Load. Check operation 0010 and the proposed yield of 14 PC.`
        class = `ZCERP_CL_PP_CONF_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Component check`
        description = `Check installed components against the order by scanning`
        icon = `sap-icon://compare`
        example = `For order 1000104, enter R-300 and quantity 16. Choose Record and watch the completed count change.`
        class = `ZCERP_CL_PP_COMP_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Rework`
        description = `Record rework for the order`
        icon = `sap-icon://repost`
        example = `Load 1000101. Try operation 0030, quantity 1 and the text Check seal to prepare a rework entry.`
        class = `ZCERP_CL_PP_REW_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Batch assignment`
        description = `Assign batches to the components of an order`
        icon = `sap-icon://tags`
        example = `Load 1000104. Assign 30 KG of C-200 to batch B2024001 and compare the total with the requirement.`
        class = `ZCERP_CL_PP_BAT_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Confirm HU for the order`
        description = `Report finished handling units for the production order`
        icon = `sap-icon://add-product`
        example = `Load 1000101 and build a handling unit with PK-PALLET. Check the yield before confirming.`
        class = `ZCERP_CL_PP_HU_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Control`
        title = `Kanban board`
        description = `Control cycles: container empty, in process, full - report by dragging`
        icon = `sap-icon://inventory`
        example = `Drag a container from In use to Empty to trigger replenishment and see the board update.`
        class = `ZCERP_CL_PP_KBN_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Control`
        title = `Capacity planning`
        description = `Operations per work center and day, overload, reschedule by dragging and post`
        icon = `sap-icon://gantt-bars`
        example = `Search plant 1000. Compare the load across work centers and find a day with too much work.`
        class = `ZCERP_CL_PP_CAP_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Evaluation`
        title = `Confirmation analysis`
        description = `Scrap by reason, control chart of the time per piece, burn-down of the order`
        icon = `sap-icon://bar-chart`
        example = `Search for work center TURN-01 and compare the confirmed quantities for its production orders.`
        class = `ZCERP_CL_PP_ANA_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Mobile`
        title = `Confirm handling unit`
        description = `Scan the handling unit of an order: confirmation and goods receipt`
        icon = `sap-icon://bar-code`
        example = `Open Confirm handling unit to order and enter 112345678000000200. See why a delivery package cannot confirm production.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=PP` )
      ( module = `PM` topic = `Mobile`
        title = `Report a malfunction`
        description = `Create a notification, complete tasks, close`
        icon = `sap-icon://alert`
        example = `Keep equipment 10000101. Enter “Pump leaking at seal”, choose a damage code and create a test notification.`
        class = `ZCERP_CL_PM_NOTIF_APP` source_dir = `07/01` )
      ( module = `PM` topic = `Mobile`
        title = `Enter measurements`
        description = `Measurements and counter readings`
        icon = `sap-icon://measure`
        example = `Open Enter measurements. Type 10000101, then 2 and 72, pressing Enter after each to check the bearing temperature.`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=PM` )
      ( module = `PM` topic = `Mobile`
        title = `Equipment`
        description = `Structure, 3D model, measurements as a control chart`
        icon = `sap-icon://machine`
        example = `Read plant 1000 and search for 10000101. Select the pump to see its place in the equipment tree.`
        class = `ZCERP_CL_PM_EQUI_APP` source_dir = `07/01` )
      ( module = `PM` topic = `Desk`
        title = `Estimate counter readings`
        description = `Estimate missing readings from the history`
        icon = `sap-icon://line-chart`
        example = `Set No reading for days to 14 and choose Search. Compare an estimate with its previous reading.`
        class = `ZCERP_CL_PM_EST_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Technical object structure`
        description = `Create the structure of a plant automatically`
        icon = `sap-icon://tree`
        example = `Keep equipment 10000105 and the screw compressor template. Select parts to preview the new structure.`
        class = `ZCERP_CL_PM_STR_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Create service order`
        description = `Create and update from a solution order`
        icon = `sap-icon://wrench`
        example = `Choose sales order 10004714 and Update. Choose Create for item 10 to generate a service order.`
        class = `ZCERP_CL_PM_SRV_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Notification board`
        description = `Notifications as a Kanban board, an order by moving`
        icon = `sap-icon://task`
        example = `Read plant 1000. Drag a notification to the next stage to update its status.`
        class = `ZCERP_CL_PM_BOARD_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Dispatching`
        description = `Schedule and move operations per work center`
        icon = `sap-icon://appointment-2`
        example = `Choose Read and switch to Week. Drag an operation to a new slot to reschedule the work.`
        class = `ZCERP_CL_PM_DISP_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Damage analysis`
        description = `Damage codes and downtimes as Pareto`
        icon = `sap-icon://bar-chart`
        example = `Choose Evaluate for plant 1000. Find the damage type responsible for the most notifications.`
        class = `ZCERP_CL_PM_CAUSE_APP` source_dir = `07/02` )
      ( module = `QM` topic = `Inspection`
        title = `Inspection lots`
        description = `Record results, make the usage decision, quality certificate`
        icon = `sap-icon://quality-issue`
        example = `Search plant 1000 for open lots. Open a lot to inspect the results before making a usage decision.`
        class = `ZCERP_CL_QM_LOT_APP` source_dir = `08/01` )
      ( module = `QM` topic = `Inspection`
        title = `Control chart`
        description = `Means per lot with control limits, spread, Cp and Cpk`
        icon = `sap-icon://line-chart`
        example = `Read lots for SHAFT-20 and select Diameter 20 h6. Find the point outside the control limits.`
        class = `ZCERP_CL_QM_SPC_APP` source_dir = `08/01` )
      ( module = `QM` topic = `Inspection`
        title = `Quality notification`
        description = `By status on a board, Pareto of the defects, create with defects from the catalog`
        icon = `sap-icon://notification`
        example = `Choose New notification. Enter Scratch, material SHAFT-20 and quantity 1. Keep F001 and choose Create to see the saved defect.`
        class = `ZCERP_CL_QM_NOTIF_APP` source_dir = `08/01` )
      ( module = `CO` topic = `Desk`
        title = `Activity allocation`
        description = `Enter, with a check before posting`
        icon = `sap-icon://money-bills`
        example = `Choose Inspect to check the five sample lines. Change an activity quantity and compare the total value.`
        class = `ZCERP_CL_CO_ALLOC_APP` source_dir = `09/01` )
      ( module = `CO` topic = `Desk`
        title = `Internal order`
        description = `Create and display`
        icon = `sap-icon://order-status`
        example = `Display order 400102 and compare actual costs with its available budget.`
        class = `ZCERP_CL_CO_ORDER_APP` source_dir = `09/01` )
      ( module = `CO` topic = `Desk`
        title = `Value goods issue`
        description = `Check the value of a goods issue before posting`
        icon = `sap-icon://lead`
        example = `Value 25 KG of C-200 in plant 1000. Change the quantity and choose Value again to compare costs.`
        class = `ZCERP_CL_CO_VAL_APP` source_dir = `09/01` )
      ( module = `CO` topic = `Planning`
        title = `Cost center plan/actual`
        description = `Enter the plan per period, variances as a bridge`
        icon = `sap-icon://vertical-waterfall-chart`
        example = `Read cost center 4100 for 2026 and find the largest difference between plan and actual costs.`
        class = `ZCERP_CL_CO_CC_APP` source_dir = `09/02` )
      ( module = `UTIL` topic = `Operations`
        title = `User menu`
        description = `Set the start page per user or role`
        icon = `sap-icon://menu2`
        example = `Select role Z_WAREHOUSE, change a favorite and choose View start page to preview the menu.`
        class = `ZCERP_CL_99_MENU_APP` source_dir = `99/04` )
      ( module = `UTIL` topic = `Operations`
        title = `Organizational structure`
        description = `Company codes, plants, storage locations, warehouses and resources as an org chart`
        icon = `sap-icon://org-chart`
        example = `Choose Expand all. Search for W100 and follow its link to storage location 0001.`
        class = `ZCERP_CL_99_ORG_APP` source_dir = `99/07` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `3D packing station`
        description = `Pack pumps, stack cartons and stage the truck`
        icon = `sap-icon://product`
        example = `Pack one pump, rotate its carton and try Auto pack. Stage the load on the truck.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=PACK3D` )
      ( module = `PP` topic = `Digital Warehouse`
        title = `Autonomous factory`
        description = `Run an order from production to dispatch`
        icon = `sap-icon://factory`
        example = `Start the line and trigger a leak. Schedule service and restart the line.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=AUTO` )
      ( module = `CO` topic = `Digital Warehouse`
        title = `What-if simulation`
        description = `Compare delivery times and freight costs`
        icon = `sap-icon://compare`
        example = `Change the delay in Hamburg and compare both routes before choosing one.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=WHATIF` )
      ( module = `QM` topic = `Digital Warehouse`
        title = `Parcel inspection`
        description = `Count parcels and flag visible damage markers`
        icon = `sap-icon://camera`
        example = `Scan the marked sample. Flagged parcels put the lot on hold. Scan the clean sample to release it.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=COUNT` )
      ( module = `PP` topic = `Digital Warehouse`
        title = `Product configurator`
        description = `Configure a pump, calculate its price and release production`
        icon = `sap-icon://product`
        example = `Try Customer 002, reference PO-2048 and three pumps. Check the price and the bill of materials, then release the order.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=CONFIG` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Warehouse layout designer`
        description = `Build a rack layout and turn it into a 3D warehouse`
        icon = `sap-icon://grid`
        example = `Select Rack and choose free cells of the floor plan. Add a door, apply the layout and inspect the bins in 3D.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=LAYOUT` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Robot Fleet`
        description = `Dispatch six robots through the aisles you designed`
        icon = `sap-icon://shipping-status`
        example = `Start the fleet. Block A12 while the robots move and watch them take another way.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=FLEET` )
      ( module = `SD` topic = `Digital Warehouse`
        title = `3D truck loading`
        description = `Fit freight, balance axle loads and dispatch a truck`
        icon = `sap-icon://shipping-status`
        example = `Choose Auto-load. Select a pallet, rotate it, check the axle loads and dispatch via the open port.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=TRUCK` )
      ( module = `SD` topic = `Digital Warehouse`
        title = `Global control tower`
        description = `Trace port closures and freight routes on the world map`
        icon = `sap-icon://world`
        example = `Close Hamburg, reroute via Rotterdam and advance the shipment.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=GLOBE` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Rack scanner`
        description = `Locate a bin on the floor plan and read its stock`
        icon = `sap-icon://camera`
        example = `Locate C04 or scan a bin code with the camera. Select a rack to see its stock and pick two units.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=AR` )
      ( module = `PM` topic = `Digital Warehouse`
        title = `Predictive maintenance`
        description = `Monitor vibration and forecast a pump failure`
        icon = `sap-icon://wrench`
        example = `Increase vibration and run the sensor. Schedule maintenance before the pump stops.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=HEALTH` )
      ( module = `QM` topic = `Digital Warehouse`
        title = `Visual quality inspection`
        description = `Compare a part with its reference and put damaged stock on hold`
        icon = `sap-icon://quality-issue`
        example = `Try the scratched part, inspect the highlighted region, then pass the clean part.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=VISION` )
      ( module = `CO` topic = `Digital Warehouse`
        title = `Interactive BI studio`
        description = `Group warehouse activity and build a dashboard`
        icon = `sap-icon://bar-chart`
        example = `Choose a dimension and a measure. Add a chart and compare the latest warehouse events.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=BI` )
      ( module = `WM` topic = `Digital Warehouse`
        title = `Offline warehouse`
        description = `Queue picks, reconnect and resolve competing stock changes`
        icon = `sap-icon://disconnected`
        example = `Disconnect, queue a pick and simulate a competing pick. Reconnect and resolve the conflict.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=OFFLINE` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Multiplayer ERP`
        description = `Coordinate an order and claim picking work across two tabs`
        icon = `sap-icon://group`
        example = `Open the second operator in another tab. Claim the order in one tab and watch the lock and picks in the other.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=TEAM` )
      ( module = `UTIL` topic = `Digital Warehouse`
        title = `ERP copilot`
        description = `Ask about inventory and preview a warehouse action`
        icon = `sap-icon://discussion`
        example = `Ask how much stock is left. Try pick 2 and review the proposal before you confirm.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=COPILOT` )
      ( module = `PP` topic = `Digital Warehouse`
        title = `Digital twin`
        description = `Explore the 3D factory, run the line and follow a shipment`
        icon = `sap-icon://factory`
        example = `Advance one hour and follow a pump from assembly to dispatch. Select a station to open its app.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=TWIN` )
      ( module = `SD` topic = `Digital Warehouse`
        title = `Supply chain`
        description = `Close Hamburg and redirect freight`
        icon = `sap-icon://world`
        example = `Close Hamburg, advance one hour and reroute via Rotterdam. Compare the backlog and freight cost.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=NETWORK` )
      ( module = `SD` topic = `Digital Warehouse`
        title = `Order inbox`
        description = `Turn a message into a sales order`
        icon = `sap-icon://email`
        example = `Turn a message into an order. Check the quantity, enter P-100 and review the confirmation.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=INBOX` )
      ( module = `PM` topic = `Digital Warehouse`
        title = `360° inspection`
        description = `Find a leak and schedule a repair`
        icon = `sap-icon://camera`
        example = `Find the pump leak in the panorama. Select the seal and schedule a repair, then advance two hours to see it finish.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=FACTORY` )
      ( module = `MM` topic = `Digital Warehouse`
        title = `Workflow designer`
        description = `Wire an approval graph and run it`
        icon = `sap-icon://workflow-tasks`
        example = `Change the approval limit to 5000 and run both orders. Which one needs approval?`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=FLOW` )
      ( module = `CO` topic = `Digital Warehouse`
        title = `Process mining`
        description = `Discover delays in the event log`
        icon = `sap-icon://bar-chart`
        example = `Compare the latest case with all cases. Find the stage where orders spend the most time.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=MINE` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Voice picking`
        description = `Confirm bins and quantities by voice`
        icon = `sap-icon://microphone`
        example = `Say or type the highlighted bin, the requested quantity and confirm.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=VOICE` )
      ( module = `WM` topic = `Digital Warehouse`
        title = `Companion clients`
        description = `Spreadsheet rows and pallet scans`
        icon = `sap-icon://bar-code`
        example = `Load the sample rows and scan HU-4711 to match a pallet to the spreadsheet.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=BRIDGE` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Time machine`
        description = `Rewind and try a different decision`
        icon = `sap-icon://history`
        example = `Advance twice and rewind one hour. Try another decision to see how the warehouse changes.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=TIME` )
      ( module = `EWM` topic = `Digital Warehouse`
        title = `Control room`
        description = `Drive the warehouse by command`
        icon = `sap-icon://sys-monitor`
        example = `Run the warehouse from the command line. Enter block A12, then step to see the next hour.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=ROOM` )
      ( module = `QM` topic = `Digital Warehouse`
        title = `App builder`
        description = `Build and run an inspection form`
        icon = `sap-icon://create-form`
        example = `Add a field called Bin, drag it to the top and run the form. Enter A12 and submit the result.`
        class = `ZCERP_CL_99_LAB` source_dir = `99/02` start = `scene=BUILDER` ) ).

    DATA(lv_module) = to_upper( condense( CONV string( module ) ) ).
    LOOP AT lt_app INTO DATA(ls_app).
      IF lv_module IS INITIAL OR ls_app-module = lv_module.
        ls_app-id = COND #( WHEN ls_app-class IS INITIAL THEN ``
                            WHEN ls_app-start IS INITIAL THEN ls_app-class
                            ELSE |{ ls_app-class }?{ ls_app-start }| ).
        INSERT ls_app INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD process.

    CASE to_upper( condense( CONV string( module ) ) ).
      WHEN `SD`.
        " order to cash: the order is delivered, packed, put on a shipment,
        " loaded - and billed
        result = VALUE #(
          ( from = `ZCERP_CL_SD_ORD_APP`         to = `ZCERP_CL_SD_DLV_APP`         label = `delivery` )
          ( from = `ZCERP_CL_SD_DLV_APP`         to = `ZCERP_CL_SD_PACK_APP`        label = `pack` )
          ( from = `ZCERP_CL_SD_PACK_APP`        to = `ZCERP_CL_SD_SHP_APP`         label = `shipment` )
          ( from = `ZCERP_CL_SD_SHP_APP`         to = `ZCERP_CL_SD_CAR_APP`         label = `parcel` )
          ( from = `ZCERP_CL_SD_SHP_APP`         to = `ZCERP_CL_99_MOB_APP?area=SD` label = `load` )
          ( from = `ZCERP_CL_99_MOB_APP?area=SD` to = `ZCERP_CL_SD_PRT_APP`         label = `invoice` ) ).
      WHEN `MM`.
        " procure to pay: requisition, purchase order, open items, invoice -
        " and the scheduling agreement with its schedule lines by EDI
        result = VALUE #(
          ( from = `ZCERP_CL_MM_PREQ_APP` to = `ZCERP_CL_MM_PO_APP`   label = `order` )
          ( from = `ZCERP_CL_MM_PO_APP`   to = `ZCERP_CL_MM_OPEN_APP` )
          ( from = `ZCERP_CL_MM_OPEN_APP` to = `ZCERP_CL_MM_IV_APP`   label = `invoice` )
          ( from = `ZCERP_CL_MM_SAC_APP`  to = `ZCERP_CL_MM_EDI_APP`  label = `schedule lines` ) ).
      WHEN `IM`.
        " physical inventory: the document is counted, the differences posted
        result = VALUE #(
          ( from = `ZCERP_CL_IM_PID_APP` to = `ZCERP_CL_IM_CNT_APP` label = `count` )
          ( from = `ZCERP_CL_IM_CNT_APP` to = `ZCERP_CL_IM_PID_APP` label = `post differences` ) ).
      WHEN `PP`.
        " the production order at the work center: components, confirmation,
        " finished handling units - rework where a confirmation needs it
        result = VALUE #(
          ( from = `ZCERP_CL_PP_ORD_APP`  to = `ZCERP_CL_PP_BAT_APP`  label = `batches` )
          ( from = `ZCERP_CL_PP_BAT_APP`  to = `ZCERP_CL_PP_COMP_APP` label = `install` )
          ( from = `ZCERP_CL_PP_COMP_APP` to = `ZCERP_CL_PP_CONF_APP` label = `confirm` )
          ( from = `ZCERP_CL_PP_CONF_APP` to = `ZCERP_CL_PP_HU_APP`   label = `finished` )
          ( from = `ZCERP_CL_PP_CONF_APP` to = `ZCERP_CL_PP_REW_APP`  label = `rework` ) ).
      WHEN `QM`.
        " the results of the lots feed the control chart, a defect becomes a
        " quality notification
        result = VALUE #(
          ( from = `ZCERP_CL_QM_LOT_APP` to = `ZCERP_CL_QM_SPC_APP`   label = `results` )
          ( from = `ZCERP_CL_QM_LOT_APP` to = `ZCERP_CL_QM_NOTIF_APP` label = `defects` ) ).
      WHEN `PM`.
        " a malfunction is reported, becomes an order on the board, is
        " dispatched - and its damage codes analysed
        result = VALUE #(
          ( from = `ZCERP_CL_PM_NOTIF_APP` to = `ZCERP_CL_PM_BOARD_APP` label = `notification` )
          ( from = `ZCERP_CL_PM_BOARD_APP` to = `ZCERP_CL_PM_DISP_APP`  label = `order` )
          ( from = `ZCERP_CL_PM_BOARD_APP` to = `ZCERP_CL_PM_CAUSE_APP` label = `damage codes` ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD app_count.

    CLEAR: built, total.

    LOOP AT apps( module ) INTO DATA(ls_app).
      total = total + 1.
      IF ls_app-class IS NOT INITIAL.
        built = built + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
