"! One shared training warehouse in the current ABAP session.
CLASS zcerp_cl_99_lab DEFINITION PUBLIC FINAL INHERITING FROM zcerp_cl_99_app CREATE PUBLIC.
  PUBLIC SECTION.
    DATA entry_scene TYPE string.
    DATA guided TYPE abap_bool.
    TYPES:
      BEGIN OF ty_state,
        step TYPE i,
        stock TYPE i,
        shipped TYPE i,
        cost TYPE i,
        blocked TYPE abap_bool,
        closed TYPE abap_bool,
        detour TYPE abap_bool,
        broken TYPE abap_bool,
        repair TYPE i,
        downtime TYPE i,
        picked TYPE i,
        activity TYPE string,
        generation TYPE i,
        demand TYPE i,
        ordered TYPE i,
        highwater TYPE i,
        sequence TYPE i,
        buyer TYPE string,
        po_ref TYPE string,
        lead_days TYPE i,
        order_cost TYPE i,
        net_value TYPE i,
        sales TYPE string,
        production TYPE string,
        delivery TYPE string,
        lot TYPE string,
        billed_cost TYPE i,
        hold TYPE abap_bool,
        inspected TYPE abap_bool,
        tracked TYPE abap_bool,
        reviewed TYPE abap_bool,
        configured TYPE abap_bool,
        pending TYPE i,
        motor TYPE i,
        loaded TYPE i,
        packed TYPE i,
        documents TYPE i,
        last_doc TYPE string,
        sku TYPE string,
      END OF ty_state,
      BEGIN OF ty_cells,
        col1 TYPE string,
        col2 TYPE string,
      END OF ty_cells,
      BEGIN OF ty_stage,
        name TYPE string,
        visits TYPE i,
        minutes TYPE i,
      END OF ty_stage,
      BEGIN OF ty_event,
        order_id TYPE i,
        stage TYPE string,
        minutes TYPE i,
      END OF ty_event,
      BEGIN OF ty_field,
        label TYPE string,
        answer TYPE string,
      END OF ty_field,
      BEGIN OF ty_vehicle,
        name TYPE string,
        width TYPE i,
        depth TYPE i,
        payload TYPE i,
      END OF ty_vehicle,
      BEGIN OF ty_shipment,
        vehicle TYPE string,
        via TYPE string,
        hour TYPE i,
        cargo TYPE z2ui5_cl_cci_cargo_load=>ty_t_item,
      END OF ty_shipment,
      BEGIN OF ty_product,
        motor TYPE i,
        color TYPE string,
        steel TYPE abap_bool,
      END OF ty_product,
      BEGIN OF ty_bill_row,
        part TYPE string,
        quantity TYPE i,
        price TYPE i,
      END OF ty_bill_row,
      BEGIN OF ty_route,
        port TYPE string,
        trips TYPE i,
        rate TYPE i,
        cost TYPE i,
        eta TYPE i,
      END OF ty_route,
      BEGIN OF ty_scenario,
        route TYPE string,
        loads TYPE string,
        arrival TYPE string,
        cost TYPE string,
      END OF ty_scenario,
      BEGIN OF ty_entry,
        sales TYPE string,
        hour TYPE i,
        action TYPE string,
        operator TYPE string,
        stock TYPE i,
        units TYPE i,
        cost TYPE i,
        port TYPE string,
        shipped TYPE i,
        events TYPE i,
      END OF ty_entry,
      BEGIN OF ty_chart,
        dimension TYPE string,
        measure TYPE string,
      END OF ty_chart,
      BEGIN OF ty_bar,
        label TYPE string,
        share TYPE i,
      END OF ty_bar,
      BEGIN OF ty_queued,
        id TYPE string,
        stock TYPE i,
      END OF ty_queued,
      BEGIN OF ty_account,
        sales TYPE string,
        reference TYPE string,
        delivery TYPE string,
        shipped TYPE string,
        value TYPE string,
        costs TYPE string,
        item TYPE string,
      END OF ty_account,
      BEGIN OF ty_robot_row,
        robot TYPE string,
        job TYPE string,
        cell TYPE string,
        battery TYPE string,
      END OF ty_robot_row,
      BEGIN OF ty_pallet,
        pallet TYPE string,
        weight TYPE string,
        size TYPE string,
        position TYPE string,
        support TYPE string,
      END OF ty_pallet.
    TYPES ty_vehicles TYPE STANDARD TABLE OF ty_vehicle WITH EMPTY KEY.
    TYPES ty_bill TYPE STANDARD TABLE OF ty_bill_row WITH EMPTY KEY.
    TYPES ty_measure TYPE p LENGTH 7 DECIMALS 2.
    TYPES ty_journal TYPE STANDARD TABLE OF ty_entry WITH EMPTY KEY.
    TYPES ty_bars TYPE STANDARD TABLE OF ty_bar WITH EMPTY KEY.
    TYPES ty_charts TYPE STANDARD TABLE OF ty_chart WITH EMPTY KEY.
    TYPES ty_queue TYPE STANDARD TABLE OF ty_queued WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_board,
        id TYPE i,
        title TYPE string,
        bars TYPE ty_bars,
      END OF ty_board.
    TYPES ty_readings TYPE STANDARD TABLE OF ty_measure WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_quote,
        valid TYPE abap_bool,
        total TYPE i,
        lead_days TYPE i,
        rows TYPE ty_bill,
      END OF ty_quote.
    TYPES ty_stages TYPE STANDARD TABLE OF ty_stage WITH EMPTY KEY.
    DATA notice TYPE string.
    DATA stats TYPE string.
    DATA boxes TYPE z2ui5_cl_cci_hall_3d=>ty_t_box.
    DATA routes TYPE z2ui5_cl_cci_hall_3d=>ty_t_route.
    DATA ports TYPE z2ui5_cl_cci_world_map=>ty_t_marker.
    DATA lanes TYPE z2ui5_cl_cci_world_map=>ty_t_line.
    DATA photo TYPE string.
    DATA drawing TYPE string.
    DATA spots TYPE z2ui5_cl_cci_panorama=>ty_t_hot_spot.
    DATA areas TYPE z2ui5_cl_cci_imagemapster=>ty_t_area.
    DATA part TYPE string.
    DATA nodes TYPE z2ui5_cl_cci_flow_editor=>ty_t_node.
    DATA links TYPE z2ui5_cl_cci_flow_editor=>ty_t_link.
    DATA policy TYPE string.
    DATA mail TYPE string.
    DATA reply TYPE string.
    DATA sku TYPE string.
    DATA entities TYPE z2ui5_cl_cci_nlp=>ty_t_entity.
    DATA rules TYPE z2ui5_cl_cci_validator=>ty_t_rule.
    DATA validation TYPE i.
    DATA valid TYPE abap_bool.
    DATA errors TYPE z2ui5_cl_cci_validator=>ty_t_error.
    DATA output TYPE string.
    DATA serial TYPE i.
    DATA tour TYPE z2ui5_cl_cci_driverjs=>ty_s_config.
    DATA tour_id TYPE i.
    DATA heard TYPE string.
    DATA listen TYPE abap_bool.
    DATA spoken TYPE string.
    DATA speech_id TYPE i.
    DATA codes TYPE z2ui5_cl_cci_barcode_scan=>ty_t_code.
    DATA scan TYPE string.
    DATA cells TYPE STANDARD TABLE OF ty_cells WITH EMPTY KEY.
    DATA host_ready TYPE abap_bool.
    DATA entry TYPE string.
    DATA submitted TYPE string.
    DATA order_summary TYPE string.
    DATA quantity TYPE string.
    DATA form_title TYPE string.
    DATA new_field TYPE string.
    DATA grid TYPE z2ui5_cl_cci_gridstack=>ty_t_item.
    DATA fields TYPE STANDARD TABLE OF ty_field WITH EMPTY KEY.
    "! Loading bay and packing bench: the pallets on the screen, the deck and the totals
    DATA load TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    DATA deck_width TYPE i.
    DATA deck_depth TYPE i.
    DATA deck_limit TYPE i.
    DATA carrier TYPE string.
    DATA strategy TYPE string.
    DATA pallets TYPE i.
    DATA chosen TYPE string.
    DATA figures TYPE STANDARD TABLE OF ty_cells WITH EMPTY KEY.
    DATA manifest TYPE STANDARD TABLE OF ty_pallet WITH EMPTY KEY.
    "! 3D scenes: the factory and the pump as parts, labels and paths of Scene3D
    DATA parts TYPE z2ui5_cl_cci_scene_3d=>ty_t_part.
    DATA pins TYPE z2ui5_cl_cci_scene_3d=>ty_t_label.
    DATA tracks TYPE z2ui5_cl_cci_scene_3d=>ty_t_path.
    DATA run_label TYPE string.
    DATA aisle_label TYPE string.
    DATA phase TYPE string.
    DATA trace TYPE STANDARD TABLE OF ty_cells WITH EMPTY KEY.
    "! What-if simulation
    DATA delay TYPE i.
    DATA scenarios TYPE STANDARD TABLE OF ty_scenario WITH EMPTY KEY.
    DATA advice TYPE string.
    "! Product configurator: the draft of the sales order
    DATA buyer TYPE string.
    DATA reference TYPE string.
    DATA ship_days TYPE i.
    DATA motor_kw TYPE string.
    DATA finish TYPE string.
    DATA housing TYPE string.
    DATA units TYPE i.
    DATA bill TYPE ty_bill.
    "! Warehouse floor: the cells, the hall around them, robots and their ways
    DATA plan TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA outline TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA movers TYPE z2ui5_cl_cci_floor_plan=>ty_t_marker.
    DATA ways TYPE z2ui5_cl_cci_floor_plan=>ty_t_line.
    DATA located TYPE string.
    DATA brush TYPE string.
    DATA bin_code TYPE string.
    DATA crew TYPE STANDARD TABLE OF ty_robot_row WITH EMPTY KEY.
    DATA speed_label TYPE string.
    "! Condition monitoring and the control tower
    DATA rate TYPE ty_measure.
    DATA vibration TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA port_label TYPE string.
    DATA dispatch_note TYPE string.
    "! The office stations: analysis, the offline queue, the shared order, the assistant
    DATA group_by TYPE string.
    DATA metric TYPE string.
    DATA boards TYPE STANDARD TABLE OF ty_board WITH EMPTY KEY.
    DATA ledger TYPE ty_journal.
    DATA accounts TYPE STANDARD TABLE OF ty_account WITH EMPTY KEY.
    DATA stock_trend TYPE z2ui5_cl_cci_micro_chart=>ty_t_value.
    DATA net TYPE string.
    DATA net_label TYPE string.
    DATA pick_label TYPE string.
    DATA waiting TYPE ty_queue.
    DATA question TYPE string.
    DATA answer TYPE string.
    DATA proposal TYPE string.
    "! Quality stations: the picture, its reference and what the control found in it
    DATA picture TYPE string.
    DATA master TYPE string.
    DATA regions TYPE z2ui5_cl_cci_img_inspect=>ty_t_region.
    CLASS-DATA plant TYPE ty_state.
    "! What is staged for the active order, on which vehicle, and the last truck that left
    CLASS-DATA cargo TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    CLASS-DATA vehicle TYPE string.
    CLASS-DATA shipment TYPE ty_shipment.
    "! The pump of the active order
    CLASS-DATA product TYPE ty_product.
    "! The floor of W100, 24 by 14 cells in rows: R rack, D door, C charger, . free
    CLASS-DATA layout TYPE string.
    "! Bearing vibration in mm/s, one reading an hour, and its hourly increase
    CLASS-DATA sensor TYPE ty_readings.
    CLASS-DATA drift TYPE ty_measure.
    CONSTANTS floor_width TYPE i VALUE 24.
    CONSTANTS floor_depth TYPE i VALUE 14.
    "! The crossing every robot shares: cell 12 of row G
    CONSTANTS crossing TYPE i VALUE 155.
    CLASS-METHODS layout_default RETURNING VALUE(result) TYPE string.
    "! The name of a cell counted from 0: row letter and column, C04
    CLASS-METHODS bin_name IMPORTING index TYPE i RETURNING VALUE(result) TYPE string.
    "! The cell a name stands for, counted from 0 - or -1
    CLASS-METHODS bin_index IMPORTING name TYPE string RETURNING VALUE(result) TYPE i.
    "! Why a layout cannot be used - or nothing
    CLASS-METHODS layout_refusal IMPORTING cells TYPE string RETURNING VALUE(result) TYPE string.
    "! The cells as boxes of a floor plan; every: the free cells too
    CLASS-METHODS floor_items IMPORTING cells TYPE string every TYPE abap_bool DEFAULT abap_false
                              RETURNING VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    "! Hours until the vibration reaches 9 mm/s: 0 reached, -1 stable
    CLASS-METHODS due IMPORTING readings TYPE ty_readings RETURNING VALUE(result) TYPE i.
    "! One hour of the sensor: the next reading, and a leak at 9 mm/s
    CLASS-METHODS measure IMPORTING rate TYPE ty_measure.
    "! What every posting changed, newest first
    CLASS-DATA journal TYPE ty_journal.
    "! The orders of this shift, the active one first
    CLASS-DATA register TYPE STANDARD TABLE OF ty_state WITH EMPTY KEY.
    "! The charts of the BI studio
    CLASS-DATA charts TYPE ty_charts.
    "! Picks taken without a connection, and whether the scanner has one
    CLASS-DATA queue TYPE ty_queue.
    CLASS-DATA offline TYPE abap_bool.
    "! Who works in this session, and who owns the order until when
    CLASS-DATA operator TYPE string.
    CLASS-DATA lock_by TYPE string.
    CLASS-DATA lock_until TYPE timestampl.
    "! The journal summed by one of its columns: the twelve largest groups
    CLASS-METHODS grouped IMPORTING by TYPE string metric TYPE string RETURNING VALUE(result) TYPE ty_bars.
    "! Take a pick without a connection - or why not
    CLASS-METHODS queue_pick RETURNING VALUE(result) TYPE string.
    "! Post the queued picks; rebase: against the stock as it is now
    CLASS-METHODS queue_sync IMPORTING rebase TYPE abap_bool DEFAULT abap_false RETURNING VALUE(result) TYPE string.
    "! The operator of this session
    CLASS-METHODS signed_in RETURNING VALUE(result) TYPE string.
    "! Who owns the order now - nobody after 90 seconds without a posting
    CLASS-METHODS owner RETURNING VALUE(result) TYPE string.
    CLASS-METHODS claim RETURNING VALUE(result) TYPE string.
    CLASS-METHODS release RETURNING VALUE(result) TYPE string.
    "! A balanced trailer for the open units of the order
    CLASS-METHODS trailer_plan RETURNING VALUE(result) TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    "! The next posting an order needs - or why the line waits
    CLASS-METHODS next_action RETURNING VALUE(result) TYPE string.
    "! Arrival and cost of the open units over Hamburg or Rotterdam
    CLASS-METHODS forecast IMPORTING detour TYPE abap_bool delay TYPE i DEFAULT 0 RETURNING VALUE(result) TYPE ty_route.
    "! Price, lead time and bill of materials of a pump
    CLASS-METHODS quote IMPORTING motor TYPE i steel TYPE abap_bool quantity TYPE i RETURNING VALUE(result) TYPE ty_quote.
    "! Why a posting is not possible now - empty when it is
    CLASS-METHODS refuse IMPORTING command TYPE string amount TYPE i DEFAULT 0 RETURNING VALUE(result) TYPE string.
    "! The 35 sample pallets that wait at the dock
    CLASS-METHODS freight RETURNING VALUE(result) TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    CLASS-METHODS vehicles RETURNING VALUE(result) TYPE ty_vehicles.
    CLASS-METHODS record IMPORTING command TYPE string amount TYPE i DEFAULT 0 document TYPE string OPTIONAL motor TYPE i DEFAULT 5 steel TYPE abap_bool DEFAULT abap_false
                                   sold_to TYPE string DEFAULT `0000300010` reference TYPE string OPTIONAL lead_days TYPE i DEFAULT 0.
    METHODS initialize IMPORTING resume TYPE abap_bool DEFAULT abap_false.
    METHODS simulate IMPORTING command TYPE string.
    METHODS approve IMPORTING amount TYPE i RETURNING VALUE(result) TYPE string.
    METHODS mining RETURNING VALUE(result) TYPE ty_stages.
  PROTECTED SECTION.
    CLASS-DATA events TYPE STANDARD TABLE OF ty_event WITH EMPTY KEY.

    METHODS app_main REDEFINITION.
    DATA ui TYPE REF TO z2ui5_if_client.
    DATA tab TYPE string.
    CLASS-DATA history TYPE STANDARD TABLE OF ty_state WITH EMPTY KEY.
    CLASS-DATA cursor TYPE i.
    DATA running TYPE abap_bool.
    DATA preview TYPE abap_bool.
    TYPES:
      BEGIN OF ty_order,
        id TYPE i,
        product TYPE string,
        amount TYPE string,
        customer TYPE string,
        confirmation TYPE string,
      END OF ty_order.
    CLASS-DATA orders TYPE STANDARD TABLE OF ty_order WITH EMPTY KEY.
    DATA customer TYPE string.
    CLASS-DATA next_order TYPE i.
    DATA route_info TYPE string.
    DATA selected_order TYPE i.
    DATA new_step TYPE i.
    DATA voice_step TYPE i.
    METHODS display.
    METHODS tour_links IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder
                                 origin TYPE string.
    METHODS action IMPORTING key TYPE string.
    METHODS checkpoint IMPORTING command TYPE string.
    METHODS refresh.
    METHODS flow_reset.
    METHODS log_order IMPORTING path TYPE string.
    METHODS warehouse.
    METHODS check_scan.
    METHODS speak IMPORTING words TYPE string.
    METHODS photo_base64 RETURNING VALUE(result) TYPE string.
    METHODS pump RETURNING VALUE(result) TYPE string.
    METHODS tile IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder
                           key TYPE string title TYPE string detail TYPE string icon TYPE string.
    METHODS button IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder key TYPE string
                             title TYPE string primary TYPE abap_bool DEFAULT abap_false.
    METHODS text_line IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder val TYPE string.
    METHODS row IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder
                RETURNING VALUE(result) TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS home IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS operations IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS office IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS tools IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA kept TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    DATA quota TYPE i.
    METHODS station IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS metrics IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS feedback IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS panel IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder title TYPE string
                  RETURNING VALUE(result) TYPE REF TO z2ui5_cl_ui5_view_builder.
    TYPES ty_number TYPE z2ui5_cl_cci_scene_3d=>ty_number.
    TYPES:
      BEGIN OF ty_robot,
        id TYPE i,
        x TYPE z2ui5_cl_cci_floor_plan=>ty_number,
        y TYPE z2ui5_cl_cci_floor_plan=>ty_number,
        job TYPE string,
        battery TYPE ty_measure,
        trips TYPE i,
        way TYPE z2ui5_cl_cci_floor_plan=>ty_t_point,
        length TYPE z2ui5_cl_cci_floor_plan=>ty_number,
        done TYPE z2ui5_cl_cci_floor_plan=>ty_number,
      END OF ty_robot.
    DATA fleet TYPE STANDARD TABLE OF ty_robot WITH EMPTY KEY.
    DATA backlog TYPE i.
    DATA pace TYPE i.
    DATA sketch TYPE string.
    DATA suggested TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    DATA frame TYPE ty_state.
    METHODS office_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS studio_show.
    METHODS studio_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS studio_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS scanner_show.
    METHODS scanner_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS scanner_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS team_show.
    METHODS team_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS team_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS prompts RETURNING VALUE(result) TYPE string_table.
    METHODS copilot_ask.
    METHODS copilot_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS copilot_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS journal_table IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA undo TYPE string_table.
    METHODS floor_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS layout_open.
    METHODS layout_show.
    METHODS layout_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS layout_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS fleet_open.
    METHODS fleet_show.
    METHODS fleet_tick.
    METHODS fleet_goal IMPORTING robot TYPE ty_robot RETURNING VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_s_point.
    METHODS along IMPORTING way TYPE z2ui5_cl_cci_floor_plan=>ty_t_point distance TYPE z2ui5_cl_cci_floor_plan=>ty_number
                  RETURNING VALUE(result) TYPE z2ui5_cl_cci_floor_plan=>ty_s_point.
    METHODS fleet_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS fleet_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS rack_open.
    METHODS rack_show.
    METHODS rack_find IMPORTING name TYPE string.
    METHODS rack_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS rack_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS health_show.
    METHODS health_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS health_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS tower_show.
    METHODS tower_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS tower_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA exploded TYPE abap_bool.
    METHODS factory_show.
    METHODS factory_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS factory_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS cycle.
    METHODS whatif_show.
    METHODS whatif_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS whatif_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS config_open.
    METHODS config_show.
    METHODS config_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS config_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS labelled IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder label TYPE string
                     RETURNING VALUE(result) TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS table IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder rows TYPE string headers TYPE string_table fields TYPE string_table.
    DATA examined TYPE abap_bool.
    METHODS quality_open.
    METHODS quality_show.
    METHODS quality_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS quality_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS drawing_url IMPORTING shapes TYPE string RETURNING VALUE(result) TYPE string.
    METHODS flange IMPORTING scratched TYPE abap_bool RETURNING VALUE(result) TYPE string.
    METHODS parcels IMPORTING marked TYPE abap_bool RETURNING VALUE(result) TYPE string.
    METHODS dock_open.
    METHODS dock_show.
    METHODS dock_event IMPORTING key TYPE string RETURNING VALUE(result) TYPE abap_bool.
    METHODS dock_post IMPORTING dispatch TYPE abap_bool.
    METHODS dock_view IMPORTING box TYPE REF TO z2ui5_cl_ui5_view_builder.
ENDCLASS.

