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
        " the start parameters the app is opened with, as in the address:
        " area=WM&process=WM_TO_CONFIRM - only the scanner app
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
      ( key = `EWM` folder = `01` name = `cloud-ewm`
        title = `EWM`
        description = `Extended Warehouse Management`
        icon = `sap-icon://shipping-status` )
      ( key = `SD` folder = `02` name = `cloud-sd`
        title = `SD`
        description = `Sales and Distribution`
        icon = `sap-icon://sales-order` )
      ( key = `IM` folder = `03` name = `cloud-im`
        title = `IM`
        description = `Inventory Management`
        icon = `sap-icon://product` )
      ( key = `MM` folder = `04` name = `cloud-mm`
        title = `MM`
        description = `Materials Management`
        icon = `sap-icon://cart` )
      ( key = `WM` folder = `05` name = `cloud-wm`
        title = `WM`
        description = `Warehouse Management`
        icon = `sap-icon://inventory` )
      ( key = `PP` folder = `06` name = `cloud-pp`
        title = `PP`
        description = `Production Planning`
        icon = `sap-icon://factory` )
      ( key = `PM` folder = `07` name = `cloud-pm`
        title = `PM`
        description = `Plant Maintenance`
        icon = `sap-icon://wrench` )
      ( key = `QM` folder = `08` name = `cloud-qm`
        title = `QM`
        description = `Quality Management`
        icon = `sap-icon://quality-issue` )
      ( key = `CO` folder = `09` name = `cloud-co`
        title = `CO`
        description = `Controlling`
        icon = `sap-icon://money-bills` )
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
        class = `ZCERP_CL_EWM_WHM_APP` source_dir = `01/01` )
      ( module = `EWM` topic = `Control center`
        title = `Wall screen`
        description = `The plan in large, moves on by itself`
        icon = `sap-icon://sys-monitor`
        class = `ZCERP_CL_EWM_WHM_APP_WALL` source_dir = `01/01` )
      ( module = `EWM` topic = `Control center`
        title = `3D high-bay rack`
        description = `Shelves colored by fill level, a click shows what lies on them`
        icon = `sap-icon://database`
        class = `ZCERP_CL_EWM_RACK_APP` source_dir = `01/01/09` )
      ( module = `EWM` topic = `Control center`
        title = `Lift monitor`
        description = `The vertical lifts from the side, trays that give room away, open orders of the lifts`
        icon = `sap-icon://vertical-bar-chart`
        class = `ZCERP_CL_EWM_LIFT_MON_APP` source_dir = `01/01/10` )
      ( module = `EWM` topic = `Control center`
        title = `Workload`
        description = `Open warehouse orders and warehouse tasks per queue`
        icon = `sap-icon://task`
        class = `ZCERP_CL_EWM_QUEUE_APP` source_dir = `01/01/01` )
      ( module = `EWM` topic = `Control center`
        title = `Resources`
        description = `Who works on what, forklifts in the plan`
        icon = `sap-icon://employee`
        class = `ZCERP_CL_EWM_RSRC_APP` source_dir = `01/01/02` )
      ( module = `EWM` topic = `Control center`
        title = `Warehouse shift plan`
        description = `Who works in which shift on which resource, with a rest-time check`
        icon = `sap-icon://appointment-2`
        class = `ZCERP_CL_EWM_SHIFT_APP` source_dir = `01/01/02` )
      ( module = `EWM` topic = `Control center`
        title = `Goods receipt`
        description = `Expected and arrived deliveries`
        icon = `sap-icon://inbox`
        class = `ZCERP_CL_EWM_INB_APP` source_dir = `01/01/04` )
      ( module = `EWM` topic = `Control center`
        title = `Goods issue`
        description = `Deliveries and waves by progress`
        icon = `sap-icon://outbox`
        class = `ZCERP_CL_EWM_OUTB_APP` source_dir = `01/01/03` )
      ( module = `EWM` topic = `Control center`
        title = `Exceptions`
        description = `Differences, stuck queues, posting errors`
        icon = `sap-icon://alert`
        class = `ZCERP_CL_EWM_EXC_APP` source_dir = `01/01/05` )
      ( module = `EWM` topic = `Control center`
        title = `Warehouse network`
        description = `Sites on the map, transfers between them, open work per warehouse`
        icon = `sap-icon://map-2`
        class = `ZCERP_CL_EWM_NET_APP` source_dir = `01/01/08` )
      ( module = `EWM` topic = `Control center`
        title = `Physical inventory`
        description = `Counting progress, differences, uncounted bins`
        icon = `sap-icon://checklist`
        class = `ZCERP_CL_EWM_PI_APP` source_dir = `01/01/06` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Scanner app`
        description = `Every warehouse process on the handheld: confirm, goods receipt, move, repack, stock, physical inventory, goods issue, consumption, shipping - with camera, voice and new work by push`
        icon = `sap-icon://bar-code`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=EWM` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Scanner app in the sample warehouse`
        description = `The same app without an EWM system, every process posts`
        icon = `sap-icon://bar-code`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=EWM&source=demo` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Forklift screen`
        description = `Scan the aisle, the answer in large type`
        icon = `sap-icon://shipping-status`
        class = `ZCERP_CL_EWM_WHM_APP_MOBILE` source_dir = `01/01` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Packing station`
        description = `Check, weigh, close the package, print the label`
        icon = `sap-icon://suitcase`
        class = `ZCERP_CL_EWM_PACK_APP` source_dir = `01/02/04` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Lift workplace`
        description = `Pick and put away at the opening of a vertical lift: the tray from above, scan, confirm`
        icon = `sap-icon://cart-full`
        class = `ZCERP_CL_EWM_LIFT_APP` source_dir = `01/01/10` )
      ( module = `EWM` topic = `Working in the warehouse`
        title = `Warehouse stock`
        description = `Search by product, batch, HU and bin; post out`
        icon = `sap-icon://search`
        class = `ZCERP_CL_EWM_STK_APP` source_dir = `01/01/07` )
      ( module = `EWM` topic = `Shipping`
        title = `Signed delivery note`
        description = `Show the document and have it signed`
        icon = `sap-icon://signature`
        class = `ZCERP_CL_EWM_SIGN_APP` source_dir = `01/02/04` )
      ( module = `EWM` topic = `Shipping`
        title = `External warehouse`
        description = `Inbound and outbound deliveries for a logistics provider`
        icon = `sap-icon://factory`
        class = `ZCERP_CL_EWM_EXT_APP` source_dir = `01/03/03` )
      ( module = `EWM` topic = `Analysis and optimization`
        title = `Performance and key figures`
        description = `Tasks per resource and hour, differences, waiting times, flow of goods`
        icon = `sap-icon://line-chart`
        class = `ZCERP_CL_EWM_KPI_APP` source_dir = `01/04` )
      ( module = `EWM` topic = `Analysis and optimization`
        title = `Warehouse analysis`
        description = `Stock age, empty bins, picks per bin, relocation proposals`
        icon = `sap-icon://heatmap-chart`
        class = `ZCERP_CL_EWM_ANA_APP` source_dir = `01/04` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Maintain storage bins`
        description = `Create, block, coordinates from spreadsheet, mass maintenance in a grid`
        icon = `sap-icon://map`
        class = `ZCERP_CL_EWM_BIN_APP` source_dir = `01/03/03` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Trays and compartments`
        description = `Lay out the trays of the vertical lifts, templates, a tray for new goods`
        icon = `sap-icon://grid`
        class = `ZCERP_CL_EWM_LIFT_TRAY_APP` source_dir = `01/01/10` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Setup`
        description = `Verification profile, scan rules, values and authorization of the mobile processes, profiles of the devices`
        icon = `sap-icon://action-settings`
        class = `ZCERP_CL_EWM_CFG_APP` source_dir = `01/03/01` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Reprint labels`
        description = `Labels for bins and handling units as PDF, print an HU label at the work center`
        icon = `sap-icon://print`
        class = `ZCERP_CL_EWM_LBL_APP` source_dir = `01/03/03` )
      ( module = `EWM` topic = `Master data and setup`
        title = `Duplicate inventory document`
        description = `Read and copy an inventory document`
        icon = `sap-icon://duplicate`
        class = `ZCERP_CL_EWM_WHM_APP_INVENTORY` source_dir = `01/03` )
      ( module = `EWM` topic = `Operations`
        title = `Operations`
        description = `Logged-on devices, a message to a device, log of the postings`
        icon = `sap-icon://activity-items`
        class = `ZCERP_CL_EWM_OPS_APP` source_dir = `01/03/02` )
      ( module = `SD` topic = `Desk`
        title = `Sales order overview`
        description = `Sales order with document flow: deliveries and shipment`
        icon = `sap-icon://sales-order`
        class = `ZCERP_CL_SD_ORD_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Rework delivery`
        description = `Quantity, partners, serial numbers, weight, goods issue`
        icon = `sap-icon://shipping-status`
        class = `ZCERP_CL_SD_DLV_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Packing desk`
        description = `Create, pack and repack handling units`
        icon = `sap-icon://suitcase`
        class = `ZCERP_CL_SD_PACK_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Shipment`
        description = `Assign deliveries, set the status`
        icon = `sap-icon://car-rental`
        class = `ZCERP_CL_SD_SHP_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Carriers`
        description = `Register a shipment with the parcel service, get the label`
        icon = `sap-icon://paper-plane`
        class = `ZCERP_CL_SD_CAR_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Sales order board`
        description = `Sales orders as a Kanban board: deliver, goods issue and billing by dragging`
        icon = `sap-icon://process`
        class = `ZCERP_CL_SD_KAN_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Desk`
        title = `Delivery note and invoice`
        description = `Documents as PDF, invoice with payment QR code`
        icon = `sap-icon://pdf-attachment`
        class = `ZCERP_CL_SD_PRT_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Analysis`
        title = `Sales analysis`
        description = `From quotation to billing, revenue bridge, Pareto by customer`
        icon = `sap-icon://bar-chart`
        class = `ZCERP_CL_SD_ANA_APP` source_dir = `02/01` )
      ( module = `SD` topic = `Mobile`
        title = `Load shipment`
        description = `Scan the deliveries of a shipment`
        icon = `sap-icon://bar-code`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=SD` )
      ( module = `IM` topic = `Stock`
        title = `Stock overview`
        description = `Storage location, batch and special stocks in one list, with a view into EWM`
        icon = `sap-icon://product`
        class = `ZCERP_CL_IM_STOCK_APP` source_dir = `03/01` )
      ( module = `IM` topic = `Stock`
        title = `Transfer posting`
        description = `Stock transfer, change the stock type, goods issue`
        icon = `sap-icon://move`
        class = `ZCERP_CL_IM_MOVE_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Post goods movement`
        description = `Free posting with a movement type`
        icon = `sap-icon://add-document`
        class = `ZCERP_CL_IM_GM_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Material documents`
        description = `Display and reverse`
        icon = `sap-icon://documents`
        class = `ZCERP_CL_IM_DOC_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Stock monitor`
        description = `Stocks and movements of a storage location at a glance`
        icon = `sap-icon://sys-monitor`
        class = `ZCERP_CL_IM_MON_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Stock`
        title = `Stock transfer with purchase requisition`
        description = `Transfer stock and request the demand internally`
        icon = `sap-icon://request`
        class = `ZCERP_CL_IM_RELOC_APP` source_dir = `03/02` )
      ( module = `IM` topic = `Physical inventory`
        title = `Count physical inventory`
        description = `Count, enter serial numbers, add materials`
        icon = `sap-icon://checklist`
        class = `ZCERP_CL_IM_CNT_APP` source_dir = `03/03` )
      ( module = `IM` topic = `Physical inventory`
        title = `Create and post inventory document`
        description = `Create the document, post differences`
        icon = `sap-icon://create`
        class = `ZCERP_CL_IM_PID_APP` source_dir = `03/03` )
      ( module = `MM` topic = `Desk`
        title = `Purchase order overview`
        description = `Purchase orders with items, schedule lines and texts`
        icon = `sap-icon://cart`
        class = `ZCERP_CL_MM_PO_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Open purchase orders`
        description = `Report of open purchase orders with dates and blocks`
        icon = `sap-icon://list`
        class = `ZCERP_CL_MM_OPEN_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Copy purchase order`
        description = `Copy a single purchase order as a template`
        icon = `sap-icon://duplicate`
        class = `ZCERP_CL_MM_COPY_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Copy scheduling agreement`
        description = `Copy a scheduling agreement with its items`
        icon = `sap-icon://copy`
        class = `ZCERP_CL_MM_SAC_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Check EDI scheduling agreement`
        description = `Check and post incoming schedule lines`
        icon = `sap-icon://inspection`
        class = `ZCERP_CL_MM_EDI_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Release purchase requisitions`
        description = `Edit, release and order requisitions in mass`
        icon = `sap-icon://approvals`
        class = `ZCERP_CL_MM_PREQ_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Invoice verification`
        description = `Invoice against purchase order and goods receipt, payment by payment QR code`
        icon = `sap-icon://monitor-payments`
        class = `ZCERP_CL_MM_IV_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Analysis`
        title = `Purchasing analysis`
        description = `Order value by supplier (Pareto), from demand to invoice`
        icon = `sap-icon://bar-chart`
        class = `ZCERP_CL_MM_ANA_APP` source_dir = `04/01` )
      ( module = `MM` topic = `Desk`
        title = `Material master`
        description = `Texts, units, valuation, bill of materials`
        icon = `sap-icon://product`
        class = `ZCERP_CL_MM_MAT_APP` source_dir = `04/02` )
      ( module = `MM` topic = `Desk`
        title = `Classify material`
        description = `Maintain and pass on characteristics`
        icon = `sap-icon://tags`
        class = `ZCERP_CL_MM_CLS_APP` source_dir = `04/02` )
      ( module = `MM` topic = `Mobile`
        title = `Transfer between storage locations`
        description = `Scan the storage location and the materials, post the transfer`
        icon = `sap-icon://bar-code`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=MM` )
      ( module = `WM` topic = `Mobile`
        title = `Confirm transfer order`
        description = `Confirm open transfer orders item by item`
        icon = `sap-icon://bar-code`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_TO_CONFIRM` )
      ( module = `WM` topic = `Mobile`
        title = `Create transfer requirement`
        description = `Report a requirement and convert it into an order`
        icon = `sap-icon://add-document`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_TR_CREATE` )
      ( module = `WM` topic = `Mobile`
        title = `Move storage unit`
        description = `Put a storage unit onto another bin`
        icon = `sap-icon://move`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_SU_MOVE` )
      ( module = `WM` topic = `Mobile`
        title = `Goods receipt and goods issue`
        description = `For a purchase order, delivery or cost center`
        icon = `sap-icon://inbox`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_GR_PO` )
      ( module = `WM` topic = `Mobile`
        title = `Transfer posting`
        description = `Change the stock type: unrestricted, quality inspection, blocked`
        icon = `sap-icon://synchronize`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_POSTING_CHANGE` )
      ( module = `WM` topic = `Mobile`
        title = `Kanban`
        description = `Report containers empty and full`
        icon = `sap-icon://refresh`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_KANBAN_EMPTY` )
      ( module = `WM` topic = `Mobile`
        title = `Count physical inventory`
        description = `Count bins, recount differences`
        icon = `sap-icon://checklist`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_PI_COUNT` )
      ( module = `WM` topic = `Mobile`
        title = `Stock display`
        description = `Stock by bin, material or storage unit`
        icon = `sap-icon://search`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=WM&process=WM_STOCK_INFO` )
      ( module = `PP` topic = `Work center`
        title = `Production orders`
        description = `Orders of a work center with components`
        icon = `sap-icon://factory`
        class = `ZCERP_CL_PP_ORD_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Confirmation`
        description = `With proposed values, reversal`
        icon = `sap-icon://complete`
        class = `ZCERP_CL_PP_CONF_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Component check`
        description = `Check installed components against the order by scanning`
        icon = `sap-icon://compare`
        class = `ZCERP_CL_PP_COMP_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Rework`
        description = `Record rework for the order`
        icon = `sap-icon://repost`
        class = `ZCERP_CL_PP_REW_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Batch assignment`
        description = `Assign batches to the components of an order`
        icon = `sap-icon://tags`
        class = `ZCERP_CL_PP_BAT_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Work center`
        title = `Confirm HU for the order`
        description = `Report finished handling units for the production order`
        icon = `sap-icon://add-product`
        class = `ZCERP_CL_PP_HU_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Control`
        title = `Kanban board`
        description = `Control cycles: container empty, in process, full - report by dragging`
        icon = `sap-icon://inventory`
        class = `ZCERP_CL_PP_KBN_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Control`
        title = `Capacity planning`
        description = `Operations per work center and day, overload, reschedule by dragging and post`
        icon = `sap-icon://gantt-bars`
        class = `ZCERP_CL_PP_CAP_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Evaluation`
        title = `Confirmation analysis`
        description = `Scrap by reason, control chart of the time per piece, burn-down of the order`
        icon = `sap-icon://bar-chart`
        class = `ZCERP_CL_PP_ANA_APP` source_dir = `06/01` )
      ( module = `PP` topic = `Mobile`
        title = `Confirm handling unit`
        description = `Scan the handling unit of an order: confirmation and goods receipt`
        icon = `sap-icon://bar-code`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=PP` )
      ( module = `PM` topic = `Mobile`
        title = `Report a malfunction`
        description = `Create a notification, complete tasks, close`
        icon = `sap-icon://alert`
        class = `ZCERP_CL_PM_NOTIF_APP` source_dir = `07/01` )
      ( module = `PM` topic = `Mobile`
        title = `Enter measurements`
        description = `Measurements and counter readings`
        icon = `sap-icon://measure`
        class = `ZCERP_CL_99_MOB_APP` source_dir = `99/03`
        start = `area=PM` )
      ( module = `PM` topic = `Mobile`
        title = `Equipment`
        description = `Structure, 3D model, measurements as a control chart`
        icon = `sap-icon://machine`
        class = `ZCERP_CL_PM_EQUI_APP` source_dir = `07/01` )
      ( module = `PM` topic = `Desk`
        title = `Estimate counter readings`
        description = `Estimate missing readings from the history`
        icon = `sap-icon://line-chart`
        class = `ZCERP_CL_PM_EST_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Technical object structure`
        description = `Create the structure of a plant automatically`
        icon = `sap-icon://tree`
        class = `ZCERP_CL_PM_STR_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Create service order`
        description = `Create and update from a solution order`
        icon = `sap-icon://wrench`
        class = `ZCERP_CL_PM_SRV_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Notification board`
        description = `Notifications as a Kanban board, an order by moving`
        icon = `sap-icon://task`
        class = `ZCERP_CL_PM_BOARD_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Dispatching`
        description = `Schedule and move operations per work center`
        icon = `sap-icon://appointment-2`
        class = `ZCERP_CL_PM_DISP_APP` source_dir = `07/02` )
      ( module = `PM` topic = `Desk`
        title = `Damage analysis`
        description = `Damage codes and downtimes as Pareto`
        icon = `sap-icon://bar-chart`
        class = `ZCERP_CL_PM_CAUSE_APP` source_dir = `07/02` )
      ( module = `QM` topic = `Inspection`
        title = `Inspection lots`
        description = `Record results, make the usage decision, quality certificate`
        icon = `sap-icon://quality-issue`
        class = `ZCERP_CL_QM_LOT_APP` source_dir = `08/01` )
      ( module = `QM` topic = `Inspection`
        title = `Control chart`
        description = `Means per lot with control limits, spread, Cp and Cpk`
        icon = `sap-icon://line-chart`
        class = `ZCERP_CL_QM_SPC_APP` source_dir = `08/01` )
      ( module = `QM` topic = `Inspection`
        title = `Quality notification`
        description = `By status on a board, Pareto of the defects, create with defects from the catalog`
        icon = `sap-icon://notification`
        class = `ZCERP_CL_QM_NOTIF_APP` source_dir = `08/01` )
      ( module = `CO` topic = `Desk`
        title = `Activity allocation`
        description = `Enter, with a check before posting`
        icon = `sap-icon://money-bills`
        class = `ZCERP_CL_CO_ALLOC_APP` source_dir = `09/01` )
      ( module = `CO` topic = `Desk`
        title = `Internal order`
        description = `Create and display`
        icon = `sap-icon://order-status`
        class = `ZCERP_CL_CO_ORDER_APP` source_dir = `09/01` )
      ( module = `CO` topic = `Desk`
        title = `Value goods issue`
        description = `Check the value of a goods issue before posting`
        icon = `sap-icon://lead`
        class = `ZCERP_CL_CO_VAL_APP` source_dir = `09/01` )
      ( module = `CO` topic = `Planning`
        title = `Cost center plan/actual`
        description = `Enter the plan per period, variances as a bridge`
        icon = `sap-icon://vertical-waterfall-chart`
        class = `ZCERP_CL_CO_CC_APP` source_dir = `09/02` )
      ( module = `UTIL` topic = `Operations`
        title = `User menu`
        description = `Set the start page per user or role`
        icon = `sap-icon://menu2`
        class = `ZCERP_CL_99_MENU_APP` source_dir = `99/04` )
      ( module = `UTIL` topic = `Operations`
        title = `Organizational structure`
        description = `Company codes, plants, storage locations, warehouses and resources as an org chart`
        icon = `sap-icon://org-chart`
        class = `ZCERP_CL_99_ORG_APP` source_dir = `99/07` ) ).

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