CLASS zcerp_cl_99_lab IMPLEMENTATION.
  METHOD initialize.
    CLEAR: customer, running, selected_order, voice_step, part, scan,
           codes, submitted, preview, new_field, sku, heard, listen, new_step,
           order_summary, cells, entities, validation, valid, entry, speech_id, spoken, tour_id.
    IF resume = abap_false OR plant-generation = 0.
      CLEAR: history, orders, events, next_order, cargo, vehicle, shipment, product.
      CLEAR: journal, register, queue, offline, lock_by, lock_until.
      charts = VALUE #( ( dimension = `action` measure = `units` ) ).
      layout = layout_default( ).
      sensor = VALUE #( ( '2.1' ) ( '2.4' ) ( '2.3' ) ( '2.6' ) ( '2.7' ) ( '2.8' ) ).
      drift = '0.35'.
      plant = VALUE #( stock = 120 demand = 12 sku = `P-100` generation = plant-generation + 1 activity = `Shift start` ).
    ENDIF.
    IF zcerp_cl_99_app_source=>shared = abap_true.
      plant-stock = zabaputil_cl_bus_mock=>shift_stock( ).
    ENDIF.
    IF history IS INITIAL.
      INSERT plant INTO TABLE history.
      cursor = 1.
    ENDIF.
    tab = `HOME`.
    notice = `W100 / One shared warehouse. Open another station to continue the same shift.`.
    policy = `limit: 5000`.
    flow_reset( ).
    IF events IS INITIAL.
      log_order( `REQ > RULE > BUYER > PO` ).
      log_order( `REQ > RULE > CFO > PO` ).
      log_order( `REQ > RULE > BUYER > PO` ).
    ENDIF.
    mail = `Please deliver 12 pumps to Customer 101 in London by Friday. Budget USD 7200. Email contact@example.invalid.`.
    reply = `<p>Thank you for your order. We will confirm dispatch after inspection.</p>`.
    quantity = `12`.
    rules = VALUE #( ( field = `sku` required = abap_true pattern = `^[A-Z0-9-]{2,18}$` )
                     ( field = `qty` required = abap_true type = `integer` minimum = `1` maximum = `999` ) ).
    areas = VALUE #( shape = `rect` ( key = `MOTOR` coords = `15,18,190,154` alt = `Motor` )
                                   ( key = `SEAL` coords = `205,18,330,154` alt = `Seal` )
                                   ( key = `CASING` coords = `350,18,555,154` alt = `Casing` ) ).
    tour-steps = VALUE #( ( element = `statusLine` popover-title = `Plant state`
                              popover-description = `Watch stock and costs as the clock advances.` )
                          ( element = `mapArea` popover-title = `Aisle A12`
                              popover-description = `Block A12 to divert the vehicle along the outer lane.` )
                          ( element = `consoleArea` popover-title = `Simulation console`
                              popover-description = `Type block A12, then step. Press F8 outside the console to advance.` ) ).
    tour-allow_close = z2ui5_cl_cci_driverjs=>cs_flag-true.
    output = `Ready. Try: block A12`.
    serial = 1.
    form_title = `Pump inspection`.
    fields = VALUE #( ( label = `Asset ID` ) ( label = `Finding` ) ).
    refresh( ).
  ENDMETHOD.

  METHOD record.
    DATA(session) = NEW zcerp_cl_99_lab( ).
    IF plant-generation = 0.
      session->initialize( ).
    ENDIF.
    IF zcerp_cl_99_app_source=>shared = abap_true.
      plant-stock = zabaputil_cl_bus_mock=>shift_stock( ).
    ENDIF.
    IF document IS NOT INITIAL.
      plant-last_doc = document.
      plant-documents = plant-documents + 1.
    ENDIF.
    CASE command.
      WHEN `PRODUCTION`.
        IF amount > 0 AND amount <= 9999.
          plant-stock = plant-stock + amount.
          plant-pending = nmax( val1 = 0 val2 = plant-pending - amount ).
        ENDIF.
      WHEN `RESTORED`.
        CLEAR: plant-broken, plant-repair.
      WHEN `REVERSE YIELD`.
        plant-stock = nmax( val1 = 0 val2 = plant-stock - amount ).
        plant-pending = nmin( val1 = plant-ordered val2 = plant-pending + amount ).
      WHEN `SHIPMENT` OR `DOCUMENT`.
        session->checkpoint( command ).
        RETURN.
      WHEN `PACKED`.
        plant-packed = plant-packed + 1.
      WHEN `CONFIGURE`.
        IF amount < 1 OR amount > 999 OR lead_days < 0 OR lead_days > 365
           OR ( sold_to <> `0000300010` AND sold_to <> `0000300020` AND sold_to <> `0000300030` ).
          RETURN.
        ENDIF.
        CLEAR: plant-inspected, plant-tracked, plant-reviewed, plant-picked, plant-loaded, plant-hold, plant-packed, plant-order_cost, history, cursor.
        plant-highwater = nmax( val1 = 16 val2 = plant-highwater ) + 1.
        plant-sequence = plant-highwater.
        zabaputil_cl_bus_mock=>select_shift( plant-sequence ).
        plant-sales = zabaputil_cl_bus_mock=>plain( zabaputil_cl_bus_mock=>active-sales ).
        plant-delivery = zabaputil_cl_bus_mock=>plain( zabaputil_cl_bus_mock=>active-delivery ).
        plant-production = zabaputil_cl_bus_mock=>plain( zabaputil_cl_bus_mock=>active-production ).
        plant-lot = zabaputil_cl_bus_mock=>active-lot.
        plant-buyer = sold_to.
        plant-lead_days = lead_days.
        plant-po_ref = COND #( WHEN reference IS INITIAL THEN |W100-{ plant-sequence }| ELSE reference ).
        plant-net_value = amount * ( motor * 120 + COND i( WHEN steel = abap_true THEN 596 ELSE 346 ) ).
        plant-configured = abap_true.
        plant-ordered = amount.
        plant-sku = `P-100`.
        plant-last_doc = |Sales { plant-sales } / Production { plant-production } / Delivery { plant-delivery }|.
        plant-documents = plant-documents + 4.
        zabaputil_cl_bus_mock=>shift_order( quantity = amount motor = motor steel = steel sold_to = sold_to
                                             po_ref = plant-po_ref lead_days = lead_days ).
        plant-motor = motor.
        plant-pending = amount.
        IF amount BETWEEN 1 AND 999.
          plant-demand = amount.
        ENDIF.
      WHEN `LOAD`.
        IF amount < 0 OR amount > 35 OR amount > plant-stock + plant-picked + plant-loaded OR plant-hold = abap_true.
          RETURN.
        ENDIF.
        DATA(delta) = amount - plant-loaded.
        DATA(from_pick) = nmin( val1 = plant-picked val2 = delta ).
        plant-picked = plant-picked - from_pick.
        plant-stock = plant-stock - ( delta - from_pick ).
        plant-loaded = amount.
      WHEN `DISPATCH`.
        IF plant-loaded = 0 OR plant-hold = abap_true OR ( plant-closed = abap_true AND plant-detour = abap_false ).
          RETURN.
        ENDIF.
        plant-shipped = plant-shipped + plant-loaded.
        plant-cost = plant-cost + plant-loaded * COND i( WHEN plant-detour = abap_true THEN 13 ELSE 8 ).
        plant-demand = nmax( val1 = 0 val2 = plant-demand - plant-loaded ).
        CLEAR plant-loaded.
      WHEN `HOLD`.
        IF amount > 0.
          zabaputil_cl_bus_mock=>parcel_alert( amount ).
        ENDIF.
        CLEAR plant-inspected.
        plant-hold = abap_true.
      WHEN `RELEASE`.
        plant-inspected = abap_true.
        CLEAR plant-hold.
      WHEN `SERVICE`.
        plant-broken = abap_true.
        plant-repair = 2.
        plant-cost = plant-cost + 180.
      WHEN OTHERS.
        session->simulate( command ).
        RETURN.
    ENDCASE.
    session->checkpoint( command ).
  ENDMETHOD.

  METHOD simulate.
    CASE to_upper( condense( command ) ).
      WHEN `BACK` OR `FORWARD`.
        DATA(delta) = COND i( WHEN to_upper( command ) = `BACK` THEN -1 ELSE 1 ).
        IF cursor + delta BETWEEN 1 AND lines( history ).
          cursor = cursor + delta.
          plant = history[ cursor ].
        ENDIF.
        notice = |Frame { cursor } of { lines( history ) } / { plant-activity }|.
        refresh( ).
        RETURN.
      WHEN `BLOCK A12`.
        plant-blocked = abap_true.
      WHEN `OPEN A12`.
        plant-blocked = abap_false.
      WHEN `CLOSE PORT`.
        plant-closed = abap_true.
      WHEN `OPEN PORT`.
        CLEAR: plant-closed, plant-detour.
      WHEN `REROUTE`.
        plant-detour = abap_true.
        plant-closed = abap_true.
      WHEN `LEAK`.
        plant-broken = abap_true.
      WHEN `REPAIR`.
        IF plant-broken = abap_false OR plant-repair > 0 OR part <> `SEAL`.
          notice = `Inspect the leak, select only the seal and schedule it once.`.
          RETURN.
        ENDIF.
        plant-repair = 2.
        plant-cost = plant-cost + 180.
      WHEN `PICK`.
        IF plant-hold = abap_true.
          notice = `Quality hold. Release the lot in Visual quality inspection first.`.
          RETURN.
        ENDIF.
        IF plant-configured = abap_true AND plant-picked + plant-loaded >= plant-demand.
          notice = `Order covered. Load the truck or release another order.`.
          RETURN.
        ENDIF.
        DATA(pick_qty) = COND i( WHEN plant-configured = abap_true THEN nmin( val1 = 2 val2 = plant-demand - plant-loaded - plant-picked ) ELSE 2 ).
        IF plant-stock < pick_qty.
          notice = `Insufficient stock. Advance production first.`.
          RETURN.
        ENDIF.
        plant-stock = plant-stock - pick_qty.
        plant-picked = plant-picked + pick_qty.
      WHEN `STEP`.
        plant-step = plant-step + 1.
        IF plant-broken = abap_true.
          plant-downtime = plant-downtime + 1.
          IF plant-repair > 0.
            plant-repair = plant-repair - 1.
            IF plant-repair = 0.
              CLEAR plant-broken.
            ENDIF.
          ENDIF.
        ELSE.
          IF plant-configured = abap_true.
            DATA(output_qty) = nmin( val1 = plant-pending val2 = COND i( WHEN plant-motor = 11 THEN 3 ELSE 6 ) ).
            IF output_qty > 0.
              zabaputil_cl_bus_mock=>shift_output( output_qty ).
            ENDIF.
            plant-stock = plant-stock + output_qty.
            plant-pending = plant-pending - output_qty.
          ELSE.
            plant-stock = plant-stock + 6.
          ENDIF.
        ENDIF.
        DATA(load) = COND i( WHEN plant-configured = abap_true OR plant-hold = abap_true OR ( plant-closed = abap_true AND plant-detour = abap_false ) THEN 0
                             WHEN plant-blocked = abap_true THEN 2
                             WHEN plant-detour = abap_true THEN 4 ELSE 6 ).
        IF load > plant-stock.
          load = plant-stock.
        ENDIF.
        plant-stock = plant-stock - load.
        plant-shipped = plant-shipped + load.
        plant-cost = plant-cost + load * COND i( WHEN plant-detour = abap_true THEN 13 ELSE 8 )
                   + COND i( WHEN plant-blocked = abap_true THEN 12 ELSE 0 ).
      WHEN OTHERS.
        notice = `Commands: block A12, open A12, step, close port, open port, reroute, back, forward.`.
        RETURN.
    ENDCASE.
    checkpoint( command ).
  ENDMETHOD.

  METHOD checkpoint.
    IF command = `HOLD` OR command = `RELEASE`.
      zabaputil_cl_bus_mock=>shift_inspect( decision = command quantity = nmax( val1 = 1 val2 = plant-demand ) ).
    ENDIF.
    IF command = `SERVICE` OR command = `LEAK` OR command = `REPAIR` OR command = `RESTORED`
       OR ( command = `STEP` AND plant-downtime > 0 AND plant-broken = abap_false AND history IS NOT INITIAL
            AND history[ cursor ]-broken = abap_true ).
      zabaputil_cl_bus_mock=>shift_service( plant-broken ).
    ENDIF.
    zabaputil_cl_bus_mock=>shift_hold = plant-hold.
    zabaputil_cl_bus_mock=>shift_closed = xsdbool( plant-closed = abap_true AND plant-detour = abap_false ).
    IF zcerp_cl_99_app_source=>shared = abap_true.
      zabaputil_cl_bus_mock=>shift_stock( quantity = plant-stock ).
      IF plant-cost > plant-billed_cost.
        plant-order_cost = plant-order_cost + plant-cost - plant-billed_cost.
        zabaputil_cl_bus_mock=>shift_cost( plant-cost - plant-billed_cost ).
        plant-billed_cost = plant-cost.
      ENDIF.
      IF plant-configured = abap_true AND
          ( command = `PICK` OR command = `LOAD` OR command = `DISPATCH` OR command = `CONFIGURE` ).
        zabaputil_cl_bus_mock=>shift_delivery(
            picked = nmin( val1 = plant-ordered val2 = plant-ordered - plant-demand + plant-picked + plant-loaded )
            issued = xsdbool( plant-demand = 0 ) ).
      ENDIF.
    ENDIF.
    " A new decision after rewind starts a new branch.
    IF cursor < lines( history ).
      DATA(branch) = cursor + 1.
      DELETE history FROM branch TO lines( history ).
    ENDIF.
    plant-activity = to_upper( command ).
    INSERT plant INTO TABLE history.
    cursor = lines( history ).
    " the journal: what this posting changed, newest first
    DATA(earlier) = VALUE #( history[ cursor - 1 ] DEFAULT plant ).
    INSERT VALUE #( sales = COND #( WHEN plant-sales IS INITIAL THEN `-` ELSE plant-sales ) hour = plant-step action = plant-activity
                    operator = signed_in( ) stock = plant-stock
                    units = abs( plant-stock - earlier-stock ) + nmax( val1 = 0 val2 = plant-shipped - earlier-shipped )
                    cost = plant-cost - earlier-cost port = COND #( WHEN plant-detour = abap_true THEN `Rotterdam` ELSE `Hamburg` )
                    shipped = plant-shipped - earlier-shipped events = 1 ) INTO journal INDEX 1.
    DELETE journal FROM 120 + 1.
    IF plant-configured = abap_true.
      DELETE register WHERE sequence = plant-sequence.
      INSERT plant INTO register INDEX 1.
    ENDIF.
    notice = |{ plant-activity } / Frame { cursor }|.
    refresh( ).
  ENDMETHOD.

  METHOD refresh.
    stats = |Hour { plant-step }    /    Stock { plant-stock }    /    Shipped { plant-shipped }    /    Picked { plant-picked }    /    EUR { plant-cost }|.
    route_info = COND #( WHEN plant-closed = abap_false THEN `Hamburg open / 6 units per hour / EUR 8 per unit`
                         WHEN plant-detour = abap_true THEN `Via Rotterdam / 4 units per hour / EUR 13 per unit`
                         ELSE `Hamburg closed / dispatch suspended` ).
    route_info = |{ route_info } / Backlog { nmax( val1 = 0 val2 = plant-step * 6 - plant-shipped ) }|.
    IF plant-configured = abap_true.
      stats = |{ stats } / { plant-motor } kW / { plant-pending } to produce|.
      route_info = |Manual dispatch via 3D truck loading / Demand { plant-demand } / Loaded { plant-loaded }|.
    ENDIF.
    warehouse( ).
    spots = VALUE #( ( key = `P17` pitch = -10 yaw = -100 state = COND #( WHEN plant-broken = abap_true THEN `Error` ELSE `Information` )
                       text = `Pump P17 / simulate leak` ) ).
    ports = VALUE #( ( key = `HAM` name = `Hamburg` lat = '53.55' lon = '9.99' size = 9
                       state = COND #( WHEN plant-closed = abap_true THEN `Error` ELSE `Success` ) )
                     ( key = `RTM` name = `Rotterdam` lat = '51.92' lon = '4.48' )
                     ( key = `NY` name = `New York` lat = '40.71' lon = '-74.00' )
                     ( key = `PLANT` name = `Kassel` lat = '51.31' lon = '9.49' ) ).
    DATA(port) = COND string( WHEN plant-detour = abap_true THEN `RTM` ELSE `HAM` ).
    lanes = VALUE #( width = 3 animate = xsdbool( plant-closed = abap_false OR plant-detour = abap_true )
                     color = COND #( WHEN plant-closed = abap_true AND plant-detour = abap_false THEN `#bd3847` ELSE `#007e7b` )
                     ( from = `PLANT` to = port ) ( from = port to = `NY` ) ).
  ENDMETHOD.

  METHOD warehouse.
    DATA(fill) = CONV z2ui5_cl_cci_hall_3d=>ty_number( plant-stock / 180 ).
    IF fill > 1.
      fill = 1.
    ENDIF.
    boxes = VALUE #(
        ( key = `A12` title = `A12` x = 25 y = 16 width = 32 depth = 14 height = 14 fill = fill
          state = COND #( WHEN plant-blocked = abap_true THEN `Error` ELSE `Success` ) )
        ( key = `B07` title = `Finished goods` x = 25 y = 48 width = 32 depth = 14 height = 12 fill = fill state = `Information` )
        ( key = `P17` title = `Pump P17` x = 3 y = 29 width = 9 depth = 16 height = 9 fill = 1
          state = COND #( WHEN plant-broken = abap_true THEN `Error` ELSE `Success` ) )
        ( key = `BELT` title = `Conveyor` x = 76 y = 9 width = 8 depth = 53 height = 2 fill = 1 color = `#46657c` ) ).
    DATA(phase) = plant-step MOD 22.
    DATA(x) = 15 + COND i( WHEN phase <= 11 THEN phase ELSE 22 - phase ) * 5.
    DATA(y) = COND i( WHEN plant-blocked = abap_false THEN 38 WHEN x = 15 OR x = 70 THEN 38 ELSE 7 ).
    " Repeating rack uprights, shelves and rollers give the moving loads a scale.
    DO 2 TIMES.
      DATA(aisle) = sy-index.
      DATA(rear) = COND i( WHEN aisle = 1 THEN 16 ELSE 48 ).
      DO 5 TIMES.
        DATA(post) = sy-index.
        DATA(px) = 25 + ( post - 1 ) * 8.
        INSERT VALUE #( key = |POST-{ aisle }-{ post }| x = px y = rear width = 1 depth = 1 height = 15
                        fill = 1 color = `#314e69` ) INTO TABLE boxes.
        INSERT VALUE #( key = |FRONT-{ aisle }-{ post }| x = px y = rear + 13 width = 1 depth = 1 height = 15
                        fill = 1 color = `#314e69` ) INTO TABLE boxes.
      ENDDO.
      DO 3 TIMES.
        DATA(level) = sy-index.
        INSERT VALUE #( key = |SHELF-{ aisle }-{ level }| x = 25 y = rear width = 33 depth = 14
                        height = '0.5' elevation = 5 * level fill = 1 color = `#e79231` ) INTO TABLE boxes.
      ENDDO.
    ENDDO.
    DO 18 TIMES.
      DATA(roller) = sy-index.
      INSERT VALUE #( key = |ROLLER-{ roller }| x = 76 y = 8 + roller * 3 width = 8 depth = 1
                      elevation = 2 height = '0.4' fill = 1 color = `#adbfcb` ) INTO TABLE boxes.
    ENDDO.
    INSERT VALUE #( key = `CAB` x = x y = y width = 3 depth = 4 height = 3 elevation = 5
                    fill = 1 color = `#314e69` ) INTO TABLE boxes.
    INSERT VALUE #( key = `MAST` x = x + 5 y = y width = 1 depth = 4 height = 9
                    fill = 1 color = `#23354a` ) INTO TABLE boxes.
    INSERT VALUE #( key = `TRUCK` title = `Forklift` x = x y = y width = 5 depth = 4 height = 5 fill = 1 color = `#f39c25` ) INTO TABLE boxes.
    INSERT VALUE #( key = `LOAD` title = `Pallet` x = 77 y = 10 + plant-step MOD 10 * 5 width = 6 depth = 4
                    elevation = 2 height = 4 fill = 1 color = `#eab681` ) INTO TABLE boxes.
    routes = VALUE #( ( key = `PICK` color = `#078cb1` points = VALUE #( ( x = 17 y = 40 ) ( x = 72 y = 40 ) ) ) ).
    IF plant-blocked = abap_true.
      routes[ 1 ]-points = VALUE #( ( x = 17 y = 40 ) ( x = 17 y = 9 ) ( x = 72 y = 9 ) ( x = 72 y = 40 ) ).
    ENDIF.
  ENDMETHOD.

  METHOD flow_reset.
    nodes = VALUE #( ( key = `REQ` title = `Requisition` start = abap_true x = 15 y = 110 )
                     ( key = `RULE` title = `Budget` text = `1 within / 2 above` outputs = 2 x = 235 y = 110 )
                     ( key = `BUYER` title = `Buyer` x = 470 y = 25 )
                     ( key = `CFO` title = `CFO` x = 470 y = 200 )
                     ( key = `PO` title = `Order` finish = abap_true x = 720 y = 110 ) ).
    links = VALUE #( input = 1 ( from = `REQ` output = 1 to = `RULE` )
                                ( from = `RULE` output = 1 to = `BUYER` )
                                ( from = `RULE` output = 2 to = `CFO` )
                                ( from = `BUYER` output = 1 to = `PO` )
                                ( from = `CFO` output = 1 to = `PO` ) ).
  ENDMETHOD.

  METHOD approve.
    " Accept exactly one numeric rule. Never evaluate editor text as executable code.
    DATA(rule_text) = condense( policy ).
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN rule_text WITH ``.
    REPLACE ALL OCCURRENCES OF ` ` IN rule_text WITH ``.
    DATA(limit) = substring_after( val = rule_text sub = `limit:` ).
    IF limit IS INITIAL OR limit CN `0123456789` OR strlen( limit ) > 8 OR rule_text <> `limit:` && limit.
      result = `Use limit: 5000 with an integer of up to eight digits.`.
      RETURN.
    ENDIF.
    LOOP AT nodes ASSIGNING FIELD-SYMBOL(<node>).
      CLEAR <node>-state.
    ENDLOOP.
    DATA(current) = `REQ`.
    DATA(path) = ``.
    DO lines( nodes ) TIMES.
      READ TABLE nodes ASSIGNING <node> WITH KEY key = current.
      IF sy-subrc <> 0 OR <node>-state IS NOT INITIAL.
        EXIT.
      ENDIF.
      <node>-state = `Success`.
      path = COND #( WHEN path IS INITIAL THEN current ELSE |{ path } > { current }| ).
      IF current = `PO`.
        log_order( path ).
        result = |PO { next_order } / EUR { amount } / { path }|.
        RETURN.
      ENDIF.
      DATA(port) = COND i( WHEN current = `RULE` AND amount > CONV i( limit ) THEN 2 ELSE 1 ).
      DATA(matches) = 0.
      DATA(target) = ``.
      LOOP AT links INTO DATA(link) WHERE from = current AND output = port.
        matches = matches + 1.
        target = link-to.
      ENDLOOP.
      IF matches <> 1.
        EXIT.
      ENDIF.
      current = target.
    ENDDO.
    result = |Check the path at { current }. Each active output needs one link and the route must end at PO.|.
  ENDMETHOD.

  METHOD log_order.
    next_order = next_order + 1.
    SPLIT path AT ` > ` INTO TABLE DATA(stages).
    LOOP AT stages INTO DATA(stage).
      DATA(duration) = SWITCH i( stage WHEN `CFO` THEN 65 WHEN `BUYER` THEN 12 WHEN `RULE` THEN 2
                                 WHEN `PO` THEN 4 WHEN `REQ` THEN 3 ELSE 18 ).
      INSERT VALUE #( order_id = next_order stage = stage minutes = duration ) INTO TABLE events.
    ENDLOOP.
  ENDMETHOD.

  METHOD mining.
    LOOP AT events INTO DATA(item).
      IF selected_order > 0 AND item-order_id <> selected_order.
        CONTINUE.
      ENDIF.
      READ TABLE result ASSIGNING FIELD-SYMBOL(<stage>) WITH KEY name = item-stage.
      IF sy-subrc <> 0.
        INSERT VALUE #( name = item-stage ) INTO TABLE result ASSIGNING <stage>.
      ENDIF.
      <stage>-visits = <stage>-visits + 1.
      <stage>-minutes = <stage>-minutes + item-minutes.
    ENDLOOP.
    SORT result BY minutes DESCENDING name.
  ENDMETHOD.

  METHOD speak.
    spoken = words.
    speech_id = speech_id + 1.
    notice = words.
  ENDMETHOD.

  METHOD check_scan.
    scan = to_upper( condense( scan ) ).
    READ TABLE cells INTO DATA(cell) WITH KEY col1 = scan.
    IF sy-subrc = 0 AND scan IS NOT INITIAL.
      notice = |{ scan } / selected quantity { cell-col2 } / destination A12|.
    ELSEIF scan = `HU-4711`.
      notice = `HU-4711 / 12 pump seals / destination A12`.
      IF cells IS NOT INITIAL.
        notice = |{ notice } / { lines( cells ) } selected row(s)|.
      ENDIF.
    ELSE.
      notice = |Unknown pallet: { scan }. Try HU-4711.|.
    ENDIF.
  ENDMETHOD.

  METHOD action.
    CASE key.
      WHEN `FACTORY` OR `TWIN` OR `NETWORK` OR `FLOW` OR `INBOX` OR `ROOM` OR `BRIDGE`
          OR `PACK3D` OR `COUNT` OR `AUTO` OR `WHATIF`
          OR `VOICE` OR `MINE` OR `TIME` OR `BUILDER` OR `HOME` OR `CHALLENGES`
          OR `CONFIG` OR `LAYOUT` OR `FLEET` OR `TRUCK` OR `GLOBE` OR `AR`
          OR `HEALTH` OR `VISION` OR `BI` OR `OFFLINE` OR `TEAM` OR `COPILOT`.
        IF running = abap_true OR tab = `TEAM`.
          ui->timer_stop( ).
          CLEAR running.
        ENDIF.
        tab = key.
        IF plant-configured = abap_true AND plant-demand = 0.
          IF tab = `GLOBE`.
            plant-tracked = abap_true.
          ELSEIF tab = `BI`.
            plant-reviewed = abap_true.
          ENDIF.
        ENDIF.
        notice = `Simulation / local sample data only`.
        IF tab = `FACTORY`.
          photo = |data:image/jpeg;base64,{ photo_base64( ) }|.
          drawing = pump( ).
        ELSE.
          CLEAR: photo, drawing.
        ENDIF.
        IF tab = `TRUCK` OR tab = `PACK3D`.
          dock_open( ).
        ELSEIF tab = `VISION` OR tab = `COUNT`.
          quality_open( ).
        ELSEIF tab = `TWIN` OR tab = `AUTO`.
          CLEAR notice.
          factory_show( ).
        ELSEIF tab = `WHATIF`.
          CLEAR notice.
          delay = 8.
          whatif_show( ).
        ELSEIF tab = `CONFIG`.
          config_open( ).
        ELSEIF tab = `LAYOUT` OR tab = `FLEET` OR tab = `AR` OR tab = `HEALTH` OR tab = `GLOBE`.
          CLEAR notice.
          IF layout IS INITIAL.
            layout = layout_default( ).
          ENDIF.
          CASE tab.
            WHEN `LAYOUT`.
              layout_open( ).
            WHEN `FLEET`.
              fleet_open( ).
            WHEN `AR`.
              rack_open( ).
            WHEN `HEALTH`.
              rate = drift.
              health_show( ).
            WHEN `GLOBE`.
              tower_show( ).
          ENDCASE.
        ELSEIF tab = `BI`.
          CLEAR notice.
          group_by = `action`.
          metric = `units`.
          studio_show( ).
        ELSEIF tab = `OFFLINE`.
          CLEAR notice.
          scanner_show( ).
        ELSEIF tab = `TEAM`.
          CLEAR notice.
          " the other operator works in another tab: look every three seconds
          ui->timer_set( event = `TICK` delay_ms = 3000 no_busy = abap_true ).
          team_show( ).
        ELSEIF tab = `COPILOT`.
          CLEAR notice.
          question = `How much stock is left?`.
          copilot_ask( ).
        ENDIF.
        IF tab = `VOICE`.
          speak( SWITCH #( voice_step WHEN 0 THEN `Go to A twelve. Say A twelve.`
                           WHEN 1 THEN `Pick two units. Say two.` ELSE `Say confirm to post.` ) ).
        ENDIF.
      WHEN `RESET`.
        zcerp_cl_99_app_source=>reset( ).
        ui->timer_stop( ).
        initialize( ).
      WHEN `RUN`.
        running = xsdbool( running = abap_false ).
        IF running = abap_true.
          ui->timer_set( event = `TICK` delay_ms = 1400 no_busy = abap_true ).
        ELSE.
          ui->timer_stop( ).
        ENDIF.
      WHEN `TICK`.
        IF running = abap_true AND tab = `TWIN`.
          simulate( `STEP` ).
        ENDIF.
      WHEN `PICK` OR `BLOCK A12` OR `OPEN A12` OR `STEP` OR `BACK` OR `FORWARD` OR `OPEN PORT`
          OR `CLOSE PORT` OR `REROUTE` OR `LEAK` OR `REPAIR`.
        simulate( key ).
      WHEN `PORT`.
        CASE ui->get_event_arg( ).
          WHEN `HAM`.
            simulate( COND #( WHEN plant-closed = abap_true THEN `OPEN PORT` ELSE `CLOSE PORT` ) ).
          WHEN `RTM`.
            simulate( `REROUTE` ).
        ENDCASE.
      WHEN `PART`.
        notice = |Selected: { part }. The pump needs the seal.|.
      WHEN `CHEAP` OR `EXPENSIVE`.
        notice = approve( COND #( WHEN key = `CHEAP` THEN 4999 ELSE 5001 ) ).
      WHEN `ADD_STEP`.
        new_step = new_step + 1.
        INSERT VALUE #( key = |QA{ new_step }| title = |Quality { new_step }| x = 210 y = 280 ) INTO TABLE nodes.
      WHEN `FLOW_RESET`.
        flow_reset( ).
      WHEN `LATEST`.
        selected_order = next_order.
      WHEN `ALL`.
        CLEAR selected_order.
      WHEN `ANALYZED`.
        customer = VALUE #( entities[ kind = `Organization` ]-text OPTIONAL ).
        IF customer IS INITIAL AND mail CS `Customer 101`.
          customer = `Customer 101`.
        ENDIF.
        DATA(proposed) = VALUE string( entities[ kind = `Number` ]-text OPTIONAL ).
        IF proposed IS NOT INITIAL AND proposed CO `0123456789` AND strlen( proposed ) <= 3.
          quantity = proposed.
        ENDIF.
        notice = |Found { lines( entities ) } entities in the English message. Review the quantity.|.
      WHEN `VALIDATE`.
        validation = validation + 1.
        IF sku IS INITIAL OR strlen( sku ) < 2 OR strlen( sku ) > 18 OR sku CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-`
            OR quantity IS INITIAL OR quantity CN `0123456789` OR strlen( quantity ) > 3 OR CONV i( quantity ) < 1.
          notice = `Use a material such as P-100 and a quantity of 1 to 999.`.
          RETURN.
        ENDIF.
        IF sku <> `P-100`.
          notice = `This shift assembles P-100. Enter P-100 to continue.`.
          RETURN.
        ENDIF.
        record( command = `CONFIGURE` amount = CONV i( quantity ) reference = customer ).
        log_order( `INBOX > REVIEW > SALES` ).
        INSERT VALUE #( id = next_order product = sku amount = quantity customer = customer confirmation = reply ) INTO TABLE orders.
        order_summary = |SO { plant-sales } / { customer } / { quantity } x { sku } / confirmation saved locally|.
        notice = order_summary.
      WHEN `COMMAND`.
        simulate( ui->get_event_arg( ) ).
        output = |{ notice } / { stats }|.
        serial = serial + 1.
      WHEN `TOUR`.
        tour_id = tour_id + 1.
      WHEN `LISTEN`.
        listen = abap_true.
      WHEN `HEARD` OR `SAY`.
        DATA(phrase) = to_upper( condense( COND string( WHEN key = `HEARD` THEN heard ELSE entry ) ) ).
        CLEAR: listen, entry.
        IF voice_step = 0 AND ( phrase = `A12` OR phrase = `A TWELVE` OR phrase = `A 12` ).
          voice_step = 1.
          speak( `Pick two units. Say two.` ).
        ELSEIF voice_step = 1 AND ( phrase = `TWO` OR phrase = `2` ).
          voice_step = 2.
          speak( `Say confirm to post two units.` ).
        ELSEIF voice_step = 2 AND phrase = `CONFIRM`.
          CLEAR voice_step.
          DATA(refusal) = refuse( `PICK` ).
          IF refusal IS INITIAL.
            simulate( `PICK` ).
            speak( |{ notice }. Go to A twelve for another pick.| ).
          ELSE.
            speak( refusal ).
          ENDIF.
        ELSEIF phrase = `CANCEL`.
          CLEAR voice_step.
          speak( `Cancelled. Go to A twelve. Say A twelve.` ).
        ELSE.
          speak( `Please repeat the current step.` ).
        ENDIF.
      WHEN `MIC_ERROR`.
        CLEAR listen.
        notice = |{ spoken } / Speech unavailable on this device. Use the text field.|.
      WHEN `SHEET`.
        IF host_ready = abap_true.
          ui->follow_up_action( val = z2ui5_if_client=>cs_event-control_by_id
              t_arg = VALUE #( ( `officeBridge` ) ( `read` ) ) ).
        ELSE.
          notice = `Open in the spreadsheet add-in or load sample rows.`.
        ENDIF.
      WHEN `SAMPLE`.
        cells = VALUE #( ( col1 = `HU-4711` col2 = `12` ) ( col1 = `HU-4800` col2 = `6` ) ).
        notice = `Two simulated rows loaded.`.
      WHEN `READ`.
        notice = |Read { lines( cells ) } rows from spreadsheet.|.
      WHEN `CAMERA`.
        scan = VALUE #( codes[ 1 ]-text OPTIONAL ).
        check_scan( ).
      WHEN `SCAN`.
        check_scan( ).
      WHEN `SIM_SCAN`.
        scan = `HU-4711`.
        check_scan( ).
      WHEN `DEVICE_ERROR`.
        notice = `Device unavailable. Use the sample controls.`.
      WHEN `REORDER`.
        DATA(sorted) = fields.
        CLEAR sorted.
        SORT grid BY y x.
        LOOP AT grid INTO DATA(card).
          IF card-id IS INITIAL OR card-id CN `0123456789` OR strlen( card-id ) > 2.
            RETURN.
          ENDIF.
          READ TABLE fields INDEX CONV i( card-id ) INTO DATA(original).
          IF sy-subrc = 0.
            INSERT original INTO TABLE sorted.
          ENDIF.
        ENDLOOP.
        IF lines( sorted ) = lines( fields ).
          fields = sorted.
        ENDIF.
      WHEN `ADD_FIELD`.
        IF condense( new_field ) <> `` AND lines( fields ) < 12.
          INSERT VALUE #( label = condense( new_field ) ) INTO TABLE fields.
          CLEAR new_field.
        ELSE.
          notice = `Enter a label. Maximum 12 fields.`.
        ENDIF.
      WHEN `REMOVE`.
        IF lines( fields ) > 1.
          DELETE fields INDEX lines( fields ).
        ENDIF.
      WHEN `BUILD`.
        preview = xsdbool( preview = abap_false ).
        CLEAR submitted.
      WHEN `SUBMIT`.
        submitted = form_title.
        LOOP AT fields INTO DATA(field).
          submitted = |{ submitted } / { field-label } = { field-answer }|.
        ENDLOOP.
        log_order( `FORM > SUBMIT` ).
    ENDCASE.
  ENDMETHOD.

  METHOD app_main.
    ui = client.
    zcerp_cl_99_app_source=>join_shift( ).
    plant-stock = zabaputil_cl_bus_mock=>shift_stock( ).
    IF ui->check_on_init( ).
      initialize( resume = abap_true ).
      IF entry_scene IS INITIAL.
        entry_scene = to_upper( ui->get_start_param( `scene` ) ).
        DATA(options) = zcerp_cl_99_app_catalog=>apps( ).
        IF entry_scene <> `CHALLENGES` AND NOT line_exists( options[ start = |scene={ entry_scene }| ] ).
          CLEAR entry_scene.
        ENDIF.
      ENDIF.
      IF entry_scene IS NOT INITIAL.
        action( entry_scene ).
      ENDIF.
    ELSEIF ui->check_on_event( ).
      IF ui->get_event( ) = `FINISH`.
        ui->timer_stop( ).
        IF entry_scene = `CHALLENGES` AND tab <> `CHALLENGES`.
          action( `CHALLENGES` ).
          display( ).
          RETURN.
        ENDIF.
        ui->nav_app_leave( ).
        RETURN.
      ENDIF.
      DATA(trigger) = ui->get_event( ).
      DATA(detail) = ui->get_event_arg( ).
      IF trigger = `SCENE_OPEN` AND ( tab = `TWIN` OR tab = `AUTO` ).
        " A part or a label of the 3D factory was pressed.
        trigger = COND #( WHEN detail = `LINE` OR detail = `STOCK` THEN `BUSINESS` ELSE `FACTORY_OPEN` ).
        detail = SWITCH #( detail WHEN `LINE` THEN `ZCERP_CL_PP_ORD_APP` WHEN `STOCK` THEN `ZCERP_CL_EWM_WHM_APP` ELSE detail ).
      ENDIF.
      IF trigger = `FACTORY_OPEN` AND ( tab = `TWIN` OR tab = `AUTO` ).
        DATA(destination) = detail.
        IF destination = `FLEET` OR destination = `TRUCK` OR destination = `HEALTH`
            OR destination = `AUTO` OR destination = `WHATIF` OR destination = `PACK3D` OR destination = `COUNT`
            OR destination = `VISION` OR destination = `LAYOUT` OR destination = `GLOBE`.
          DATA(child) = NEW zcerp_cl_99_lab( ).
          child->entry_scene = destination.
          ui->nav_app_call( child ).
        ENDIF.
        RETURN.
      ENDIF.
      IF ui->get_event( ) = `LABELS`.
        ui->nav_app_call( zcerp_cl_sd_car_app=>label_studio( ) ).
        RETURN.
      ENDIF.
      IF trigger = `BUSINESS`.
        DATA(related) = detail.
        LOOP AT zcerp_cl_99_app_catalog=>apps( ) INTO DATA(entry) WHERE class = related AND start IS INITIAL.
          DATA(all) = zcerp_cl_99_app_catalog=>apps( entry-module ).
          DATA(idx) = line_index( all[ class = related ] ).
          zcerp_cl_99_app_module=>launch( client = ui module = entry-module id = |{ idx }| connected = abap_true ).
          RETURN.
        ENDLOOP.
        RETURN.
      ENDIF.
      DATA(key) = ui->get_event( ).
      IF key = `JUMP_STAGE`.
        key = ui->get_event_arg( ).
        IF key <> `CONFIG` AND key <> `TWIN` AND key <> `VISION` AND key <> `FLEET`
            AND key <> `TRUCK` AND key <> `GLOBE` AND key <> `BI`.
          RETURN.
        ENDIF.
        guided = abap_true.
      ENDIF.
      IF key = `HOME`.
        CLEAR guided.
      ENDIF.
      IF station( key ) = abap_true.
        RETURN.
      ENDIF.
      action( key ).
      CASE key.
        WHEN `TICK` OR `COMMAND` OR `TOUR` OR `LISTEN` OR `HEARD` OR `SAY` OR `MIC_ERROR`
          OR `VALIDATE` OR `ANALYZED` OR `SHEET` OR `PART` OR `LEAK`.
          RETURN.
      ENDCASE.
    ELSE.
      " back from another app: the shared order may have moved on
      CASE tab.
        WHEN `TWIN` OR `AUTO`.
          factory_show( ).
        WHEN `TRUCK` OR `PACK3D`.
          dock_show( ).
        WHEN `VISION` OR `COUNT`.
          quality_show( ).
        WHEN `WHATIF`.
          whatif_show( ).
        WHEN `FLEET`.
          fleet_show( ).
        WHEN `GLOBE`.
          tower_show( ).
        WHEN `BI`.
          studio_show( ).
      ENDCASE.
    ENDIF.
    refresh( ).
    display( ).
  ENDMETHOD.

  METHOD tile.
    zcerp_cl_99_showcase=>card( parent = parent title = title detail = detail icon = icon press = ui->_event( key ) ).
  ENDMETHOD.

  METHOD row.
    result = parent->ele( `FlexBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
  ENDMETHOD.

  METHOD button.
    parent->tag( `Button`
        )->a( n = `text` v = title
        )->a( n = `press` v = ui->_event( key )
        )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->a( n = `type` v = COND #( WHEN primary = abap_true THEN `Emphasized` ELSE `Default` ) ).
  ENDMETHOD.

  METHOD text_line.
    parent->tag( `Text` )->a( n = `text` v = val )->a( n = `class` v = `sapUiSmallMarginBottom` ).
  ENDMETHOD.

  METHOD tour_links.
    DATA(panel) = parent->ele( `VBox` )->a( n = `class` v = `erpTour sapUiSmallMarginBottom` ).
    panel->tag( n = `HTML` ns = `core` )->a( n = `content` v = `<div class="whTour"></div>` ).
    DATA(links) = panel->ele( `FlexBox` )->a( n = `wrap` v = `Wrap` ).
    IF origin IS NOT INITIAL.
      DATA(label) = SWITCH string( origin WHEN `CONFIG` THEN `Sales orders` WHEN `TWIN` THEN `Production`
          WHEN `VISION` THEN `Quality check` WHEN `FLEET` THEN `Picking` ELSE `Dispatch` ).
      button( parent = links key = origin title = |Back to { label }| ).
      RETURN.
    ENDIF.
    CASE tab.
      WHEN `CONFIG`.
        button( parent = links key = `COPILOT` title = `ERP copilot` ).
      WHEN `TWIN`.
        button( parent = links key = `AUTO` title = `Autonomous factory` ).
      WHEN `VISION`.
        button( parent = links key = `COUNT` title = `Parcel inspection` ).
      WHEN `FLEET`.
        button( parent = links key = `VOICE` title = `Voice picking` ).
        button( parent = links key = `TEAM` title = `Multiplayer ERP` ).
      WHEN `TRUCK`.
        button( parent = links key = `PACK3D` title = `3D packing station` ).
        button( parent = links key = `WHATIF` title = `What-if simulation` ).
    ENDCASE.
  ENDMETHOD.

  METHOD display.
    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).
    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `height` v = `100%` ).
    root->a( n = `xmlns:core` v = `sap.ui.core` ).
    z2ui5_cl_cci=>xmlns( root ).
    DATA(caption) = `Digital Warehouse`.
    DATA(stations) = zcerp_cl_99_app_catalog=>apps( ).
    DATA(station) = VALUE #( stations[ start = |scene={ tab }| ] OPTIONAL ).
    IF tab = `CHALLENGES`.
      caption = `Warehouse challenges`.
    ELSEIF station-title IS NOT INITIAL.
      caption = |{ station-module } / { station-title }|.
    ENDIF.
    DATA(in_tour) = xsdbool( guided = abap_true AND entry_scene = `CONFIG` ).
    DATA(origin) = SWITCH string( tab WHEN `COPILOT` THEN `CONFIG` WHEN `AUTO` THEN `TWIN`
        WHEN `COUNT` THEN `VISION` WHEN `VOICE` OR `TEAM` THEN `FLEET` WHEN `PACK3D` OR `WHATIF` THEN `TRUCK` ELSE `` ).
    DATA(box) = zcerp_cl_99_showcase=>page( root = root app = `ZCERP_CL_99_LAB` title = caption icon = `sap-icon://lab`
        back = COND #( WHEN in_tour = abap_true AND origin IS NOT INITIAL THEN ui->_event( origin )
                       WHEN entry_scene IS NOT INITIAL THEN ui->_event( `FINISH` )
                       WHEN tab <> `HOME` THEN ui->_event( `HOME` )
                       WHEN ui->check_app_prev_stack( ) = abap_true THEN ui->_event_nav_app_leave( ) ) ).
    IF tab = `CHALLENGES`.
      box->tag( n = `HTML` ns = `core` )->a( n = `content` v =
          `<div class="whMount" data-station="CHALLENGES"><a href="https://abap2ui5.github.io/ai-erp-showcase/?app_start=ZCERP_CL_99_LAB&amp;scene=CHALLENGES" target="_blank" rel="noopener">Open challenges</a></div>` ).
      zcerp_cl_99_showcase=>journey( parent = box scene = tab ui = ui ).
      ui->view_display( view->stringify( ) ).
      RETURN.
    ENDIF.
    zcerp_cl_99_showcase=>journey( parent = box scene = tab ui = ui ).
    IF tab = `HOME`.
      home( box ).
      ui->view_display( view->stringify( ) ).
      RETURN.
    ENDIF.
    IF in_tour = abap_true.
      tour_links( parent = box origin = origin ).
    ENDIF.
    box = box->ele( `VBox` )->a( n = `class` v = `erpScene` ).
    DATA(nav) = box->ele( `FlexBox`
        )->a( n = `class` v = `erpAppHeading`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `alignItems` v = `Center` ).
    nav->tag( `Title`
        )->a( n = `text` v = station-title
        )->a( n = `level` v = `H2`
        )->a( n = `wrapping` v = `true` ).
    IF guided = abap_true AND tab = `BI`.
      nav->tag( `Link` )->a( n = `text` v = `Finish tour` )->a( n = `press` v = ui->_event( `FINISH` ) ).
    ENDIF.
    nav->tag( `Link` )->a( n = `text` v = `Warehouse overview` )->a( n = `press` v = ui->_event( `HOME` ) ).
    DATA(target) = SWITCH string( tab
      WHEN `PACK3D` THEN `ZCERP_CL_SD_PACK_APP`
      WHEN `AUTO` THEN `ZCERP_CL_PP_ORD_APP`
      WHEN `WHATIF` THEN `ZCERP_CL_CO_ORDER_APP`
      WHEN `COUNT` THEN `ZCERP_CL_QM_NOTIF_APP`
      WHEN `CONFIG` THEN `ZCERP_CL_PP_ORD_APP`
      WHEN `LAYOUT` THEN `ZCERP_CL_EWM_BIN_APP`
      WHEN `FLEET` THEN `ZCERP_CL_EWM_WHM_APP`
      WHEN `TRUCK` THEN `ZCERP_CL_SD_PACK_APP`
      WHEN `GLOBE` THEN `ZCERP_CL_SD_SHP_APP`
      WHEN `AR` THEN `ZCERP_CL_EWM_STK_APP`
      WHEN `HEALTH` THEN `ZCERP_CL_PM_NOTIF_APP`
      WHEN `VISION` THEN `ZCERP_CL_QM_NOTIF_APP`
      WHEN `BI` THEN `ZCERP_CL_CO_CC_APP`
      WHEN `OFFLINE` THEN `ZCERP_CL_EWM_STK_APP`
      WHEN `TEAM` THEN `ZCERP_CL_EWM_WHM_APP`
      WHEN `COPILOT` THEN `ZCERP_CL_IM_STOCK_APP`
      WHEN `TWIN` THEN `ZCERP_CL_PP_CONF_APP`
      WHEN `NETWORK` THEN `ZCERP_CL_SD_SHP_APP`
      WHEN `INBOX` THEN `ZCERP_CL_SD_ORD_APP`
      WHEN `FACTORY` THEN `ZCERP_CL_PM_NOTIF_APP`
      WHEN `FLOW` THEN `ZCERP_CL_MM_PO_APP`
      WHEN `MINE` THEN `ZCERP_CL_CO_ORDER_APP`
      WHEN `VOICE` THEN `ZCERP_CL_EWM_STK_APP`
      WHEN `BRIDGE` THEN `ZCERP_CL_EWM_STK_APP`
      WHEN `TIME` THEN `ZCERP_CL_EWM_WHM_APP`
      WHEN `ROOM` THEN `ZCERP_CL_EWM_WHM_APP`
      WHEN `BUILDER` THEN `ZCERP_CL_QM_LOT_APP`
      ELSE `` ).
    IF guided = abap_true.
      target = SWITCH #( tab WHEN `CONFIG` THEN `ZCERP_CL_SD_ORD_APP` WHEN `BI` THEN `ZCERP_CL_CO_ORDER_APP`
                         WHEN `FLEET` THEN `ZCERP_CL_IM_STOCK_APP` WHEN `VISION` THEN `ZCERP_CL_QM_LOT_APP` ELSE target ).
    ENDIF.
    DATA(business) = VALUE #( stations[ class = target ] OPTIONAL ).
    IF business-title IS NOT INITIAL.
      nav->tag( `Link`
          )->a( n = `text` v = business-title
          )->a( n = `class` v = `sapUiTinyMarginEnd`
          )->a( n = `press` v = ui->_event( val = `BUSINESS` arg = target ) ).
    ENDIF.
    IF in_tour = abap_false AND ( tab = `TRUCK` OR tab = `VISION` OR tab = `FLEET` ).
      DATA(tool) = SWITCH string( tab WHEN `TRUCK` THEN `PACK3D` WHEN `VISION` THEN `COUNT` ELSE `VOICE` ).
      nav->tag( `Link` )->a( n = `text` v = stations[ start = |scene={ tool }| ]-title )->a( n = `press` v = ui->_event( tool ) ).
    ENDIF.
    " Keep shortcuts to companion tools outside the seven order stages.
    IF guided = abap_false.
      DATA(companion) = SWITCH string( tab
        WHEN `AR` THEN `VOICE`
        WHEN `HEALTH` THEN `FACTORY`
        WHEN `BI` THEN `MINE`
        WHEN `OFFLINE` THEN `TEAM`
        WHEN `FACTORY` THEN `HEALTH`
        WHEN `BRIDGE` THEN `OFFLINE`
        ELSE `` ).
      IF companion IS NOT INITIAL.
        DATA(follow) = VALUE #( stations[ start = |scene={ companion }| ] OPTIONAL ).
        nav->tag( `Link` )->a( n = `text` v = follow-title )->a( n = `press` v = ui->_event( companion ) ).
      ENDIF.
    ENDIF.
    DATA(tip) = SWITCH string( tab
        WHEN `CONFIG` THEN `Choose a customer and quantity, then select Release order. Resume an earlier order in the order guide.`
        WHEN `TWIN` THEN `Advance one hour to produce pumps. Select a factory station to open its app. Drag to rotate, scroll to zoom.`
        WHEN `VISION` THEN `Inspect a scratched part to try a quality hold. Inspect a clean part and choose Release lot to allow picking.`
        WHEN `FLEET` THEN `Start the fleet to pick stock. Select Block A12 to watch the robots find another route.`
        WHEN `TRUCK` THEN `Drag P1 onto the truck, then P2 onto P1. Drag P2 back to the dock to unload. Choose Stage load to save.`
        WHEN `GLOBE` THEN `Follow the last dispatch or close Hamburg to reroute future shipments via Rotterdam.`
        WHEN `BI` THEN `Group by order and measure cost. Compare each delivery with the postings on internal order 400102.`
        ELSE station-example ).
    IF tip IS NOT INITIAL.
      box->tag( `Text` )->a( n = `text` v = tip )->a( n = `class` v = `erpAppTip` ).
    ENDIF.
    IF tab = `TWIN`.
      factory_view( box ).
      DATA(links) = row( box ).
      LOOP AT stations INTO DATA(place) WHERE start = `scene=HEALTH` OR start = `scene=FLEET`
          OR start = `scene=AUTO` OR start = `scene=WHATIF` OR start = `scene=PACK3D` OR start = `scene=COUNT`
          OR start = `scene=VISION` OR start = `scene=TRUCK` OR start = `scene=LAYOUT` OR start = `scene=GLOBE`.
        IF in_tour = abap_true AND ( place-start = `scene=AUTO` OR place-start = `scene=COUNT`
            OR place-start = `scene=WHATIF` OR place-start = `scene=PACK3D` ).
          CONTINUE.
        ENDIF.
        DATA(scene_id) = substring_after( val = place-start sub = `scene=` ).
        links->tag( `Link`
            )->a( n = `text` v = place-title
            )->a( n = `class` v = |factory{ scene_id } sapUiSmallMarginEnd|
            )->a( n = `press` v = ui->_event( val = `FACTORY_OPEN` arg = scene_id ) ).
      ENDLOOP.
      links->tag( `Link`
          )->a( n = `text` v = `Warehouse monitor`
          )->a( n = `class` v = `factorySTOCK sapUiSmallMarginEnd`
          )->a( n = `press` v = ui->_event( val = `BUSINESS` arg = `ZCERP_CL_EWM_WHM_APP` ) ).
      links->tag( `Link`
          )->a( n = `text` v = `Production orders`
          )->a( n = `class` v = `factoryLINE`
          )->a( n = `press` v = ui->_event( val = `BUSINESS` arg = `ZCERP_CL_PP_ORD_APP` ) ).
      ui->view_display( view->stringify( ) ).
      RETURN.
    ENDIF.
    IF tab = `TRUCK` OR tab = `PACK3D` OR tab = `VISION` OR tab = `COUNT` OR tab = `AUTO` OR tab = `WHATIF` OR tab = `CONFIG`
        OR tab = `LAYOUT` OR tab = `FLEET` OR tab = `AR` OR tab = `HEALTH` OR tab = `GLOBE`
        OR tab = `BI` OR tab = `OFFLINE` OR tab = `TEAM` OR tab = `COPILOT`.
      CASE tab.
        WHEN `BI`.
          studio_view( box ).
        WHEN `OFFLINE`.
          scanner_view( box ).
        WHEN `TEAM`.
          team_view( box ).
        WHEN `COPILOT`.
          copilot_view( box ).
        WHEN `LAYOUT`.
          layout_view( box ).
        WHEN `FLEET`.
          fleet_view( box ).
        WHEN `AR`.
          rack_view( box ).
        WHEN `HEALTH`.
          health_view( box ).
        WHEN `GLOBE`.
          tower_view( box ).
        WHEN `TRUCK` OR `PACK3D`.
          dock_view( box ).
        WHEN `VISION` OR `COUNT`.
          quality_view( box ).
        WHEN `AUTO`.
          factory_view( box ).
        WHEN `WHATIF`.
          whatif_view( box ).
        WHEN `CONFIG`.
          config_view( box ).
      ENDCASE.
      ui->view_display( view->stringify( ) ).
      RETURN.
    ENDIF.
    box->tag( `ObjectStatus`
        )->a( n = `id` v = `statusLine`
        )->a( n = `text` v = ui->_bind( stats )
        )->a( n = `state` v = `Information`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    box->tag( `MessageStrip` )->a( n = `text` v = ui->_bind( notice ) )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    CASE tab.
      WHEN `FACTORY` OR `ROOM` OR `TWIN` OR `NETWORK` OR `TIME`.
        operations( box ).
      WHEN `FLOW` OR `MINE` OR `INBOX`.
        office( box ).
      WHEN OTHERS.
        tools( box ).
    ENDCASE.
    ui->view_display( view->stringify( ) ).
  ENDMETHOD.

  METHOD home.
    DATA(hero) = zcerp_cl_99_showcase=>banner( parent = box area = `W100` title = `Digital Warehouse`
        label = `W100 / 27 stations` icon = `sap-icon://lab`
        detail = `Configure an order, inspect production, pick stock and load a truck. Use the order guide to move between modules.` ).
    hero->tag( n = `HTML` ns = `core` )->a( n = `content` v =
        |<div class="erpStats"><span><b>{ plant-step }</b>{ COND string( WHEN plant-step = 1 THEN `Hour` ELSE `Hours` ) }</span>| &&
        |<span><b>{ plant-stock }</b>Stock</span>| &&
        |<span><b>{ plant-shipped }</b>Shipped</span><span><b>{ plant-picked }</b>Picked</span><span><b>{ plant-cost }</b>EUR</span></div>| ).
    DATA(actions) = hero->ele( `HBox` )->a( n = `class` v = `erpActions` )->a( n = `wrap` v = `Wrap` ).
    button( parent = actions key = `STEP` title = `Advance one hour` primary = abap_true ).
    button( parent = actions key = `RESET` title = `Reset warehouse` ).
    DATA(card) = panel( parent = box title = |Sales { COND string( WHEN plant-sales IS INITIAL THEN `-` ELSE plant-sales ) } / { plant-sku }| ).
    figures = VALUE #( ( col1 = `Demand` col2 = |{ plant-demand }| )
                       ( col1 = `Production` col2 = COND #( WHEN plant-broken = abap_true THEN `Stopped`
                                                            WHEN plant-configured = abap_true THEN |{ plant-pending } pending| ELSE `Ready` ) )
                       ( col1 = `Lot` col2 = COND #( WHEN plant-hold = abap_true THEN `On hold` ELSE `Released` ) )
                       ( col1 = `In truck` col2 = |{ plant-loaded }| )
                       ( col1 = `Destination` col2 = COND #( WHEN plant-detour = abap_true THEN `Rotterdam` WHEN plant-closed = abap_true THEN `Closed`
                                                             ELSE `Hamburg` ) ) ).
    metrics( card ).
    button( parent = row( card ) key = `PICK` title = `Pick 2 units` ).
    text_line( parent = card
               val = |{ COND string( WHEN plant-last_doc IS INITIAL THEN `Start with Product configurator. Follow the order guide.`
                                     ELSE plant-last_doc ) } / { lines( queue ) } pending offline / { plant-documents } business updates| ).
    IF journal IS NOT INITIAL.
      ledger = journal.
      DELETE ledger FROM 4 + 1.
      journal_table( panel( parent = box title = `Recent activity` ) ).
    ENDIF.
    DATA(group) = zcerp_cl_99_showcase=>section( parent = box title = `Plan, build and inspect` lab = abap_true ).
    tile( parent = group key = `PACK3D` title = `3D packing station`
          detail = `Pack pumps, stack cartons and stage the truck` icon = `sap-icon://product` ).
    tile( parent = group key = `AUTO` title = `Autonomous factory`
          detail = `Run an order from production to dispatch` icon = `sap-icon://factory` ).
    tile( parent = group key = `WHATIF` title = `What-if simulation`
          detail = `Compare delivery times and freight costs` icon = `sap-icon://compare` ).
    tile( parent = group key = `COUNT` title = `Parcel inspection`
          detail = `Count parcels and flag visible damage markers` icon = `sap-icon://camera` ).
    tile( parent = group key = `CONFIG` title = `Product configurator`
          detail = `Configure a pump, calculate its price and release production` icon = `sap-icon://product` ).
    tile( parent = group key = `LAYOUT` title = `Warehouse layout designer`
          detail = `Build a rack layout and turn it into a 3D warehouse` icon = `sap-icon://grid` ).
    tile( parent = group key = `HEALTH` title = `Predictive maintenance`
          detail = `Monitor vibration and forecast a pump failure` icon = `sap-icon://wrench` ).
    tile( parent = group key = `VISION` title = `Visual quality inspection`
          detail = `Compare a part with its reference and put damaged stock on hold` icon = `sap-icon://quality-issue` ).
    group = zcerp_cl_99_showcase=>section( parent = box title = `Pick, pack and ship` lab = abap_true ).
    tile( parent = group key = `AR` title = `Rack scanner`
          detail = `Locate a bin on the floor plan and read its stock` icon = `sap-icon://camera` ).
    tile( parent = group key = `FLEET` title = `Robot Fleet`
          detail = `Dispatch six robots through the aisles you designed` icon = `sap-icon://shipping-status` ).
    tile( parent = group key = `TRUCK` title = `3D truck loading`
          detail = `Fit freight, balance axle loads and dispatch a truck` icon = `sap-icon://shipping-status` ).
    tile( parent = group key = `GLOBE` title = `Global control tower`
          detail = `Trace port closures and freight routes on the world map` icon = `sap-icon://world` ).
    group = zcerp_cl_99_showcase=>section( parent = box title = `Coordinate the shift` lab = abap_true ).
    tile( parent = group key = `BI` title = `Interactive BI studio`
          detail = `Group warehouse activity and build a dashboard` icon = `sap-icon://bar-chart` ).
    tile( parent = group key = `OFFLINE` title = `Offline warehouse`
          detail = `Queue picks, reconnect and resolve competing stock changes` icon = `sap-icon://disconnected` ).
    tile( parent = group key = `TEAM` title = `Multiplayer ERP`
          detail = `Coordinate an order and claim picking work across tabs` icon = `sap-icon://group` ).
    tile( parent = group key = `COPILOT` title = `ERP copilot`
          detail = `Ask about inventory and preview a warehouse action` icon = `sap-icon://discussion` ).
    group = zcerp_cl_99_showcase=>section( parent = box title = `Explore the plant` lab = abap_true ).
    tile( parent = group key = `FACTORY` title = `360° inspection` detail = `Find a leak and schedule a repair` icon = `sap-icon://camera` ).
    tile( parent = group key = `TWIN` title = `Digital twin` detail = `Run the 3D production line` icon = `sap-icon://factory` ).
    tile( parent = group key = `NETWORK` title = `Supply chain` detail = `Close Hamburg and redirect freight` icon = `sap-icon://world` ).
    tile( parent = group key = `TIME` title = `Time machine` detail = `Rewind and try a different decision` icon = `sap-icon://history` ).
    tile( parent = group key = `ROOM` title = `Control room` detail = `Drive the warehouse by command` icon = `sap-icon://sys-monitor` ).
    tile( parent = group key = `VOICE` title = `Voice picking` detail = `Pick two units by voice` icon = `sap-icon://microphone` ).
    group = zcerp_cl_99_showcase=>section( parent = box title = `Design and analyze` lab = abap_true ).
    tile( parent = group key = `FLOW` title = `Workflow designer` detail = `Wire an approval graph and run it` icon = `sap-icon://workflow-tasks` ).
    tile( parent = group key = `MINE` title = `Process mining` detail = `Discover delays in the event log` icon = `sap-icon://bar-chart` ).
    tile( parent = group key = `INBOX` title = `Order inbox` detail = `Turn a message into a sales order` icon = `sap-icon://email` ).
    tile( parent = group key = `BUILDER` title = `App builder` detail = `Build and run an inspection form` icon = `sap-icon://create-form` ).
    tile( parent = group key = `BRIDGE` title = `Companion clients` detail = `Spreadsheet rows and pallet scans` icon = `sap-icon://bar-code` ).
    tile( parent = group key = `LABELS` title = `Shipping labels` detail = `Select a delivery and edit a parcel` icon = `sap-icon://print` ).
  ENDMETHOD.

  METHOD operations.
    DATA(bar) = row( box ).
    button( parent = bar key = `STEP` title = `Advance one hour` primary = abap_true ).
    button( parent = bar key = `BACK` title = `Rewind` ).
    button( parent = bar key = `FORWARD` title = `Replay` ).
    IF tab = `FACTORY`.
      z2ui5_cl_cci_clock=>render( view = bar format = `time` ).
      text_line( parent = box val = `Inspect pump P17 in the sample warehouse. Select its seal, then schedule a technician for two simulated hours.` ).
      z2ui5_cl_cci_panorama=>render( view = box src = ui->_bind( photo ) hot_spots = ui->_bind( spots )
          yaw = `-100` hot_spot_press = ui->_event( `LEAK` ) height = `22rem` ).
      z2ui5_cl_cci_imagemapster=>render( view = box src = ui->_bind( drawing ) width = `560px` autoresize = `true`
          areas = ui->_bind( val = areas omit_initial = abap_true ) selectedkeys = ui->_bind( part ) areapress = ui->_event( `PART` ) ).
      DATA(parts) = row( box ).
      button( parent = parts key = `LEAK` title = `Report leak` ).
      button( parent = parts key = `REPAIR` title = `Schedule repair / EUR 180` primary = abap_true ).
      text_line( parent = box val = |Downtime { plant-downtime } h / Repair remaining { plant-repair } h| ).
      RETURN.
    ENDIF.
    IF tab = `NETWORK` OR tab = `TIME`.
      button( parent = bar key = `CLOSE PORT` title = `Close Hamburg` ).
      button( parent = bar key = `REROUTE` title = `Use Rotterdam` ).
      button( parent = bar key = `OPEN PORT` title = `Reopen Hamburg` ).
      text_line( parent = box val = route_info ).
      z2ui5_cl_cci_world_map=>render( view = box markers = ui->_bind( ports ) lines = ui->_bind( lanes )
          height = `22rem` markerpress = ui->_event( val = `PORT` arg = `${$parameters>/key}` ) ).
      IF tab = `TIME`.
        text_line( parent = box val = `Rewind any plant action. A new action replaces the later frames. Orders and form drafts stay separate.` ).
        LOOP AT history INTO DATA(frame).
          text_line( parent = box val = |{ COND string( WHEN sy-tabix = cursor THEN `→` ELSE ` ` ) } { sy-tabix } / { frame-activity } / stock { frame-stock } / EUR { frame-cost }| ).
        ENDLOOP.
      ENDIF.
      RETURN.
    ENDIF.
    button( parent = bar key = `BLOCK A12` title = `Block A12` ).
    button( parent = bar key = `OPEN A12` title = `Open A12` ).
    IF tab = `TWIN`.
      button( parent = bar key = `RUN` title = COND #( WHEN running = abap_true THEN `Pause` ELSE `Run shift` ) primary = abap_true ).
      text_line( parent = box val = `Each tick advances one hour. Configured orders wait for dispatch in 3D truck loading. In automatic mode, block A12 to reduce throughput.` ).
    ENDIF.
    DATA(map) = box->ele( `VBox` )->a( n = `id` v = `mapArea` ).
    z2ui5_cl_cci_hall_3d=>render( view = map boxes = ui->_bind( boxes ) routes = ui->_bind( routes )
        floorwidth = `90` floordepth = `70` height = `24rem` ).
    IF tab = `ROOM`.
      z2ui5_cl_cci_font_awesome=>render( box ).
      bar->tag( `Button` )->a( n = `text` v = `Tour` )->a( n = `icon` v = `sap-icon://fa-solid/compass` )->a( n = `press` v = ui->_event( `TOUR` ) ).
      z2ui5_cl_cci_key_press=>render( view = box keys = `F8` press = ui->_event( `STEP` ) ).
      z2ui5_cl_cci_driverjs=>render( view = box config = ui->_bind( val = tour omit_initial = abap_true ) trigger = ui->_bind( tour_id ) ).
      DATA(console) = box->ele( `VBox` )->a( n = `id` v = `consoleArea` ).
      z2ui5_cl_cci_terminal=>render( view = console output = ui->_bind( output ) outputid = ui->_bind( serial )
          command = ui->_event( val = `COMMAND` arg = `${$parameters>/command}` ) height = `13rem` ).
      z2ui5_cl_cci_markdown=>render( view = box value = `**Operator guide** · block A12 · open A12 · step (F8) · close port · reroute · back · forward` ).
    ENDIF.
  ENDMETHOD.

  METHOD office.
    DATA(bar) = row( box ).
    CASE tab.
      WHEN `FLOW`.
        button( parent = bar key = `CHEAP` title = `Run EUR 4,999` primary = abap_true ).
        button( parent = bar key = `EXPENSIVE` title = `Run EUR 5,001` ).
        button( parent = bar key = `ADD_STEP` title = `Add quality step` ).
        button( parent = bar key = `FLOW_RESET` title = `Reset graph` ).
        button( parent = bar key = `MINE` title = `Analyze log` ).
        text_line( parent = box val = `Edit the threshold below. Drag steps or reconnect ports. Green steps show the last route. Each successful run adds a simulated purchase order.` ).
        z2ui5_cl_cci_code_editor=>render( view = box value = ui->_bind( policy ) type = `yaml` height = `5rem` ).
        z2ui5_cl_cci_animate_css=>render( view = box duration = `800ms` ).
        DATA(canvas) = box->ele( `VBox` )->a( n = `class` v = |{ z2ui5_cl_cci_animate_css=>cs_base } { z2ui5_cl_cci_animate_css=>cs_attention-pulse }| ).
        z2ui5_cl_cci_flow_editor=>render( view = canvas nodes = ui->_bind( nodes ) links = ui->_bind( links ) editable = `true` height = `28rem` ).
      WHEN `MINE`.
        button( parent = bar key = `ALL` title = `All cases` ).
        button( parent = bar key = `LATEST` title = `Latest case` ).
        button( parent = bar key = `FLOW` title = `Run another workflow` primary = abap_true ).
        DATA(summary) = mining( ).
        IF summary IS NOT INITIAL.
          DATA(peak) = summary[ 1 ]-minutes.
          text_line( parent = box val = |Bottleneck by total simulated minutes: { summary[ 1 ]-name }. Bars are relative to the longest stage.| ).
          LOOP AT summary INTO DATA(stage).
            box->tag( `ProgressIndicator`
                )->a( n = `percentValue` v = |{ CONV i( stage-minutes * 100 / peak ) }|
                )->a( n = `displayValue` v = |{ stage-name } / { stage-visits } visits / { stage-minutes } min|
                )->a( n = `state` v = COND #( WHEN stage-minutes = peak THEN `Warning` ELSE `Information` ) ).
          ENDLOOP.
        ENDIF.
        box->tag( `Title` )->a( n = `text` v = `Reconstructed paths` ).
        DATA(previous) = 0.
        DATA(path) = ``.
        LOOP AT events INTO DATA(item).
          IF selected_order > 0 AND selected_order <> item-order_id.
            CONTINUE.
          ENDIF.
          IF previous <> item-order_id.
            IF previous > 0.
              text_line( parent = box val = path ).
            ENDIF.
            previous = item-order_id.
            path = |Case { previous }|.
          ENDIF.
          path = |{ path } → { item-stage } ({ item-minutes } min)|.
        ENDLOOP.
        text_line( parent = box val = path ).
      WHEN `INBOX`.
        button( parent = bar key = `VALIDATE` title = `Validate and create order` primary = abap_true ).
        button( parent = bar key = `MINE` title = `View event log` ).
        text_line( parent = box val = `Edit the English sample, review the extracted details and enter a material such as P-100. The confirmation stays local.` ).
        box->tag( `TextArea` )->a( n = `value` v = ui->_bind( mail ) )->a( n = `width` v = `100%` )->a( n = `rows` v = `3` ).
        z2ui5_cl_cci_nlp=>render( view = box value = ui->_bind( mail ) entities = ui->_bind( entities )
            analyzed = ui->_event( `ANALYZED` ) ).
        box->tag( `Input` )->a( n = `id` v = `sku` )->a( n = `placeholder` v = `Material ID` )->a( n = `value` v = ui->_bind( sku ) ).
        box->tag( `Input` )->a( n = `id` v = `qty` )->a( n = `placeholder` v = `Quantity` )->a( n = `value` v = ui->_bind( quantity ) ).
        z2ui5_cl_cci_validator=>render( view = box rules = ui->_bind( val = rules omit_initial = abap_true )
            trigger = ui->_bind( validation ) valid = ui->_bind( valid ) errors = ui->_bind( errors ) ).
        z2ui5_cl_cci_rich_text=>render( view = box value = ui->_bind( reply ) editable = `true` height = `14rem` ).
        box->tag( `Text` )->a( n = `text` v = ui->_bind( order_summary ) ).
    ENDCASE.
  ENDMETHOD.

  METHOD tools.
    DATA(bar) = row( box ).
    CASE tab.
      WHEN `VOICE`.
        button( parent = bar key = `LISTEN` title = `Listen once` primary = abap_true ).
        text_line( parent = box val = `Say A twelve, then two, then confirm. Press Listen once for each answer or type it below. Speech recognition may use your browser provider.` ).
        z2ui5_cl_cci_speech=>render( view = box lang = `en-US` text = ui->_bind( spoken ) enabled = `true`
            trigger = ui->_bind( speech_id ) listen = ui->_bind( listen ) heard = ui->_bind( heard )
            onresult = ui->_event( `HEARD` ) onerror = ui->_event( `MIC_ERROR` ) ).
        box->tag( `Input`
            )->a( n = `value` v = ui->_bind( entry )
            )->a( n = `placeholder` v = `A12 / two / confirm`
            )->a( n = `submit` v = ui->_event( `SAY` ) ).
        button( parent = box key = `SAY` title = `Send typed response` ).
      WHEN `BRIDGE`.
        button( parent = bar key = `SAMPLE` title = `Load sample rows` primary = abap_true ).
        button( parent = bar key = `SHEET` title = `Read spreadsheet selection` ).
        button( parent = bar key = `SIM_SCAN` title = `Simulate HU-4711` ).
        text_line( parent = box val = `Reading a selection requires a spreadsheet add-in. Native scanning needs the mobile shell. On Pages use sample rows, the camera or manual input. Select pallet ID and quantity in the sheet.` ).
        z2ui5_cl_cci_excel_bridge=>render( view = box id = `officeBridge` selection = ui->_bind( cells )
            available = ui->_bind( host_ready ) maxcells = `200` onread = ui->_event( `READ` ) onerror = ui->_event( `DEVICE_ERROR` ) ).
        z2ui5_cl_cci_native_scan=>render( view = box id = `nativeScan` value = ui->_bind( scan ) text = `Native scan`
            onscan = ui->_event( `SCAN` ) onerror = ui->_event( `DEVICE_ERROR` ) ).
        z2ui5_cl_cci_barcode_scan=>render( view = box codes = ui->_bind( codes ) text = `Scan with camera`
            scanned = ui->_event( `CAMERA` ) error = ui->_event( `DEVICE_ERROR` ) ).
        box->tag( `Input` )->a( n = `value` v = ui->_bind( scan ) )->a( n = `placeholder` v = `HU-4711` )->a( n = `submit` v = ui->_event( `SCAN` ) ).
        button( parent = box key = `SCAN` title = `Look up pallet` ).
        box->ele( `List`
            )->a( n = `items` v = ui->_bind( cells )
            )->ele( `items`
                )->tag( `StandardListItem`
                    )->a( n = `title` v = `{COL1}`
                    )->a( n = `info` v = `{COL2}` ).
      WHEN `BUILDER`.
        button( parent = bar key = `BUILD` title = COND #( WHEN preview = abap_true THEN `Edit fields` ELSE `Run form` ) primary = abap_true ).
        IF preview = abap_false.
          button( parent = bar key = `REMOVE` title = `Remove last field` ).
          box->tag( `Input` )->a( n = `value` v = ui->_bind( form_title ) )->a( n = `placeholder` v = `Form title` ).
          box->tag( `Input` )->a( n = `value` v = ui->_bind( new_field ) )->a( n = `placeholder` v = `New field label` ).
          button( parent = box key = `ADD_FIELD` title = `Add field` ).
        ELSE.
          box->tag( `Title` )->a( n = `text` v = ui->_bind( form_title ) ).
        ENDIF.
        IF preview = abap_false.
          CLEAR grid.
          LOOP AT fields INTO DATA(field).
            DATA(index) = sy-tabix.
            INSERT VALUE #( id = |{ index }| x = 0 y = index - 1 w = 1 h = 1 text = field-label state = `Information` ) INTO TABLE grid.
          ENDLOOP.
          text_line( parent = box val = `Drag the blue cards to reorder the fields. Edit labels below, then run the form.` ).
          z2ui5_cl_cci_gridstack=>render( view = box items = ui->_bind( grid ) columns = `1`
              cellheight = `48` editable = `true` change = ui->_event( `REORDER` ) ).
        ENDIF.
        DATA(form) = box->ele( `VBox` )->a( n = `items` v = ui->_bind( fields ) )->ele( `items` )->ele( `VBox` ).
        IF preview = abap_true.
          form->tag( `Label` )->a( n = `text` v = `{LABEL}` ).
          form->tag( `Input` )->a( n = `value` v = `{ANSWER}` ).
          button( parent = box key = `SUBMIT` title = `Submit locally` ).
          box->tag( `Text` )->a( n = `text` v = ui->_bind( submitted ) ).
        ELSE.
          form->tag( `Input` )->a( n = `value` v = `{LABEL}` ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD vehicles.
    result = VALUE #( ( name = `Trailer` width = 34 depth = 6 payload = 22000 )
                      ( name = `Container` width = 30 depth = 5 payload = 20800 )
                      ( name = `Van` width = 10 depth = 5 payload = 1600 ) ).
  ENDMETHOD.

  " The deck is a grid of 40 cm cells: a pallet is 120 or 80 cm long and 80 cm wide.
  METHOD freight.
    DO 35 TIMES.
      DATA(index) = sy-index - 1.
      DATA(weight) = 215 + ( index * 137 ) MOD 591.
      INSERT VALUE #( key = |P{ sy-index }| width = COND #( WHEN index MOD 6 = 5 THEN 2 ELSE 3 ) depth = 2
                      height = 2 + index MOD 4 weight = weight title = |P{ sy-index }| text = |{ weight } kg| ) INTO TABLE result.
    ENDDO.
  ENDMETHOD.

  METHOD refuse.
    CASE command.
      WHEN `PICK` OR `LOAD` OR `DISPATCH`.
        DATA(open) = plant-demand - plant-picked - plant-loaded.
        DATA(holder) = owner( ).
        IF holder IS NOT INITIAL AND holder <> signed_in( ).
          result = `Another operator owns this order. Ask them to release it.`.
        ELSEIF plant-hold = abap_true.
          result = `Lot on hold. Inspect and release the part in Quality.`.
        ELSEIF command = `PICK` AND plant-configured = abap_true AND open <= 0.
          result = `Order covered. Dispatch the truck or release another order.`.
        ELSEIF command = `PICK` AND plant-stock < COND i( WHEN plant-configured = abap_true THEN nmin( val1 = 2 val2 = open ) ELSE 2 ).
          result = `Insufficient stock. Run production first.`.
        ELSEIF command = `LOAD` AND amount > plant-stock + plant-picked + plant-loaded.
          result = `Not enough available stock for this load.`.
        ELSEIF command = `LOAD` AND plant-configured = abap_true AND amount > plant-demand.
          result = `This load exceeds the remaining order. Reduce the pallet count.`.
        ELSEIF command = `DISPATCH` AND ( plant-loaded = 0 OR ( plant-closed = abap_true AND plant-detour = abap_false ) ).
          result = `Load a truck and choose an open port first.`.
        ENDIF.
      WHEN `SERVICE`.
        IF plant-repair > 0.
          result = `Maintenance already scheduled.`.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  " Events of the stations built from custom controls. They change bound data
  " only, so the view stays and a 3D scene keeps its camera.
  METHOD station.
    CASE tab.
      WHEN `TRUCK` OR `PACK3D`.
        result = dock_event( key ).
      WHEN `VISION` OR `COUNT`.
        result = quality_event( key ).
      WHEN `TWIN` OR `AUTO`.
        result = factory_event( key ).
      WHEN `WHATIF`.
        result = whatif_event( key ).
      WHEN `CONFIG`.
        result = config_event( key ).
      WHEN `LAYOUT` OR `FLEET` OR `AR` OR `HEALTH` OR `GLOBE`.
        result = floor_event( key ).
      WHEN `BI` OR `OFFLINE` OR `TEAM` OR `COPILOT`.
        result = office_event( key ).
    ENDCASE.
  ENDMETHOD.

  METHOD feedback.
    parent->tag( `MessageStrip`
        )->a( n = `text` v = ui->_bind( notice )
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible` v = |\{= $\{{ ui->_bind( val = notice path = abap_true ) }\} !== '' \}|
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
  ENDMETHOD.

  METHOD metrics.
    parent->ele( `FlexBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginBottom`
        )->a( n = `items` v = ui->_bind( figures )
        )->ele( `items`
            )->ele( `VBox`
                )->a( n = `class` v = `sapUiMediumMarginEnd sapUiTinyMarginBottom`
                )->tag( `Label`
                    )->a( n = `text` v = `{COL1}`
                )->tag( `Title`
                    )->a( n = `text` v = `{COL2}`
                    )->a( n = `level` v = `H4` ).
  ENDMETHOD.

  METHOD panel.
    result = parent->ele( `Panel`
        )->a( n = `headerText` v = title
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
  ENDMETHOD.

  METHOD dock_open.
    carrier = COND #( WHEN tab = `PACK3D` OR vehicle IS INITIAL THEN `Trailer` ELSE vehicle ).
    load = COND #( WHEN tab = `TRUCK` OR carrier = vehicle THEN cargo ).
    strategy = z2ui5_cl_cci_cargo_load=>cs_strategy-balanced.
    quota = nmin( val1 = 35 val2 = COND i( WHEN plant-configured = abap_true AND ( plant-demand > 0 OR tab = `PACK3D` )
                                           THEN plant-demand ELSE 12 ) ).
    pallets = nmax( val1 = 1 val2 = quota ).
    CLEAR: chosen, notice.
    dock_show( ).
  ENDMETHOD.

  " The dock offers the next four pallets. The totals follow the load.
  METHOD dock_show.
    DATA(sizes) = vehicles( ).
    DATA(size) = VALUE #( sizes[ name = carrier ] DEFAULT sizes[ 1 ] ).
    carrier = size-name.
    deck_width = size-width.
    deck_depth = size-depth.
    deck_limit = size-payload.
    DELETE load WHERE loaded = abap_false.
    DATA(waiting) = 0.
    LOOP AT freight( ) INTO DATA(pallet).
      IF waiting >= 4 OR ( tab = `PACK3D` AND sy-tabix > quota ).
        EXIT.
      ENDIF.
      IF line_exists( load[ key = pallet-key ] ).
        CONTINUE.
      ENDIF.
      INSERT pallet INTO TABLE load.
      waiting = waiting + 1.
    ENDLOOP.
    kept = load.
    DATA(sum) = z2ui5_cl_cci_cargo_load=>balance( items = load floorwidth = deck_width floordepth = deck_depth ).
    figures = VALUE #(
        ( col1 = `Pallets` col2 = COND #( WHEN tab = `PACK3D` THEN |{ sum-count } / { quota }| ELSE |{ sum-count }| ) )
        ( col1 = `Floor` col2 = |{ sum-fill }%| )
        ( col1 = `Payload` col2 = |{ sum-weight DECIMALS = 0 } kg| )
        ( col1 = `Limit` col2 = |{ deck_limit } kg| )
        ( col1 = `Front` col2 = |{ sum-front DECIMALS = 0 } kg| )
        ( col1 = `Rear` col2 = |{ sum-rear DECIMALS = 0 } kg| ) ).
    CLEAR manifest.
    LOOP AT load INTO DATA(item) WHERE loaded = abap_true.
      INSERT VALUE #( pallet = item-key weight = |{ item-weight DECIMALS = 0 } kg|
                      size = |{ item-width * 40 } x { item-depth * 40 } x { item-height * 40 DECIMALS = 0 } cm|
                      position = |{ item-x } / { item-y }|
                      support = COND #( WHEN item-on IS INITIAL THEN `Deck` ELSE |On { item-on }| ) ) INTO TABLE manifest.
    ENDLOOP.
  ENDMETHOD.

  METHOD dock_event.
    result = abap_true.
    DATA(before) = notice.
    CLEAR notice.
    CASE key.
      WHEN `CARGO_CHANGE` OR `CARGO_TURN`.
        " What comes back from the browser is input: the loading rules decide again.
        DATA(moved) = COND #( WHEN key = `CARGO_TURN` THEN chosen ELSE ui->get_event_arg( ) ).
        IF line_exists( load[ key = moved loaded = abap_true ] ).
          ASSIGN load[ key = moved ] TO FIELD-SYMBOL(<moved>).
          IF key = `CARGO_TURN`.
            DATA(length) = <moved>-width.
            <moved>-width = <moved>-depth.
            <moved>-depth = length.
          ENDIF.
          IF z2ui5_cl_cci_cargo_load=>refusal( items = load item = <moved> floorwidth = deck_width floordepth = deck_depth
                                               payload = CONV #( deck_limit ) ) IS NOT INITIAL.
            load = kept.
            notice = `Collision, missing support or outside the deck. Previous position retained.`.
          ENDIF.
        ELSEIF key = `CARGO_TURN`.
          notice = `Select a loaded pallet.`.
        ELSEIF line_exists( load[ on = moved loaded = abap_true ] ).
          load = kept.
          notice = `Move the top pallet first.`.
        ENDIF.
      WHEN `CARGO_REJECT`.
        notice = SWITCH #( ui->get_event_arg( 2 )
            WHEN z2ui5_cl_cci_cargo_load=>cs_reason-covered THEN `Move the top pallet first.`
            WHEN z2ui5_cl_cci_cargo_load=>cs_reason-payload THEN `Payload exceeded.`
            WHEN z2ui5_cl_cci_cargo_load=>cs_reason-support THEN `Stack up to two pallets with full support.`
            WHEN z2ui5_cl_cci_cargo_load=>cs_reason-outside THEN `Drop on the deck or return a loaded pallet to the dock.`
            ELSE `Position occupied.` ).
      WHEN `CARGO_SELECT`.
        chosen = ui->get_event_arg( ).
        notice = before.
      WHEN `CARGO_AUTO` OR `CARGO_ADD`.
        IF key = `CARGO_AUTO`.
          CLEAR load.
        ENDIF.
        DELETE load WHERE loaded = abap_false.
        DATA(wanted) = COND i( WHEN key = `CARGO_ADD` THEN lines( load ) + 1 WHEN tab = `PACK3D` THEN quota ELSE pallets ).
        LOOP AT freight( ) INTO DATA(pallet).
          IF lines( load ) >= wanted OR ( tab = `PACK3D` AND sy-tabix > quota ).
            EXIT.
          ENDIF.
          IF NOT line_exists( load[ key = pallet-key ] ).
            INSERT pallet INTO TABLE load.
          ENDIF.
        ENDLOOP.
        load = z2ui5_cl_cci_cargo_load=>plan( items = load floorwidth = deck_width floordepth = deck_depth
                                              payload = CONV #( deck_limit ) strategy = strategy ).
        DATA(left) = REDUCE i( INIT n = 0 FOR row IN load WHERE ( loaded = abap_false ) NEXT n = n + 1 ).
        notice = COND #( WHEN key = `CARGO_AUTO` THEN |{ lines( load ) - left } loaded / { left } left on the dock. Stage to reserve inventory.|
                         WHEN left > 0 THEN `No free position within payload.`
                         WHEN lines( load ) < wanted THEN `No more pallets to load.` ).
        chosen = COND #( WHEN key = `CARGO_ADD` AND left = 0 AND load IS NOT INITIAL THEN load[ lines( load ) ]-key ELSE chosen ).
      WHEN `CARGO_REMOVE`.
        IF line_exists( load[ on = chosen loaded = abap_true ] ).
          notice = `Move the top pallet first.`.
        ELSE.
          DELETE load WHERE key = chosen.
          CLEAR chosen.
        ENDIF.
      WHEN `CARGO_CLEAR` OR `CARGO_VEHICLE`.
        CLEAR: load, chosen.
        IF key = `CARGO_CLEAR`.
          notice = `Stage an empty deck to return all reserved units to picking.`.
        ENDIF.
      WHEN `CARGO_STAGE`.
        dock_post( abap_false ).
      WHEN `CARGO_SHIP`.
        dock_post( abap_true ).
      WHEN OTHERS.
        notice = before.
        result = abap_false.
        RETURN.
    ENDCASE.
    dock_show( ).
  ENDMETHOD.

  METHOD dock_post.
    DATA(staged) = load.
    DELETE staged WHERE loaded = abap_false.
    IF dispatch = abap_true AND staged IS INITIAL.
      notice = `Load at least one pallet.`.
      RETURN.
    ENDIF.
    IF dispatch = abap_true AND plant-closed = abap_true AND plant-detour = abap_false.
      notice = `Hamburg is closed. Reroute in Global control tower.`.
      RETURN.
    ENDIF.
    notice = refuse( command = `LOAD` amount = lines( staged ) ).
    IF notice IS NOT INITIAL.
      RETURN.
    ENDIF.
    record( command = `LOAD` amount = lines( staged ) ).
    cargo = staged.
    vehicle = carrier.
    IF dispatch = abap_false.
      notice = COND #( WHEN tab = `PACK3D` THEN |Staged { lines( staged ) } pallets. Open the truck to inspect and dispatch.|
                       ELSE |Staged { lines( staged ) } pallets. Available stock updated.| ).
      RETURN.
    ENDIF.
    notice = refuse( `DISPATCH` ).
    IF notice IS NOT INITIAL.
      RETURN.
    ENDIF.
    record( `DISPATCH` ).
    shipment = VALUE #( vehicle = carrier via = COND #( WHEN plant-detour = abap_true THEN `Rotterdam` ELSE `Hamburg` )
                        hour = plant-step cargo = staged ).
    CLEAR: cargo, load, chosen.
    pallets = nmin( val1 = 35 val2 = nmax( val1 = 1 val2 = plant-demand ) ).
    notice = `Truck dispatched. Track the shipment in Global control tower.`.
  ENDMETHOD.

  METHOD dock_view.
    feedback( box ).
    IF tab = `TRUCK`.
      DATA(planner) = panel( parent = box title = `Load planner` ).
      DATA(bar) = row( planner ).
      bar->tag( `Label` )->a( n = `text` v = `Vehicle` )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      DATA(pick) = bar->ele( `Select`
          )->a( n = `selectedKey` v = ui->_bind( carrier )
          )->a( n = `change` v = ui->_event( `CARGO_VEHICLE` )
          )->a( n = `class` v = `sapUiSmallMarginEnd` ).
      LOOP AT vehicles( ) INTO DATA(option).
        pick->tag( n = `Item` ns = `core` )->a( n = `key` v = option-name )->a( n = `text` v = option-name ).
      ENDLOOP.
      bar->tag( `Label` )->a( n = `text` v = `Strategy` )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      pick = bar->ele( `Select`
          )->a( n = `selectedKey` v = ui->_bind( strategy )
          )->a( n = `class` v = `sapUiSmallMarginEnd` ).
      pick->tag( n = `Item` ns = `core` )->a( n = `key` v = z2ui5_cl_cci_cargo_load=>cs_strategy-balanced )->a( n = `text` v = `Balanced` ).
      pick->tag( n = `Item` ns = `core` )->a( n = `key` v = z2ui5_cl_cci_cargo_load=>cs_strategy-front )->a( n = `text` v = `Front to back` ).
      bar->tag( `Label` )->a( n = `text` v = `Pallets` )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      bar->tag( `StepInput`
          )->a( n = `value` v = ui->_bind( pallets )
          )->a( n = `min` v = `1`
          )->a( n = `max` v = `35`
          )->a( n = `width` v = `8rem`
          )->a( n = `class` v = `sapUiSmallMarginEnd` ).
      button( parent = bar key = `CARGO_AUTO` title = `Auto-load` primary = abap_true ).
      button( parent = bar key = `CARGO_ADD` title = `Add pallet` ).
      bar = row( planner ).
      button( parent = bar key = `CARGO_STAGE` title = `Stage load` ).
      button( parent = bar key = `CARGO_SHIP` title = `Dispatch` primary = abap_true ).
    ENDIF.
    DATA(bay) = panel( parent = box title = COND #( WHEN tab = `PACK3D` THEN |Packing bench / { plant-delivery }| ELSE `Loading bay / W100` ) ).
    metrics( bay ).
    z2ui5_cl_cci_cargo_load=>render( view = bay items = ui->_bind( load )
        floorwidth = ui->_bind( deck_width ) floordepth = ui->_bind( deck_depth ) payload = ui->_bind( deck_limit )
        vehicle = COND #( WHEN tab = `PACK3D` THEN `false` ELSE `true` ) selectedkey = ui->_bind( chosen )
        title = COND #( WHEN tab = `PACK3D` THEN `Packing bench with pallets` ELSE `Truck with pallets` ) height = `460px`
        change = ui->_event( val = `CARGO_CHANGE` t_arg = VALUE #( ( `${$parameters>/key}` ) ( `${$parameters>/action}` ) ) )
        reject = ui->_event( val = `CARGO_REJECT` t_arg = VALUE #( ( `${$parameters>/key}` ) ( `${$parameters>/reason}` ) ) )
        select = ui->_event( val = `CARGO_SELECT` arg = `${$parameters>/key}` ) ).
    text_line( parent = bay val = `Drag a pallet from the dock onto the deck, onto another pallet to stack two, or back to the dock. `
        && `Arrow keys move the selected pallet, T turns it. Illustrative sample weights, not suitable for actual vehicle loading.` ).
    bar = row( bay ).
    IF tab = `TRUCK`.
      button( parent = bar key = `CARGO_TURN` title = `Rotate pallet` ).
      button( parent = bar key = `CARGO_REMOVE` title = `Remove` ).
      button( parent = bar key = `CARGO_CLEAR` title = `Clear deck` ).
    ELSE.
      button( parent = bar key = `CARGO_ADD` title = `Pack one` ).
      button( parent = bar key = `CARGO_TURN` title = `Rotate 90 degrees` ).
      button( parent = bar key = `CARGO_REMOVE` title = `Unpack` ).
      button( parent = bar key = `CARGO_AUTO` title = `Auto pack` ).
      button( parent = bar key = `CARGO_STAGE` title = `Stage on truck` primary = abap_true ).
      bar->tag( `Link` )->a( n = `text` v = `Open truck` )->a( n = `press` v = ui->_event( `TRUCK` ) ).
    ENDIF.
    table( parent = panel( parent = box title = `Cargo manifest` ) rows = ui->_bind( manifest )
           headers = VALUE #( ( `Pallet` ) ( `Weight` ) ( `Size` ) ( `Position` ) ( `Support` ) )
           fields = VALUE #( ( `PALLET` ) ( `WEIGHT` ) ( `SIZE` ) ( `POSITION` ) ( `SUPPORT` ) ) ).
  ENDMETHOD.

  METHOD next_action.
    result = COND #(
        WHEN plant-configured = abap_false THEN `CONFIGURE`
        WHEN plant-demand = 0 THEN `DONE`
        WHEN plant-hold = abap_true THEN `HOLD`
        WHEN plant-pending > 0 AND plant-broken = abap_true AND plant-repair = 0 THEN `SERVICE`
        WHEN plant-pending > 0 THEN `STEP`
        WHEN plant-inspected = abap_false THEN `RELEASE`
        WHEN plant-blocked = abap_true THEN `OPEN A12`
        WHEN plant-loaded > 0 AND plant-closed = abap_true AND plant-detour = abap_false THEN `REROUTE`
        WHEN plant-loaded > 0 THEN `DISPATCH`
        WHEN plant-picked >= nmin( val1 = 35 val2 = plant-demand ) THEN `LOAD`
        ELSE `PICK` ).
  ENDMETHOD.

  METHOD forecast.
    DATA(per_hour) = COND i( WHEN plant-motor = 11 THEN 3 ELSE 6 ).
    DATA(hours) = ( plant-pending + per_hour - 1 ) DIV per_hour.
    DATA(service) = COND i( WHEN plant-pending > 0 AND plant-broken = abap_true
                            THEN COND #( WHEN plant-repair > 0 THEN plant-repair ELSE 2 ) ).
    result-port = COND #( WHEN detour = abap_true THEN `Rotterdam` ELSE `Hamburg` ).
    result-trips = ( plant-demand + 34 ) DIV 35.
    result-rate = COND #( WHEN detour = abap_true THEN 13 ELSE 8 ).
    result-cost = plant-demand * result-rate + COND i( WHEN service > 0 AND plant-repair = 0 THEN 180 )
                + hours * COND i( WHEN plant-blocked = abap_true THEN 12 ).
    IF plant-demand > 0.
      result-eta = hours + service + result-trips + COND i( WHEN detour = abap_true THEN 8 ELSE 4 + delay ).
    ENDIF.
  ENDMETHOD.

  METHOD quote.
    result-valid = xsdbool( quantity BETWEEN 1 AND 999 AND ( steel = abap_true OR motor < 11 ) ).
    result-rows = VALUE #( ( part = |Drive { motor } kW| quantity = quantity price = 120 * motor )
                           ( part = COND #( WHEN steel = abap_true THEN `Steel casing` ELSE `Cast casing` ) quantity = quantity
                             price = COND #( WHEN steel = abap_true THEN 480 ELSE 230 ) )
                           ( part = `Seal set` quantity = 2 * quantity price = 24 )
                           ( part = `Mounting kit` quantity = quantity price = 68 ) ).
    result-total = REDUCE i( INIT sum = 0 FOR row IN result-rows NEXT sum = sum + row-quantity * row-price ).
    DATA(per_day) = COND i( WHEN motor = 11 THEN 3 ELSE 6 ).
    result-lead_days = ( quantity + per_day - 1 ) DIV per_day + COND i( WHEN steel = abap_true THEN 2 ELSE 1 ).
  ENDMETHOD.

  METHOD labelled.
    result = parent->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiTinyMarginBottom` ).
    result->tag( `Label`
        )->a( n = `text` t = label ).
  ENDMETHOD.

  METHOD table.
    DATA(list) = parent->ele( `Table`
        )->a( n = `items` v = rows ).
    DATA(columns) = list->ele( `columns` ).
    DATA(cells) = list->ele( `items` )->ele( `ColumnListItem` )->ele( `cells` ).
    LOOP AT headers INTO DATA(header).
      " the builder calls below move sy-tabix
      DATA(field) = fields[ sy-tabix ].
      columns->ele( `Column` )->tag( `Text` )->a( n = `text` t = header ).
      cells->tag( `Text` )->a( n = `text` v = |\{{ field }\}| ).
    ENDLOOP.
  ENDMETHOD.

  " The plant as Scene3D reads it: every machine a group of boxes and
  " cylinders, a label above it, and paths for what moves.
  METHOD factory_show.
    DATA(line) = COND string( WHEN plant-broken = abap_true AND plant-repair = 0 THEN `Error`
                              WHEN plant-broken = abap_true THEN `Warning`
                              WHEN plant-pending > 0 THEN `Success` ELSE `` ).
    DATA(gate) = COND string( WHEN plant-hold = abap_true THEN `Error` WHEN plant-inspected = abap_true THEN `Success` ELSE `Information` ).
    DATA(paint) = COND string( WHEN product-color IS INITIAL THEN `#0070f2` ELSE product-color ).
    parts = VALUE #(
        ( key = `BELT` group = `LINE` x = 4 y = 4 elevation = '0.8' width = 18 depth = '1.4' height = '0.2' color = `#32363a`
          title = `Assembly line` text = |{ plant-pending } to produce / { plant-stock } available| )
        ( key = `BELT-1` group = `LINE` x = '4.2' y = '4.2' width = '0.3' depth = 1 height = '0.8' color = `#6a6d70` )
        ( key = `BELT-2` group = `LINE` x = '12.8' y = '4.2' width = '0.3' depth = 1 height = '0.8' color = `#6a6d70` )
        ( key = `BELT-3` group = `LINE` x = '21.5' y = '4.2' width = '0.3' depth = 1 height = '0.8' color = `#6a6d70` )
        ( key = `CAST` group = `LINE` x = 6 y = 3 width = 3 depth = '3.4' height = 3 opacity = '0.5' color = `#5b738b` title = `Casting` )
        ( key = `ASSEMBLY` group = `LINE` x = 11 y = 3 width = 3 depth = '3.4' height = '3.4' opacity = '0.5' state = line color = `#5b738b`
          title = `Assembly` text = COND #( WHEN plant-broken = abap_true THEN `Seal leak` ELSE `Running` ) )
        ( key = `TEST` group = `LINE` x = 16 y = 3 width = 3 depth = '3.4' height = 3 opacity = '0.5' color = `#5b738b` title = `Test bench` )
        ( key = `BOOTH` group = `VISION` x = 24 y = 3 width = 4 depth = 4 height = '3.2' opacity = '0.4' state = gate
          title = `Quality gate` text = COND #( WHEN plant-hold = abap_true THEN `Lot on hold` WHEN plant-inspected = abap_true THEN `Lot released` ELSE `Inspection open` ) )
        ( key = `BOOTH-T` group = `VISION` x = 25 y = '4.2' width = 2 depth = '1.6' height = 1 color = `#89919a` )
        ( key = `SHOP` group = `HEALTH` x = 31 y = 3 width = 6 depth = 4 height = '2.6'
          state = COND #( WHEN line = `Error` OR line = `Warning` THEN line ) color = `#6a6d70`
          title = `Maintenance` text = COND #( WHEN plant-repair > 0 THEN |Repair / { plant-repair } h left|
                                               WHEN plant-broken = abap_true THEN `Service needed` ELSE `No open order` ) )
        ( key = `SHOP-T` group = `HEALTH` shape = `cylinder` x = '32.5' y = '7.6' width = '1.2' depth = '1.2' height = '1.6' color = `#e9730c` )
        ( key = `BED` group = `TRUCK` x = 27 y = 16 elevation = 1 width = 10 depth = 3 height = '0.3' color = `#6a6d70`
          title = `Truck` text = |{ plant-loaded } loaded / { plant-shipped } shipped| )
        ( key = `CAB` group = `TRUCK` x = '37.2' y = '16.2' width = '2.2' depth = '2.6' height = '2.8' color = `#0a6ed1` )
        ( key = `WHEEL-1` group = `TRUCK` shape = `cylinder` axis = `y` x = 28 y = '15.9' width = 1 depth = '0.4' height = 1 color = `#1d232a` )
        ( key = `WHEEL-2` group = `TRUCK` shape = `cylinder` axis = `y` x = 28 y = '18.7' width = 1 depth = '0.4' height = 1 color = `#1d232a` )
        ( key = `WHEEL-3` group = `TRUCK` shape = `cylinder` axis = `y` x = 35 y = '15.9' width = 1 depth = '0.4' height = 1 color = `#1d232a` )
        ( key = `WHEEL-4` group = `TRUCK` shape = `cylinder` axis = `y` x = 35 y = '18.7' width = 1 depth = '0.4' height = 1 color = `#1d232a` ) ).
    DATA(pitch) = CONV ty_number( '1.4' ).
    DO 3 TIMES.
      DATA(rack) = sy-index - 1.
      INSERT VALUE #( key = |RACK-{ sy-index }| group = `STOCK` x = 4 y = 14 + rack * 3 width = 14 depth = '1.2' height = '0.2' color = `#354a5f`
                      title = `High rack` text = |{ plant-stock } pumps in stock| ) INTO TABLE parts.
      INSERT VALUE #( key = |POST-{ sy-index }| group = `STOCK` x = '17.8' y = 14 + rack * 3 width = '0.2' depth = '1.2' height = 3 color = `#354a5f` ) INTO TABLE parts.
      INSERT VALUE #( key = |ROBOT-{ sy-index }| x = 4 + rack * 8 y = 10 width = '1.4' depth = 1 height = '0.6' color = `#0a6ed1`
                      state = COND #( WHEN plant-blocked = abap_true THEN `Warning` )
                      title = |Robot { sy-index }| text = COND #( WHEN plant-blocked = abap_true THEN `Waiting at A12` ELSE `On tour` ) ) INTO TABLE parts.
      INSERT VALUE #( key = |PUMP-{ sy-index }| shape = `cylinder` x = '4.4' + rack * 6 y = '4.3' elevation = 1 width = '0.8' depth = '0.8' height = '0.8'
                      color = paint title = `Pump P-100` text = `On the line` ) INTO TABLE parts.
    ENDDO.
    DO nmin( val1 = 30 val2 = plant-stock DIV 6 ) TIMES.
      DATA(slot) = sy-index - 1.
      INSERT VALUE #( key = |BOX-{ sy-index }| group = `STOCK` x = '4.2' + ( slot DIV 3 ) * pitch y = '14.1' + ( slot MOD 3 ) * 3
                      elevation = '0.2' width = 1 depth = 1 height = 1 color = `#c98b4f` ) INTO TABLE parts.
    ENDDO.
    DO nmin( val1 = 12 val2 = ( plant-loaded + 2 ) DIV 3 ) TIMES.
      slot = sy-index - 1.
      INSERT VALUE #( key = |LOAD-{ sy-index }| group = `TRUCK` x = '27.3' + ( slot DIV 2 ) * pitch y = '16.3' + ( slot MOD 2 ) * pitch
                      elevation = '1.3' width = '1.1' depth = '1.1' height = '1.1' color = `#c98b4f` ) INTO TABLE parts.
    ENDDO.
    IF plant-blocked = abap_true.
      INSERT VALUE #( key = `BARRIER` group = `FLEET` x = 14 y = 9 width = '0.4' depth = 4 height = '1.2' state = `Error`
                      title = `Aisle A12` text = `Blocked` ) INTO TABLE parts.
    ENDIF.
    pins = VALUE #( ( key = `LINE` x = '12.5' y = '4.7' elevation = '4.4' title = `Assembly` state = line )
                    ( key = `VISION` x = 26 y = 5 elevation = '4.2' title = `Quality` state = gate )
                    ( key = `STOCK` x = 11 y = 17 elevation = '3.6' title = `Storage` )
                    ( key = `HEALTH` x = 34 y = 5 elevation = '3.6' title = `Maintenance` state = COND #( WHEN line = `Error` OR line = `Warning` THEN line ) )
                    ( key = `FLEET` x = 22 y = 11 elevation = '2.2' title = `Robot fleet` state = COND #( WHEN plant-blocked = abap_true THEN `Error` ) )
                    ( key = `TRUCK` x = 32 y = '17.5' elevation = '4.2' title = `Dispatch` ) ).
    CLEAR tracks.
    IF plant-pending > 0 AND plant-broken = abap_false.
      DATA(belt) = VALUE z2ui5_cl_cci_scene_3d=>ty_t_point( ( x = '4.8' y = '4.7' elevation = 1 ) ( x = '21.4' y = '4.7' elevation = 1 ) ).
      tracks = VALUE #( duration = 12 loop = abap_true points = belt ( key = `PUMP-1` ) ( key = `PUMP-2` delay = 4 ) ( key = `PUMP-3` delay = 8 ) ).
    ENDIF.
    IF plant-blocked = abap_false.
      DATA(tour) = VALUE z2ui5_cl_cci_scene_3d=>ty_t_point( ( x = 4 y = '10.5' ) ( x = 26 y = '10.5' ) ( x = 26 y = '12.5' ) ( x = 4 y = '12.5' ) ( x = 4 y = '10.5' ) ).
      INSERT LINES OF VALUE z2ui5_cl_cci_scene_3d=>ty_t_path( duration = 18 loop = abap_true turn = abap_true points = tour
          ( key = `ROBOT-1` ) ( key = `ROBOT-2` delay = 6 ) ( key = `ROBOT-3` delay = 12 ) ) INTO TABLE tracks.
    ENDIF.
    DATA(next) = next_action( ).
    DATA(stop) = SWITCH string( next WHEN `DONE` THEN `Order shipped. Review tracking and costs.`
                                     WHEN `HOLD` THEN `Lot on hold. Inspect it in Quality.`
                                     WHEN `SERVICE` THEN `Machine stopped. Schedule service.`
                                     WHEN `REROUTE` THEN `Hamburg closed. Choose a detour.`
                                     WHEN `OPEN A12` THEN `A12 blocked. Clear the aisle.` ).
    IF tab = `AUTO`.
      figures = VALUE #( ( col1 = `Sales` col2 = COND #( WHEN plant-sales IS INITIAL THEN `-` ELSE plant-sales ) )
                         ( col1 = `Production left` col2 = |{ plant-pending }| ) ( col1 = `Picked` col2 = |{ plant-picked }| )
                         ( col1 = `Loaded` col2 = |{ plant-loaded }| ) ( col1 = `To ship` col2 = |{ plant-demand }| )
                         ( col1 = `Order cost` col2 = |EUR { plant-order_cost }| ) ).
      run_label = COND #( WHEN running = abap_true THEN `Pause line` WHEN plant-configured = abap_true THEN `Start line` ELSE `Create 12-unit order` ).
      aisle_label = COND #( WHEN plant-blocked = abap_true THEN `Clear A12` ELSE `Reroute` ).
      phase = COND #( WHEN stop IS NOT INITIAL THEN stop
                      ELSE |{ COND string( WHEN running = abap_true THEN `Running` ELSE `Paused` ) } / Next cycle: { next }| &&
                           COND string( WHEN plant-repair > 0 THEN | / { plant-repair } h repair left| ) ).
    ELSE.
      figures = VALUE #( ( col1 = `Hour` col2 = |{ plant-step }| ) ( col1 = `Available` col2 = |{ plant-stock }| )
                         ( col1 = `To produce` col2 = |{ plant-pending }| ) ( col1 = `Picked` col2 = |{ plant-picked }| )
                         ( col1 = `Loaded` col2 = |{ plant-loaded }| ) ( col1 = `Shipped` col2 = |{ plant-shipped }| ) ).
      run_label = COND #( WHEN running = abap_true THEN `Pause` ELSE `Run shift` ).
      aisle_label = COND #( WHEN plant-blocked = abap_true THEN `Open A12` ELSE `Block A12` ).
      phase = COND #( WHEN plant-repair > 0 THEN |Line under repair / { plant-repair } h left|
                      WHEN plant-broken = abap_true THEN `Line stopped / service needed`
                      WHEN plant-hold = abap_true THEN `Quality hold / picking and loading wait for the lot`
                      WHEN plant-blocked = abap_true THEN `Aisle A12 blocked / the robots wait`
                      ELSE `Line running` ).
    ENDIF.
    CLEAR trace.
    DATA(frame) = lines( history ).
    WHILE frame > 0 AND lines( trace ) < 5.
      INSERT VALUE #( col1 = history[ frame ]-activity col2 = |{ history[ frame ]-step }| ) INTO TABLE trace.
      frame = frame - 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD cycle.
    DATA(command) = next_action( ).
    DATA(amount) = 0.
    DATA planned TYPE z2ui5_cl_cci_cargo_load=>ty_t_item.
    IF command = `LOAD`.
      planned = trailer_plan( ).
      amount = lines( planned ).
    ENDIF.
    IF command = `STEP` OR command = `RELEASE` OR command = `PICK` OR command = `LOAD` OR command = `DISPATCH`.
      notice = refuse( command = command amount = amount ).
      IF notice IS INITIAL.
        record( command = command amount = amount ).
        IF command = `LOAD`.
          cargo = planned.
          vehicle = `Trailer`.
        ELSEIF command = `DISPATCH`.
          shipment = VALUE #( vehicle = vehicle via = COND #( WHEN plant-detour = abap_true THEN `Rotterdam` ELSE `Hamburg` )
                              hour = plant-step cargo = cargo ).
          CLEAR cargo.
        ENDIF.
        RETURN.
      ENDIF.
    ENDIF.
    " The line waits for a decision: it stops until somebody takes it.
    IF running = abap_true.
      ui->timer_stop( ).
      CLEAR running.
    ENDIF.
  ENDMETHOD.

  METHOD factory_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `STEP` OR `BACK` OR `FORWARD` OR `LEAK`.
        record( key ).
      WHEN `AISLE`.
        record( COND #( WHEN plant-blocked = abap_true THEN `OPEN A12` WHEN tab = `AUTO` THEN `REROUTE` ELSE `BLOCK A12` ) ).
      WHEN `SERVICE`.
        IF plant-broken = abap_false.
          notice = `The line is healthy.`.
        ELSE.
          notice = refuse( `SERVICE` ).
          IF notice IS INITIAL.
            record( `SERVICE` ).
          ENDIF.
        ENDIF.
      WHEN `RUN`.
        IF tab = `AUTO` AND plant-configured = abap_false.
          record( command = `CONFIGURE` amount = 12 reference = `AUTO-12` motor = COND #( WHEN product-motor > 0 THEN product-motor ELSE 5 )
                  steel = product-steel ).
          CLEAR: cargo, shipment.
        ELSE.
          running = xsdbool( running = abap_false ).
          IF running = abap_true.
            ui->timer_set( event = `TICK` delay_ms = 1500 no_busy = abap_true ).
          ELSE.
            ui->timer_stop( ).
          ENDIF.
        ENDIF.
      WHEN `TICK` OR `CYCLE`.
        IF tab = `AUTO`.
          IF running = abap_true OR key = `CYCLE`.
            cycle( ).
          ENDIF.
        ELSEIF running = abap_true.
          record( `STEP` ).
        ENDIF.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    factory_show( ).
  ENDMETHOD.

  METHOD factory_view.
    feedback( box ).
    DATA(hall) = panel( parent = box title = COND #( WHEN tab = `AUTO` THEN `W100 / Autonomous line` ELSE `W100 / Factory floor` ) ).
    metrics( hall ).
    DATA(bar) = row( hall ).
    IF tab = `AUTO`.
      bar->tag( `Button` )->a( n = `text` v = ui->_bind( run_label ) )->a( n = `type` v = `Emphasized` )->a( n = `press` v = ui->_event( `RUN` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      button( parent = bar key = `CYCLE` title = `One cycle` ).
      button( parent = bar key = `LEAK` title = `Trigger leak` ).
      button( parent = bar key = `SERVICE` title = `Schedule service / EUR 180` ).
      bar->tag( `Button` )->a( n = `text` v = ui->_bind( aisle_label ) )->a( n = `press` v = ui->_event( `AISLE` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      bar->tag( `Link` )->a( n = `text` v = `Inspect lot` )->a( n = `press` v = ui->_event( `VISION` ) ).
    ELSE.
      button( parent = bar key = `STEP` title = `Advance one hour` primary = abap_true ).
      bar->tag( `Button` )->a( n = `text` v = ui->_bind( run_label ) )->a( n = `press` v = ui->_event( `RUN` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      bar->tag( `Button` )->a( n = `text` v = ui->_bind( aisle_label ) )->a( n = `press` v = ui->_event( `AISLE` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
      button( parent = bar key = `BACK` title = `Rewind` ).
      button( parent = bar key = `FORWARD` title = `Redo` ).
    ENDIF.
    hall->tag( `ObjectStatus` )->a( n = `text` v = ui->_bind( phase ) )->a( n = `state` v = `Information` )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    z2ui5_cl_cci_scene_3d=>render( view = hall parts = ui->_bind( parts ) labels = ui->_bind( pins ) paths = ui->_bind( tracks )
        floorwidth = `40` floordepth = `22` shadows = `true` azimuth = `-15` tilt = `30` title = `Factory floor in 3D` height = `520px`
        partpress = ui->_event( val = `SCENE_OPEN` arg = `${$parameters>/key}` )
        labelpress = ui->_event( val = `SCENE_OPEN` arg = `${$parameters>/key}` ) ).
    IF tab = `AUTO`.
      text_line( parent = hall val = `One posting per cycle. The line accepts clean lots and dispatches staged goods by itself. Leave this station to stop.` ).
      table( parent = panel( parent = box title = `Recent activity` ) rows = ui->_bind( trace )
             headers = VALUE #( ( `Activity` ) ( `Hour` ) ) fields = VALUE #( ( `COL1` ) ( `COL2` ) ) ).
    ENDIF.
  ENDMETHOD.

  METHOD whatif_show.
    DATA(direct) = forecast( detour = abap_false delay = delay ).
    DATA(around) = forecast( detour = abap_true delay = delay ).
    figures = VALUE #( ( col1 = `Open units` col2 = |{ plant-demand }| ) ( col1 = `Hamburg delay` col2 = |{ delay } h| )
        ( col1 = `Current route` col2 = COND #( WHEN plant-detour = abap_true THEN `Rotterdam` WHEN plant-closed = abap_true THEN `Closed` ELSE `Hamburg` ) )
        ( col1 = `Quality` col2 = COND #( WHEN plant-hold = abap_true THEN `On hold` WHEN plant-inspected = abap_true THEN `Released` ELSE `Pending` ) ) ).
    scenarios = VALUE #( ( route = direct-port loads = |{ direct-trips }| arrival = |+{ direct-eta } h| cost = |EUR { direct-cost }| )
                         ( route = around-port loads = |{ around-trips }| arrival = |+{ around-eta } h| cost = |EUR { around-cost }| ) ).
    advice = COND #( WHEN plant-demand = 0 THEN `All goods shipped.`
                     WHEN direct-eta > around-eta THEN |Rotterdam saves { direct-eta - around-eta } h for EUR { around-cost - direct-cost } more.|
                     ELSE |Hamburg saves EUR { around-cost - direct-cost } with no extra travel time.| ).
  ENDMETHOD.

  METHOD whatif_event.
    result = abap_true.
    CASE key.
      WHEN `WHATIF_DELAY`.
        delay = nmax( val1 = 0 val2 = nmin( val1 = 48 val2 = delay ) ).
      WHEN `OPEN PORT` OR `REROUTE`.
        record( key ).
        notice = COND #( WHEN key = `REROUTE` THEN `Future loads go via Rotterdam.` ELSE `Hamburg is open again.` ).
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    whatif_show( ).
  ENDMETHOD.

  METHOD whatif_view.
    feedback( box ).
    DATA(desk) = panel( parent = box title = |Delivery scenarios / { plant-delivery }| ).
    metrics( desk ).
    labelled( parent = desk label = `Extra delay at Hamburg (hours)`
        )->tag( `Slider`
            )->a( n = `value` v = ui->_bind( delay )
            )->a( n = `min` v = `0`
            )->a( n = `max` v = `48`
            )->a( n = `width` v = `20rem`
            )->a( n = `enableTickmarks` v = `false`
            )->a( n = `change` v = ui->_event( `WHATIF_DELAY` ) ).
    table( parent = desk rows = ui->_bind( scenarios ) headers = VALUE #( ( `Route` ) ( `Loads` ) ( `Projected arrival` ) ( `Additional cost` ) )
           fields = VALUE #( ( `ROUTE` ) ( `LOADS` ) ( `ARRIVAL` ) ( `COST` ) ) ).
    desk->tag( `Title` )->a( n = `text` v = ui->_bind( advice ) )->a( n = `level` v = `H4` )->a( n = `class` v = `sapUiSmallMarginTopBottom` ).
    text_line( parent = desk val = `Includes remaining production, repairs, one hour per trailer and 4 or 8 hours in transit. Freight costs EUR 8 or EUR 13 per unit. ` &&
        `Quality holds and picking delays have no fixed duration. Applying a route changes the shared port status.` ).
    DATA(bar) = row( desk ).
    button( parent = bar key = `OPEN PORT` title = `Reopen Hamburg` ).
    button( parent = bar key = `REROUTE` title = `Reroute via Rotterdam` ).
    bar->tag( `Link` )->a( n = `text` v = `Load truck` )->a( n = `press` v = ui->_event( `TRUCK` ) ).
  ENDMETHOD.

  METHOD config_open.
    motor_kw = |{ COND i( WHEN product-motor > 0 THEN product-motor ELSE 5 ) }|.
    finish = COND #( WHEN product-color IS INITIAL THEN `#0070f2` ELSE product-color ).
    housing = COND #( WHEN product-steel = abap_true THEN `STEEL` ELSE `CAST` ).
    buyer = `0000300010`.
    units = 12.
    CLEAR: reference, ship_days, exploded, notice.
    config_show( ).
  ENDMETHOD.

  " The pump along the plan's x: motor, coupling, seal and casing, moved apart for the exploded view.
  METHOD config_show.
    DATA(offer) = quote( motor = CONV #( motor_kw ) steel = xsdbool( housing = `STEEL` ) quantity = units ).
    figures = VALUE #( ( col1 = `Quote` col2 = COND #( WHEN offer-valid = abap_true THEN |EUR { offer-total }| ELSE `-` ) )
                       ( col1 = `Lead time` col2 = COND #( WHEN offer-valid = abap_true THEN |{ offer-lead_days } days| ELSE `-` ) ) ).
    bill = offer-rows.
    phase = COND #( WHEN offer-valid = abap_false THEN `Use 1 to 999 pumps. The 11 kW drive needs a stainless housing.`
                    WHEN plant-configured = abap_true
                    THEN |Sales { plant-sales } / Production { plant-production } / QM { plant-lot } / Delivery { plant-delivery }|
                    ELSE `No order released yet.` ).
    run_label = COND #( WHEN exploded = abap_true THEN `Assemble` ELSE `Exploded view` ).
    DATA(gap) = COND ty_number( WHEN exploded = abap_true THEN '1.2' ELSE 0 ).
    DATA(body) = COND string( WHEN housing = `STEEL` THEN `#b8c4ce` ELSE `#3d4b57` ).
    DATA(drive) = CONV ty_number( motor_kw ) / 10.
    parts = VALUE #(
        ( key = `BASE` group = `BASE` x = 2 y = 2 width = 8 depth = 2 height = '0.3' color = `#6a6d70` title = `Base` text = `Mounting kit` )
        ( key = `MOTOR` group = `MOTOR` shape = `cylinder` axis = `x` x = '2.4' - gap - drive y = '2.3' elevation = '0.5' + gap / 2
          width = '2.2' + drive depth = '1.4' height = '1.4' color = finish title = `Motor` text = |{ motor_kw } kW drive| )
        ( key = `COUPLING` group = `COUPLING` shape = `cylinder` axis = `x` x = 5 y = '2.7' elevation = '0.9' + gap width = '0.7' depth = '0.6' height = '0.6'
          color = `#89919a` title = `Coupling` text = `Part of the mounting kit` )
        ( key = `SEAL` group = `SEAL` shape = `cylinder` axis = `x` x = '5.7' + gap / 2 y = '2.5' elevation = '0.7' + gap * 2 width = '0.3' depth = 1 height = 1
          color = `#e9730c` title = `Seal` text = `Seal set, two per pump` )
        ( key = `CASING` group = `CASING` shape = `cylinder` axis = `x` x = 6 + gap y = '2.1' elevation = '0.3' + gap / 2 width = '1.6' depth = '1.8' height = '1.8'
          color = body title = `Casing` text = COND #( WHEN housing = `STEEL` THEN `Stainless steel` ELSE `Cast iron` ) )
        ( key = `OUTLET` group = `CASING` shape = `cylinder` x = '6.5' + gap y = '2.7' elevation = '1.9' + gap / 2 width = '0.6' depth = '0.6' height = 1 color = body ) ).
  ENDMETHOD.

  METHOD config_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `CONFIG_CHANGE`.
        units = nmax( val1 = 0 val2 = nmin( val1 = 999 val2 = units ) ).
      WHEN `CONFIG_EXPLODE`.
        exploded = xsdbool( exploded = abap_false ).
      WHEN `CONFIG_PART`.
        DATA(part_info) = VALUE #( parts[ group = ui->get_event_arg( ) ] OPTIONAL ).
        notice = |{ part_info-title }: { part_info-text }|.
      WHEN `CONFIG_RELEASE`.
        DATA(steel) = xsdbool( housing = `STEEL` ).
        IF quote( motor = CONV #( motor_kw ) steel = steel quantity = units )-valid = abap_false.
          notice = `Correct the configuration first.`.
        ELSEIF ship_days < 0 OR ship_days > 365.
          notice = `Enter 0 to 365 days until shipment.`.
        ELSE.
          product = VALUE #( motor = CONV #( motor_kw ) color = finish steel = steel ).
          record( command = `CONFIGURE` amount = units motor = product-motor steel = steel sold_to = buyer reference = reference lead_days = ship_days ).
          CLEAR: cargo, shipment, reference.
          vehicle = `Trailer`.
          notice = |Sales order { plant-sales } released. Use the order guide to open Production.|.
        ENDIF.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    config_show( ).
  ENDMETHOD.

  METHOD config_view.
    feedback( box ).
    DATA(form) = panel( parent = box title = `Create sales order` ).
    DATA(bar) = row( form ).
    DATA(change) = ui->_event( `CONFIG_CHANGE` ).
    DATA(pick) = labelled( parent = bar label = `Sold to` )->ele( `Select` )->a( n = `selectedKey` v = ui->_bind( buyer ) ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `0000300010` )->a( n = `text` v = `Customer 001 / Kassel` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `0000300020` )->a( n = `text` v = `Customer 002 / Leipzig` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `0000300030` )->a( n = `text` v = `Customer 003 / Flensburg` ).
    labelled( parent = bar label = `Customer reference` )->tag( `Input` )->a( n = `value` v = ui->_bind( reference ) )->a( n = `maxLength` v = `20` )->a( n = `placeholder` v = `PO-2048 (optional)` ).
    labelled( parent = bar label = `Ship in days` )->tag( `StepInput` )->a( n = `value` v = ui->_bind( ship_days ) )->a( n = `min` v = `0` )->a( n = `max` v = `365` )->a( n = `width` v = `8rem` ).
    pick = labelled( parent = bar label = `Motor (kW)` )->ele( `Select` )->a( n = `selectedKey` v = ui->_bind( motor_kw ) )->a( n = `change` v = change ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `3` )->a( n = `text` v = `3` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `5` )->a( n = `text` v = `5` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `11` )->a( n = `text` v = `11` ).
    pick = labelled( parent = bar label = `Finish` )->ele( `Select` )->a( n = `selectedKey` v = ui->_bind( finish ) )->a( n = `change` v = change ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `#0070f2` )->a( n = `text` v = `Ocean` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `#00b6a8` )->a( n = `text` v = `Jade` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `#e87b00` )->a( n = `text` v = `Amber` ).
    pick = labelled( parent = bar label = `Housing` )->ele( `Select` )->a( n = `selectedKey` v = ui->_bind( housing ) )->a( n = `change` v = change ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `CAST` )->a( n = `text` v = `Cast iron` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `STEEL` )->a( n = `text` v = `Stainless steel` ).
    labelled( parent = bar label = `Quantity` )->tag( `StepInput` )->a( n = `value` v = ui->_bind( units ) )->a( n = `min` v = `1` )->a( n = `max` v = `999` )->a( n = `width` v = `8rem` )->a( n = `change` v = change ).
    metrics( form ).
    form->tag( `ObjectStatus` )->a( n = `text` v = ui->_bind( phase ) )->a( n = `state` v = `Information` )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    bar = row( form ).
    button( parent = bar key = `CONFIG_RELEASE` title = `Release order` primary = abap_true ).
    DATA(model) = panel( parent = box title = `Pump assembly / P-100` ).
    model->tag( `Button` )->a( n = `text` v = ui->_bind( run_label ) )->a( n = `press` v = ui->_event( `CONFIG_EXPLODE` ) )->a( n = `class` v = `sapUiTinyMarginBottom` ).
    z2ui5_cl_cci_scene_3d=>render( view = model parts = ui->_bind( parts ) floorwidth = `12` floordepth = `6` shadows = `true`
        azimuth = `-12` tilt = `18` title = `Pump with motor, coupling, seal and casing` height = `380px`
        partpress = ui->_event( val = `CONFIG_PART` arg = `${$parameters>/key}` ) ).
    text_line( parent = model val = `Drag to rotate, scroll to zoom. Select a part to read what it is.` ).
    table( parent = panel( parent = box title = `Bill of materials` ) rows = ui->_bind( bill )
           headers = VALUE #( ( `Part` ) ( `Quantity` ) ( `EUR / unit` ) ) fields = VALUE #( ( `PART` ) ( `QUANTITY` ) ( `PRICE` ) ) ).
  ENDMETHOD.

  METHOD layout_default.
    DO floor_depth TIMES.
      DATA(y) = sy-index - 1.
      DATA(port) = xsdbool( y = 2 OR y = 6 OR y = 10 ).
      DATA(shelf) = xsdbool( y BETWEEN 2 AND 5 OR y BETWEEN 8 AND 11 ).
      DO floor_width TIMES.
        DATA(x) = sy-index - 1.
        result = result && COND string( WHEN x = 0 AND port = abap_true THEN `C`
                                        WHEN x = floor_width - 1 AND port = abap_true THEN `D`
                                        WHEN shelf = abap_true AND x MOD 3 = 0 AND x BETWEEN 3 AND 18 THEN `R`
                                        ELSE `.` ).
      ENDDO.
    ENDDO.
  ENDMETHOD.

  METHOD bin_name.
    DATA(column) = index MOD floor_width + 1.
    result = |{ substring( val = sy-abcde off = index DIV floor_width len = 1 ) }{ column WIDTH = 2 ALIGN = RIGHT PAD = '0' }|.
  ENDMETHOD.

  METHOD bin_index.
    result = -1.
    DATA(code) = to_upper( condense( name ) ).
    IF strlen( code ) <> 3 OR code+1(2) CN `0123456789`.
      RETURN.
    ENDIF.
    DATA(row) = find( val = sy-abcde sub = code(1) ).
    DATA(column) = CONV i( code+1(2) ).
    IF row BETWEEN 0 AND floor_depth - 1 AND column BETWEEN 1 AND floor_width.
      result = row * floor_width + column - 1.
    ENDIF.
  ENDMETHOD.

  METHOD layout_refusal.
    IF find( val = cells sub = `R` ) < 0 OR find( val = cells sub = `D` ) < 0 OR find( val = cells sub = `C` ) < 0
        OR count( val = cells sub = `.` ) < 20.
      result = `Keep racks, a door, a charging point and 20 free cells.`.
    ENDIF.
  ENDMETHOD.

  METHOD floor_items.
    DO strlen( cells ) TIMES.
      DATA(at) = sy-index - 1.
      DATA(kind) = substring( val = cells off = at len = 1 ).
      IF kind = `.` AND every = abap_false.
        CONTINUE.
      ENDIF.
      DATA(name) = bin_name( at ).
      INSERT VALUE #( key = name x = at MOD floor_width y = at DIV floor_width width = 1 height = 1
                      fill = COND #( WHEN kind = `.` THEN 0 ELSE 1 )
                      color = SWITCH #( kind WHEN `R` THEN `#354a5f` WHEN `D` THEN `#00b6a8` WHEN `C` THEN `#7e57c2` ELSE `#ffffff` )
                      title = SWITCH #( kind WHEN `R` THEN name WHEN `D` THEN `Door` WHEN `C` THEN `Charger` )
                      text = SWITCH #( kind WHEN `R` THEN `Rack / 3 levels` WHEN `.` THEN `` ELSE name ) ) INTO TABLE result.
    ENDDO.
  ENDMETHOD.

  METHOD due.
    DATA above TYPE f.
    DATA below TYPE f.
    DATA(count) = nmin( val1 = 12 val2 = lines( readings ) ).
    result = -1.
    IF count = 0.
      RETURN.
    ENDIF.
    DATA(latest) = readings[ lines( readings ) ].
    IF latest >= 9.
      result = 0.
      RETURN.
    ENDIF.
    DATA(first) = lines( readings ) - count + 1.
    DATA(middle) = CONV f( count - 1 ) / 2.
    LOOP AT readings INTO DATA(reading) FROM first.
      DATA(offset) = CONV f( sy-tabix - first ) - middle.
      above = above + offset * reading.
      below = below + offset * offset.
    ENDLOOP.
    IF below <= 0.
      RETURN.
    ENDIF.
    DATA(slope) = above / below.
    IF slope > CONV f( '0.005' ).
      result = ceil( ( 9 - latest ) / slope ).
    ENDIF.
  ENDMETHOD.

  METHOD measure.
    DATA(count) = lines( sensor ).
    DATA(latest) = COND ty_measure( WHEN count > 0 THEN sensor[ count ] ELSE 2 ).
    " a little noise on the trend, the same in every run
    DATA(next) = CONV ty_measure( latest + rate + ( count MOD 5 - 2 ) * '0.03' ).
    next = nmax( val1 = 0 val2 = nmin( val1 = 14 val2 = next ) ).
    INSERT next INTO TABLE sensor.
    IF lines( sensor ) > 36.
      DELETE sensor INDEX 1.
    ENDIF.
    drift = rate.
    record( `STEP` ).
    IF next >= 9.
      record( `LEAK` ).
    ENDIF.
  ENDMETHOD.

  METHOD floor_event.
    result = SWITCH #( tab WHEN `LAYOUT` THEN layout_event( key )
                           WHEN `FLEET` THEN fleet_event( key )
                           WHEN `AR` THEN rack_event( key )
                           WHEN `HEALTH` THEN health_event( key )
                           WHEN `GLOBE` THEN tower_event( key ) ).
  ENDMETHOD.

  METHOD layout_open.
    sketch = layout.
    brush = `R`.
    CLEAR: undo, located.
    outline = VALUE #( ( key = `W100` width = floor_width height = floor_depth title = `W100` ) ).
    layout_show( ).
  ENDMETHOD.

  METHOD layout_show.
    plan = floor_items( cells = sketch every = abap_true ).
    DATA(shared) = bin_name( crossing ).
    LOOP AT plan ASSIGNING FIELD-SYMBOL(<cell>) WHERE key = shared.
      <cell>-blocked = abap_true.
      <cell>-title = `A12`.
    ENDLOOP.
    CLEAR: trace, parts.
    DO strlen( sketch ) TIMES.
      DATA(at) = sy-index - 1.
      DATA(kind) = substring( val = sketch off = at len = 1 ).
      DATA(x) = at MOD floor_width.
      DATA(y) = at DIV floor_width.
      CASE kind.
        WHEN `R`.
          DO 3 TIMES.
            INSERT VALUE #( col1 = |{ bin_name( at ) }-{ sy-index }| col2 = |{ sy-index }| ) INTO TABLE trace.
          ENDDO.
          INSERT VALUE #( key = bin_name( at ) x = x + '0.1' y = y + '0.1' width = '0.8' depth = '0.8' height = 3 color = `#354a5f`
                          title = bin_name( at ) text = `Rack / 3 levels` ) INTO TABLE parts.
        WHEN `D`.
          INSERT VALUE #( key = bin_name( at ) x = x y = y width = 1 depth = 1 height = '2.4' opacity = '0.5' color = `#00b6a8`
                          title = `Door` ) INTO TABLE parts.
        WHEN `C`.
          INSERT VALUE #( key = bin_name( at ) shape = `cylinder` x = x + '0.2' y = y + '0.2' width = '0.6' depth = '0.6' height = '1.2'
                          color = `#7e57c2` title = `Charger` ) INTO TABLE parts.
      ENDCASE.
    ENDDO.
    figures = VALUE #( ( col1 = `Position` col2 = COND #( WHEN located IS INITIAL THEN `-` ELSE located ) )
                       ( col1 = `Locations` col2 = |{ lines( trace ) }| )
                       ( col1 = `Doors` col2 = |{ count( val = sketch sub = `D` ) }| )
                       ( col1 = `Free cells` col2 = |{ count( val = sketch sub = `.` ) }| ) ).
  ENDMETHOD.

  METHOD layout_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `LAYOUT_CELL`.
        located = ui->get_event_arg( ).
        DATA(at) = bin_index( located ).
        IF at = crossing.
          notice = `A12 is reserved for the shared crossing.`.
        ELSEIF at >= 0.
          INSERT sketch INTO TABLE undo.
          sketch = replace( val = sketch off = at len = 1 with = brush ).
        ENDIF.
      WHEN `LAYOUT_UNDO`.
        IF undo IS NOT INITIAL.
          sketch = undo[ lines( undo ) ].
          DELETE undo INDEX lines( undo ).
        ENDIF.
      WHEN `LAYOUT_DEFAULT`.
        INSERT sketch INTO TABLE undo.
        sketch = layout_default( ).
      WHEN `LAYOUT_SAVE`.
        DATA(refusal) = layout_refusal( sketch ).
        IF refusal IS INITIAL.
          layout = sketch.
          checkpoint( `LAYOUT` ).
          refusal = `Saved. The fleet and the rack scanner now use these bins.`.
        ENDIF.
        notice = refusal.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    layout_show( ).
  ENDMETHOD.

  METHOD layout_view.
    feedback( box ).
    DATA(desk) = panel( parent = box title = `W100 / Floor plan` ).
    DATA(tools) = desk->ele( `SegmentedButton` )->a( n = `selectedKey` v = ui->_bind( brush ) )->a( n = `class` v = `sapUiTinyMarginBottom` )->ele( `items` ).
    tools->tag( `SegmentedButtonItem` )->a( n = `key` v = `R` )->a( n = `text` v = `Rack` ).
    tools->tag( `SegmentedButtonItem` )->a( n = `key` v = `D` )->a( n = `text` v = `Door` ).
    tools->tag( `SegmentedButtonItem` )->a( n = `key` v = `C` )->a( n = `text` v = `Charger` ).
    tools->tag( `SegmentedButtonItem` )->a( n = `key` v = `.` )->a( n = `text` v = `Erase` ).
    z2ui5_cl_cci_floor_plan=>render( view = desk items = ui->_bind( plan ) areas = ui->_bind( outline )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none height = `26rem`
        itempress = ui->_event( val = `LAYOUT_CELL` arg = `${$parameters>/key}` ) ).
    text_line( parent = desk val = `Choose what to place, then select the cells. A12 stays free for the crossing.` ).
    metrics( desk ).
    DATA(bar) = row( desk ).
    button( parent = bar key = `LAYOUT_SAVE` title = `Apply layout` primary = abap_true ).
    button( parent = bar key = `LAYOUT_UNDO` title = `Undo` ).
    button( parent = bar key = `LAYOUT_DEFAULT` title = `Default layout` ).
    DATA(walk) = panel( parent = box title = `3D walkthrough` ).
    z2ui5_cl_cci_scene_3d=>render( view = walk parts = ui->_bind( parts ) floorwidth = |{ floor_width }| floordepth = |{ floor_depth }|
        azimuth = `-20` tilt = `35` title = `The layout in 3D` height = `420px` ).
    text_line( parent = walk val = `Drag to orbit the new layout. Each rack has three storage levels.` ).
    DATA(list) = panel( parent = box title = `Generated bins` )->ele( `ScrollContainer` )->a( n = `height` v = `16rem` )->a( n = `vertical` v = `true` ).
    table( parent = list rows = ui->_bind( trace ) headers = VALUE #( ( `Bin` ) ( `Level` ) ) fields = VALUE #( ( `COL1` ) ( `COL2` ) ) ).
  ENDMETHOD.

  METHOD fleet_open.
    CLEAR: fleet, backlog, running.
    pace = 1.
    outline = VALUE #( ( key = `W100` width = floor_width height = floor_depth title = `W100` ) ).
    " six robots on free cells spread over the hall
    DATA(at) = 25.
    WHILE lines( fleet ) < 6 AND sy-index <= strlen( layout ).
      IF substring( val = layout off = at len = 1 ) = `.` AND at <> crossing.
        INSERT VALUE #( id = lines( fleet ) + 1 x = at MOD floor_width + '0.5' y = at DIV floor_width + '0.5'
                        job = `Collect` battery = 100 - lines( fleet ) * 12 ) INTO TABLE fleet.
      ENDIF.
      at = ( at + 53 ) MOD strlen( layout ).
    ENDWHILE.
    fleet_show( ).
  ENDMETHOD.

  METHOD fleet_goal.
    DATA(wanted) = SWITCH string( robot-job WHEN `Deliver` THEN `D` WHEN `Charge` THEN `C` ELSE `R` ).
    DATA(total) = count( val = layout sub = wanted ).
    IF total = 0.
      RETURN.
    ENDIF.
    DATA(best) = 0.
    DATA(hit) = 0.
    " a rack by turns, the nearest door or charger
    DATA(turn) = ( robot-id * 7 + robot-trips * 13 ) MOD total + 1.
    DO strlen( layout ) TIMES.
      DATA(at) = sy-index - 1.
      IF substring( val = layout off = at len = 1 ) <> wanted.
        CONTINUE.
      ENDIF.
      hit = hit + 1.
      DATA(x) = at MOD floor_width.
      DATA(y) = at DIV floor_width.
      IF wanted = `R`.
        IF hit < turn.
          CONTINUE.
        ENDIF.
        " the robot stops beside the rack: the first free cell around it
        DATA(sides) = VALUE string_table( ( |{ x - 1 },{ y }| ) ( |{ x + 1 },{ y }| ) ( |{ x },{ y - 1 }| ) ( |{ x },{ y + 1 }| ) ).
        LOOP AT sides INTO DATA(side).
          SPLIT side AT `,` INTO DATA(side_x) DATA(side_y).
          DATA(stop_x) = CONV i( side_x ).
          DATA(stop_y) = CONV i( side_y ).
          DATA(stop) = stop_y * floor_width + stop_x.
          IF stop_x BETWEEN 0 AND floor_width - 1 AND stop_y BETWEEN 0 AND floor_depth - 1 AND stop <> crossing
              AND substring( val = layout off = stop len = 1 ) = `.`.
            result = VALUE #( x = stop_x + '0.5' y = stop_y + '0.5' ).
            RETURN.
          ENDIF.
        ENDLOOP.
      ELSE.
        DATA(far) = abs( x + '0.5' - robot-x ) + abs( y + '0.5' - robot-y ).
        IF best = 0 OR far < best.
          best = far + 1.
          result = VALUE #( x = x + '0.5' y = y + '0.5' ).
        ENDIF.
      ENDIF.
    ENDDO.
  ENDMETHOD.

  METHOD along.
    DATA(left) = distance.
    result = VALUE #( way[ 1 ] OPTIONAL ).
    LOOP AT way INTO DATA(point) FROM 2.
      DATA(from) = way[ sy-tabix - 1 ].
      DATA(span) = CONV z2ui5_cl_cci_floor_plan=>ty_number( sqrt( ( point-x - from-x ) ** 2 + ( point-y - from-y ) ** 2 ) ).
      IF span > 0 AND left <= span.
        result = VALUE #( x = from-x + ( point-x - from-x ) * left / span y = from-y + ( point-y - from-y ) * left / span ).
        RETURN.
      ENDIF.
      left = left - span.
      result = point.
    ENDLOOP.
  ENDMETHOD.

  METHOD fleet_tick.
    " the racks stand in the way, and the crossing while it is blocked
    DATA(walls) = floor_items( translate( val = layout from = `DC` to = `..` ) ).
    IF plant-blocked = abap_true.
      INSERT VALUE #( key = `A12` x = crossing MOD floor_width y = crossing DIV floor_width width = 1 height = 1 ) INTO TABLE walls.
    ENDIF.
    LOOP AT fleet ASSIGNING FIELD-SYMBOL(<robot>).
      IF <robot>-way IS INITIAL.
        DATA(goal) = fleet_goal( <robot> ).
        IF goal IS INITIAL.
          CONTINUE.
        ENDIF.
        DATA(route) = z2ui5_cl_cci_floor_route=>shortest( items = walls areas = outline cell = '0.5'
            from_point = VALUE #( x = <robot>-x y = <robot>-y ) to_point = goal ).
        IF route-found = abap_false.
          " walled in: the next rack on the next tick
          <robot>-trips = <robot>-trips + 1.
          CONTINUE.
        ENDIF.
        <robot>-way = route-points.
        <robot>-length = route-distance.
        <robot>-done = 0.
      ENDIF.
      <robot>-done = <robot>-done + pace * '1.5'.
      <robot>-battery = nmax( val1 = 0 val2 = <robot>-battery - pace * '0.8' ).
      DATA(place) = along( way = <robot>-way distance = nmin( val1 = <robot>-done val2 = <robot>-length ) ).
      <robot>-x = place-x.
      <robot>-y = place-y.
      IF <robot>-done < <robot>-length.
        CONTINUE.
      ENDIF.
      CLEAR <robot>-way.
      CASE <robot>-job.
        WHEN `Collect`.
          <robot>-job = `Deliver`.
        WHEN `Deliver`.
          <robot>-trips = <robot>-trips + 1.
          backlog = backlog + 1.
          <robot>-job = COND #( WHEN <robot>-battery <= 30 THEN `Charge` ELSE `Collect` ).
        WHEN `Charge`.
          <robot>-battery = 100.
          <robot>-job = `Collect`.
      ENDCASE.
    ENDLOOP.
    " what the robots brought to the doors is picked, one posting a tick
    IF backlog > 0 AND refuse( `PICK` ) IS INITIAL.
      record( `PICK` ).
      backlog = backlog - 1.
    ENDIF.
  ENDMETHOD.

  METHOD fleet_show.
    plan = floor_items( layout ).
    IF plant-blocked = abap_true.
      INSERT VALUE #( key = `A12` x = crossing MOD floor_width y = crossing DIV floor_width width = 1 height = 1
                      state = `Error` blocked = abap_true title = `A12` text = `Blocked` ) INTO TABLE plan.
    ENDIF.
    CLEAR: movers, ways, crew.
    LOOP AT fleet INTO DATA(robot).
      DATA(mood) = SWITCH string( robot-job WHEN `Deliver` THEN `Warning` WHEN `Charge` THEN `Error` ELSE `Information` ).
      INSERT VALUE #( key = |{ robot-id }| x = robot-x y = robot-y state = mood text = |{ robot-id }| ) INTO TABLE movers.
      IF robot-way IS NOT INITIAL.
        INSERT VALUE #( key = |{ robot-id }| points = robot-way state = mood width = 2 dashed = abap_true ) INTO TABLE ways.
      ENDIF.
      INSERT VALUE #( robot = |{ robot-id }| job = robot-job
                      cell = bin_name( trunc( robot-y ) * floor_width + trunc( robot-x ) )
                      battery = |{ robot-battery DECIMALS = 0 } %| ) INTO TABLE crew.
    ENDLOOP.
    figures = VALUE #( ( col1 = `Trips` col2 = |{ REDUCE i( INIT sum = 0 FOR bot IN fleet NEXT sum = sum + bot-trips ) }| )
                       ( col1 = `Charging` col2 = |{ REDUCE i( INIT n = 0 FOR bot IN fleet WHERE ( job = `Charge` ) NEXT n = n + 1 ) }| )
                       ( col1 = `Units picked` col2 = |{ plant-picked }| )
                       ( col1 = `Available` col2 = |{ plant-stock }| ) ).
    run_label = COND #( WHEN running = abap_true THEN `Pause` ELSE `Start fleet` ).
    aisle_label = COND #( WHEN plant-blocked = abap_true THEN `Open A12` ELSE `Block A12` ).
    speed_label = |Speed x{ pace }|.
  ENDMETHOD.

  METHOD fleet_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `RUN`.
        running = xsdbool( running = abap_false ).
        IF running = abap_true.
          ui->timer_set( event = `TICK` delay_ms = 700 no_busy = abap_true ).
        ELSE.
          ui->timer_stop( ).
        ENDIF.
      WHEN `TICK` OR `FLEET_STEP`.
        IF running = abap_true OR key = `FLEET_STEP`.
          fleet_tick( ).
        ENDIF.
      WHEN `AISLE`.
        record( COND #( WHEN plant-blocked = abap_true THEN `OPEN A12` ELSE `BLOCK A12` ) ).
        " every robot plans its way again
        LOOP AT fleet ASSIGNING FIELD-SYMBOL(<robot>).
          CLEAR <robot>-way.
        ENDLOOP.
      WHEN `FLEET_SPEED`.
        pace = COND #( WHEN pace >= 4 THEN 1 ELSE pace * 2 ).
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    fleet_show( ).
  ENDMETHOD.

  METHOD fleet_view.
    feedback( box ).
    DATA(hall) = panel( parent = box title = `Warehouse floor` ).
    DATA(bar) = row( hall ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( run_label ) )->a( n = `type` v = `Emphasized` )->a( n = `press` v = ui->_event( `RUN` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
    button( parent = bar key = `FLEET_STEP` title = `One tick` ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( aisle_label ) )->a( n = `press` v = ui->_event( `AISLE` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( speed_label ) )->a( n = `press` v = ui->_event( `FLEET_SPEED` ) ).
    z2ui5_cl_cci_floor_plan=>render( view = hall items = ui->_bind( plan ) areas = ui->_bind( outline )
        lines = ui->_bind( ways ) markers = ui->_bind( movers )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none height = `26rem` ).
    text_line( parent = hall val = `Blue robots collect, amber deliver, red seek a charger. Every way is the shortest one around the racks, worked out in ABAP.` ).
    DATA(traffic) = panel( parent = box title = `Traffic` ).
    metrics( traffic ).
    table( parent = traffic rows = ui->_bind( crew ) headers = VALUE #( ( `Robot` ) ( `Job` ) ( `Cell` ) ( `Battery` ) )
           fields = VALUE #( ( `ROBOT` ) ( `JOB` ) ( `CELL` ) ( `BATTERY` ) ) ).
  ENDMETHOD.

  METHOD rack_open.
    outline = VALUE #( ( key = `W100` width = floor_width height = floor_depth title = `W100` ) ).
    DATA(first) = find( val = layout sub = `R` ).
    located = COND #( WHEN first >= 0 THEN bin_name( first ) ).
    bin_code = located.
    CLEAR codes.
    rack_show( ).
  ENDMETHOD.

  METHOD rack_show.
    DATA(racks) = count( val = layout sub = `R` ).
    DATA(assigned) = 0.
    DATA(seen) = 0.
    plan = floor_items( layout ).
    LOOP AT plan ASSIGNING FIELD-SYMBOL(<bin>).
      IF <bin>-title <> <bin>-key.
        " doors and chargers hold no stock
        <bin>-disabled = abap_true.
        CONTINUE.
      ENDIF.
      DATA(quantity) = plant-stock DIV racks + COND i( WHEN seen < plant-stock MOD racks THEN 1 ).
      seen = seen + 1.
      <bin>-text = |{ quantity } PC|.
      <bin>-fill = nmin( val1 = 1 val2 = CONV z2ui5_cl_cci_floor_plan=>ty_number( quantity ) / 6 ).
      <bin>-state = COND #( WHEN quantity = 0 THEN `Warning` ELSE `Success` ).
      CLEAR <bin>-color.
      IF <bin>-key = located.
        assigned = quantity.
      ENDIF.
    ENDLOOP.
    figures = VALUE #( ( col1 = `Bin` col2 = COND #( WHEN located IS INITIAL THEN `-` ELSE located ) )
                       ( col1 = `Assigned` col2 = |{ assigned } PC| )
                       ( col1 = `Lot` col2 = plant-sku )
                       ( col1 = `W100` col2 = |{ plant-stock } PC| ) ).
  ENDMETHOD.

  METHOD rack_find.
    " a label reads C04 or C04-2: the bin, then the level
    SPLIT to_upper( condense( name ) ) AT `-` INTO DATA(code) DATA(level) ##NEEDED.
    DATA(at) = bin_index( code ).
    IF at < 0 OR substring( val = layout off = at len = 1 ) <> `R`.
      DATA(first) = find( val = layout sub = `R` ).
      notice = |Unknown bin. Try { COND string( WHEN first >= 0 THEN bin_name( first ) ) }.|.
      RETURN.
    ENDIF.
    located = code.
    bin_code = code.
  ENDMETHOD.

  METHOD rack_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `RACK_FIND`.
        rack_find( bin_code ).
      WHEN `RACK_ITEM`.
        rack_find( ui->get_event_arg( ) ).
      WHEN `RACK_SCAN`.
        rack_find( VALUE #( codes[ 1 ]-text OPTIONAL ) ).
        CLEAR codes.
      WHEN `RACK_PICK`.
        notice = refuse( `PICK` ).
        IF notice IS INITIAL.
          DATA(before) = plant-picked.
          record( `PICK` ).
          notice = |Picked { plant-picked - before } PC from W100.|.
        ENDIF.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    rack_show( ).
  ENDMETHOD.

  METHOD rack_view.
    feedback( box ).
    DATA(scanner) = panel( parent = box title = `Rack scanner / W100` ).
    DATA(bar) = row( scanner ).
    z2ui5_cl_cci_barcode_scan=>render( view = bar codes = ui->_bind( codes ) text = `Scan rack label`
        scanned = ui->_event( `RACK_SCAN` ) error = ui->_event( `DEVICE_ERROR` ) ).
    bar->tag( `Input` )->a( n = `value` v = ui->_bind( bin_code ) )->a( n = `maxLength` v = `12` )->a( n = `width` v = `8rem` )->a( n = `submit` v = ui->_event( `RACK_FIND` ) )->a(
        n = `class` v = `sapUiTinyMarginBeginEnd` ).
    button( parent = bar key = `RACK_FIND` title = `Locate` ).
    button( parent = bar key = `RACK_PICK` title = `Pick 2 units` primary = abap_true ).
    metrics( scanner ).
    z2ui5_cl_cci_floor_plan=>render( view = scanner items = ui->_bind( plan ) areas = ui->_bind( outline )
        selectedkeys = ui->_bind( located ) selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-single height = `26rem`
        itempress = ui->_event( val = `RACK_ITEM` arg = `${$parameters>/key}` ) ).
    text_line( parent = scanner val = `Scan a QR label such as C04, type a bin or select a rack. The bar of a rack shows its stock. Camera images stay on this device.` ).
  ENDMETHOD.

  METHOD health_show.
    DATA(count) = lines( sensor ).
    DATA(hours) = due( sensor ).
    vibration = z2ui5_cl_cci_chartjs_cfg=>control_chart(
        labels = VALUE #( FOR n = 1 WHILE n <= count ( |{ n }| ) )
        values = VALUE #( FOR reading IN sensor ( CONV #( reading ) ) )
        limits = VALUE #( ucl = 9 lcl = 0 )
        label  = `Vibration (mm/s)` ).
    " one line only: the limit - no mean and no lower limit of a control chart
    CLEAR: vibration-options-plugins-annotation-annotations-shape1, vibration-options-plugins-annotation-annotations-shape3.
    vibration-options-plugins-annotation-annotations-shape2-label-content = `Limit 9 mm/s`.
    vibration-options-scales-y-suggested_min = `0`.
    figures = VALUE #( ( col1 = `Latest` col2 = |{ COND ty_measure( WHEN count > 0 THEN sensor[ count ] ) } mm/s| )
                       ( col1 = `Threshold` col2 = COND #( WHEN hours < 0 THEN `Stable` WHEN hours = 0 THEN `Reached` ELSE |{ hours } h| ) )
                       ( col1 = `Machine` col2 = COND #( WHEN plant-repair > 0 THEN |Repair / { plant-repair } h|
                                                         WHEN plant-broken = abap_true THEN `Stopped` ELSE `Running` ) )
                       ( col1 = `Downtime` col2 = |{ plant-downtime } h| ) ).
    run_label = COND #( WHEN running = abap_true THEN `Pause` ELSE `Run sensor` ).
  ENDMETHOD.

  METHOD health_event.
    result = abap_true.
    DATA(was_running) = running.
    CLEAR notice.
    CASE key.
      WHEN `RUN`.
        running = xsdbool( running = abap_false ).
      WHEN `TICK` OR `HEALTH_READ`.
        IF running = abap_false AND key = `TICK`.
          RETURN.
        ENDIF.
        IF plant-broken = abap_true.
          notice = `Pump stopped. Schedule maintenance and advance two hours.`.
          CLEAR running.
        ELSE.
          measure( rate ).
          IF plant-broken = abap_true.
            CLEAR running.
          ENDIF.
        ENDIF.
      WHEN `HEALTH_SERVICE`.
        CLEAR running.
        IF plant-broken = abap_false.
          notice = `The pump is healthy.`.
        ELSE.
          notice = refuse( `SERVICE` ).
          IF notice IS INITIAL.
            record( `SERVICE` ).
            notice = `Pump stopped for two hours. Advance the shift twice.`.
          ENDIF.
        ENDIF.
      WHEN `HEALTH_HOUR`.
        record( `STEP` ).
        IF plant-broken = abap_false AND sensor IS NOT INITIAL AND sensor[ lines( sensor ) ] >= 5.
          " the repaired pump runs smoothly again
          sensor = VALUE #( ( '1.8' ) ( '1.9' ) ( '2.0' ) ( '2.1' ) ).
        ENDIF.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    IF running = abap_true AND was_running = abap_false.
      ui->timer_set( event = `TICK` delay_ms = 950 no_busy = abap_true ).
    ELSEIF running = abap_false AND was_running = abap_true.
      ui->timer_stop( ).
    ENDIF.
    health_show( ).
  ENDMETHOD.

  METHOD health_view.
    feedback( box ).
    DATA(trend) = panel( parent = box title = `Pump P-100 / Bearing vibration` ).
    z2ui5_cl_cci_chartjs=>render( view = trend config = ui->_bind( val = vibration omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation width = `100%` height = `320px` ).
    text_line( parent = trend val = `Red line at 9 mm/s. The forecast is a straight line through the last 12 simulated hours. Training data only.` ).
    DATA(bar) = row( trend ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( run_label ) )->a( n = `type` v = `Emphasized` )->a( n = `press` v = ui->_event( `RUN` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
    button( parent = bar key = `HEALTH_READ` title = `Take reading` ).
    DATA(monitor) = panel( parent = box title = `Condition monitoring` ).
    labelled( parent = monitor label = `Hourly increase (mm/s)`
        )->tag( `Slider`
            )->a( n = `value` v = ui->_bind( rate )
            )->a( n = `min` v = `-0.4`
            )->a( n = `max` v = `1.5`
            )->a( n = `step` v = `0.05`
            )->a( n = `width` v = `20rem`
            )->a( n = `showAdvancedTooltip` v = `true` ).
    metrics( monitor ).
    bar = row( monitor ).
    button( parent = bar key = `HEALTH_SERVICE` title = `Schedule maintenance` ).
    button( parent = bar key = `HEALTH_HOUR` title = `Advance one hour` ).
  ENDMETHOD.

  METHOD tower_show.
    refresh( ).
    figures = VALUE #( ( col1 = `Port` col2 = COND #( WHEN plant-detour = abap_true THEN `Rotterdam` WHEN plant-closed = abap_true THEN `Closed` ELSE `Hamburg` ) )
                       ( col1 = `EUR per unit` col2 = COND #( WHEN plant-detour = abap_true THEN `13` ELSE `8` ) )
                       ( col1 = `Shipped` col2 = |{ plant-shipped }| )
                       ( col1 = `Freight and operations` col2 = |EUR { plant-cost }| ) ).
    port_label = COND #( WHEN plant-closed = abap_true THEN `Reopen Hamburg` ELSE `Close Hamburg` ).
    dispatch_note = COND #( WHEN shipment-vehicle IS INITIAL THEN `No truck dispatched yet.`
                            ELSE |Last dispatch: { shipment-vehicle } / { lines( shipment-cargo ) } pallets via { shipment-via } / | &&
                                 |{ plant-step - shipment-hour } h ago| ).
  ENDMETHOD.

  METHOD tower_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `TOWER_PORT`.
        record( COND #( WHEN plant-closed = abap_true THEN `OPEN PORT` ELSE `CLOSE PORT` ) ).
      WHEN `REROUTE` OR `STEP`.
        record( key ).
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    tower_show( ).
  ENDMETHOD.

  METHOD tower_view.
    feedback( box ).
    DATA(tower) = panel( parent = box title = `Global control tower` ).
    metrics( tower ).
    DATA(bar) = row( tower ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( port_label ) )->a( n = `press` v = ui->_event( `TOWER_PORT` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
    button( parent = bar key = `REROUTE` title = `Via Rotterdam` ).
    button( parent = bar key = `STEP` title = `Advance one hour` primary = abap_true ).
    z2ui5_cl_cci_world_map=>render( view = tower markers = ui->_bind( ports ) lines = ui->_bind( lanes ) height = `26rem` ).
    tower->tag( `ObjectStatus` )->a( n = `text` v = ui->_bind( dispatch_note ) )->a( n = `state` v = `Information` ).
  ENDMETHOD.

  METHOD signed_in.
    IF operator IS INITIAL.
      operator = to_upper( substring( val = zabaputil_cl_util_util_context=>uuid_get_c32( ) len = 6 ) ).
    ENDIF.
    result = operator.
  ENDMETHOD.

  METHOD owner.
    IF lock_by IS NOT INITIAL AND lock_until > zabaputil_cl_util_util_context=>time_get_timestampl( ).
      result = lock_by.
    ENDIF.
  ENDMETHOD.

  METHOD claim.
    DATA(holder) = owner( ).
    IF holder IS NOT INITIAL AND holder <> signed_in( ).
      result = `Already claimed by the other operator.`.
      RETURN.
    ENDIF.
    lock_by = signed_in( ).
    lock_until = zabaputil_cl_util_util_context=>time_add_seconds( time = zabaputil_cl_util_util_context=>time_get_timestampl( ) seconds = 90 ).
  ENDMETHOD.

  METHOD release.
    IF owner( ) <> signed_in( ).
      result = `Only the owner can release.`.
      RETURN.
    ENDIF.
    CLEAR: lock_by, lock_until.
  ENDMETHOD.

  METHOD trailer_plan.
    result = freight( ).
    DELETE result FROM nmin( val1 = 35 val2 = plant-demand ) + 1.
    result = z2ui5_cl_cci_cargo_load=>plan( items = result floorwidth = 34 floordepth = 6 payload = 22000
                                            strategy = z2ui5_cl_cci_cargo_load=>cs_strategy-balanced ).
    DELETE result WHERE loaded = abap_false.
  ENDMETHOD.

  METHOD grouped.
    DATA sums TYPE ty_bars.
    LOOP AT journal INTO DATA(entry).
      DATA(label) = SWITCH string( by WHEN `action` THEN entry-action WHEN `sales` THEN entry-sales WHEN `hour` THEN |Hour { entry-hour }|
                                      WHEN `port` THEN entry-port WHEN `operator` THEN entry-operator ).
      DATA(amount) = SWITCH i( metric WHEN `units` THEN entry-units WHEN `cost` THEN entry-cost WHEN `shipped` THEN entry-shipped
                                      WHEN `events` THEN entry-events ).
      IF label IS INITIAL.
        RETURN.
      ENDIF.
      READ TABLE sums ASSIGNING FIELD-SYMBOL(<sum>) WITH KEY label = label.
      IF sy-subrc <> 0.
        INSERT VALUE #( label = label ) INTO TABLE sums ASSIGNING <sum>.
      ENDIF.
      <sum>-share = <sum>-share + amount.
    ENDLOOP.
    SORT sums BY share DESCENDING label ASCENDING.
    DELETE sums FROM 12 + 1.
    DATA(scale) = REDUCE i( INIT top = 1 FOR sum IN sums NEXT top = nmax( val1 = top val2 = abs( sum-share ) ) ).
    result = VALUE #( FOR sum IN sums ( label = |{ sum-label } / { sum-share }| share = abs( sum-share ) * 100 DIV scale ) ).
  ENDMETHOD.

  METHOD queue_pick.
    DATA(expected) = plant-stock - 2 * lines( queue ).
    IF expected < 2.
      result = `Insufficient local stock.`.
      RETURN.
    ENDIF.
    INSERT VALUE #( id = |Q{ plant-step }-{ lines( queue ) + 1 }| stock = expected ) INTO TABLE queue.
  ENDMETHOD.

  METHOD queue_sync.
    IF offline = abap_true.
      result = `Reconnect first.`.
      RETURN.
    ENDIF.
    IF queue IS INITIAL.
      result = `Nothing queued.`.
      RETURN.
    ENDIF.
    IF rebase = abap_true.
      LOOP AT queue ASSIGNING FIELD-SYMBOL(<pick>).
        <pick>-stock = plant-stock - ( sy-tabix - 1 ) * 2.
      ENDLOOP.
    ENDIF.
    WHILE queue IS NOT INITIAL.
      IF queue[ 1 ]-stock <> plant-stock.
        result = `Conflict. Review stock before retrying.`.
        RETURN.
      ENDIF.
      result = refuse( `PICK` ).
      IF result IS NOT INITIAL.
        RETURN.
      ENDIF.
      record( `PICK` ).
      DELETE queue INDEX 1.
    ENDWHILE.
    result = `Queue synchronized.`.
  ENDMETHOD.

  METHOD office_event.
    result = SWITCH #( tab WHEN `BI` THEN studio_event( key )
                           WHEN `OFFLINE` THEN scanner_event( key )
                           WHEN `TEAM` THEN team_event( key )
                           WHEN `COPILOT` THEN copilot_event( key ) ).
  ENDMETHOD.

  METHOD journal_table.
    table( parent = parent rows = ui->_bind( ledger )
           headers = VALUE #( ( `Order` ) ( `Hour` ) ( `Action` ) ( `Operator` ) ( `Stock` ) ( `Shipped` ) ( `Cost EUR` ) )
           fields = VALUE #( ( `SALES` ) ( `HOUR` ) ( `ACTION` ) ( `OPERATOR` ) ( `STOCK` ) ( `SHIPPED` ) ( `COST` ) ) ).
  ENDMETHOD.

  METHOD studio_show.
    accounts = VALUE #( FOR entry IN register
        ( sales = |{ entry-sales }{ COND string( WHEN entry-sequence = plant-sequence THEN ` / active` ) }| reference = entry-po_ref
          delivery = entry-delivery shipped = |{ entry-ordered - entry-demand } / { entry-ordered }| value = |{ entry-net_value }|
          costs = |{ entry-order_cost }| item = |W100-{ entry-sequence }| ) ).
    CLEAR boards.
    LOOP AT charts INTO DATA(chart).
      INSERT VALUE #( id = sy-tabix title = |{ chart-measure } by { chart-dimension }|
                      bars = grouped( by = chart-dimension metric = chart-measure ) ) INTO TABLE boards.
    ENDLOOP.
    ledger = journal.
    DELETE ledger FROM 24 + 1.
    " the stock after each of the last 50 postings, the oldest first
    CLEAR stock_trend.
    LOOP AT journal INTO DATA(posting) TO 50.
      INSERT VALUE #( value = posting-stock label = |{ posting-action } / hour { posting-hour }| ) INTO stock_trend INDEX 1.
    ENDLOOP.
    figures = VALUE #( ( col1 = `Postings` col2 = |{ lines( journal ) }| )
                       ( col1 = `Orders` col2 = |{ lines( register ) }| )
                       ( col1 = `Freight and operations` col2 = |EUR { plant-cost }| )
                       ( col1 = `Stock` col2 = |{ plant-stock }| ) ).
  ENDMETHOD.

  METHOD studio_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `BI_ADD`.
        IF lines( charts ) >= 6.
          notice = `Remove a chart first.`.
        ELSEIF line_exists( charts[ dimension = group_by measure = metric ] ).
          notice = `This chart is already shown.`.
        ELSE.
          INSERT VALUE #( dimension = group_by measure = metric ) INTO TABLE charts.
        ENDIF.
      WHEN `BI_REMOVE`.
        DATA(index) = CONV i( ui->get_event_arg( ) ).
        IF index BETWEEN 1 AND lines( charts ).
          DELETE charts INDEX index.
        ENDIF.
      WHEN `STEP`.
        record( `STEP` ).
      WHEN `BI_EXPORT`.
        DATA(csv) = `order,hour,action,operator,stock,shipped,cost`.
        LOOP AT journal INTO DATA(entry).
          csv = |{ csv }\n{ entry-sales },{ entry-hour },{ entry-action },{ entry-operator },{ entry-stock },{ entry-shipped },{ entry-cost }|.
        ENDLOOP.
        ui->follow_up_action( val = ui->cs_event-download_b64_file
            t_arg = VALUE #( ( |data:text/csv;base64,| && zabaputil_cl_util_util_context=>conv_encode_x_base64(
                                   zabaputil_cl_util_util_context=>conv_get_xstring_by_string( csv ) ) )
                             ( `W100.csv` ) ) ).
        RETURN.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    studio_show( ).
  ENDMETHOD.

  METHOD studio_view.
    feedback( box ).
    DATA(studio) = panel( parent = box title = `Charts` ).
    metrics( studio ).
    DATA(bar) = row( studio ).
    DATA(pick) = labelled( parent = bar label = `Group by` )->ele( `Select` )->a( n = `selectedKey` v = ui->_bind( group_by ) ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `action` )->a( n = `text` v = `Action` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `sales` )->a( n = `text` v = `Order` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `hour` )->a( n = `text` v = `Hour` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `port` )->a( n = `text` v = `Port` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `operator` )->a( n = `text` v = `Operator` ).
    pick = labelled( parent = bar label = `Measure` )->ele( `Select` )->a( n = `selectedKey` v = ui->_bind( metric ) ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `units` )->a( n = `text` v = `Units` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `cost` )->a( n = `text` v = `Cost` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `shipped` )->a( n = `text` v = `Shipped` ).
    pick->tag( n = `Item` ns = `core` )->a( n = `key` v = `events` )->a( n = `text` v = `Postings` ).
    bar = row( studio ).
    button( parent = bar key = `BI_ADD` title = `Add chart` primary = abap_true ).
    button( parent = bar key = `STEP` title = `Advance an hour` ).
    button( parent = bar key = `BI_EXPORT` title = `Export CSV` ).
    DATA(board) = studio->ele( `List`
        )->a( n = `items` v = ui->_bind( boards )
        )->a( n = `noDataText` v = `Add a chart to group the postings.`
        )->ele(
        `CustomListItem`
            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMargin` ).
    board->tag( `Title` )->a( n = `text` v = `{TITLE}` )->a( n = `level` v = `H4` ).
    board->ele( `VBox`
        )->a( n = `items` v = `{path:'BARS',templateShareable:false}`
        )->tag( `ProgressIndicator`
            )->a( n = `percentValue` v = `{SHARE}`
            )->a( n = `displayValue` v = `{LABEL}`
            )->a( n = `state` v = `Information`
            )->a( n = `class` v = `sapUiTinyMarginTop` ).
    board->tag( `Button` )->a( n = `text` v = `Remove` )->a( n = `type` v = `Transparent` )->a( n = `press` v = ui->_event( val = `BI_REMOVE` arg = `${ID}` ) ).
    DATA(orders_panel) = panel( parent = box title = `Order controlling / EUR` ).
    table( parent = orders_panel rows = ui->_bind( accounts )
           headers = VALUE #( ( `Sales order` ) ( `Reference` ) ( `Delivery` ) ( `Shipped` ) ( `Order value` ) ( `Operating costs` ) ( `CO line item` ) )
           fields = VALUE #( ( `SALES` ) ( `REFERENCE` ) ( `DELIVERY` ) ( `SHIPPED` ) ( `VALUE` ) ( `COSTS` ) ( `ITEM` ) ) ).
    text_line( parent = orders_panel val = `CO 400102 includes dispatch and maintenance. Order value is the full quote, not invoiced revenue.` ).
    z2ui5_cl_cci_micro_chart=>render( view = panel( parent = box title = `Stock history` ) values = ui->_bind( stock_trend )
        state = `Information` height = `8rem` ).
    journal_table( panel( parent = box title = `Last 24 postings` ) ).
  ENDMETHOD.

  METHOD scanner_show.
    waiting = queue.
    figures = VALUE #( ( col1 = `Scanner` col2 = COND #( WHEN offline = abap_true THEN `Offline` ELSE `Online` ) )
                       ( col1 = `System stock` col2 = |{ plant-stock }| )
                       ( col1 = `Pending` col2 = |{ lines( queue ) }| ) ).
    net_label = COND #( WHEN offline = abap_true THEN `Reconnect` ELSE `Disconnect` ).
    pick_label = COND #( WHEN offline = abap_true THEN `Queue pick` ELSE `Pick 2 now` ).
    phase = COND #( WHEN queue IS INITIAL THEN `All picks synchronized.`
                    WHEN offline = abap_false AND queue[ 1 ]-stock <> plant-stock THEN `Conflict. Stock changed after the pick was queued.`
                    ELSE |{ lines( queue ) } picks wait on this device.| ).
  ENDMETHOD.

  METHOD scanner_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `NET_TOGGLE`.
        offline = xsdbool( offline = abap_false ).
        IF offline = abap_false AND queue IS NOT INITIAL.
          notice = queue_sync( ).
        ENDIF.
      WHEN `NET_CHANGE`.
        " the browser lost its connection: the scanner is offline for real
        IF net = `offline` AND offline = abap_false.
          offline = abap_true.
          notice = `Connection lost. Picks are queued on this device.`.
        ENDIF.
      WHEN `QUEUE_PICK` OR `QUEUE_OTHER`.
        IF offline = abap_true AND key = `QUEUE_PICK`.
          notice = queue_pick( ).
        ELSE.
          notice = refuse( `PICK` ).
          IF notice IS INITIAL.
            record( `PICK` ).
          ENDIF.
        ENDIF.
      WHEN `QUEUE_SYNC`.
        notice = queue_sync( ).
      WHEN `QUEUE_REBASE`.
        notice = queue_sync( abap_true ).
      WHEN `QUEUE_DROP`.
        DELETE queue INDEX 1.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    scanner_show( ).
  ENDMETHOD.

  METHOD scanner_view.
    feedback( box ).
    DATA(device) = panel( parent = box title = `Mobile picking` ).
    z2ui5_cl_cci_net_status=>render( view = device status = ui->_bind( net ) ping = `false` change = ui->_event( `NET_CHANGE` ) ).
    metrics( device ).
    DATA(bar) = row( device ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( net_label ) )->a( n = `press` v = ui->_event( `NET_TOGGLE` ) )->a( n = `class` v = `sapUiTinyMarginEnd` ).
    bar->tag( `Button` )->a( n = `text` v = ui->_bind( pick_label ) )->a( n = `type` v = `Emphasized` )->a( n = `press` v = ui->_event( `QUEUE_PICK` ) )->a(
        n = `class` v = `sapUiTinyMarginEnd` ).
    button( parent = bar key = `QUEUE_OTHER` title = `Competing pick` ).
    text_line( parent = device val = `Use Disconnect to simulate a scanner without a connection. Queued picks stay on this device. A competing pick stands for a second operator.` ).
    DATA(desk) = panel( parent = box title = `Reconciliation` ).
    desk->tag( `ObjectStatus` )->a( n = `text` v = ui->_bind( phase ) )->a( n = `state` v = `Information` )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    table( parent = desk rows = ui->_bind( waiting ) headers = VALUE #( ( `Pick` ) ( `Expected stock` ) ) fields = VALUE #( ( `ID` ) ( `STOCK` ) ) ).
    bar = row( desk ).
    button( parent = bar key = `QUEUE_SYNC` title = `Sync` ).
    button( parent = bar key = `QUEUE_REBASE` title = `Accept current stock and retry` ).
    button( parent = bar key = `QUEUE_DROP` title = `Discard first` ).
  ENDMETHOD.

  METHOD team_show.
    DATA(holder) = owner( ).
    DATA(left) = COND i( WHEN holder IS NOT INITIAL
                         THEN zabaputil_cl_util_util_context=>time_diff_seconds(
                                  time_from = zabaputil_cl_util_util_context=>time_get_timestampl( ) time_to = lock_until ) ).
    figures = VALUE #( ( col1 = `This operator` col2 = signed_in( ) )
                       ( col1 = `Assigned` col2 = COND #( WHEN holder IS INITIAL THEN `Unclaimed` ELSE holder ) )
                       ( col1 = `Lock` col2 = COND #( WHEN holder IS INITIAL THEN `Free` ELSE |{ left } s| ) )
                       ( col1 = `Picks` col2 = |{ plant-picked }| ) ).
    ledger = journal.
    DELETE ledger FROM 24 + 1.
  ENDMETHOD.

  METHOD team_event.
    result = abap_true.
    CASE key.
      WHEN `TICK`.
        " only look: the message of the last action stays
        team_show( ).
        RETURN.
      WHEN `TEAM_CLAIM`.
        notice = claim( ).
      WHEN `TEAM_FREE`.
        notice = release( ).
      WHEN `TEAM_PICK`.
        IF owner( ) <> signed_in( ).
          notice = `Claim the order in this tab first.`.
        ELSE.
          notice = refuse( `PICK` ).
          IF notice IS INITIAL.
            record( `PICK` ).
            CLEAR notice.
            claim( ).
          ENDIF.
        ENDIF.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    team_show( ).
  ENDMETHOD.

  METHOD team_view.
    feedback( box ).
    DATA(order) = panel( parent = box title = |Shared work order / { COND string( WHEN plant-sales IS INITIAL THEN `W100` ELSE plant-sales ) }| ).
    metrics( order ).
    DATA(bar) = row( order ).
    button( parent = bar key = `TEAM_CLAIM` title = `Claim order` primary = abap_true ).
    button( parent = bar key = `TEAM_PICK` title = `Pick 2 units` ).
    button( parent = bar key = `TEAM_FREE` title = `Release order` ).
    bar->tag( `Link` )->a( n = `text` v = `Open second operator` )->a( n = `href` v = `?app_start=ZCERP_CL_99_LAB&scene=TEAM` )->a( n = `target` v = `_blank` ).
    text_line( parent = order val = `Two tabs of this browser share one order. Ownership ends after 90 seconds without a posting.` ).
    journal_table( panel( parent = box title = `Handover history` ) ).
  ENDMETHOD.

  METHOD prompts.
    result = VALUE #( ( `Why has my order not shipped?` ) ( `Which machine costs the most?` ) ( `Optimize truck loading` )
                      ( `How much stock is left?` ) ( `Pick 2` ) ( `Block A12` ) ( `Open A12` ) ( `Close Hamburg` ) ( `Reroute` )
                      ( `Run one hour` ) ).
  ENDMETHOD.

  METHOD copilot_ask.
    CLEAR: proposal, suggested.
    frame = plant.
    DATA(text) = to_lower( condense( question ) ).
    DATA(name) = COND string( WHEN plant-sales IS INITIAL THEN `W100` ELSE plant-sales ).
    DATA(open) = plant-demand - plant-picked - plant-loaded.
    IF text CS `machine` OR text CS `maintenance` OR text CS `cost`.
      DATA(spent) = REDUCE i( INIT sum = 0 FOR entry IN journal WHERE ( action = `SERVICE` OR action = `REPAIR` ) NEXT sum = sum + entry-cost ).
      answer = |P-100 is the only monitored machine. Maintenance in the recent postings: EUR { spent }. Shift downtime: { plant-downtime } h. | &&
               |Cost of the active order across all activities: EUR { plant-order_cost }.|.
    ELSEIF text CS `why` OR text CS `status` OR text CS `when` OR text CS `next step`.
      answer = |Order { name } / { plant-demand } open. | && SWITCH string( next_action( )
          WHEN `CONFIGURE` THEN `Release an order first.`
          WHEN `DONE` THEN `All units shipped. Open Tracking.`
          WHEN `HOLD` THEN `Quality hold. Inspect a clean part and release the lot.`
          WHEN `SERVICE` THEN `Machine stopped. Schedule maintenance.`
          WHEN `STEP` THEN COND #( WHEN plant-repair > 0 THEN |Repair pending for { plant-repair } h.| ELSE |{ plant-pending } pumps still in production.| )
          WHEN `RELEASE` THEN `Quality inspection pending.`
          WHEN `PICK` THEN |Pick { open } more units.|
          WHEN `LOAD` THEN `The picked units wait for a truck. Load them.`
          WHEN `OPEN A12` THEN `Aisle A12 is blocked. Open it.`
          WHEN `REROUTE` THEN `Hamburg is closed. Reroute the truck or reopen the port.`
          ELSE `The truck is loaded. Dispatch it.` ).
    ELSEIF text CS `load`.
      IF plant-demand = 0 OR plant-hold = abap_true OR plant-loaded > 0.
        answer = `Check demand, quality and the cargo already staged before planning another truck.`.
      ELSE.
        suggested = trailer_plan( ).
        DATA(balance) = z2ui5_cl_cci_cargo_load=>balance( items = suggested floorwidth = 34 floordepth = 6 ).
        proposal = `LOAD`.
        answer = |Balanced trailer / { lines( suggested ) } pallets / { balance-weight DECIMALS = 0 } kg / front { balance-front DECIMALS = 0 } kg / | &&
                 |rear { balance-rear DECIMALS = 0 } kg. Confirm to stage this load.|.
      ENDIF.
    ELSEIF text CS `stock` OR text CS `available`.
      answer = |W100 has { plant-stock } available, { plant-picked } picked and { plant-loaded } staged. | &&
               COND string( WHEN plant-hold = abap_true THEN `Quality hold active.` WHEN plant-inspected = abap_true THEN `Quality released.`
                            ELSE `Quality pending.` ).
    ELSE.
      DATA(command) = SWITCH string( text WHEN `pick 2` OR `pick two` THEN `PICK` WHEN `block a12` THEN `BLOCK A12` WHEN `open a12` THEN `OPEN A12`
                                          WHEN `close hamburg` THEN `CLOSE PORT` WHEN `reroute` THEN `REROUTE` WHEN `run one hour` THEN `STEP` ).
      DATA(amount) = COND i( WHEN plant-configured = abap_true THEN nmin( val1 = 2 val2 = open ) ELSE 2 ).
      IF command IS INITIAL.
        answer = `Choose a supported prompt. No changes were made.`.
      ELSEIF command = `PICK` AND amount <= 0.
        answer = `All remaining units are covered.`.
      ELSE.
        proposal = command.
        answer = |Preview / { command }{ COND string( WHEN command = `PICK` THEN | / { plant-stock } to { plant-stock - amount } units| ) } / { name }|.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD copilot_event.
    result = abap_true.
    CLEAR notice.
    CASE key.
      WHEN `COPILOT_ASK`.
        copilot_ask( ).
      WHEN `COPILOT_PROMPT`.
        DATA(ideas) = prompts( ).
        DATA(number) = CONV i( ui->get_event_arg( ) ).
        question = VALUE #( ideas[ number ] OPTIONAL ).
        copilot_ask( ).
      WHEN `COPILOT_CANCEL`.
        CLEAR: proposal, suggested.
        answer = `Cancelled.`.
      WHEN `COPILOT_CONFIRM`.
        DATA(command) = proposal.
        CLEAR proposal.
        IF command IS INITIAL.
          RETURN.
        ENDIF.
        IF plant <> frame.
          answer = `The warehouse changed. Preview the action again.`.
          RETURN.
        ENDIF.
        answer = refuse( command = command amount = lines( suggested ) ).
        IF answer IS INITIAL.
          record( command = command amount = lines( suggested ) ).
          IF command = `LOAD`.
            cargo = suggested.
            vehicle = `Trailer`.
          ENDIF.
          answer = |Confirmed / { command } / Stock { plant-stock }|.
        ENDIF.
        CLEAR suggested.
      WHEN OTHERS.
        result = abap_false.
    ENDCASE.
  ENDMETHOD.

  METHOD copilot_view.
    feedback( box ).
    DATA(desk) = panel( parent = box title = `Ask about W100` ).
    text_line( parent = desk val = `The answers come from rules in ABAP. Every posting needs a confirmation.` ).
    DATA(bar) = row( desk ).
    bar->tag( `Input`
        )->a( n = `value` v = ui->_bind( question )
        )->a( n = `maxLength` v = `128`
        )->a( n = `width` v = `24rem`
        )->a(
n = `submit` v = ui->_event( `COPILOT_ASK` )
        )->a( n = `class` v = `sapUiTinyMarginEnd` ).
    button( parent = bar key = `COPILOT_ASK` title = `Ask` primary = abap_true ).
    desk->tag( `Title` )->a( n = `text` v = ui->_bind( answer ) )->a( n = `level` v = `H4` )->a( n = `wrapping` v = `true` )->a( n = `class` v = `sapUiSmallMarginTopBottom` ).
    bar = row( desk ).
    DATA(shown) = |\{= ${ ui->_bind( val = proposal path = abap_true ) } !== '' \}|.
    bar->tag( `Button` )->a( n = `text` v = `Confirm` )->a( n = `type` v = `Emphasized` )->a( n = `visible` v = shown )->a( n = `press` v = ui->_event( `COPILOT_CONFIRM` ) )->a(
        n = `class` v = `sapUiTinyMarginEnd` ).
    bar->tag( `Button` )->a( n = `text` v = `Cancel` )->a( n = `visible` v = shown )->a( n = `press` v = ui->_event( `COPILOT_CANCEL` ) ).
    DATA(ideas) = row( panel( parent = box title = `Try a prompt` ) ).
    LOOP AT prompts( ) INTO DATA(prompt).
      DATA(number) = sy-tabix.
      ideas->tag( `Button` )->a( n = `text` t = prompt )->a( n = `press` v = ui->_event( val = `COPILOT_PROMPT` arg = |{ number }| ) )->a(
          n = `class` v = `sapUiTinyMarginEnd sapUiTinyMarginBottom` ).
    ENDLOOP.
  ENDMETHOD.

  METHOD drawing_url.
    " A # would end the address: it is written as %23.
    result = replace( val = |data:image/svg+xml,<svg xmlns="http://www.w3.org/2000/svg" width="480" height="270" viewBox="0 0 480 270">{ shapes }</svg>|
                      sub = `#` with = `%23` occ = 0 ).
  ENDMETHOD.

  METHOD flange.
    DATA(shapes) = `<rect width="480" height="270" fill="#e9f2fb"/><circle cx="240" cy="135" r="116" fill="#334966"/>` &&
        `<circle cx="240" cy="135" r="111" fill="#839bb4"/><circle cx="240" cy="135" r="102" fill="#b6cbda"/>` &&
        `<circle cx="240" cy="135" r="67" fill="#7896ad"/><circle cx="240" cy="135" r="59" fill="#394f61"/>` &&
        `<circle cx="240" cy="135" r="49" fill="#e9f2fb"/><g fill="#284260">` &&
        `<circle cx="325" cy="135" r="9"/><circle cx="300" cy="195" r="9"/><circle cx="240" cy="220" r="9"/>` &&
        `<circle cx="180" cy="195" r="9"/><circle cx="155" cy="135" r="9"/><circle cx="180" cy="75" r="9"/>` &&
        `<circle cx="240" cy="50" r="9"/><circle cx="300" cy="75" r="9"/></g>`.
    IF scratched = abap_true.
      shapes = shapes && `<polyline points="277,38 272,76 292,70 281,96" fill="none" stroke="#111111" stroke-width="4"/>`.
    ENDIF.
    result = drawing_url( shapes ).
  ENDMETHOD.

  METHOD parcels.
    DATA(shapes) = `<rect width="480" height="270" fill="#eff5fc"/>`.
    DO 6 TIMES.
      DATA(left) = 26 + ( ( sy-index - 1 ) MOD 3 ) * 150.
      DATA(top) = 24 + ( ( sy-index - 1 ) DIV 3 ) * 124.
      shapes = shapes && |<rect x="{ left }" y="{ top }" width="124" height="94" fill="#b0763e"/>| &&
          |<rect x="{ left }" y="{ top }" width="124" height="86" fill="#da9c5e"/>| &&
          |<rect x="{ left + 52 }" y="{ top }" width="20" height="86" fill="#f1ca94"/>| &&
          |<rect x="{ left + 9 }" y="{ top + 52 }" width="32" height="22" fill="#ffffff"/>|.
      IF marked = abap_true AND sy-index = 2.
        shapes = shapes && |<rect x="{ left + 82 }" y="{ top + 12 }" width="30" height="30" fill="#d51a30"/>|.
      ENDIF.
    ENDDO.
    result = drawing_url( shapes ).
  ENDMETHOD.

  METHOD quality_open.
    CLEAR: regions, examined, notice, master.
    IF tab = `VISION`.
      master = flange( abap_false ).
      picture = flange( abap_true ).
    ELSE.
      picture = parcels( abap_true ).
    ENDIF.
    quality_show( ).
  ENDMETHOD.

  METHOD quality_show.
    DATA(lot) = COND #( WHEN plant-lot IS INITIAL THEN `W100` ELSE plant-lot ).
    DATA(status) = COND #( WHEN plant-hold = abap_true THEN `On hold` WHEN plant-inspected = abap_true THEN `Released` ELSE `Open` ).
    DATA(marked) = REDUCE i( INIT n = 0 FOR region IN regions WHERE ( marked = abap_true ) NEXT n = n + 1 ).
    figures = COND #( WHEN tab = `VISION` THEN VALUE #(
        ( col1 = `Changed regions` col2 = COND #( WHEN examined = abap_true THEN |{ lines( regions ) }| ELSE `-` ) )
        ( col1 = `Result` col2 = COND #( WHEN examined = abap_false THEN `Waiting` WHEN regions IS INITIAL THEN `Pass` ELSE `Review` ) )
        ( col1 = `Inspection lot` col2 = lot ) ( col1 = `Lot status` col2 = status ) )
      ELSE VALUE #(
        ( col1 = `Parcels` col2 = COND #( WHEN examined = abap_true THEN |{ lines( regions ) }| ELSE `-` ) )
        ( col1 = `Marked` col2 = COND #( WHEN examined = abap_true THEN |{ marked }| ELSE `-` ) )
        ( col1 = `Inspection lot` col2 = lot ) ( col1 = `Lot status` col2 = status ) ) ).
  ENDMETHOD.

  METHOD quality_event.
    result = abap_true.
    CASE key.
      WHEN `QM_SCRATCH` OR `QM_CLEAN` OR `QM_MARKED` OR `QM_PLAIN`.
        CLEAR: regions, examined, notice.
        picture = SWITCH #( key WHEN `QM_SCRATCH` THEN flange( abap_true ) WHEN `QM_CLEAN` THEN flange( abap_false )
                                WHEN `QM_MARKED` THEN parcels( abap_true ) ELSE parcels( abap_false ) ).
      WHEN `QM_FOUND`.
        " The control has written what it found into the bound table.
        examined = abap_true.
        DATA(marked) = REDUCE i( INIT n = 0 FOR region IN regions WHERE ( marked = abap_true ) NEXT n = n + 1 ).
        notice = COND #( WHEN tab = `COUNT` THEN |{ lines( regions ) } parcels counted, { marked } marked. Scan to post the result.|
                         WHEN regions IS INITIAL THEN `No deviation from the reference. The lot can be released.`
                         ELSE |Regions that differ from the reference: { lines( regions ) }. Hold the lot or inspect a clean part.| ).
      WHEN `QM_ERROR`.
        notice = ui->get_event_arg( ).
      WHEN `QM_HOLD`.
        record( `HOLD` ).
        notice = `Lot held. Picking and dispatch are blocked.`.
      WHEN `QM_RELEASE`.
        IF examined = abap_true AND regions IS INITIAL.
          record( `RELEASE` ).
          notice = `Inspection passed. The lot is released.`.
        ELSE.
          notice = `Inspect a clean part before releasing.`.
        ENDIF.
      WHEN `QM_SCAN`.
        marked = REDUCE i( INIT n = 0 FOR region IN regions WHERE ( marked = abap_true ) NEXT n = n + 1 ).
        IF examined = abap_false OR regions IS INITIAL.
          notice = `No parcels detected. Try the sample.`.
        ELSEIF marked = 0.
          notice = `No red markers. Existing holds require manual review.`.
        ELSEIF plant-configured = abap_false.
          notice = `Markers detected. Release a sales order before creating a notification.`.
        ELSE.
          record( command = `HOLD` amount = marked ).
          notice = `Quality notification recorded for this lot. Shipping blocked until manual release.`.
        ENDIF.
      WHEN OTHERS.
        result = abap_false.
        RETURN.
    ENDCASE.
    quality_show( ).
  ENDMETHOD.

  METHOD quality_view.
    feedback( box ).
    DATA(desk) = panel( parent = box title = COND #( WHEN tab = `VISION` THEN `Surface inspection` ELSE `Parcel check / W100` ) ).
    metrics( desk ).
    DATA(bar) = row( desk ).
    IF tab = `VISION`.
      button( parent = bar key = `QM_SCRATCH` title = `Scratched part` primary = abap_true ).
      button( parent = bar key = `QM_CLEAN` title = `Clean part` ).
      button( parent = bar key = `QM_HOLD` title = `Hold lot` ).
      button( parent = bar key = `QM_RELEASE` title = `Release lot` ).
    ELSE.
      button( parent = bar key = `QM_MARKED` title = `Marked sample` ).
      button( parent = bar key = `QM_PLAIN` title = `Clean sample` ).
      button( parent = bar key = `QM_SCAN` title = `Scan and flag damage` primary = abap_true ).
    ENDIF.
    z2ui5_cl_cci_img_inspect=>render( view = desk src = ui->_bind( picture ) regions = ui->_bind( regions )
        reference = COND #( WHEN tab = `VISION` THEN ui->_bind( master ) )
        mode = COND #( WHEN tab = `VISION` THEN z2ui5_cl_cci_img_inspect=>cs_mode-compare ELSE z2ui5_cl_cci_img_inspect=>cs_mode-count )
        title = COND #( WHEN tab = `VISION` THEN `Flange with the regions that differ from the reference` ELSE `Parcels, numbered, marked ones in red` )
        width = `40rem` inspect = ui->_event( `QM_FOUND` ) error = ui->_event( val = `QM_ERROR` arg = `${$parameters>/message}` ) ).
    text_line( parent = desk val = COND #( WHEN tab = `VISION`
        THEN `The picture is compared with the reference in 10 x 10 pixel regions in the browser. ABAP gets the regions and decides about the lot.`
        ELSE `Brown boxes on a light surface are counted in the browser, a red sticker marks damage. ABAP gets the list and posts the quality notification.` ) ).
  ENDMETHOD.

  METHOD pump.
    result = `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='560' height='160'>` &&
      `<rect width='560' height='160' fill='%23edf3f7'/><path d='M100 78H458' stroke='%23849ab0' stroke-width='9'/>` &&
      `<rect x='32' y='42' width='134' height='72' rx='13' fill='%2329637f'/>` &&
      `<path d='M55 49v58m24-58v58m24-58v58m24-58v58m24-58v58' stroke='%2379b8cb' stroke-width='8'/>` &&
      `<circle cx='268' cy='78' r='28' stroke='%23d68028' fill='none' stroke-width='15'/>` &&
      `<path d='M456 78V31h50' fill='none' stroke='%2329637f' stroke-width='24'/>` &&
      `<circle cx='448' cy='78' r='46' fill='%2329637f'/><circle cx='448' cy='78' r='25' fill='%239ad1df'/>` &&
      `<g font-family='sans-serif' font-size='15' text-anchor='middle' fill='%23193449'>` &&
      `<text x='99' y='147'>Motor</text><text x='268' y='147'>Seal</text><text x='448' y='147'>Casing</text></g></svg>`.
  ENDMETHOD.

  " Generated warehouse panorama from custom-controls sample 51. See vendor/.
  METHOD photo_base64.

    " in parts: one statement of the whole photo is too long for abaplint
    result = concat_lines_of( VALUE string_table(
      ( `/9j/4AAQSkZJRgABAQAAAQABAAD/4gHYSUNDX1BST0ZJTEUAAQEAAAHIAAAAAAQwAABtbnRyUkdCIFhZWiAH4AABAAEAAAAAAABhY3NwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAA9tYAAQAAAADTLQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA` )
      ( `AAAAAAAAAAAAAAAAAAAAAAAAAAlkZXNjAAAA8AAAACRyWFlaAAABFAAAABRnWFlaAAABKAAAABRiWFlaAAABPAAAABR3dHB0AAABUAAAABRyVFJDAAABZAAAAChnVFJDAAABZAAAAChiVFJDAAABZAAAAChjcHJ0AAABjAAAADxtbHVjAAAAAAAAAAEAAAAMZW5VUwAA` )
      ( `AAgAAAAcAHMAUgBHAEJYWVogAAAAAAAAb6IAADj1AAADkFhZWiAAAAAAAABimQAAt4UAABjaWFlaIAAAAAAAACSgAAAPhAAAts9YWVogAAAAAAAA9tYAAQAAAADTLXBhcmEAAAAAAAQAAAACZmYAAPKnAAANWQAAE9AAAApbAAAAAAAAAABtbHVjAAAAAAAAAAEAAAAM` )
      ( `ZW5VUwAAACAAAAAcAEcAbwBvAGcAbABlACAASQBuAGMALgAgADIAMAAxADb/2wBDAAoHBwgHBgoICAgLCgoLDhgQDg0NDh0VFhEYIx8lJCIfIiEmKzcvJik0KSEiMEExNDk7Pj4+JS5ESUM8SDc9Pjv/2wBDAQoLCw4NDhwQEBw7KCIoOzs7Ozs7Ozs7Ozs7Ozs7Ozs7` )
      ( `Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozv/wAARCAIABAADASIAAhEBAxEB/8QAGwABAQADAQEBAAAAAAAAAAAAAAIBBAUGAwf/xABREAACAQMBAAwICggFAwIHAAAAEQECAwQFBhITITEyQVFxc5GxFBUzNWFyktEiJTZCUlNUVYGhFiM0YrLBwuEkJkOC` )
      ( `k3Sj0mNkB0WDorTw8f/EABkBAQADAQEAAAAAAAAAAAAAAAACAwQBBf/EADoRAAIBAwAHBQYFAwQDAAAAAAABAgMEERIhMUFRcbETMjNhwRQ0UoGRoQUiQnLRgrLhIyRDU2Ki8P/aAAwDAQACEQMRAD8A4yCKQRYQJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRS` )
      ( `CAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCA` )
      ( `JQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCALQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQ` )
      ( `RaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRa` )
      ( `CAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCALQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCA` )
      ( `JQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQ` )
      ( `RSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCALQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRa` )
      ( `CAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCA` )
      ( `IQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCALQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQ` )
      ( `RSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRS` )
      ( `CAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCALQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCA` )
      ( `IQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQ` )
      ( `RaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCALQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRS` )
      ( `CAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCA` )
      ( `JQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCALQR6Lx3pH3Ha7Y9w8d6R9x2u2PcQy+B3HmedQR6Lx3pH3Ha7Y9xr52qadk4ddmxpVuxcqSuRMON+J5juXwGDioItBEjhCCPrammi9RXXRt6aaomaeeOY7vjvSPuO12x7iLbW46edQR6Lx3pH3Ha7Y9w8d6R9x2` )
      ( `u2Pccy+Ax5nnUEei8d6R9x2u2PcPHekfcdrtj3DL4DHmedQR6Lx3pH3Ha7Y9w8d6R9x2u2PcMvgMeZ51BHQ1PLxsy9RXi4dOLTTSpppW/POaSJI4Qgi0bumZeNh3q68rDpyqaqVFNS3p5wwc9BHovHekfcdrtj3Dx3pH3Ha7Y9xHL4HceZ51BHovHekfcdrtj3Dx3pH3` )
      ( `Ha7Y9wy+Ax5nnUEei8d6R9x2u2PcPHekfcdrtj3DL4DHmedQR6Lx3pH3Ha7Y9x5jH1GzqGRkTZtVW4or4sreczvR2E4qUk3jUjjaTxk+qCLQQBCCPhpup+DbKqrWTajIxqaJ/U1RCe1jf4D1PjvSPuO12x7iVSEqePNZORalk86gj0XjvSPuO12x7jzOyTUMS/rmk3LG` )
      ( `BTYt27kTct0zCuRto4d47Rg6k9HYJvRWT6II9F470j7jtdse4eO9I+47XbHuKcvgSx5nnUEfbZdq2Jd0eKcLAjDu7rTO6W6lKU729BuRqeDf0OzYo02ii/NqiJvuHMwnPBy7/aWuDVNT4sjlaTic1BFo+eRc3DGuXtrttpTNSfCiKWXhHXqMoIjS8ynKtWsmuzG1ivfo` )
      ( `bcRJ6Xx3pH3Ha7Y9wmpQei0ItNZPOoI9F470j7jtdse4eO9I+47XbHuIZfA7jzPOoI9F470j7jtdse4eO9I+47XbHuGXwGPM86gj0XjvSPuO12x7h470j7jtdse4ZfAY8zzqCOhqeXjZl6ivFw6cWmmlTTSt+ec0kSRwhBFo3dMy8bDvV15WHTlU1UqKalvTzhg56CPR` )
      ( `eO9I+47XbHuHjvSPuO12x7iOXwO48zzqCPReO9I+47XbHuHjvSPuO12x7hl8BjzPOoI9F470j7jtdse4eO9I+47XbHuGXwGPM86gj0XjvSPuO12x7jhXZprvV10UbSmqqZinmjmOpt7gfJBFoIkcIQR2sHVNOxsOizf0q3fuUt3JmHO/M8xseO9I+47XbHuI5fA7g86g` )
      ( `j0XjvSPuO12x7h470j7jtdse45l8BjzPOoI9F470j7jtdse4eO9I+47XbHuGXwGPM86gj0XjvSPuO12x7jXztU07Jw67NjSrdi5UlciYcb8TzHcvgMHFQRaCJHCEEfW1NNF6iuujb001RM088cx3fHekfcdrtj3EW2tx086gj0XjvSPuO12x7h470j7jtdse45l8BjzP` )
      ( `OoI9F470j7jtdse4eO9I+47XbHuGXwGPM86gj0XjvSPuO12x7h470j7jtdse4ZfAY8zzqCOhqeXjZl6ivFw6cWmmlTTSt+ec0kSRwhBFo3dMy8bDvV15WHTlU1UqKalvTzhg56CPReO9I+47XbHuHjvSPuO12x7iOXwO48zzqCPReO9I+47XbHuHjvSPuO12x7hl8Bjz` )
      ( `POoI9F470j7jtdse4eO9I+47XbHuGXwGPM86gj0XjvSPuO12x7jzGPqNnUMjImzaqtxRXxZW85nejsJxUpJvGpHG0njJ9UEWggCEEfDTdT8G2VVWsm1GRjU0T+pqiE9rG/wHqfHekfcdrtj3EqkJU8eayci1LJ51BHovHekfcdrtj3HmdkmoYl/XNJuWMCmxbt3Im5bp` )
      ( `mFcjbRw7x2jB1J6OwTeisn0QR6Lx3pH3Ha7Y9w8d6R9x2u2PcU5fAljzPOoI+2y7VsS7o8U4WBGHd3Wmd0t1KUp3t6DcjU8G/odmxRptFF+bVETfcOZhOeDl3+0tcGqanxZHK0nE5qCLR88i5uGNcvbXbbSmak+FEUsvCOvUZQRGl5lOVatZNdmNrFe/Q24iT0vjvSPu` )
      ( `O12x7hNSg9FoRaayedQR6Lx3pH3Ha7Y9w8d6R9x2u2PcQy+B3HmedQR6Lx3pH3Ha7Y9w8d6R9x2u2PcMvgMeZ51BHovHekfcdrtj3Dx3pH3Ha7Y9wy+Ax5nnUEdDU8vGzL1FeLh04tNNKmmlb885pIkjhCCLRu6Zl42HerrysOnKpqpUU1LennDBz0Eei8d6R9x2u2Pc` )
      ( `PHekfcdrtj3Ecvgdx5nnUEei8d6R9x2u2PcPHekfcdrtj3DL4DHmedQR6Lx3pH3Ha7Y9w8d6R9x2u2PcMvgMeZ51BHovHekfcdrtj3HCuzTXerroo2lNVUzFPNHMdTb3A+SCLQRI4Qgi0EAQgi0EAWgikEASgikEASgikEASgikEASgikEASgikEASgikEASgikEASgi` )
      ( `kEASgjS1jLu4WFF2zMRVt4jfh85t49VVzGtXKuNVREz2E3BqCnuZzSWcFI+GdcrsYN+7blV0W6qo6Yg2Ua2pR8V5fU1/wyRj3kHsNbRcq7m6dTfvTE1zVMTMQjoI5Wxjf0en16jronVSVRpHIa4olHE2Px+vzfXjvqO6jibHY/X53rx31FtLwany6kJ9+PzOygikEZi0` )
      ( `4VEf5ruep/TB20caiP8ANtz1P6YO2jTc/o/aiqlv5slHE1mPjTA9eP4oO6jia1Hxpp/rx/FAtPF+T6Ct3TsoIpBGYtORsij4tjrI7pN/Ej/B2Orp7jS2Rx8WR1kd0m/hx/grHV09xpl7vHmypeIz6I1tRj4uyeqq7jbRrajHxbk9VV3FNPvrmWS7rNTQI+KqPWq7zpI5` )
      ( `+x+Pimj1qu86SJ3Hiy5sjT7iJRx9Cu3bt7Mi5crrimqFtqplcJ2kcTY7H6/O9eO+onSX+jU+XU5Lvx+Z2UEUgjMWEoI49Fdf6VXKNtO12nFe9xYO0iypT0MeaTIxlpZJQRSCKyRKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQ` )
      ( `BKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCKQQBKCNLWMu7hYUXbMxFW3iN+Hzm3j1VXMa1cq41VETPYTcGoKe5nNJZwUj45ldVnDvXaN6qiiZjpRsI1tRj4tyeqq7jkFmSQlsZ8dJyLmXgU3rsxNczMb0LlN1HP2Px8U0etV3nSROukqskuJGm8xTZKOJsfj9fm+vHfUd` )
      ( `1HE2Ox+vzvXjvqLKXg1Pl1Iz78fmdlBFIIzFpwqI/wA13PU/pg7aONRH+bbnqf0wdtGm5/R+1FVLfzZKOJrMfGmB68fxQd1HE1qPjTT/AF4/igWni/J9BW7p2UEUgjMWnI2RR8Wx1kd0m/iR/g7HV09xpbI4+LI6yO6Tfw4/wVjq6e40y93jzZUvEZ9Ea2ox8XZPVVdx` )
      ( `to1tRj4tyeqq7imn31zLJd1mpoEfFVHrVd50kc/Y/HxTR61XedJE7jxZc2Rp9xEo4+hXbt29mRcuV1xTVC21UyuE7SOJsdj9fnevHfUTpL/RqfLqcl34/M7KCKQRmLCUEceiuv8ASq5Rtp2u04r3uLB2kWVKehjzSZGMtLJKCKQRWSJQRSCAJQRSCAJQRSCAJQRSCAJQ` )
      ( `RSCAJQRSCAJQRSCAJQRSCALQRaCOHSEEWggCEEWggCEEWggCEEWggCEEWggCEEWggCEa2RnWMW9as3apiu7KpiIfKjcRwddj420714/igvoQVSei/MrqScY5R20EWgigsONslj4rjrI7pOhhx/grHV09xobJ4+Ko62O6To4Uf4HH6qnuNUvd482UrxGfRGvqFL03Kj/0` )
      ( `a+6TbR8M6l6fk9VV3SZ495Fr2HK2K7+j9Fyr+R2UcTYtXTb0edvO1d2qYccMKDr1ZVEcETJC6uaNOrLSktpbQtq1SK0Ys+iOFscj9fn+vT31HX3e7VxLf5M4+gRXVXmbnvVbpG2/NfzFG7jKhVcE3s3eZKpaTjVgptLOd/kd5CVHDKPj4Peq41z85Mxh89f5GPt677tL` )
      ( `6tF/YUF3qv0TOPbmP0tu1Peijfn/AGwdrdbcfPg4lq3EbK71pyptxE+zEnc8Ft809psu5XOYaKXdW0ooRtcS0m9r2E7ta+l+RxdYqpuargbSWqnPbB3PBrX0fzOJrVFNvVtPiiE64ie2BZe1dr+bR2PjwYuPZdD8ultXDidnd7f0vyG7WvpfkX4Pa+h+Y8GtfR/OTH/v` ) ) ).

    result = result && concat_lines_of( VALUE string_table(
      ( `P/H7l/8Asv8Ay+xx9kdyirTIimpzukd0nRxKqacOzTNURMW6YmJn0HP2SWaLemRVTCndI5fRJ0MbHpu4tm5My6qKZldBsnK5VtDUm8v0KIxtXWlraWEfeFPBMSa+pR8WZPVVdx9Jw45K57DW1HHro07ImLjiLdT7DPSrV1UipU963osnRt3BuNT6pny2PR8UUetV3nTR` )
      ( `ydDi74qtTa4HL6WdDdb9PGtv8Cy5u4xrzUota3u1EaNnKVOLjJPVszrPsjhbHI/X5/r099R2IyqfnUzByNjk0xezqqpiIqrhTP4+80W9zSqUKjjLh1Ka1tWp1IqUeJ3EEXERPAEQInn7cf5vuep/TB3UcS3H+cbvqf0wd5Gq5/R+1FNLfzZCObqWoXsTOxLFuKJpvVKr` )
      ( `bRv8MRvHVRwddj420714/igjbRUqmH59DtVtRyjtoItBGctIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIQRaCAIRrZGdYxb1qzdqmK7sqmIh8qNxHB12PjbTvXj+KC+hBVJ6L8yupJxjlHbQRaCKCw42yWP` )
      ( `iuOsjuk6GHH+CsdXT3Ghsnj4qjrY7pOjhR/gcfqqe41S93jzZSvEZ9Ea2pR8WZPVVdxuI1dTj4ryuqq7iin31zLJd1mnsej4oo9arvOmjl7H66LekW9vK+FV3nQqyqI4ImSF3c0YVpaUltZbb21apBaMWfRHC2OR+vz/AF6e+o6+73auJb/JnH0CK6q8zc96rdI235r+` )
      ( `ZyjdxlQquCb2bvMnUtJxqwU2lnO/yO8hKjhlHx8HvVca5+cmYw+ev8jH29d92l9Wi/sKC71X6Js49uY/S27U96KN+f8AbB2t1tx8+DiWrcRsrvWnKm3ET7MSdzwW3zT2my7lc5hopd1bSihG1xLSb2vYTu1r6X5HF1iqm5quBtJaqc9sHc8GtfR/M4mtUU29W0+KITri` )
      ( `J7YFl7V2v5tHY+PBi49l0Py6W1cOJ2d3t/S/Ibta+l+Rfg9r6H5jwa19H85Mf+8/8fuX/wCy/wDL7HH2R3KKtMiKanO6R3SdHEqppw7NM1RExbpiYmfQc/ZJZot6ZFVMKd0jl9EnQxsem7i2bkzLqopmV0GycrlW0NSby/QojG1daWtpYR94U8ExJr6lHxZk9VV3H0nD` )
      ( `jkrnsNbUceujTsiYuOIt1PsM9KtXVSKlT3reiydG3cG41PqmfLY9HxRR61XedNHJ0OLviq1NrgcvpZ0N1v08a2/wLLm7jGvNSi1re7URo2cpU4uMk9WzOs+yOFscj9fn+vT31HYjKp+dTMHI2OTTF7OqqmIiquFM/j7zRb3NKpQqOMuHUprW1anUipR4ncQRcRE8ARAi` )
      ( `eftx/m+56n9MHdRxLcf5xu+p/TB3karn9H7UU0t/NkI5upahexM7EsW4omm9UqttG/wxG8dVHB12PjbTvXj+KCNtFSqYfn0O1W1HKO2gi0EZy0hBFoIAhBFoIAhBFoIAhBFoIAhBFoIAhBFoIAhBFoIAtBG74pz/ALJd9kxXpmbboqrrxblNNMOZmngg5lDBpoIpBHQS` )
      ( `gikEASgikEASgj627Vd65Fu3TNVVXBEcpseKc/7Jd9kZQNJBG74pz/sl32R4pz/sl32TmUMHDp1OmrWKtO3KXTD2+29ETwfib6OJNm5Y2c3rV2iaK4oh0zwx8CDuo0VoRjo43pMrg2854ko8/r0fG+m+vH8UHokef1+PjjTfXj+KCdp4vyfQjW7h3kEfO5k2re9tttPN` )
      ( `B8t1yL3k6NpTzyeZO6pxeitb4LWb4WtSS0nqXF6jn7KIWlR1sd0m5j5FFrDs0TEzVFumJj0o52yTHqt6ZFyuvbVbpEflJ3dMwbuRg2rtqxNc7nTNVURwTMGio687aDjiOt7db3fIriqEK0tLMtS2aka265Fzydvaxznxy8a7Xh3puXP9Ore4eQ6lVqqiVVG/HpNXKric` )
      ( `W9ERw0Vdxg7OkpJ1ajl8/RGrt6mMUoKPy1/VnG2K005Oku5D3O5NELmUT/M7tNqini0xH4HH2M2osaLbqomf1tU11Pn4P5QblddU1S6pnf5y24rUIVp6MNeWV04Vp04qUtWDcmqmnhqiPxOJsYtVVXM+uI+DNyIie33wbh8divkMzr/5FlO7k7eq0vh6lU7dKrBN8Ts7` )
      ( `lPPBFz4Erh3jYNe/x46DzXd1XvNSoQ4HBsUxVsuyap4abUTHZTH8zr3btVCS3zk43yry+pj+k6d/5prva1TShr/THoVW9OGJat7MeEXOeOw5ed+v13Tqbm/G36OWDoHOyPP+neucsas3WeW9kujO3NOCp7N66nptzp5iblFNNEzEb59CbvkpMPbVPiZf2cOB5/ZNMzpc` )
      ( `dbHdJ07P6rHoop34ooiIfog5eyXzXHWx3SdSPJR6puqVqitKbT3y9DPGnB1pLG5epiMrno/M19RyKatMyY2sw7VXcZNfP835HV1dxXQuavaxTe9FlShT0G8H22O2a40W1MxxpqmO06W0mOQ1dj/mPG9Wf4pOiX3N5NV5pre+pTSt4unF53I1qrdNXGpiemDz+x21Teu5` )
      ( `1FTVNyJhel+479yZ3Spc5xNjnwfDK44arqn8P/6XUq9Kpb1dOPw9SMoVKdWGhLidScOqmXbuLpG2yrXDTt47T6VZO0qU09kn0ov2q5W2U+neMUadD/im4/P+TU69b/lipfL+Dz1i5E7LLt2qNrEUb/o+DEHoaaqK4dNUScOKHs0vUVKYm3D33E/AiTsV4NLduqaJPSun` )
      ( `cQcMYktFeT2fQx0Vbz0tJuLy/NfyfZHn9ej430314/ig6/8AirPDG6UnF1i9F7VtOmKZpmmuHE+tBKxuYyraMk08PbyOXNtKNPSi01q2cz0aCKhTDiXARwrONskuXLOmRVbrqoq3SIdMqeCTo4bqwrFUzMzNumZmeg52yqPimOtp7pOxpWHkZOn2JsWa7kU2qHtYa3jT` )
      ( `LHs8X5sqXiMwgjd8U5/2S77I8U5/2S77Jlyi3BpII3fFOf8AZLvsmvctV2bk27lM01U8MTyHcoHyQRSCAJQRSCAJQRSCAJQRuUaZm3KKa6MW5VTVDiYp4YM+Kc/7Jd9k5lDBpII3fFOf9ku+yYr0zNt0VV14tymmmHMzTwQMoYNNBFII6CUEUggCUEUggCUEfW3arvXI` )
      ( `t26Zqqq4IjlNjxTn/ZLvsjKBpII3fFOf9ku+yPFOf9ku+ycyhg4dOp01axVp25S6Ye323oieD8TfRxJs3LGzm9au0TRXFEOmeGPgQd1GitCMdHG9JlcG3nPElHn9ej430314/ig9Ejz+vx8cab68fxQTtPF+T6Ea3cO8gj53Mm1b3tttp5oPluuRe8nRtKeeTzJ3VOL0` )
      ( `VrfBazfC1qSWk9S4vUc/ZRC0qOtjuk3MfIotYdmiYmaot0xMelHO2SY9VvTIrrr21W6RH5Sd3TMG7kYNq7asTXO50zVVEcEzBoqOvO2g44jre3W93yK4qhCtLSzLUtmpGtuuRc8nb2sc5rajj3Z03JquXOC1VK/A69VqqiVVG/HpNDVK4nS8qIj/AEqu4x06dPtI9pUc` )
      ( `nlb/AERolXnoNU4KKxw1/Vmlsfs0XdJt1Vw5iZj8zrU2qKeLTEfgc3QY2mjWdryuZ7ZPtXXVNUuqZ3+clc1qEK89GGvL6kKUK06UVKWrCNyaqaeGqI/E4mxi1VVcz64j4M3IiJ7ffBuHx2K+QzOv/kWU7uTt6rS+HqVzt0qsE3xOzuU88EXPgSuHeNg17/HjoPNd3Ve8` )
      ( `1KhDgcGxTFWy7JqnhptRMdlMfzOvdu1UJLfOTjfKvL6mP6Tp3/mmu9rVNKGv9MehVb04Ylq3sx4Rc547Dl536/XdOpub8bfo5YOgc7I8/wCneucsas3WeW9kujO3NOCp7N66nptzp5iblFNNEzEb59CbvkpMPbVPiZf2cOB5/ZNMzpcdbHdJ07P6rHoop34ooiIfog5e` )
      ( `yXzXHWx3SdSPJR6puqVqitKbT3y9DPGnB1pLG5epiMrno/M19RyKatMyY2sw7VXcZNfP835HV1dxXQuavaxTe9FlShT0G8H22O2a40W1MxxpqmO06W0mOQ1dj/mPG9Wf4pOiX3N5NV5pre+pTSt4unF53I1qrdNXGpiemDz+x21Teu51FTVNyJhel+479yZ3Spc5xNjn` )
      ( `wfDK44arqn8P/wCl1KvSqW9XTj8PUjKFSnVhoS4nUnDqpl27i6Rtsq1w07eO0+lWTtKlNPZJ9KL9quVtlPp3jFGnQ/4puPz/AJNTr1v+WKl8v4PPWLkTssu3ao2sRRv+j4MQehpqorh01RJw4oezS9RUpibcPfcT8CJOxXg0t26pok9K6dxBwxiS0V5PZ9DHRVvPS0m4` )
      ( `vL81/J9kef16PjfTfXj+KDr/AOKs8MbpScXWL0XtW06Ypmmaa4cT60ErG5jKtoyTTw9vI5c20o09KLTWrZzPRoIqFMOJcBHCs42yS5cs6ZFVuuqirdIh0yp4JOjhurCsVTMzM26ZmZ6DnbKo+KY62nuk7GlYeRk6fYmxZruRTaoe1hreNMsezxfmypeIzCCN3xTn/ZLv` )
      ( `sjxTn/ZLvsmXKLcGkgjd8U5/2S77Jr3LVdm5Nu5TNNVPDE8h3KB8kEUggCUEUggCUEUggCUEUggDoeN9Q+1V9kGK9UzrluqivJqmmqJiY3t+DWQRzCGSEEWgjoIQRaCAIQRaCAFq5XYu03LdU0108ExyG1431D7VX2QaqCGEwbXjfUPtVfZA8b6h9qr7INVBHMIZZ56q` )
      ( `9cyNnl+5dqmuuqiHM+pB3ZUQ5mIjnk886qdmmRVRG2qi3Cjn+DSdqMS7enbZFz/bSTvKrUowhHL0V5L6krelFxc5ywsvzf0MV5lL2tqmblXo4Dhazu3jfT5vREbapREcjmIPSxRasU71MUx6OU4GtVU3dc02FvRU/wA4KbXxv9WWdT1LZsZbWklDFKONa1vbtO3RjWbM` )
      ( `Paw45ajFeVao4J20+g+N+qarcuWax53tKitGlHCNPYub0qkss0dkuRN3TYp2sRG6R3SejsxuePRbo3qIpj4McHAeX1/zfHWR3Sept+Tp6ILbipKVpTbe+XoV04RjWkkty9TJoXt+xcj92e43zRuQ7dUeiTzltNW45+x/zHjerPfJsVcerpNfY/5jxvVn+KTYq49XSX3P` )
      ( `jz5vqQo+HHkiT47FfIZnXn2PjsU8hl9eX0fdav8AT1K6vjQ+Z3jXv8eOg2DXv8eOgwF5wsb5V5fUx/SdO/8ANOZjfKvL6mP6Tp3/AJpvve9D9sehRb7Jc31PlyHOyPP+neudHkOdkef9O9cWHjPlL+1i58P5rqj1BN3yUlE3fJSYC889sl81x1sd0nUjyUeqcvZL5rjr` )
      ( `Y7pOpHko9U3VfdKfOXoZ4ePPkvU1zX1DzfkdXV3Gwa+oeb8jq6u4ooeLHmi+p3HyN7Y/5jxvVn+KTonO2P8AmLG9Wf4pOiSu/eKnN9Suj4UeSNW55SrpOJsd4mX10nbueUq6TibHeJl9dJbQ91q/09SFTxofM6N7yhEl3vKEGI1GnpUROyvKcRKsb3/2notrB53SflVl` )
      ( `9R/4HpD0bupOEoaL/THoY6MIyUsre+p86pihOeE89r68c6alv1qfag7+RxY6Tz+qRE63p0TD+FPfBfYXLlV0ZrKw+jKriioxzF41rqdicS5anbWLk+rJmnKqtztci3NM88RvFzk1UUuqNtBdN+xfjayt/kqM0FD/AIZaPk9n/wByNMpyfjR0vNbf/uZx9lNVNej01UVR` )
      ( `MbrTwdEnc0jMycTTrEWLs24qtUNcu8cHZTi0WtMi5Q4d2ImOTgk6unV1zjWqJtzFEW6Zoq54W8eq6klbwjUWtt7Na3GF04upKVN6klt1M63jfUPtVfZA8b6h9qr7INVBFeERyza8b6h9qr7INW7crv3arlyqaq6uGZ5QgjuEgQgi0EAQgi0EAQgi0EAbNGqZ1u3TRRk1` )
      ( `RTTEREb29BnxvqH2qvsg1UEcwhk2vG+ofaq+yDFeqZ1y3VRXk1TTVExMb2/BrIIYQyQgi0EdBCCLQQBCCLQQAtXK7F2m5bqmmungmOQ2vG+ofaq+yDVQQwmDa8b6h9qr7IHjfUPtVfZBqoI5hDLPPVXrmRs8v3LtU111UQ5n1IO7KiHMxEc8nnnVTs0yKqI21UW4Uc/w` )
      ( `aTtRiXb07bIuf7aSd5ValGEI5eivJfUlb0ouLnOWFl+b+hivMpe1tUzcq9HAcLWd28b6fN6IjbVKIjkcxB6WKLVinepimPRynA1qqm7rmmwt6Kn+cFNr43+rLOp6ls2MtrSShilHGta3t2nboxrNmHtYcctRivKtUcE7afQfG/VNVuXLNY872lRWjSjhGnsXN6VSWWaO` )
      ( `yXIm7psU7WIjdI7pPR2Y3PHot0b1EUx8GODgPLa/5vjrI7pPVW/J09EFtxUlK0ptvfL0K6cIxrSSW5epk5Op+bMnqqu46xydS82ZPVVdxjoeLHmupfU7j5Hy0TzPj9E98n1q49XSfLRPM+P0T3yfWrj1dJO694qc31OUPCjyRJ8divkMzrz7Hx2KeQy+vLqPutX+nqQq` )
      ( `+ND5neNe/wAeOg2DXv8AHjoMBecLG+VeX1Mf0nTv/NOZjfKvL6mP6Tp3/mm+970P2x6FFvslzfU+XIc7I8/6d650eQ52R5/071xYeM+Uv7WLnw/muqPUE3fJSUTd8lJgLzz2yXzXHWx3SdSPJR6py9kvmuOtjuk6keSj1TdV90p85ehRDx58l6mua+oeb8jq6u42DX1D` )
      ( `zfkdXV3FFDxY80XVO4+RvbH/ADHjerP8UnROdsf8xY3qz/FJ0SV37xU5vqV0fCjyRq3PKVdJxNjvEy+uk7dzylXScTY7xMvrpLaHutX+nqQqeND5nRveU/AiS73lPwIMRqNPSoidleU4iVY3v/tPRbWDzuk/KrL6j/wPSHo3dScJQ0X+mPQx0YRkpZW99T51TFCc8J57` )
      ( `X14501LfrU+1B38jix0nn9UiJ1vTomH8Ke+C+wuXKrozWVh9GVXFFRjmLxrXU7E4ly1O2sXJ9WTNOVVbna5FuaZ54jeLnJqopdUbaC6b9i/G1lb/ACVGaCh/wy0fJ7P/ALkaZTk/Gjpea2//AHM4+ymqmvR6aqKomN1p4OiTuaRmZOJp1iLF2bcVWqGuXeODspxaLWmR` )
      ( `cocO7ETHJwSdXTq65xrVE25iiLdM0Vc8LePVdSSt4RqLW29mtbjA6cXUlKm9SS26mdbxvqH2qvsgeN9Q+1V9kGqgivCOZZteN9Q+1V9kGrduV37tVy5VNVdXDM8oQR3CQIQRaCAIQRaCAIQRaCAIQRaCALQRSCAJQRSCAJQRSCAJQRSCAJQRSCAJQRSCAPNWaJq2cZFU` )
      ( `cFFqJn2aY/megmTh4/y2zuojuoO4ZfxOtNVIwT1aK6Gi0pxcXJrez45HFjpOBqnnzTumTv5HFjpOBqnnzTumTLYeM+Uv7WXXPh/NdUdW75OTXNi75OTXMSNRzNf83x1kd0nqbfk6eiDy2v8Am+Osjuk9FGZYot0/DcqOCDbWaVpTzxl6GenGUq88LcvU2DSnfiYM16jR` )
      ( `HFoqnp3jW8IuVb1FP8zze1ijcrao9xrbH/MeN6s/xSbFXHq6TQ2PzdvaXbt2J2823FUUr4O/PCdSNPyquGmI6ajXc9o689GDet7vMqo04KlFymlqR8DW2MXrdqzlxXXFLvHTp0m7865RHQ5OPsaxYybmdbmqadzuRvxHC37jVb0bh2tVaOH+XqUVpW6rU/z5Wvod6c7H` )
      ( `j58z0RJ8LuZaqqiYirg5jYjSrPLXXP4wXGmY8fNqn8TGrO6fBGjt7NcWeasXojZPlVqVNqI/hOncvxWvgpGlZx7cbNr1ja/q9zjef7sSejjCx4/0qT0LyzrylBqS7senIyW91bRUsxb/ADPrzOLt97gOdmXdprOBXEcWpo9Z4Hj/AFNHYed2Q2qLet6XFFEUxVXDUcPw` ) ) ).

    result = result && concat_lines_of( VALUE string_table(
      ( `oO2FlWjW1yWyXRi6u6EqeIwe1dUdLxlP1UdpirUZqpmncuH946Pglj6mj2R4Jj/U0dhh9gr/ABo0+2W3wP6nltkN/dNNinar9ZHL6JOnTk0zbiNrPAfHZbj2rWkRVRbimd1phx0SdPDwrF3Bx667bqqtUzMud+VBtq2dd2lOKkspy++PIzQurbt5txeGl6+ZztvB8M+q` )
      ( `J0/I6uruO7Om40/NmOio0tV02zb0rKrpmt02qp4fQZaNpcxqxbxtRfUuLWUHjK1Hy0DItU6LjU1XIiYiXE9MnTi7bq4tdM9EnF2P4MZWjWrm6bWYmqOB8pvzpNyOLdpnphC8oXCuJvQysvf5nLeVs6UU54eFuLueUq6TibHeJl9dJ1Z07Ko4qnoqOLoMXv8AF02oqqmm` )
      ( `78KIhr/9UkqKqRta2lBru9TlSFN16ahNPb0Ote8oRJi5Vcir4dMxPphE7eOY85VY7GbHbVN2s1tJ+VWX1H/gekPM6Zdot7KMqqupRNhP2T0lNyivi1xV0SejetOUP2R6Hn0IySllfqfU+eRxY6Tgap5807pk7+RxY6Tgap5807pk7YeM+Uv7WRufD+a6o6t3ycmubF3y` )
      ( `cmuYkajnbILlc6ZFE1TNO6RvfhJ6bFoi3i2rTe0oil86g8vr/m+Osjuk9XY4lPqwexTqSVvSjnU3L0POqQi6s35L1LQRSCNJQSgikEASgikEASgikEASgikEASgikEASgikEASgikEASgikEASgikEASgikEASgikEAeas0TVs4yKo4KLUTPs0x/M9BMnDx/ltndRHdQ` )
      ( `dwy/idaaqRgnq0V0NFpTi4uTW9nxyOLHScDVPPmndMnfyOLHScDVPPmndMmWw8Z8pf2suufD+a6o6t3ycmubF3ycmuYkajl6/wCb46yO6T1VvydPRB5bX/N8dZHdJ6KMyxRbp+G5UcEG2s0rSnnjL0M9OMpV54W5epsHJ1LzZk9VV3G1XqNEcWiqeneOdqGRXXp+REUw` )
      ( `tzqfYYqFWPbRWd66mqpb1Ozk2tzK0TzPj9E98n1q49XSami0ZN3SrO5U1TTETDiPTJ0I0/Kq4aYjpqL7rtHc1NGDf5n1I0KcFRi5TS1LofA1tjF63as5cV1xS7x06dJu/OuUR0OTj7GsWMm5nW5qmnc7kb8Rwt+4029G4drVWjh/l6lNaVuq1P8APla+h35zsePnzPRE` )
      ( `mvdzLVVUTEVcHMbEaVZ5a65/GC40zHj5tU/iY1Z3T4Iv7ezXFnmrF6I2T5ValTaiP4Tp3L8Vr4KRpWce3Gza9Y2v6vc43n+7Eno4wseP9Kk9C8s68pQaku7HpyMtvdW0VLMW/wAz68zi7fe4DnZl3aazgVxHFqaPWeB4/wBTR2HndkNqi3relxRRFMVVw1HD8KDthZVo` )
      ( `1tclsl0YuruhKniMHtXVHS8ZT9VHaYq1GaqZp3Lh/eOj4JY+po9keCY/1NHYYfYK/wAaNPtlt8D+p5bZDf3TTYp2q/WRy+iTp05NM24jazwHx2W49q1o8VUW4pndaYcdEnTw8Kxdwceuu26qrVMzLnflQbatnXdpTipLKcvvjyM0Lq27ebcXhpevmc7bwfDPqidPyOrq` )
      ( `7juzpuNPzZjoqNLVdNs29Kyq6ZrdNqqeH0GWjaXMasW8bUX1Li1lB4ytR8tAyLVOi41NVyImIlxPTJ04u26uLXTPRJxdj+DGVo1q5um1mJqjgfKb86Tcji3aZ6YQvKFwrib0MrL3+Zy3lbOlFOeHhbi7nlKuk4mx3iZfXSdWdOyqOKp6Kji6DF7/ABdNqKqppu/CiIa/` )
      ( `/VJKiqkbWtpQa7vU5UhTdemoTT29DrXvKfgRJi5Vcip10zE+mETt45jzlVjsZsdtU2pZNbSflVl9R/4HpDzOmXaLeyjKqrqUTYT9k9JTcor4tcVdEno3rTlD9keh59CMkpZX6n1PnkcWOk4GqefNO6ZO/kcWOk4GqefNO6ZO2HjPlL+1kbnw/muqOrd8nJrmxd8nJrmJ` )
      ( `Go52yC5XOmRRNUzTukb34SemxaIt4tq03tKIpfOoPLa/5vjrI7pPWWOJT6sHsU6klb0o51Ny9DzqkIurN+S9S0EUgjSUEoIpBAEoIpBAEoIpBAEoIpBAEoIpBAHVq0vGpomY1K1MxDW9v/mc1FoI4kwQgi0EdBCCLQQBCCLQQBCPrjWKL9+m3XdptUy/h1cEEoIA6Hin` )
      ( `F+87P5e8+GZg2ca3TVby7d6ZlbWlb3p4TWQRFJ8QeZsfLfO6iO6g7ZwKrldrZrm7Sjb1VWaYiI6KDqxY1G/wq1HSv7mL8SUnXSim/wAsehusorsm5SSWXtLyaoiiHMR0nntUu0+OtPqiXtZlo9FRo8Tv3r1VU+g4ev41rG1vSqbdKiq5Dct/Cg7+H21Z1syWFh9GLqrQ` )
      ( `VPCbbyuW03Zu13vg27cz0b5VGBl3P9Pax+9KO7taaI5KYIqv2aeG5T+EsoVhFeJP0Lfbn/x011PKbJcCvG0qLlddMzusQo6JO1hadYuYli7Xtpmu3TVMPe34NDZfkW7mjxTRMzO60zweiTdx9R3HDs2otOaLdNLmeaDfKnawtYJ61l438MmVVrmdaTTw8Ly4nawdGwb1` )
      ( `uaq71mzMSoiuImZ9O/JuxpGJTCjUrMR6Ij3nmZ1O/M71NFP4G7NyueUy+0UodxfRIk6VWXef3PNbBoUajTwq7T/M9XKjhOHsetW7WlUVUUU01VzVt6ohTUqp4ec2K+PV0l9zfLtZYiV0rZ6CyzpTctxw109p5jYrdt2cjUqrlW1iq5ERPOpq98HUOBonBlddJKldydvV` )
      ( `aXw9Tk7dKrBZ4nq5z8aPnzPRTJdvJt3aZqoaiVwHFN/B8jV638jA7yp5Gn2aByrEbbZ1k1xwUWomfZpj+Z37mTTbTpmWcDE+Web1Ed1B18j5v4mu8uqicMP9MehRQowalniz6+G0/QntPP6/dpva3pkxExtanL9ExJ1Tiav540/pnvOWNzVdbW90ujO3FGChs3rqei8Z` )
      ( `2/q6jNrUablyKNzmH6TmH1xf2mjpMftVXiaewp8D47L64q0aIX+tT3SdfFqizhWbdW/NFumJmPRBxdlvmeOtp7pOxHkY9X+RtqXVRWtN52uXoZY0YOtJeS9T6eF2uarsNXVsm1Vo+ZETLmzWt70EGrqfmzJ6qruKKF3UdSKfFFlS3goNmdi9+1a0O1TcrimZqqlT0nai` )
      ( `/Yq4LtHtQeW0jzXZ6J75N0vubySrzWN76kKVtF04vO5HfhTDiYnoPP7B7NF/UdSt13abVM3IddXBHHOpj+Qo6Dj7Ft6nOmN6ZvzvwXUbzNvVbXDqVVLfFWCzxPceKcWf/mdnsj3mnnaRhWrcVU3rN+ZlTFNMOOyTl3b92i4qa5MRm3Y4drPTBk9ppS7y+yL1RqR1xZwq` )
      ( `Ma3OzXIx4iaaJtxwT+7TJ2a9H5bd7tg4trIWzTIyKqXtbUb0erTB6KnVLE8amun8GarynaVHDSX6Y+W4jbVrqmpaL3vzNOrCzrcKJ28RzVPvOJqc3aNZwJu25pmJnemEz11rKsXuJciZ9MI87slU67pKl/rI/igjZWdNVs05bn57UyVzeTlDFSC2ry3mxVforoW/Enzj` )
      ( `fO9cwse7xrNL54hGrc0e1O/brqon078Hmys68dmH9jYri2lxj9zzOv8Am+Osjuk9ZjcWPVg81snwLuLpsV1VU1UbpEb3DwSd/TL129Ebe1NMTRFVNS3pg3RUo0aKksfml6GSaTnUcWmsL1Ozh4NnJtzVcy7dmYlbWpb/AKeE+/inF+87P5e856CNTT4mMrJsUWL9Vui7` )
      ( `TdphfDp4JPki0ESBCCLQQBCCLQQBCCLQQBCOlTpeNVREzqVqJmGt7e/M0EEcaYN+rS8amiZjUrUzENb2/wDmc1FoIJMEIItBHQQgi0EAQgi0EAQj641ii/fpt13abVMv4dXBBKCAOh4pxfvOz+XvPhmYNnGt01W8u3emZW1pW96eE1kERSfEHmbHy3zuojuoO2cCq5Xa` )
      ( `2a5u0o29VVmmIiOig6sWNRv8KtR0r+5i/ElJ10opv8sehusorsm5SSWXtLyaoiiHMR0nntUu0+OtPqiXtZlo9FRo8Tv3r1VU+g4ev41rG1vSqbdKiq5Dct/Cg7+H21Z1syWFh9GLqrQVPCbbyuW03Zu13vg27cz0b5VGBl3P9Pax+9KO7taaI5KYIqv2aeG5T+EsoVhF` )
      ( `eJP0Lfbn/wAdNdTymyXArxtKi5XXTM7rEKOiTtYWnWLmJYu17aZrt01TD3t+DQ2X5Fu5o8U0TMzutM8Hok3cfUdxw7NqLTmi3TS5nmg3yp2sLWCetZeN/DJlVa5nWk08PC8uODtYOjYN63NVd6zZmJURXETM+nfkjXdLxrOgZ9dGfZqmnHrmKaYjf+DO9wnJnU78zvU0` )
      ( `U/gZ1e5VOkZcTP8Ao1dxVRr0o1IqC3rchUp1ZRbm/ua+xOPiG169XedqVHCcXY98HQsZbziZldMn2r49XSSur1KvNKO99SFG2zTi87jpTctxw109p5jYrdt2cjUqrlW1iq5ERPOpq98HUOBonBlddJKldydvVaXw9RO3SqwWeJ6uc/Gj58z0UyXbybd2maqGolcBxDoY` )
      ( `PkavW/kYHeVPI0+zQOVYjbbOsmuOCi1Ez7NMfzO/cyabadMyzgYnyzzeojuoOvkfN/E13l1UThh/pj0KKFGDUs8WfXw2n6E9p5/X7tN7W9MmImNrU5fomJOqcTV/PGn9M95yxuarra3ul0Z24owUNm9dT0XjO39XUZtajTcuRRucw/Scw+uL+00dJj9qq8TT2FPgfHZf` )
      ( `XFWjRC/1qe6Tr4tUWcKzbq35ot0xMx6IOLst8zx1tPdJ2I8jHq/yNtS6qK1pvO1y9DLGjB1pLyXqfTwu1zVdhq6tk2qtHzIiZc2a1vegg1dT82ZPVVdxRQu6jqRT4osqW8FBszsXv2rWh2qblcUzNVUqek7UX7FXBdo9qDy2kea7PRPfJul9zeSVeaxvfUhStounF53I` )
      ( `78KYcTE9B5/YPZov6jqVuu7Tapm5Drq4I451MfyFHQcfYtvU50xvTN+d+C6jeZt6ra4dSqpb4qwWeJ7jxTiz/wDM7PZHvNPO0jCtW4qpvWb8zKmKaYcdknLu37tFxU1yYjNuxw7WemDJ7TSl3l9kXqjUjrizhUY1udmuRjxE00Tbjgn92mTs16Py273bBxbWQtmmRkVU` )
      ( `va2o3o9WmD0VOqWJ41NdP4M1XlO0qOGkv0x8txG2rXVNS0XvfmadWFnW4UTt4jmqfecTU5u0azgTdtzTMTO9MJnrrWVYvcS5Ez6YR53ZKp13SVL/AFkfxQRsrOmq2actz89qZK5vJyhipBbV5bzYqv0V0LfiT5xvneuYWPd41ml88QjVuaPanft11UT6d+DzZWdeOzD+` )
      ( `xsVxbS4x+55jX/N8dZHdJ63G4serB5vZPgXcXTYrqqpqo3SIccPBJ3tMvXb0Rt7U0xNEVU1LemDdFSjRoqSx+aXoZJpOdRxaawvU7OHg2cm3NVzLt2ZiVtalv+nhPv4pxfvOz+XvOegjU0+JjKybFFi/Vbou03aYXw6eCT5ItBEgQgi0EAQgi0EAQgi0EAQgi0EAWgjq` )
      ( `qOaAo5oAOUgjqqOaAo5oAOUgjqqOaAo5oAOUgjqqOaAo5oAOUgjqqOaAo5oAOUgjqqOaAo5oAPz+K6bWz7IuVyqabcOf9lJ269Ws08Siqrp3jiap8us/qqP4aD68hR+IXE4TjGPwroXWtGMouT4s6tjUK79dUbSmmIjpOLrVU3NkOlbff+FPJ6YN/A49fQaGr/KHS/Wn` )
      ( `vM9lWqSrPL3S6MtuKcYw1LeuqOzfmZty5NY2b3k5NblPMNZyNk3muOsjuk2qeJT0Grsm81x1kd0m1TxKeg31PdKfOXoUU/HnyXqVHDB2Djxwwdgws0M5+iQtKtx+9X/HUfSvj1dMk6PC02mP36/46iq+PV0yWV/FlzZXT7i5GDgaJwZXXSd84GicGV10mqh7tV/p6ldT` )
      ( `xofPodQ38HyNXrfyNA38HyM+t/KDCaGcrE+Web1Ed1B18j5v4nJxPlnm9RHdQdbI4KTbe96H7Y9DNb7Jc31PicTV/PGn9M952+Q4mr+eNP6Z7xYeN8pf2s7c9z5rqjoH1xf2mjpPlHCfXF/aaOkxGk1tlvmeOtp7pOxHkY9X+Rx9lvmeOtp7pOzHkY9X+Rtq+6U+cvQy` )
      ( `w8efJepqmrqfmzJ6qruNo1tT82ZPVVdxnoeLHmupbU7j5GhpHmuz0T3ybpp6R5qs9E98m4WXfvFTm+ooeFHkjp4/kKOg4+xfyeb/ANRJ2MfyFHQcfYvxM3/qJLKHutX+nqVVPGh8zqX/ACn4HzPpf8p+B8zCaThU/KjK6qO6k6RzaflRldVHdSdLkN973oftj0M9vslz` )
      ( `fU2sDylfQc/WN/ZDpfrT3wdDA49fQaGr/KHS/WnvFh4z5S/tZy57nzXVHcuXblFDprmCKc+7HGimr8Be8nJrcpkjVqR2MudOL2o0dluXF7Roo2m1ndaZ4fRJ3NLvW68Kxapqddu1TFULgURB5rZN5rjrI7pPR7GIeTc6qO+D2IV5u3pp73L0MEqUVUm1uS9TfQR1VHNA` )
      ( `Uc0FxUcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAcpBHVUc0BRzQAfn8V02tn2RcrlU024c/7KTt16tZp4lFVXTvHE1T5dZ/VUfw0H15` )
      ( `Cj8QuJwnGMfhXQutaMZRcnxZ1bGoV366o2lNMRHScXWqpubIdK2+/wDCnk9MG/gcevoNDV/lDpfrT3meyrVJVnl7pdGW3FOMYalvXVHZvzM25cmsbN7ycmtynmGs5GybzXHWR3SbVPEp6DV2Tea46yO6Tap4lPQb6nulPnL0KIePPkvUqOGDc1bzRl9TV3GnHDBuat5o` )
      ( `y+pq7pM1HxY80W1e4+R8dj/mLG9Wf4pPtXx6umT47H/MWN6s98n2r49XTJO794qc31IUPCjyRg4GicGV10nfOBonBlddJdQ92q/09SNTxofPodM6GD5Gr1v5HPOhg+Rn1v5QYTQzlYnyzzeojuoOvkfN/E5OJ8s83qI7qDrZHBSbb3vQ/bHoZrfZLm+p8Tiav540/pnv` )
      ( `O3yHE1fzxp/TPeLDxvlL+1nbnufNdUdA+uL+00dJ8o4T64v7TR0mI0mtst8zx1tPdJ2I8jHq/wAjj7LfM8dbT3SdmPIx6v8AI21fdKfOXoZYePPkvU1TV1PzZk9VV3G0a2p+bMnqqu4z0PFjzXUtqdx8jQ0jzXZ6J75N009I81Weie+TcLLv3ipzfUUPCjyR08fyFHQc` )
      ( `fYv5PN/6iTsY/kKOg4+xfiZv/USWUPdav9PUqqeND5nUv+U/A+Z9L/lPwPmYTScKn5UZXVR3UnSObT8qMrqo7qTpchvve9D9sehnt9kub6m1geUr6Dn6xv7IdL9ae+DoYHHr6DQ1f5Q6X6094sPGfKX9rOXPc+a6o7ly7coodNcwRTn3Y40U1fgL3k5NblMkatSOxlzp` )
      ( `xe1Gjsty4vaNFG02s7rTPD6JO5pd63XhWLVNTrt2qYqhcCiIPNbJvNcdZHdJ6PYxDybnVR3wexCvN29NPe5ehglSiqk2tyXqb6COqo5oCjmguKjlII6qjmgKOaADlII6qjmgKOaADlII6qjmgKOaADlII6qjmgKOaADlII6qjmgKOaADxsbMNRmmJ3HG34oni1cs7/zh` )
      ( `OzDUYpmdxxt6K54tXJO9844NPEp9W13iriVerd7zpw95h6pfyJsxXTbjdL9NuVE8E2N05+f8jqnndN42L/1dH/4kHojgAAOHQAAAAAAAAD8+1X5dZ/U0fw0H15D5ar8us/qqP4aD67y4Y7TD+JtKsv2robrKLdN4W9m1gcevoNDV/lDpfrT3m7h3KLdVU1V0xExyyc7V` ) ) ).

    result = result && concat_lines_of( VALUE string_table(
      ( `r1urX9MqiuJimqXMTwb5TYSXbPX+mX9rJ3UJaGzeuqO7e8nPSa3KfS7k2ZomIuUyfDdrb48GDSjxNPZz4M5eybzXHWR3SbVPEp6DT2SXKKtMiKaomd0juk3KZjaU78cBvqSXsdPXvl6GenCXbzWNy9S44YOucdw4347TpeF2PrIMLlHiaHTnwZ8NKhYER/6lz+OozXx6` )
      ( `umT5adlWKcWaZuKYu3OSfp1FVX7U1TMVxwk6s49pLXvZGnTnorUyoOBonBlddJ3IvW/pHC0SYWTv/wCtJroSj7LV1/D1KalOfbQWHv6HVN/B8jPrfyg581Rzm3i5Nm1bmmutTtnwSYNOPE09lU+F/Q0MT5Z5vUR3UHXyOCk4eNkWqdl+Zdmr4E2IiJU/uHWvZVmuKdrW` )
      ( `16JN19KOlDX+iPQy21ObUsJ959THIcTV/PGn9M95193tLjflJxtVuU16vgTTLUz3j8PlHttv6Zf2s7dU5qnrT2rqjpRwn1xf2mjpPjFUPhPpj3aKL9NVVSiJ5jFpx4mrsqnwv6Hw2W+Z462nuk7MeRj1f5HC2U5Nq7pUU0Vud1pngnmk60ZmPuURum/teaeY21ZR9jp6` )
      ( `98vQyQpz7eaw9i9SDW1PzZk9VV3H13e19L8pNbUb1udNyYirfm1Vyegz0Jx7WOveupdVpT0H+V7DV0jzVZ6J75NyDS0mY8V2d/knvk3ImOcsu5x9oqa976nKFObpR1PYuh1MfyFHQcfYvxM3/qJOnYyrFNqmmbkRMRv7xyNjV+1bozNvXEO/MwW0JR9lra/h6lVWnPto` )
      ( `LD39DsX/ACn4HzF2/aqrcVwiN2t/TgwaUeJp7OfBnFp+VGV1Ud1J0uQ5lFUTsnypid6bUd1J0nC4YPQvZLShr/THoZ7aEmpav1PqbeBx6+g0NX+UOl+tPebmHdt26qprqiImDn6tetVa/plVNcTFNUuebfOWEl2z1/pl/azl1CShrW9dUd295Oek1uU+t3Is1UKLlMz0` )
      ( `nw3Sh8entMGkuJo0JcDlbJvNcdZHdJ6PYx+03Oqjvg83slrpq0yIiqJndI4J9EnpNjH7Tc348lHfB69NrsKPOXoYZxanU1bl6npQAbDIAAAAAAAAAAAAADzusa9q+BqNePiaHdy7NMRMXaaapiXHog5KSisstpUZVZaMeuOp6IHndH17V8/UaMfL0O7iWaomZu1U1REK` )
      ( `PTB6IRkpLKFWjKlLRl1z0AAOlQAAAAAAAAAAAB+far8us/qaP4aD68h8tV+XWf1VH8NB9d5cMdph/E2lWX7V0N1lFum8LezawOPX0Ghq/wAodL9ae83cO5RbqqmqumImOWTnatet1a/plUVxMU1S5ieDfKbCS7Z6/wBMv7WTuoS0Nm9dUd295Oek1uU+l3JszRMRcpk+` )
      ( `G7W3x4MGlHiaeznwZy9k3muOsjuk2qeJT0GnskuUVaZEU1RM7pHdJuUzG0p344DfUkvY6evfL0M9OEu3msbl6lxwwbereaMvqau6TTcON+O0++q5NmrSsqmLkTM2qojsM1CUe1jr3rqW1ac9B6nsZjY/5ixvVnvk+1fHq6ZNTQcmzRomPTVXETES4Xpk2Kr9qapmK44S` )
      ( `d3KPtFTX+p9SNCnN0o6nsRUHA0Tgyuuk7kXrf0jhaJMLJ3/9aS6hKPstXX8PUhUpz7aCw9/Q6pv4PkZ9b+UHP20c5t4uTZtW5prrU7Z8EmDTjxNPZVPhf0NDE+Web1Ed1B18jgpOHjZFqnZfmXZq+BNiIiVP7h1r2VZrina1teiTdfSjpQ1/oj0MttTm1LCfefUxyHE1` )
      ( `fzxp/TPedfd7S435ScbVblNer4E0y1M94/D5R7bb+mX9rO3VOap609q6o6UcJ9cX9po6T4xVD4T6Y92ii/TVVUoieYxaceJq7Kp8L+h8NlvmeOtp7pOzHkY9X+RwtlOTau6VFNFbndaZ4J5pOtGZj7lEbpv7XmnmNtWUfY6evfL0MkKc+3msPYvUg1tT82ZPVVdx9d3t` )
      ( `fS/KTW1G9bnTcmIq35tVcnoM9Cce1jr3rqXVaU9B/lew1dI81Weie+Tcg0tJmPFdnf5J75NyJjnLLucfaKmve+pyhTm6UdT2LodTH8hR0HH2L8TN/wCok6djKsU2qaZuRExG/vHI2NX7VujM29cQ78zBbQlH2Wtr+HqVVac+2gsPf0Oxf8p+B8xdv2qq3FcIjdrf04MG` )
      ( `lHiaeznwZxaflRldVHdSdLkOZRVE7J8qYnem1HdSdJwuGD0L2S0oa/0x6Ge2hJqWr9T6m3gcevoNDV/lDpfrT3m5h3bduqqa6oiJg5+rXrVWv6ZVTXExTVLnm3zlhJds9f6Zf2s5dQkoa1vXVHdveTnpNblPrdyLNVCi5TM9J8N0ofHp7TBpLiaNCXA5WybzXHWR3Sej` )
      ( `2MftNzqo74PN7Ja6atMiIqif1kcE+iT0mxj9pub8eSjvg9em12FHnL0MM4tTqaty9T0oANhkAAAAAAAAABrahkV4mnZORbiJrtWqq6Yq4HEM2TR1rzJnf9PX3SAec/S7UNvtdxxlt9rxavovnJjZhqMxE7jjb8UTxauWd/5xxP8AV/8Aqf0kU8Wn1bfeSOCniU+ra7xV` )
      ( `xKvVu9519rR9GOw+1mu1R8G5Zorplt0w9/hKKlWUY5jHPkSjFN62dLTeNi/9XR/+JB6I8lXaq2sXca5VNMS1E78Sl3bx8PCsj6+57ckKNzCssx+m9cyUoOO09oDxfhWR9fc9uR4VkfX3Pbku0iOD2gPF+FZH19z25HhWR9fc9uRpDB7QHi/Csj6+57cjwrI+vue3I0hg` )
      ( `9oDxfhWR9fc9uR4VkfX3PbkaQwfOvHt5f/xLyrF2Jmiq1DUrgt0yejnY7p/0bkf7zxWJXXVssybk11TXFmFU5fBTB3N2vfXXPbkrv50O0jpwy9FdC61ddQehLCyzsfo3gf8Aqx/u/seX2S6ZYwtkGkWrU17W9ciKttL4aoje7Tcu5N+iImL9z25OFq1y5f1fT9vcqmaa` )
      ( `nEzLW/EnLF2zrao41PoyVxK50Ncs611Pb/ozhfWX/aj3GP0Yw+S9f7Y9xxrORkXbkUeEXI9O2k2JoyeTKue1PvMejZv9KL+1u1+pmhsz0WxgaLTet3LlU7tTSqlzSdfC2O2MnAx79V+5FVy1TXMQlEzESed2U0340mN0vVV07rG9NUzySb2NVlWsW1b3ev4FERvVyt6D` )
      ( `dOnau1gmljLx9smeNe5VaTTecL1O1Oxex9oudkGP0Xs/aa/Zg5W7ZX19z25I8Mv/AGi57UmPsLR7l9TR7Vd8X9DV0HFjP1rUtLqrminDu17WuIc1fDmOA9B+i1H2ur2P7njtIpyrGt5+TO6UUXaqlXE8b4R34u5kxExcvTE/vSX17Wz09SX1/wAldO8u1HvP6f4Ol+i1` )
      ( `P2uf+P8Aueb2J6VGoXtRtbtue4XY39q29t6f3To7tl/WXu2ThbHbl23fzporrp21cOYmYe/UX0ba39nqpR1at74lVS7uHVhJy1rO5cD1/wCisfbP+3/cx+iv/vf+1/c5vhOR9fd9qTHhWR9fc9uTH7FbfD93/Jo9uuvi+y/g0LOlf55yNO3b/Sj9Ztf3aauBnov0Vn7Z` )
      ( `/wBr+55Ci9c/S65c3Srb7TjOXxYO54VkfX3Pbk2XdpQk4Nx/St74Gehe3EVLEt73I6f6Kyv2yP8Aj/uec1/SpwNd0qzu26btXtXtUnVEc/pOh4VkfX3Pbk4et3rleq6fVVcqqmmuFMzMr4UCys6Ea2qO573wYuL24lDEpb1uXE9f+is/bI/4/wC4/RWftkf8f9zmeFZH` )
      ( `19z25HhWR9fc9uTH7DbfD92aPb7n4vsv4NXZdok6fo8X/CN0/W00raLkn0nXw9jfhOFYv+F7XdbdNe13Npw+c85skv3bmmRTXdrqjdI3pqmeSToYeTfjCsRF65ERbp3ttPMbJ2dB2sE46k3vfkZ43twq0pKWtpbl5nZ/RX/3v/a/uamr7G4x9HzL3he23OzVUtzTUT6T` )
      ( `4eE5H1932pNbUr+RVpmTFV25MTaqcTVPMZ6VnbqpFqO9b3/JbO+uXBpy+y/g+uxfRI1HQbN+cibe/VSto+Cek7EbFqftk/8AH/c8xsfvX7ek26aLlymNtUoiZiOE6fhGT9dd9qSd1a2zrzbjve9kaN5cqnFKWrC3L+DqRsWo+11ex/c85sS0qnUL2o2qrs0RYuwpiG3N` )
      ( `X/ib05V+OG/c9uTibHrt21dzaqbldMVVxvxMw+H3llG3tlb1VjVq3+ZGpdXLqwbetZ3eR7L9FrP2mv2YM/ovY+03OyDlUXMu5Ttqbt2Y9eS48Nn/AFbn/IYuwtFuX1L/AGq74v6HMs6Xb/T3I0/dKtpuUfC5eJTJ6b9GMX6+7+XuPHW4v/pffq3SqK6bcTNW2lra0xw/` )
      ( `idvdcn7Rc9uTZeU7XMNJLux6FFCtcpS0W9rOvGxjD5b17tj3Hmtkml2MHX9ItWq7lVN65EVbaYe/VEb296TcryMiiHu9yf8AfJw9WuXL+r6ft7lczTU4mamt+JOWMbVVfyrc+jO3FS6lD8z3rqe4jY1gx8+97Ue4zGxvAjluz/u/scOxkX7t2KKr92I9Fcm2q4jy96f9` )
      ( `8mH/AGi/T9jR2l18ZobNdIxcHQ6btmK9tu1Mb9T3lJ6LQ8CxYwcfJt0zFy9YomuZnniJPJ7LNt4nh111fraeNVM8km7Teu2rFuii7cppppiIiKp3oR6ClQ7Cnox3yx5bDI3WdSelLcs/c9mDxfhWR9fc9uR4VkfX3PbklpFWD2gPF+FZH19z25HhWR9fc9uRpDB7QHi/` )
      ( `Csj6+57cjwrI+vue3I0hg9oDxfhWR9fc9uR4VkfX3PbkaQwe0B4vwrI+vue3JtWt3pp3XIyLlFPNt5clNa5hRWZfTe+RKMHJ6j0t2/bszEV1KZ5D6nkL+dcuSqKppiOV78ny8KyPr7ntyco1KssyqLHBb/mJRitSPaHytX7d6ZiipzHIeQ8KyPr7ntyfWxnXLcquqaon` )
      ( `le/ArVKscSprPFb/AJCMYvUz14PK3d3qp3THyLldHNt5cGr4VkfX3Pbk7RuYVlmP03rmJQcXrPaA8X4VkfX3PbkeFZH19z25LtIjg9oDxfhWR9fc9uR4VkfX3PbkaQwe0B4vwrI+vue3I8KyPr7ntyNIYPaA8X4VkfX3PbkeFZH19z25GkMHzrx7eX/8S8qxdiZoqtQ1` )
      ( `K4LdMno52O6f9G5H+88ViV11bLMm5NdU1xZhVOXwUwdzdr311z25K7+dDtI6cMvRXQutXXUHoSwss7H6N4H/AKsf7v7Hl9kumWMLZBpFq1Ne1vXIirbS+GqI3u03LuTfoiJi/c9uThatcuX9X0/b3KpmmpxMy1vxJyxds62qONT6MlcSudDXLOtdT2/6M4X1l/2o9xj9` )
      ( `GMPkvX+2PccazkZF25FHhFyPTtpNiaMnkyrntT7zHo2b/Si/tbtfqZobM9FsYGi03rdy5VO7U0qpc0nXwtjtjJwMe/VfuRVctU1zEJRMxEnndlNN+NJjdL1VdO6xvTVM8km9jVZVrFtW93r+BREb1creg3Tp2rtYJpYy8fbJnjWuVWk03nC9TtTsXsfaLnZBpaxsctY+` )
      ( `jZl6MiuZt2K6lNMb6iTW3bK+vue3Jp6llXqtNyaZv3JibVUTE1Tv7xRRo2naRaS2reW1Lm60Gm39DY2LaLRqOg2b9V+qidtVSopfBJ1/0Wo+11ex/c8xoF69a0m3TF2uiJmqYiKpjlOrF3MmImLl6Yn96Sy6trV15tpZy9/mQo3dzGnFJ6sLcdL9Fqftc/8AH/c83sT0` )
      ( `qNQvaja3bc9wuxv7Vt7b0/unR3bL+svdsnC2O3Ltu/nTRXXTtq4cxMw9+oto21v7PVSjq1b3xIVLu4dWEnLWs7lwPX/orH2z/t/3Mfor/wC9/wC1/c5vhOR9fd9qTHhWR9fc9uTH7FbfD93/ACaPbrr4vsv4NCzpX+ecjTt2/wBKP1m1/dpq4Gei/RWftn/a/ueQovXP` )
      ( `0uuXN0q2+04zl8WDueFZH19z25Nl3aUJODcf0re+BnoXtxFSxLe9yOn+isr9sj/j/uec1/SpwNd0qzu26btXtXtUnVEc/pOh4VkfX3Pbk4et3rleq6fVVcqqmmuFMzMr4UCys6Ea2qO573wYuL24lDEpb1uXE9f+is/bI/4/7j9FZ+2R/wAf9zmeFZH19z25HhWR9fc9` )
      ( `uTH7DbfD92aPb7n4vsv4NXZfok6fo1N/wjdP1tNK2i5J9J18PY34ThWL/he13W3TXtdzacPnPObJL925pkU13a6o3SN6apnkk6GHk34wrEReuREW6d7bTzGydnQdrBOOpN735GeN7cKtKSlraW5eZ2f0V/8Ae/8Aa/uamr7G4x9HzL3he23OzVUtzTUT6T4eE5H1932p` )
      ( `NbUr+RVpmTFV25MTaqcTVPMZ6VnbqpFqO9b3/JbO+uXBpy+y/g+uxfRI1HQbN+cibe/VSto+Cek7EbFqftk/8f8Ac8xsfvX7ek26aLlymNtUoiZiOE6fhGT9dd9qSd1a2zrzbjve9kaN5cqnFKWrC3L+DqRsWo+11ex/c85sS0qnUL2o2qrs0RYuwpiG3NX/AIm9OVfj` )
      ( `hv3Pbk4mx67dtXc2qm5XTFVcb8TMPh95ZRt7ZW9VY1at/mRqXVy6sG3rWd3key/Raz9pr9mDP6L2PtNzsg5VFzLuU7am7dmPXkuPDZ/1bn/IYuwtFuX1L/arvi/ocyzpdv8AT3I0/dKtpuUfC5eJTJ6b9GMX6+7+XuPHW4v/AKX36t0qium3EzVtpa2tMcP4nb3XJ+0X` )
      ( `Pbk2XlO1zDSS7sehRQrXKUtFvazrxsYw+W9e7Y9x5rZJpdjB1/SLVqu5VTeuRFW2mHv1RG9vek3K8jIoh7vcn/fJw9WuXL+r6ft7lczTU4mamt+JOWMbVVfyrc+jO3FS6lD8z3rqe4jY1gx8+97Ue4zGxvAjluz/ALv7HDsZF+7diiq/diPRXJtquI8ven/fJh/2i/T9` )
      ( `jR2l18ZobNdIxcHQqbtmK9tu1Mb9T3lJ6LQ8CxYwcfJt0zFy9YomuZnniJPJ7LNt4nh111fraeNVM8km7Teu2rFuii7cppppiIiKp3oR6ClQ7Cnox3yx5bDI3WdSelLcs/c9mDxfhWR9fc9uR4VkfX3PbklpFWD2gPF+FZH19z25HhWR9fc9uRpDB7QHi/Csj6+57cjw` )
      ( `rI+vue3I0hg9oDxfhWR9fc9uR4VkfX3PbkaQwe0NHWvMmd/09fdJ5nwrI+vue3Js0U3ZtTVlX64tzCmiap+EU1rmFFZl9N75EowcnqPOf6v/ANT+kini0+rb7zu37lq5Kt2aKKYnh2sOT47Sj6MdhOnVlKOZRx5EXFJ6mGGYYZ06fS1ers1baipejnNpWc2HCt3ubkk0` )
      ( `WGpcSZa1spvTi9GXH+eKJxnjU9aPpct12qtrXCnvIZs28umuncsmNtTyVcsE3sSqindLU7pbnljkIQuXGSp11h8dz5fwyThlZifBhmGGbSoywzDDAMsMwwwDnYXyoyupj+k7ZxMH5T5XUx/SdsyfiXix/bHoarTw3zZ8r/Fg4moed8Hpk7d/iwcTUPO+D0yQ/D/F+Uuj` )
      ( `J3Ph/NdUdvD/AGiOiTo8hzsP9ojok6PIYDQzibLPM8dbT3SbtHEp6DS2WeZ462nuk3aOJT0G6r7pT5y9DNDx58l6mTUNs1DEjUj52N6ifXr/AIpO1a8jR6sHGtb1M+tV3ydm15Gj1YJT7zIrYipPN7H+DM6+T0knm9j/AAZnXya6HutX+nqZ6njQ+Z2DXv8AHjoNg17/` )
      ( `AB46DCjSjj2PlJk9VH9J6DA4a/w/mefsfKPJ6qP6T0GBw1/h/M333eh+2PQz2/dlzfU3FHMcDXIjx7pm9yz3wd84GuefdM6Z7xYeM+Uv7Wcue5811R0ibvk5LIu+TkwGk4ev+b46yO6TqWONb/A5ev8Am+Osjuk6ljjW/wADfV90p85ehnh48+S9Tr8pqat5oy+pq7jb` ) ) ).

    result = result && concat_lines_of( VALUE string_table(
      ( `5TU1bzRl9TV3Gah4sea6llTuPkc/RPM+P0T3yb5oaJ5nx+ie+TfJ3fvFTm+pyh4UeSNW55SrpOTofFyetk61zylXScnQ+Lk9bJdQ91q/09SFTxofPoelwv2eOmT7wfDC/Z46ZPvBgLzz1HywzOpjuoOqcqj5YZnUx3UHVN193oftj0M9vslzfU+V/iwcTUPO+D0ydu/x` )
      ( `YOJqHnfB6ZO/h/i/KXRnbnw/muqO3h/tEdEnR5DnYf7RHRJ0eQwGhnE2WeZ462nuk2avJU9BrbLPM8dbT3SbNfkqD1I+BR5y9DFLxKnJepDDMMM0mcywzDDAMsMwwwDLLt267tW1ohz3H0sYlVdO6XZ3O3HLPKVcy6aKdyxo2tPLVyyYp3LlJ06Cy+O5c/4RaoYWZH0V` )
      ( `nCjfVy9zckGrdvV3qttXU/RzHzblzIZOjbKD05PSlx/jgiMp51LUjLDMMM1EDLDMMMA+lq9XZq21FS9HObSs5sOFbvc3JJosNS4ky1rZTenF6MuP88UTjPGp60fS5brtVbWuFPeQzZt5dNdO5ZMbankq5YJvYlVFO6Wp3S3PLHIQhcuMlTrrD47ny/hknDKzE+DDMMM2` )
      ( `lRlhmGGAZYZhhgHOwvlRldTH9J2ziYPynyupj+k7Zk/EvFj+2PQ1Wnhvmz5X+LBxNQ874PTJ27/Fg4moed8Hpkh+H+L8pdGTufD+a6o7eH+0R0SdHkOdh/tEdEnR5DAaGcTZZ5njrae6Tdo4lPQaWyzzPHW090m7RxKeg3VfdKfOXoZoePPkvUyc3P8AN+R1dXcdI5uf` )
      ( `5vyOrq7jPb+LHmi6p3HyPlpHmux0T3yeiteRo9WDzukea7PRPfJ6K15Gj1YJ3fvFTm+pGj4UeS6FSeb2P8GZ18npJPN7H+DM6+S2h7rV/p6ldTxofM7Br3+PHQbBr3+PHQYUaUcex8pMnqo/pPQYHDX+H8zz9j5R5PVR/SegwOGv8P5m++70P2x6Ge37sub6m4o5jga5` )
      ( `EePdM3uWe+DvnA1zz7pnTPeLDxnyl/azlz3PmuqOkTd8nJZF3ycmA0nD1/zfHWR3SdSxxrf4HL1/zfHWR3SdSxxrf4G+r7pT5y9DPDx58l6nX5TU1bzRl9TV3G3ympq3mjL6mruM1DxY811LKncfI5+ieZ8fonvk3zQ0TzPj9E98m+Tu/eKnN9TlDwo8katzylXScnQ+` )
      ( `Lk9bJ1rnlKuk5Oh8XJ62S6h7rV/p6kKnjQ+fQ9Lhfs8dMn3g+GF+zx0yfeDAXnnqPlhmdTHdQdU5VHywzOpjuoOqbr7vQ/bHoZ7fZLm+p8r/ABYOJqHnfB6ZO3f4sHE1Dzvg9Mnfw/xflLoztz4fzXVHbw/2iOiTo8hzsP8AaI6JOjyGA0M4myzzPHW090mzV5KnoNbZ` )
      ( `Z5njrae6TZr8lQepHwKPOXoYpeJU5L1IYZhhmkzmWGYYYBlhmGGAZZdu3Xdq2tEOe4+ljEqrp3S7O5245Z5SrmXTRTuWNG1p5auWTFO5cpOnQWXx3Ln/AAi1QwsyPorOFG+rl7m5INW7ervVbaup+jmPm3LmQydG2UHpyelLj/HBEZTzqWpGWGYYZqIEsMwwwDLDMMMA` )
      ( `yz62Mm5YqdE73LTPBJ8WGQnCNSOjJZR1Np5RvzRYzYdqYt3eWmeCTUuW67VW1rpmJPnEzEuN6Tct5tNdG5ZVO3p+lywYtCtb9z80eG9cnv5MszGe3UzUYZtXcKdrumPVutHo4YNQ1Uq0KqzB/wCOZCUXHaZYZhhlxE1LWLdtatdzKa6drXRtYjl5Pcb8ZNUcal9B82GZ` )
      ( `rmg68tLSw8Y+hpoV1SjouKa+59Ll6iumE46Tkahv6vg9MnSUTyGrkYW75di/Fza7lPAuEha0qlGq3LDWH0eC2tUo1IYjlPK6nTw/2iOiTo8hxrdy5aq21M78GzTqNcQq6Ino3jzJSce+mjaqOn3Gn8zU2WeZ462nuk3aOJT0HL2S5dF/SYoimqKt1id/ok6Vu7RNFKqj` )
      ( `gN1SSdnTw98vQxxpzjXmmty9SzUNvkNQyIvJt8E9M952LXkaPVg49PB+M9517XkaPVg7Lac3Fyeb2P8ABmdfJ6STzex/gzOvk2UPdav9PUzVPGh8zsGvf48dBsGvf48dBhRpRx7Hyjyeqj+k9BgcNf4fzPP2PlHk9VH9J6DA4a/w/mb77vQ/bHoZ7fuy5vqbhwNc8+6Z` )
      ( `0z3nfOBrnn3TOme85YeM+Uv7Wcue5811R0yLvk5LIu+Tkwmk4ev+b46yO6TqWONb/A5ev+b46yO6TqWONb/A31fdKfOXoZ4ePPkvU6/Kamreacvqa+42+U1NW805fU19xmoeLHmupZU7j5HP0TzPj9E98m+aGieZ8fonvk3yd37xU5vqcoeFHkjVueUq6Tk6HxcnrZOt` )
      ( `c8pV0nJ0Pi5PWyXUPdav9PUhU8aHz6HpcL9njpk+8Hwwv2eOmT7wYC889R8sMzqY7qDqnIprpp2XZkzVC3GN/wDCg6M5NuOBz0QbL+SUoZf6Y9Cq1pzkpYW99TN/iwcTUPO+D0ydW5f28KKUc7Lxr17Pxr1MRNNufhb6I2FWPa/KXRlt1QlGn+bVrXVHWxZim/EzMRCn` )
      ( `fk2682xRHH20/u75y1zyZUFUbevPdjmSlVt4bZN8j47ILtzOwIs2LNVU7pFXp5T70111Uxtp5OABnowpNQhGTzotv64/gwzrJyk4xxnC47DLDMMMvM5lhmOE27WFO13TIq3Kj08MlNWtCkszf8vkSjFy2Hwt267tW1opmZNuKLGFDuzFy7yUxwQRczaaKNyxadpT9Llk` )
      ( `05mZlzvyZdCtcd/8seG983u5InmMNmtn2v5Ny/U653uSmOCD5MwwzbCEacdGKwittt5ZlhmGGTOGWGYYYBlhmGGAZYZhhgGWfWxk3LFTone5aZ4JPiwyE4RqR0ZLKOptPKN+aLGbDtTFu7y0zwSaly3Xaq2tdMxJ84mYlxvSblvNpro3LKp29P0uWDFoVrfufmjw3rk9` )
      ( `/JlmYz26majDNq7hTtd0x6t1o9HDBqGqlWhVWYP/ABzISi47TLDMMMuImpaxbtrVruZTXTta6NrEcvJ7jfjJqjjUvoPmwzNc0HXlpaWHjH0NNCuqUdFxTX3PpcvUV0wnHScjUN/V8Hpk6SieQ1cjC3fLsX4ubXcp4FwkLWlUo1W5Yaw+jwW1qlGpDEcp5XU6eH+0R0Sd` )
      ( `HkONbuXLVW2pnfg2adRriFXRE9G8eZKTj300bVR0+40/mamyzzPHW090m7RxKeg5eyXLov6TFEU1RO6xO/0SdK3domilVRwG6pJOzp4e+XoY405xrzTW5epZzc/zfkdXV3HS5DmZ/m/I6uruKbfxY811J1O5LkfPSPNdnonvk9Fa8jR6sHndI812eie+T0NryNHqwTu/` )
      ( `eKnN9SNHwo8l0Lk83sf4Mzr5PSSeb2P8GZ18ltD3Wr/T1K6njQ+Z2DXv8eOg2DXv8eOgwo0nHsfKPJ6qP6T0GBw1/h/M8/Y+UeT1Uf0noMDhr/D+Zvvu9D9sehnt+7Lm+puHA1zz7pnTPed84GuefdM6Z7zlh4z5S/tZy57nzXVHTIu+Tksi75OTCaTh6/5vjrI7pOpY` )
      ( `41v8Dl6/5vjrI7pOpY41v8DfV90p85ehnh48+S9Tr8pqat5py+pr7jb5TU1bzTl9TX3Gah4sea6llTuPkc/RPM+P0T3yb5oaJ5nx+ie+TfJ3fvFTm+pyh4UeSNW55SrpOTofFyetk61zylXScnQ+Lk9bJdQ91q/09SFTxofPoelwv2eOmT7wfDC/Z46ZPvBgLzz1Hywz` )
      ( `OpjuoOqcimumnZdmTNULcY3/AMKDozk244HPRBsv5JShl/pj0KrWnOSlhb31M3+LBxNQ874PTJ1bl/bwopRzsvGvXs/GvUxE025+FvojYVY9r8pdGW3VCUaf5tWtdUdbFmKb8TMxEKd+TbrzbFEcfbT+7vnLXPJlQVRt6892OZKVW3htk3yPjsgu3M7AizYs1VTukT6e` )
      ( `U+9NddVMbaeTgAZ6MKTUIRk86Lb+uP4MM6ycpOMcZwuOwywzDDLzOZYZjhNu1hTtd0yKtyo9PDJTVrQpLM3/AC+RKMXLYfC3bru1bWimZk24osYUO7MXLvJTHBBFzNpoo3LFp2lP0uWTTmZmXO/Jl0K1x3/yx4b3ze7kieYw2a2fa/k3L9Trne5KY4IPkzDDNsIRpx0Y` )
      ( `rCK223lmWGYYZM4ZYZhhgEsMwwwDLDMMMAywzDDAMsMwwwD62b9yxVtrdUxzxySbe642bCuxuV36UcEnPYZlq20Kj01qlxW3/PzJxm1q3GxfxLuPvzG2p+lHAfBn3x827Y+DE7aj6NR99zxMzyVW43Z+bPBJV29WjqrLK+Jeq3EtGMu79DRYZ9L+Ndx5VymVzxwSfJmy` )
      ( `E4zWlF5RW008MywzDDJnDLDMMM4D55ONayrW53YmaW96UfRREKAwyupRp1IqMlqRdTr1actKL1iHHBKMurnMMMyOwp/pbRrX4hU/Wk/kKapj8zct6jtaaaZt8ERDiTTYKpWNT9M/sWK9ovvU/ozoxqNqeGmqPwOHoF2imnLcp3pmDaPjjYtvFiuLc1Tt6ttO2kup0q0K` )
      ( `FSDw28Y+T1lU6lvOrCSyks5OpF23Pz4PjeqpmqFMTvc5rgxdlcLbD7mtStXsn9jQsfKPJ6qP6T0Gn8Nz8DhW8W5Rqt3KmadpXRtYh7/J7jdiZjglGu9dSUoaMW/yx+uDPbQpYlmaX5n1O4cDXPPumdM959NvX9KrtNHMs372oYt2mJqotz8KZq4Dli5xrNyi1ql0Yuqd` )
      ( `Ps/yzT1rqjukXfJyaW2q+lPaNtPPJh/1fgf0NXZ0v+xfU0Nf83x1kd0nUs8a3+BztUxrmXixbtRE1baJ35Rt071MRzQb6jqO1ppR15lq+hlhCkq88zWMLX9Tt7rbjhrpj8TS1W/anSsqmLlMzNqpKfQaJF63F6zXamVFdMwyijCuqkW4asosqezaDWnrxwM6Neop0ixE` )
      ( `zvxE8npk3ZyaOaZOfjWIxseizFU1RTyyfUtuKFepXnKOMNvH1K6VW2hSipZbwj6V3NtVMxHCcrRapinJ62TpGIiI4IiC6lQqRozpyl3sfLBXUuKLqRnGOzO3fk+tORepp2tNcxHoJqrrr41cz0ySwytfh8P1Nsk/xCa7kUjXow4oz7mXt5ma6drNK4OD3GzvGGGbHShJ` )
      ( `ptZwkvkthk7errSljLz9TIZhhliWNhU23tMsMwwzpwywzDPrYxruRKt0yueeCCE5xgtKTwjqTbwj5s+9jDu39+I2tP0p4D77niYflat2ux82OCD4ZGbdv70ztaPo0mPt6tbVRWF8T9FvLNGMe99DY3XGwt61G63fpTwQal2/cv1ba5VM80ckHyYZbStoU3pvXLi9v+CM` )
      ( `pt6txlhmGGaiBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAfWzfuWKttbqmOeOSTb3XGzYV2Nyu/Sjgk57DMtW2hUemtUuK2/5+ZOM2tW42L+Jdx9+Y21P0o4D4M++Pm3bHwYnbUfRqPvueJmeSq3G7PzZ4JKu3q0dVZZXxL1W4loxl3foaLDPpfxruPKu` )
      ( `UyueOCT5M2QnGa0ovKK2mnhmWGYYZM4ZYZhhnAfPJxrWVa3O7EzS3vSj6KIhQGGV1KNOpFRktSLqderTlpResQ44JR8c3bTg34hzM253vwPswzPGypwmpxbWDS7+pKLjNJ58jV0uaqNOs01RMTETvTHpk61vUdrTTTNvgiIcSabBCva1KlSVSMtrb+pKldUYwUJQ2LG0` )
      ( `6Majanhpqj8Dh6Bdoppy3Kd6Zg2j442LbxYri3NU7erbTtpO06VaFCpB4beMfJ6zk6lvOrCSyks5OpF23Pz4PjeqpmqFMTvc5rgxdlcLbD7mtStXsn9jQsfKPJ6qP6T0Gn8Nz8DhW8W5Rqt3KmadpXRtYh7/ACe43YmY4JRrvXUlKGjFv8sfrgz20KWJZml+Z9TuHA1z` )
      ( `z7pnTPefTb1/Sq7TRzLN+9qGLdpiaqLc/CmauA5YucazcotapdGLqnT7P8s09a6o7pF3ycmltqvpT2jbTzyYf9X4H9DV2dL/ALF9TQ1/zfHWR3SdSzxrf4HO1TGuZeLFu1ETVtonflG3TvUxHNBvqOo7WmlHXmWr6GWEKSrzzNYwtf1O3utuOGumPxNLVb9qdKyqYuUz` )
      ( `M2qkp9BokXrcXrNdqZUV0zDKKMK6qRbhqyiyp7NoNaevHAzo16inSLETO/ETyemTdnJo5pk5+NYjGx6LMVTVFPLJ9S24oV6leco4w28fUrpVbaFKKllvCPpXc21UzEcJytFqmKcnrZOkYiIjgiILqVCpGjOnKXex8sFdS4oupGcY7M7d+T605F6mna01zEegmquuvjVz` )
      ( `PTJLDK1+Hw/U2yT/ABCa7kUjXow4oz7mXt5ma6drNK4OD3GzvGGGbHShJptZwkvkthk7errSljLz9TIZhhliWNhU23tMsMwwzpwywzDPrYxruRKt0yueeCCE5xgtKTwjqTbwj5s+9jDu39+I2tP0p4D77niYflat2ux82OCD4ZGbdv70ztaPo0mPt6tbVRWF8T9FvLNG` )
      ( `Me99DY3XGwt61G63fpTwQal2/cv1ba5VM80ckHyYZbStoU3pvXLi9v8AgjKbercZYZhhmogZYZhhgGWGYYYBlhmGGASwzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMA27GoXbUbWtXKPo1H23LDy9+zXuNyfmzwSc5hmOdpHS06b0X5eq2MsVR4xLWjYv4l/H49Hwfp` )
      ( `RvwfBmxY1C/Y3ttt6fo1b59tvgZfHpnHuc8cBHtq1LxY5XGPqtv0yd0Yy7r+posM27um3qI21qYu08k08JqVRVTKqiYmOSYNFKvTqrMJZISjKO1BhmGGXETLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMM` )
      ( `AywxTE1SqYmZnkiDbtaberjbXZi1TyzVwlNWvTpLM5YJRjKWxGoz72MS/kb9FCp+lO9BsbpgYnEpm/cjlngPhf1C/f3tttKfo07xn7avV8KOFxl6Lb9cE9GMe8/obG5YeHv3q92uR82OCD439Qu3Y2tCt0fRpNRhkoWkc6dR6UvP0WxHHUeMR1IywzDDNhWZYZhhgGWG` )
      ( `YYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBt2NQu2o2tauUfRqPtuWHl79mvcbk/Nngk5zDMc7SOlp03ovy9VsZYqjxiWtGxfxL+Px6Pg/Sjfg+DNixqF+xvbbb0/Rq3z7bfAy+PTOPc544CPbVqXixyuMfVbfpk7oxl3X9TRYZt3d` )
      ( `NvURtrUxdp5Jp4TUqiqmVVExMckwaKVenVWYSyQlGUdqDDMMMuImWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhimJqlUxMzPJEG3a029XG2uzFqnlmrhKatenSWZywSjGUtiNRn3sYl/I36KFT9Kd6` )
      ( `DY3TAxOJTN+5HLPAfC/qF+/vbbaU/Rp3jP21er4UcLjL0W364J6MY95/Q2Nyw8PfvV7tcj5scEHxv6hduxtaFbo+jSajDJQtI506j0pefotiOOo8YjqRlhmGGbCsywzDDAMsMwwwDLDMMMAywzDDAMsMwwwCWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYB` )
      ( `lhmGGAfW1kXbEu3cmn0RwG5TqdNyNrlWKbkc8cJzmGZqttSqvMlr47H9ScZyjsZ0fBsHI8hf3Kqfm1nyu6blWt+KIrjnplmmz62sq/Z8ndqiOZ73YVdjcU/DnlcJfytZLSg9q+hFUVUyqomJ5pMM3qdVqrja5Fi3djoMvTL/AAxXYq/L+Y9oqw8Sm/lr/wA/YaEXsZoM` ) ) ).

    result = result && concat_lines_of( VALUE string_table(
      ( `M3/FdNzfx8q3c9Enxr03Lt/6W2jnplk43tvJ40sPz1dTjpzW41mGZrt125VdFVPTCJZqTTWUVmWGYYZ0GWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhlUW67kqiiqrohnG0llgwwzZt6bl3P9Laxz1Sj7eK6be/kZVu36IMsry3i8aWX5a+hYqc3uNBmaYqqlUxMzzQ` )
      ( `bz0yxwRXfq/L+RidVqoja49i3ajoI+0VZ+HTfz1f5+x3QitrItabk3N+aIojnrlH18Hwcfy9/dao+bQad3Kv3vKXapjme92HyZzsbip4k8LhH+Xr6DSgti+p0atTpt0zTi2Kbcc88Jp3ci7el3Lk1dPAfJhltK2pUnmK18dr+pGU5S2sywzDDNJAywzDDAMsMwwwDLDM` )
      ( `MMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMA+trIu2Jdu5NPojgNynU6bkbXKsU3I544TnMMzVbalVeZLXx2P6k4zlHYzo+DYOR5C/uVU/NrPld03Ktb8URXHPTLNNn1tZV+z5O7VEcz3uwq7G4p+HPK4S/la` )
      ( `yWlB7V9CKoqplVRMTzSYZvU6rVXG1yLFu7HQZemX+GK7FX5fzHtFWHiU38tf+fsNCL2M0GGb/ium5v4+VbueiT416bl2/wDS20c9MsnG9t5PGlh+erqcdOa3GswzNduu3Kroqp6YRLNSaayisywzDDOgywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMqi3XclUUVVdE` )
      ( `M42kssGGGbNvTcu5/pbWOeqUfbxXTb38jKt2/RBlleW8XjSy/LX0LFTm9xoMzTFVUqmJmeaDeemWOCK79X5fyMTqtVEbXHsW7UdBH2irPw6b+er/AD9juhFbWRa03Jub80RRHPXKPr4Pg4/l7+61R82g07uVfveUu1THM97sPkznY3FTxJ4XCP8AL19BpQWxfU6NWp02` )
      ( `6ZpxbFNuOeeE07uRdvS7lyaungPkwy2lbUqTzFa+O1/UjKcpbWZYZhhmkgZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgEsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMApo+tvMybfFvVx6JlnwYZCUIzWJLJ` )
      ( `1NrYb9Gr5VO9VtK49NPuL8ZY9flcKiZ54XuOawzM7G3etRxyyuhPtZ8To7rpdzhs3Lc+if7mdx0uvi5NdPomP7HNYZz2THdqSXzz1yd7TikdLwDDq4mfRHSvePFdM8XMtSc1hjsK62VX9ENOHwnS8UXJ4t+1P4jxNkcly1P4z7jmsMdjc/8Ab/6/5GlD4fudLxNkRw3L` )
      ( `UfjPuHii5HGv2o/E5rDHY3P/AG/+v+RpQ+H7nS8V0xxsy1A8Aw6ePn0T0L3nNYY7Cu9tV/RDTh8J0tx0ujjZNyr0RH9jG66Xb4LNy5Ppn+5zmGPZM96pJ/PHTA7TgkdLxlj0eSwqInnle4ivV8qrep2lEfu0+80GGdVjbrW4555fU52s+J968zJuca9XPoiUfJslhmmM` )
      ( `IwWIrBBtvaZYZhhkzhlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBTR9beZk2+Lerj0TLPgwyEoRmsSWTqbWw36NXyqd6raVx6afcX` )
      ( `4yx6/K4VEzzwvcc1hmZ2Nu9ajjlldCfaz4nR3XS7nDZuW59E/wBzO46XXxcmun0TH9jmsM57Jju1JL5565O9pxSOl4Bh1cTPojpXvHiumeLmWpOawx2FdbKr+iGnD4TpeKLk8W/an8R4myOS5an8Z9xzWGOxuf8At/8AX/I0ofD9zpeJsiOG5aj8Z9w8UXI41+1H4nNY` )
      ( `Y7G5/wC3/wBf8jSh8P3Ol4rpjjZlqB4Bh08fPonoXvOawx2Fd7ar+iGnD4TpbjpdHGyblXoiP7GN10u3wWblyfTP9znMMeyZ71ST+eOmB2nBI6XjLHo8lhURPPK9xFer5VW9TtKI/dp95oMM6rG3Wtxzzy+pztZ8T715mTc416ufREo+TZLDNMYRgsRWCDbe0ywzDDJn` )
      ( `DLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhm` )
      ( `GGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgG` )
      ( `WGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGASwzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMM` )
      ( `MAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMs` )
      ( `MwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAJYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYY` )
      ( `BlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZ` )
      ( `hhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgGWGYYYBlhmGGAZYZhhgEsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwD` )
      ( `LDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzD` )
      ( `DAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDLDMMMAywzDDAMsMwwwDDDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJAB` )
      ( `TDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJABTDJAB` )
      ( `TDJABhhksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphk` )
      ( `sMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAphksMAwwyWGAUwyWG` )
      ( `AUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAU` )
      ( `wyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAUwyWGAYYZLDAKYZLDAKYZLDAKYZLDAKYZ` )
      ( `LDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLD` )
      ( `AKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAKYZLDAMMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgF` )
      ( `MMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMM` )
      ( `lhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgFMMlhgH//2Q==` ) ) ).

  ENDMETHOD.

ENDCLASS.
