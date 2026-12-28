CLASS ltcl_lab DEFINITION DEFERRED.
CLASS zcerp_cl_99_lab DEFINITION LOCAL FRIENDS ltcl_lab.
CLASS ltcl_lab DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    DATA lab TYPE REF TO zcerp_cl_99_lab.
    METHODS setup.
    METHODS connected_shift FOR TESTING.
    METHODS shared_documents FOR TESTING.
    METHODS rewind_and_branch FOR TESTING.
    METHODS repair FOR TESTING.
    METHODS thresholds FOR TESTING.
    METHODS voice_order FOR TESTING.
    METHODS order_and_form FOR TESTING.
    METHODS render_scenes FOR TESTING RAISING cx_static_check.
    METHODS postings_refused FOR TESTING.
    METHODS floor_cells FOR TESTING.
    METHODS layout_designer FOR TESTING.
    METHODS robot_fleet FOR TESTING.
    METHODS rack_scanner FOR TESTING.
    METHODS vibration_sensor FOR TESTING.
    METHODS control_tower FOR TESTING.
    METHODS posting_journal FOR TESTING.
    METHODS offline_queue FOR TESTING.
    METHODS mobile_scanner FOR TESTING.
    METHODS order_lock FOR TESTING.
    METHODS shared_order FOR TESTING.
    METHODS assistant FOR TESTING.
    METHODS bi_studio FOR TESTING.
    METHODS next_posting FOR TESTING.
    METHODS autonomous_line FOR TESTING.
    METHODS factory_floor FOR TESTING.
    METHODS route_forecast FOR TESTING.
    METHODS pump_quote FOR TESTING.
    METHODS configurator FOR TESTING.
    METHODS loading_bay FOR TESTING.
    METHODS packing_bench FOR TESTING.
    METHODS quality_desk FOR TESTING.
    METHODS parcel_check FOR TESTING.
ENDCLASS.

CLASS ltcl_lab IMPLEMENTATION.
  METHOD setup.
    zcerp_cl_99_app_source=>reset( ).
    lab = NEW #( ).
    lab->initialize( ).
  ENDMETHOD.

  METHOD rewind_and_branch.
    lab->simulate( `CLOSE PORT` ).
    lab->simulate( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 126 act = lab->plant-stock ).
    lab->simulate( `BACK` ).
    lab->simulate( `FORWARD` ).
    cl_abap_unit_assert=>assert_equals( exp = 126 act = lab->plant-stock ).
    lab->simulate( `BACK` ).
    lab->simulate( `REROUTE` ).
    lab->simulate( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 122 act = lab->plant-stock ).
    cl_abap_unit_assert=>assert_equals( exp = 52 act = lab->plant-cost ).
    cl_abap_unit_assert=>assert_equals( exp = 4 act = lines( lab->history ) ).
    lab->simulate( `BLOCK A12` ).
    lab->simulate( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lab->plant-shipped ).
  ENDMETHOD.

  METHOD repair.
    lab->simulate( `LEAK` ).
    lab->part = `SEAL`.
    lab->simulate( `REPAIR` ).
    lab->simulate( `STEP` ).
    lab->simulate( `STEP` ).
    cl_abap_unit_assert=>assert_false( lab->plant-broken ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lab->plant-downtime ).
  ENDMETHOD.

  METHOD thresholds.
    cl_abap_unit_assert=>assert_true( xsdbool( lab->approve( 4999 ) CS `BUYER` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lab->approve( 5001 ) CS `CFO` ) ).
    DATA(stages) = lab->mining( ).
    cl_abap_unit_assert=>assert_equals( exp = `CFO` act = stages[ 1 ]-name ).
    lab->policy = `limit: 6000`.
    cl_abap_unit_assert=>assert_true( xsdbool( lab->approve( 5001 ) CS `BUYER` ) ).
    CLEAR lab->links.
    cl_abap_unit_assert=>assert_true( xsdbool( lab->approve( 5001 ) CS `Check` ) ).
    lab->policy = `invalid`.
    cl_abap_unit_assert=>assert_true( xsdbool( lab->approve( 5001 ) CS `limit` ) ).
  ENDMETHOD.

  METHOD voice_order.
    lab->entry = `confirm`.
    lab->action( `SAY` ).
    cl_abap_unit_assert=>assert_initial( lab->plant-picked ).
    lab->entry = `A12`.
    lab->action( `SAY` ).
    lab->entry = `two`.
    lab->action( `SAY` ).
    lab->entry = `confirm`.
    lab->action( `SAY` ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lab->plant-picked ).
  ENDMETHOD.

  METHOD order_and_form.
    lab->action( `VALIDATE` ).
    cl_abap_unit_assert=>assert_initial( lab->orders ).
    lab->entities = VALUE #( ( kind = `Organization` text = `Customer 101` )
                             ( kind = `Number` text = `14` ) ).
    lab->action( `ANALYZED` ).
    lab->sku = `P-100`.
    lab->action( `VALIDATE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 101` act = lab->orders[ 1 ]-customer ).
    cl_abap_unit_assert=>assert_equals( exp = `14` act = lab->orders[ 1 ]-amount ).
    lab->grid = VALUE #( ( id = `1` y = 1 ) ( id = `2` y = 0 ) ).
    lab->action( `REORDER` ).
    cl_abap_unit_assert=>assert_equals( exp = `Finding` act = lab->fields[ 1 ]-label ).
    lab->action( `SAMPLE` ).
    lab->scan = `HU-4800`.
    lab->action( `SCAN` ).
    cl_abap_unit_assert=>assert_true( xsdbool( lab->notice CS `quantity 6` ) ).
  ENDMETHOD.

  METHOD connected_shift.
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 8 motor = 11 ).
    lab->simulate( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 123 act = lab->plant-stock ).
    lab->simulate( `PICK` ).
    zcerp_cl_99_lab=>record( `HOLD` ).
    zcerp_cl_99_lab=>record( command = `LOAD` amount = 8 ).
    cl_abap_unit_assert=>assert_initial( lab->plant-loaded ).
    zcerp_cl_99_lab=>record( `RELEASE` ).
    zcerp_cl_99_lab=>record( command = `LOAD` amount = 8 ).
    cl_abap_unit_assert=>assert_equals( exp = 115 act = lab->plant-stock ).
    lab->simulate( `CLOSE PORT` ).
    zcerp_cl_99_lab=>record( `DISPATCH` ).
    cl_abap_unit_assert=>assert_initial( lab->plant-shipped ).
    lab->simulate( `REROUTE` ).
    zcerp_cl_99_lab=>record( `DISPATCH` ).
    zcerp_cl_99_lab=>record( `DISPATCH` ).
    cl_abap_unit_assert=>assert_equals( exp = 8 act = lab->plant-shipped ).
    cl_abap_unit_assert=>assert_initial( lab->plant-demand ).
    cl_abap_unit_assert=>assert_initial( lab->plant-loaded ).
  ENDMETHOD.

  METHOD shared_documents.
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 12 ).
    DATA(sd) = zabaputil_cl_bus_mock=>sd_get( ).
    cl_abap_unit_assert=>assert_equals( exp = '0010004717' act = sd-t_lips[ vbeln = '0080012117' ]-vgbel ).
    lab->simulate( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 126 act = zabaputil_cl_bus_mock=>shift_stock( ) ).
    DATA(pp) = zabaputil_cl_bus_mock=>pp_get( ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = pp-t_afpo[ aufnr = '000001000117' ]-wemng ).
    zcerp_cl_99_lab=>record( `HOLD` ).
    DATA(qm) = zabaputil_cl_bus_mock=>qm_get( ).
    cl_abap_unit_assert=>assert_equals( exp = 'R' act = qm-t_qave[ prueflos = '040000000117' ]-vbewertung ).
    zcerp_cl_99_lab=>record( `RELEASE` ).
    zcerp_cl_99_lab=>record( command = `LOAD` amount = 12 ).
    zcerp_cl_99_lab=>record( `DISPATCH` ).
    sd = zabaputil_cl_bus_mock=>sd_get( ).
    cl_abap_unit_assert=>assert_equals( exp = 'C' act = sd-t_likp[ vbeln = '0080012117' ]-wbstk ).
    cl_abap_unit_assert=>assert_equals( exp = 114 act = zabaputil_cl_bus_mock=>shift_stock( ) ).
    DATA(co) = zabaputil_cl_bus_mock=>co_get( ).
    cl_abap_unit_assert=>assert_equals( exp = 96 act = co-t_coep[ sgtxt = 'W100-17 warehouse operations' ]-wkgbtr ).
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 3 sold_to = `0000300020` reference = `PO-22` ).
    sd = zabaputil_cl_bus_mock=>sd_get( ).
    cl_abap_unit_assert=>assert_equals( exp = '0000300020' act = sd-t_vbak[ vbeln = '0010004718' ]-kunnr ).
    cl_abap_unit_assert=>assert_equals( exp = 'PO-22' act = sd-t_vbak[ vbeln = '0010004718' ]-bstnk ).
    cl_abap_unit_assert=>assert_equals( exp = 'C' act = sd-t_likp[ vbeln = '0080012117' ]-wbstk ).
    cl_abap_unit_assert=>assert_equals( exp = '0010004718' act = sd-t_lips[ vbeln = '0080012118' ]-vgbel ).
    cl_abap_unit_assert=>assert_initial( lab->plant-order_cost ).
    zcerp_cl_99_app_source=>reset( ).
    sd = zabaputil_cl_bus_mock=>sd_get( ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( sd-t_likp[ vbeln = '0080012117' ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 120 act = zabaputil_cl_bus_mock=>shift_stock( ) ).
  ENDMETHOD.

  METHOD render_scenes.
    DATA(session) = z2ui5_cl_ui5_test=>start( NEW zcerp_cl_99_lab( ) ).
    DATA(tabs) = VALUE string_table( ( `TWIN` ) ( `NETWORK` ) ( `TIME` ) ( `FLOW` ) ( `FACTORY` )
        ( `MINE` ) ( `ROOM` ) ( `BUILDER` ) ( `BRIDGE` ) ( `VOICE` ) ( `INBOX` )
        ( `CONFIG` ) ( `LAYOUT` ) ( `FLEET` ) ( `TRUCK` ) ( `GLOBE` ) ( `AR` ) ( `HEALTH` )
        ( `VISION` ) ( `BI` ) ( `OFFLINE` ) ( `TEAM` ) ( `COPILOT` ) ( `AUTO` ) ( `WHATIF` ) ( `PACK3D` ) ( `COUNT` ) ).
    LOOP AT tabs INTO DATA(tab).
      session->event( tab ).
      cl_abap_unit_assert=>assert_bound( session->app( ) ).
      session->event( `HOME` ).
    ENDLOOP.
  ENDMETHOD.
  METHOD postings_refused.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>refuse( command = `LOAD` amount = 12 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Not enough available stock for this load.`
                                        act = zcerp_cl_99_lab=>refuse( command = `LOAD` amount = 121 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Load a truck and choose an open port first.`
                                        act = zcerp_cl_99_lab=>refuse( `DISPATCH` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>refuse( `PICK` ) ).
    lab->plant-stock = 1.
    cl_abap_unit_assert=>assert_equals( exp = `Insufficient stock. Run production first.`
                                        act = zcerp_cl_99_lab=>refuse( `PICK` ) ).
    lab->plant-stock = 120.
    lab->plant-configured = abap_true.
    lab->plant-demand = 5.
    cl_abap_unit_assert=>assert_equals( exp = `This load exceeds the remaining order. Reduce the pallet count.`
                                        act = zcerp_cl_99_lab=>refuse( command = `LOAD` amount = 6 ) ).
    lab->plant-picked = 5.
    cl_abap_unit_assert=>assert_equals( exp = `Order covered. Dispatch the truck or release another order.`
                                        act = zcerp_cl_99_lab=>refuse( `PICK` ) ).
    lab->plant-hold = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `Lot on hold. Inspect and release the part in Quality.`
                                        act = zcerp_cl_99_lab=>refuse( command = `LOAD` amount = 1 ) ).
    lab->plant-repair = 2.
    cl_abap_unit_assert=>assert_equals( exp = `Maintenance already scheduled.` act = zcerp_cl_99_lab=>refuse( `SERVICE` ) ).
  ENDMETHOD.

  METHOD loading_bay.
    lab->tab = `TRUCK`.
    lab->dock_open( ).
    cl_abap_unit_assert=>assert_equals( exp = 4 act = lines( lab->load ) msg = `The dock offers four pallets` ).
    cl_abap_unit_assert=>assert_equals( exp = 34 act = lab->deck_width ).
    cl_abap_unit_assert=>assert_equals( exp = 12 act = lab->pallets ).
    lab->dock_event( `CARGO_AUTO` ).
    cl_abap_unit_assert=>assert_equals( exp = 12 act = lines( lab->manifest ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12` act = lab->figures[ 1 ]-col2 ).
    " A pallet turned into its neighbour keeps its place.
    DATA(before) = lab->load.
    lab->load[ 1 ]-x = lab->load[ 2 ]-x.
    lab->load[ 1 ]-y = lab->load[ 2 ]-y.
    lab->chosen = lab->load[ 1 ]-key.
    lab->dock_event( `CARGO_TURN` ).
    cl_abap_unit_assert=>assert_equals( exp = before act = lab->load ).
    cl_abap_unit_assert=>assert_not_initial( lab->notice ).
    lab->dock_event( `CARGO_REMOVE` ).
    cl_abap_unit_assert=>assert_equals( exp = 11 act = lines( lab->manifest ) ).
    lab->dock_event( `CARGO_STAGE` ).
    cl_abap_unit_assert=>assert_equals( exp = 11 act = lab->plant-loaded ).
    cl_abap_unit_assert=>assert_equals( exp = 109 act = lab->plant-stock ).
    cl_abap_unit_assert=>assert_equals( exp = 11 act = lines( zcerp_cl_99_lab=>cargo ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Trailer` act = zcerp_cl_99_lab=>vehicle ).
    lab->simulate( `CLOSE PORT` ).
    lab->dock_event( `CARGO_SHIP` ).
    cl_abap_unit_assert=>assert_equals( exp = `Hamburg is closed. Reroute in Global control tower.` act = lab->notice ).
    cl_abap_unit_assert=>assert_equals( exp = 11 act = lab->plant-loaded ).
    lab->simulate( `REROUTE` ).
    lab->dock_event( `CARGO_SHIP` ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = lab->plant-loaded ).
    cl_abap_unit_assert=>assert_equals( exp = `Rotterdam` act = zcerp_cl_99_lab=>shipment-via ).
    cl_abap_unit_assert=>assert_equals( exp = 11 act = lines( zcerp_cl_99_lab=>shipment-cargo ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>cargo ).
    cl_abap_unit_assert=>assert_initial( lab->manifest ).
    " A van carries less: the plan leaves the rest on the dock.
    lab->carrier = `Van`.
    lab->dock_event( `CARGO_VEHICLE` ).
    lab->pallets = 12.
    lab->dock_event( `CARGO_AUTO` ).
    cl_abap_unit_assert=>assert_equals( exp = 1600 act = lab->deck_limit ).
    cl_abap_unit_assert=>assert_true( xsdbool( lines( lab->manifest ) BETWEEN 1 AND 11 ) ).
  ENDMETHOD.

  METHOD packing_bench.
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 3 ).
    lab->tab = `PACK3D`.
    lab->dock_open( ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( lab->load ) msg = `Only the pallets of the order wait` ).
    DO 4 TIMES.
      lab->dock_event( `CARGO_ADD` ).
    ENDDO.
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( lab->manifest ) ).
    cl_abap_unit_assert=>assert_equals( exp = `3 / 3` act = lab->figures[ 1 ]-col2 ).
    lab->dock_event( `CARGO_STAGE` ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lab->plant-loaded ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( zcerp_cl_99_lab=>cargo ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Staged 3 pallets. Open the truck to inspect and dispatch.` act = lab->notice ).
    " The truck opens with what the bench staged.
    lab->tab = `TRUCK`.
    lab->dock_open( ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( lab->manifest ) ).
  ENDMETHOD.

  METHOD quality_desk.
    lab->tab = `VISION`.
    lab->quality_open( ).
    cl_abap_unit_assert=>assert_not_initial( lab->master ).
    cl_abap_unit_assert=>assert_differs( exp = lab->master act = lab->picture ).
    lab->quality_event( `QM_RELEASE` ).
    cl_abap_unit_assert=>assert_false( lab->plant-inspected ).
    lab->regions = VALUE #( ( key = `1` x = 270 y = 30 width = 30 height = 70 pixels = 310 ) ).
    lab->quality_event( `QM_FOUND` ).
    cl_abap_unit_assert=>assert_equals( exp = `Review` act = lab->figures[ 2 ]-col2 ).
    lab->quality_event( `QM_RELEASE` ).
    cl_abap_unit_assert=>assert_false( lab->plant-inspected ).
    lab->quality_event( `QM_HOLD` ).
    cl_abap_unit_assert=>assert_true( lab->plant-hold ).
    lab->quality_event( `QM_CLEAN` ).
    cl_abap_unit_assert=>assert_equals( exp = lab->master act = lab->picture ).
    cl_abap_unit_assert=>assert_equals( exp = `Waiting` act = lab->figures[ 2 ]-col2 ).
    lab->quality_event( `QM_FOUND` ).
    cl_abap_unit_assert=>assert_equals( exp = `Pass` act = lab->figures[ 2 ]-col2 ).
    lab->quality_event( `QM_RELEASE` ).
    cl_abap_unit_assert=>assert_false( lab->plant-hold ).
    cl_abap_unit_assert=>assert_true( lab->plant-inspected ).
  ENDMETHOD.

  METHOD parcel_check.
    lab->tab = `COUNT`.
    lab->quality_open( ).
    lab->quality_event( `QM_SCAN` ).
    cl_abap_unit_assert=>assert_equals( exp = `No parcels detected. Try the sample.` act = lab->notice ).
    lab->regions = VALUE #( ( key = `1` ) ( key = `2` marked = abap_true ) ( key = `3` ) ).
    lab->quality_event( `QM_FOUND` ).
    cl_abap_unit_assert=>assert_equals( exp = `3` act = lab->figures[ 1 ]-col2 ).
    cl_abap_unit_assert=>assert_equals( exp = `1` act = lab->figures[ 2 ]-col2 ).
    lab->quality_event( `QM_SCAN` ).
    cl_abap_unit_assert=>assert_false( lab->plant-hold ).
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 5 ).
    lab->quality_event( `QM_SCAN` ).
    cl_abap_unit_assert=>assert_true( lab->plant-hold ).
    lab->regions = VALUE #( ( key = `1` ) ).
    lab->quality_event( `QM_FOUND` ).
    lab->quality_event( `QM_SCAN` ).
    cl_abap_unit_assert=>assert_equals( exp = `No red markers. Existing holds require manual review.` act = lab->notice ).
  ENDMETHOD.
  METHOD next_posting.
    cl_abap_unit_assert=>assert_equals( exp = `CONFIGURE` act = zcerp_cl_99_lab=>next_action( ) ).
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 4 ).
    cl_abap_unit_assert=>assert_equals( exp = `STEP` act = zcerp_cl_99_lab=>next_action( ) ).
    zcerp_cl_99_lab=>record( `LEAK` ).
    cl_abap_unit_assert=>assert_equals( exp = `SERVICE` act = zcerp_cl_99_lab=>next_action( ) ).
    zcerp_cl_99_lab=>record( `SERVICE` ).
    cl_abap_unit_assert=>assert_equals( exp = `STEP` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-pending = 0.
    cl_abap_unit_assert=>assert_equals( exp = `RELEASE` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-hold = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `HOLD` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-hold = abap_false.
    lab->plant-inspected = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `PICK` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-blocked = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `OPEN A12` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-blocked = abap_false.
    lab->plant-picked = 4.
    cl_abap_unit_assert=>assert_equals( exp = `LOAD` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-loaded = 4.
    lab->plant-closed = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `REROUTE` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-detour = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = `DISPATCH` act = zcerp_cl_99_lab=>next_action( ) ).
    lab->plant-demand = 0.
    cl_abap_unit_assert=>assert_equals( exp = `DONE` act = zcerp_cl_99_lab=>next_action( ) ).
  ENDMETHOD.

  METHOD autonomous_line.
    lab->tab = `AUTO`.
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 5 ).
    " One posting per cycle until the order has left: produce, release, pick, load, dispatch.
    DO 12 TIMES.
      IF zcerp_cl_99_lab=>next_action( ) = `DONE`.
        EXIT.
      ENDIF.
      lab->factory_event( `CYCLE` ).
    ENDDO.
    cl_abap_unit_assert=>assert_equals( exp = `DONE` act = zcerp_cl_99_lab=>next_action( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = lab->plant-demand ).
    cl_abap_unit_assert=>assert_equals( exp = 5 act = lines( zcerp_cl_99_lab=>shipment-cargo ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Trailer` act = zcerp_cl_99_lab=>shipment-vehicle ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>cargo ).
    cl_abap_unit_assert=>assert_equals( exp = `Order shipped. Review tracking and costs.` act = lab->phase ).
    " A hold stops the line: the cycle posts nothing.
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 2 ).
    zcerp_cl_99_lab=>record( `HOLD` ).
    DATA(before) = lab->plant.
    lab->factory_event( `CYCLE` ).
    cl_abap_unit_assert=>assert_equals( exp = before act = lab->plant ).
    cl_abap_unit_assert=>assert_equals( exp = `Lot on hold. Inspect it in Quality.` act = lab->phase ).
  ENDMETHOD.

  METHOD factory_floor.
    lab->tab = `TWIN`.
    lab->factory_show( ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( lab->pins ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( lab->tracks ) msg = `Robots drive, nothing is produced` ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lab->parts[ key = `BARRIER` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 20 act = REDUCE i( INIT n = 0 FOR part IN lab->parts WHERE ( key CP `BOX-*` ) NEXT n = n + 1 ) ).
    lab->factory_event( `AISLE` ).
    cl_abap_unit_assert=>assert_true( lab->plant-blocked ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lab->parts[ key = `BARRIER` ] ) ) ).
    cl_abap_unit_assert=>assert_initial( lab->tracks ).
    cl_abap_unit_assert=>assert_equals( exp = `Open A12` act = lab->aisle_label ).
    lab->factory_event( `AISLE` ).
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 12 ).
    lab->factory_event( `LEAK` ).
    cl_abap_unit_assert=>assert_equals( exp = `Error` act = lab->parts[ key = `ASSEMBLY` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( lab->tracks ) msg = `The belt stands` ).
    lab->factory_event( `SERVICE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning` act = lab->parts[ key = `ASSEMBLY` ]-state ).
    lab->factory_event( `SERVICE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Maintenance already scheduled.` act = lab->notice ).
    lab->factory_event( `STEP` ).
    lab->factory_event( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( lab->tracks ) msg = `Pumps move on the belt again` ).
    cl_abap_unit_assert=>assert_equals( exp = `2` act = lab->figures[ 1 ]-col2 ).
  ENDMETHOD.

  METHOD route_forecast.
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 40 ).
    DATA(direct) = zcerp_cl_99_lab=>forecast( detour = abap_false delay = 8 ).
    DATA(around) = zcerp_cl_99_lab=>forecast( detour = abap_true delay = 8 ).
    " 40 units: 7 hours of production, 2 trailers, then 4 + 8 or 8 hours in transit
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_cl_99_lab=>ty_route( port = `Hamburg` trips = 2 rate = 8 cost = 320 eta = 21 ) act = direct ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_cl_99_lab=>ty_route( port = `Rotterdam` trips = 2 rate = 13 cost = 520 eta = 17 ) act = around ).
    zcerp_cl_99_lab=>record( `LEAK` ).
    cl_abap_unit_assert=>assert_equals( exp = 320 + 180 act = zcerp_cl_99_lab=>forecast( abap_false )-cost ).
    cl_abap_unit_assert=>assert_equals( exp = 7 + 2 + 2 + 4 act = zcerp_cl_99_lab=>forecast( abap_false )-eta ).
    lab->tab = `WHATIF`.
    lab->delay = 8.
    lab->whatif_event( `REROUTE` ).
    cl_abap_unit_assert=>assert_true( lab->plant-detour ).
    cl_abap_unit_assert=>assert_equals( exp = `Rotterdam` act = lab->figures[ 3 ]-col2 ).
    cl_abap_unit_assert=>assert_equals( exp = `Rotterdam saves 4 h for EUR 200 more.` act = lab->advice ).
    lab->delay = 0.
    lab->whatif_event( `WHATIF_DELAY` ).
    cl_abap_unit_assert=>assert_equals( exp = `Hamburg saves EUR 200 with no extra travel time.` act = lab->advice ).
  ENDMETHOD.

  METHOD pump_quote.
    DATA(offer) = zcerp_cl_99_lab=>quote( motor = 5 steel = abap_false quantity = 12 ).
    cl_abap_unit_assert=>assert_true( offer-valid ).
    cl_abap_unit_assert=>assert_equals( exp = 12 * ( 600 + 230 + 48 + 68 ) act = offer-total ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = offer-lead_days ).
    cl_abap_unit_assert=>assert_equals( exp = `Cast casing` act = offer-rows[ 2 ]-part ).
    offer = zcerp_cl_99_lab=>quote( motor = 11 steel = abap_true quantity = 7 ).
    cl_abap_unit_assert=>assert_equals( exp = 7 * ( 1320 + 480 + 48 + 68 ) act = offer-total ).
    cl_abap_unit_assert=>assert_equals( exp = 5 act = offer-lead_days ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_99_lab=>quote( motor = 11 steel = abap_false quantity = 7 )-valid ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_99_lab=>quote( motor = 5 steel = abap_false quantity = 0 )-valid ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_99_lab=>quote( motor = 5 steel = abap_false quantity = 1000 )-valid ).
  ENDMETHOD.

  METHOD configurator.
    lab->tab = `CONFIG`.
    lab->config_open( ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR 11352` act = lab->figures[ 1 ]-col2 ).
    DATA(assembled) = lab->parts[ key = `MOTOR` ]-x.
    lab->config_event( `CONFIG_EXPLODE` ).
    cl_abap_unit_assert=>assert_true( xsdbool( lab->parts[ key = `MOTOR` ]-x < assembled ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Assemble` act = lab->run_label ).
    lab->motor_kw = `11`.
    lab->config_event( `CONFIG_RELEASE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Correct the configuration first.` act = lab->notice ).
    cl_abap_unit_assert=>assert_false( lab->plant-configured ).
    lab->housing = `STEEL`.
    lab->finish = `#00b6a8`.
    lab->units = 7.
    lab->buyer = `0000300020`.
    lab->reference = `PO-2048`.
    lab->config_event( `CONFIG_RELEASE` ).
    cl_abap_unit_assert=>assert_true( lab->plant-configured ).
    cl_abap_unit_assert=>assert_equals( exp = 7 act = lab->plant-demand ).
    cl_abap_unit_assert=>assert_equals( exp = 11 act = lab->plant-motor ).
    cl_abap_unit_assert=>assert_equals( exp = `PO-2048` act = lab->plant-po_ref ).
    cl_abap_unit_assert=>assert_equals( exp = 7 * 1916 act = lab->plant-net_value ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_cl_99_lab=>ty_product( motor = 11 color = `#00b6a8` steel = abap_true ) act = zcerp_cl_99_lab=>product ).
    cl_abap_unit_assert=>assert_initial( lab->reference ).
    cl_abap_unit_assert=>assert_equals( exp = `#00b6a8` act = lab->parts[ key = `MOTOR` ]-color ).
  ENDMETHOD.
  METHOD floor_cells.
    DATA(cells) = zcerp_cl_99_lab=>layout_default( ).
    cl_abap_unit_assert=>assert_equals( exp = 336 act = strlen( cells ) ).
    cl_abap_unit_assert=>assert_equals( exp = 48 act = count( val = cells sub = `R` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = count( val = cells sub = `D` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = count( val = cells sub = `C` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `.` act = substring( val = cells off = zcerp_cl_99_lab=>crossing len = 1 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `A01` act = zcerp_cl_99_lab=>bin_name( 0 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `G12` act = zcerp_cl_99_lab=>bin_name( zcerp_cl_99_lab=>crossing ) ).
    cl_abap_unit_assert=>assert_equals( exp = `N24` act = zcerp_cl_99_lab=>bin_name( 335 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 51 act = zcerp_cl_99_lab=>bin_index( ` c04 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1 act = zcerp_cl_99_lab=>bin_index( `C25` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1 act = zcerp_cl_99_lab=>bin_index( `Q01` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1 act = zcerp_cl_99_lab=>bin_index( `C4` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 54 act = lines( zcerp_cl_99_lab=>floor_items( cells ) ) ).
    DATA(every) = zcerp_cl_99_lab=>floor_items( cells = cells every = abap_true ).
    cl_abap_unit_assert=>assert_equals( exp = 336 act = lines( every ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = every[ key = `C04` ]-x ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = every[ key = `C04` ]-y ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>layout_refusal( cells ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_99_lab=>layout_refusal( translate( val = cells from = `D` to = `.` ) ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_99_lab=>layout_refusal( translate( val = cells from = `.` to = `R` ) ) ).
  ENDMETHOD.

  METHOD layout_designer.
    DATA(session) = z2ui5_cl_ui5_test=>start( NEW zcerp_cl_99_lab( ) ).
    session->event( `LAYOUT` ).
    DATA(app) = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 336 act = lines( app->plan ) ).
    cl_abap_unit_assert=>assert_equals( exp = 144 act = lines( app->trace ) msg = `Three levels a rack` ).
    cl_abap_unit_assert=>assert_equals( exp = 54 act = lines( app->parts ) ).
    " a rack on A05, with the brush the screen starts with
    session->event( val = `LAYOUT_CELL` t_arg = VALUE #( ( `A05` ) ) ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 147 act = lines( app->trace ) ).
    cl_abap_unit_assert=>assert_equals( exp = `A05` act = app->located ).
    cl_abap_unit_assert=>assert_equals( exp = 48 act = count( val = zcerp_cl_99_lab=>layout sub = `R` ) msg = `Not applied yet` ).
    " the crossing stays free
    session->event( val = `LAYOUT_CELL` t_arg = VALUE #( ( `G12` ) ) ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `A12 is reserved for the shared crossing.` act = app->notice ).
    cl_abap_unit_assert=>assert_equals( exp = 147 act = lines( app->trace ) ).
    session->event( `LAYOUT_SAVE` ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 49 act = count( val = zcerp_cl_99_lab=>layout sub = `R` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `LAYOUT` act = app->plant-activity ).
    " erase a door with the brush set on the screen, then take it back
    session->set_model( path = `/BRUSH` val = `.` ).
    session->event( val = `LAYOUT_CELL` t_arg = VALUE #( ( `C24` ) ) ).
    session->event( val = `LAYOUT_CELL` t_arg = VALUE #( ( `G24` ) ) ).
    session->event( val = `LAYOUT_CELL` t_arg = VALUE #( ( `K24` ) ) ).
    session->event( `LAYOUT_SAVE` ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Keep racks, a door, a charging point and 20 free cells.` act = app->notice ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = count( val = zcerp_cl_99_lab=>layout sub = `D` ) ).
    session->event( `LAYOUT_UNDO` ).
    session->event( `LAYOUT_SAVE` ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = count( val = zcerp_cl_99_lab=>layout sub = `D` ) ).
    session->event( `LAYOUT_DEFAULT` ).
    session->event( `LAYOUT_SAVE` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_99_lab=>layout_default( ) act = zcerp_cl_99_lab=>layout ).
  ENDMETHOD.

  METHOD robot_fleet.
    lab->tab = `FLEET`.
    lab->fleet_open( ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( lab->fleet ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( lab->movers ) ).
    cl_abap_unit_assert=>assert_initial( lab->ways ).
    lab->fleet_tick( ).
    lab->fleet_show( ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( lab->ways ) msg = `Every robot has a way around the racks` ).
    LOOP AT lab->fleet INTO DATA(robot).
      cl_abap_unit_assert=>assert_true( xsdbool( lines( robot-way ) >= 2 AND robot-length > 0 ) ).
      " no robot stands in a rack
      DATA(cell) = trunc( robot-y ) * zcerp_cl_99_lab=>floor_width + trunc( robot-x ).
      cl_abap_unit_assert=>assert_equals( exp = `.` act = substring( val = zcerp_cl_99_lab=>layout off = cell len = 1 ) ).
    ENDLOOP.
    " the robots collect, deliver at a door, and what they deliver is picked
    DATA(picked) = lab->plant-picked.
    DO 120 TIMES.
      lab->fleet_tick( ).
    ENDDO.
    lab->fleet_show( ).
    cl_abap_unit_assert=>assert_true( xsdbool( REDUCE i( INIT n = 0 FOR bot IN lab->fleet NEXT n = n + bot-trips ) > 0 ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lab->plant-picked > picked ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( lab->crew ) ).
    " a way along a line of 3 + 4
    DATA(way) = VALUE z2ui5_cl_cci_floor_plan=>ty_t_point( ( x = 0 y = 0 ) ( x = 3 y = 0 ) ( x = 3 y = 4 ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_cci_floor_plan=>ty_s_point( x = 2 y = 0 ) act = lab->along( way = way distance = 2 ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_cci_floor_plan=>ty_s_point( x = 3 y = 1 ) act = lab->along( way = way distance = 4 ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_cci_floor_plan=>ty_s_point( x = 3 y = 4 ) act = lab->along( way = way distance = 9 ) ).
  ENDMETHOD.

  METHOD rack_scanner.
    lab->tab = `AR`.
    lab->rack_open( ).
    cl_abap_unit_assert=>assert_equals( exp = `C04` act = lab->located ).
    " 120 pumps over 48 racks: 3 in the first 24, 2 in the others
    cl_abap_unit_assert=>assert_equals( exp = `3 PC` act = lab->figures[ 2 ]-col2 ).
    lab->rack_find( `l19-2` ).
    lab->rack_show( ).
    cl_abap_unit_assert=>assert_equals( exp = `L19` act = lab->located ).
    cl_abap_unit_assert=>assert_equals( exp = `2 PC` act = lab->figures[ 2 ]-col2 ).
    lab->rack_find( `A01` ).
    cl_abap_unit_assert=>assert_equals( exp = `Unknown bin. Try C04.` act = lab->notice ).
    cl_abap_unit_assert=>assert_equals( exp = `L19` act = lab->located ).
    cl_abap_unit_assert=>assert_true( lab->plan[ key = `C01` ]-disabled ).
    lab->rack_event( `RACK_PICK` ).
    cl_abap_unit_assert=>assert_equals( exp = `Picked 2 PC from W100.` act = lab->notice ).
    cl_abap_unit_assert=>assert_equals( exp = `118 PC` act = lab->figures[ 4 ]-col2 ).
    zcerp_cl_99_lab=>record( `HOLD` ).
    lab->rack_event( `RACK_PICK` ).
    cl_abap_unit_assert=>assert_equals( exp = `Lot on hold. Inspect and release the part in Quality.` act = lab->notice ).
  ENDMETHOD.

  METHOD vibration_sensor.
    cl_abap_unit_assert=>assert_equals( exp = -1 act = zcerp_cl_99_lab=>due( VALUE #( ( '2.0' ) ( '2.0' ) ( '2.0' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1 act = zcerp_cl_99_lab=>due( VALUE #( ( '5.0' ) ( '4.0' ) ( '3.0' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = zcerp_cl_99_lab=>due( VALUE #( ( '8.0' ) ( '9.0' ) ) ) ).
    " half a millimetre an hour from 5: four hours to 9 from 7
    cl_abap_unit_assert=>assert_equals( exp = 4 act = zcerp_cl_99_lab=>due( VALUE #( ( '5.0' ) ( '5.5' ) ( '6.0' ) ( '6.5' ) ( '7.0' ) ) ) ).
    lab->tab = `HEALTH`.
    lab->rate = '1.5'.
    DATA(hour) = lab->plant-step.
    lab->health_event( `HEALTH_READ` ).
    cl_abap_unit_assert=>assert_equals( exp = 7 act = lines( zcerp_cl_99_lab=>sensor ) ).
    cl_abap_unit_assert=>assert_equals( exp = hour + 1 act = lab->plant-step ).
    cl_abap_unit_assert=>assert_equals( exp = 7 act = lines( lab->vibration-data-labels ) ).
    DO 6 TIMES.
      lab->health_event( `HEALTH_READ` ).
    ENDDO.
    cl_abap_unit_assert=>assert_true( lab->plant-broken ).
    cl_abap_unit_assert=>assert_equals( exp = `Reached` act = lab->figures[ 2 ]-col2 ).
    DATA(readings) = lines( zcerp_cl_99_lab=>sensor ).
    lab->health_event( `HEALTH_READ` ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump stopped. Schedule maintenance and advance two hours.` act = lab->notice ).
    cl_abap_unit_assert=>assert_equals( exp = readings act = lines( zcerp_cl_99_lab=>sensor ) ).
    lab->health_event( `HEALTH_SERVICE` ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lab->plant-repair ).
    lab->health_event( `HEALTH_SERVICE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Maintenance already scheduled.` act = lab->notice ).
    lab->health_event( `HEALTH_HOUR` ).
    lab->health_event( `HEALTH_HOUR` ).
    cl_abap_unit_assert=>assert_false( lab->plant-broken ).
    cl_abap_unit_assert=>assert_equals( exp = 4 act = lines( zcerp_cl_99_lab=>sensor ) msg = `The repaired pump runs smoothly` ).
    cl_abap_unit_assert=>assert_equals( exp = `Running` act = lab->figures[ 3 ]-col2 ).
  ENDMETHOD.

  METHOD posting_journal.
    zcerp_cl_99_lab=>record( `PICK` ).
    DATA(entry) = zcerp_cl_99_lab=>journal[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `PICK` act = entry-action ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = entry-units ).
    cl_abap_unit_assert=>assert_equals( exp = 118 act = entry-stock ).
    cl_abap_unit_assert=>assert_equals( exp = `Hamburg` act = entry-port ).
    zcerp_cl_99_lab=>record( `PICK` ).
    zcerp_cl_99_lab=>record( `STEP` ).
    DATA(bars) = zcerp_cl_99_lab=>grouped( by = `action` metric = `units` ).
    cl_abap_unit_assert=>assert_equals( exp = `STEP / 6` act = bars[ 1 ]-label msg = `An hour produces six pumps` ).
    cl_abap_unit_assert=>assert_equals( exp = 100 act = bars[ 1 ]-share ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK / 4` act = bars[ 2 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = 66 act = bars[ 2 ]-share ).
    bars = zcerp_cl_99_lab=>grouped( by = `action` metric = `events` ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK / 2` act = bars[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = 50 act = bars[ 2 ]-share ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>grouped( by = `colour` metric = `units` ) ).
    " the orders of the shift: one row an order, the active one first
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>register ).
    zcerp_cl_99_lab=>record( command = `CONFIGURE` amount = 6 ).
    zcerp_cl_99_lab=>record( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( zcerp_cl_99_lab=>register ) ).
    cl_abap_unit_assert=>assert_equals( exp = lab->plant-sales act = zcerp_cl_99_lab=>register[ 1 ]-sales ).
  ENDMETHOD.

  METHOD offline_queue.
    zcerp_cl_99_lab=>offline = abap_true.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>queue_pick( ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>queue_pick( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 118 act = zcerp_cl_99_lab=>queue[ 2 ]-stock msg = `The stock the second pick expects` ).
    cl_abap_unit_assert=>assert_equals( exp = 120 act = lab->plant-stock msg = `Nothing posted yet` ).
    cl_abap_unit_assert=>assert_equals( exp = `Reconnect first.` act = zcerp_cl_99_lab=>queue_sync( ) ).
    zcerp_cl_99_lab=>offline = abap_false.
    " another operator picks in between
    zcerp_cl_99_lab=>record( `PICK` ).
    cl_abap_unit_assert=>assert_equals( exp = `Conflict. Review stock before retrying.` act = zcerp_cl_99_lab=>queue_sync( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( zcerp_cl_99_lab=>queue ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Queue synchronized.` act = zcerp_cl_99_lab=>queue_sync( abap_true ) ).
    cl_abap_unit_assert=>assert_equals( exp = 114 act = lab->plant-stock ).
    cl_abap_unit_assert=>assert_equals( exp = `Nothing queued.` act = zcerp_cl_99_lab=>queue_sync( ) ).
    zcerp_cl_99_lab=>plant-stock = 3.
    zcerp_cl_99_lab=>offline = abap_true.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>queue_pick( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Insufficient local stock.` act = zcerp_cl_99_lab=>queue_pick( ) ).
  ENDMETHOD.

  METHOD mobile_scanner.
    lab->tab = `OFFLINE`.
    lab->scanner_event( `NET_TOGGLE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Reconnect` act = lab->net_label ).
    cl_abap_unit_assert=>assert_equals( exp = `Queue pick` act = lab->pick_label ).
    lab->scanner_event( `QUEUE_PICK` ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( lab->waiting ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1 picks wait on this device.` act = lab->phase ).
    lab->scanner_event( `QUEUE_OTHER` ).
    cl_abap_unit_assert=>assert_equals( exp = 118 act = lab->plant-stock msg = `The competing pick posts at once` ).
    " back online: the queue is posted - but the stock moved
    lab->scanner_event( `NET_TOGGLE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Conflict. Review stock before retrying.` act = lab->notice ).
    cl_abap_unit_assert=>assert_equals( exp = `Conflict. Stock changed after the pick was queued.` act = lab->phase ).
    lab->scanner_event( `QUEUE_REBASE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Queue synchronized.` act = lab->notice ).
    cl_abap_unit_assert=>assert_equals( exp = `All picks synchronized.` act = lab->phase ).
    cl_abap_unit_assert=>assert_equals( exp = 116 act = lab->plant-stock ).
    " the browser reports a lost connection
    lab->net = `offline`.
    lab->scanner_event( `NET_CHANGE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Offline` act = lab->figures[ 1 ]-col2 ).
    lab->scanner_event( `QUEUE_PICK` ).
    lab->scanner_event( `QUEUE_DROP` ).
    cl_abap_unit_assert=>assert_initial( lab->waiting ).
  ENDMETHOD.

  METHOD order_lock.
    zcerp_cl_99_lab=>operator = `ANNA`.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>owner( ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>claim( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ANNA` act = zcerp_cl_99_lab=>owner( ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>refuse( `PICK` ) ).
    zcerp_cl_99_lab=>operator = `BEN`.
    cl_abap_unit_assert=>assert_equals( exp = `Already claimed by the other operator.` act = zcerp_cl_99_lab=>claim( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Only the owner can release.` act = zcerp_cl_99_lab=>release( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Another operator owns this order. Ask them to release it.` act = zcerp_cl_99_lab=>refuse( `PICK` ) ).
    " the lock ends by itself
    zcerp_cl_99_lab=>lock_until = zabaputil_cl_util_util_context=>time_subtract_seconds(
        time = zabaputil_cl_util_util_context=>time_get_timestampl( ) seconds = 1 ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>owner( ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>claim( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `BEN` act = zcerp_cl_99_lab=>owner( ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>release( ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_lab=>owner( ) ).
    CLEAR zcerp_cl_99_lab=>operator.
  ENDMETHOD.

  METHOD shared_order.
    zcerp_cl_99_lab=>operator = `ANNA`.
    lab->tab = `TEAM`.
    lab->team_event( `TEAM_PICK` ).
    cl_abap_unit_assert=>assert_equals( exp = `Claim the order in this tab first.` act = lab->notice ).
    cl_abap_unit_assert=>assert_initial( lab->plant-picked ).
    lab->team_event( `TEAM_CLAIM` ).
    cl_abap_unit_assert=>assert_equals( exp = `ANNA` act = lab->figures[ 2 ]-col2 ).
    lab->team_event( `TEAM_PICK` ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lab->plant-picked ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK` act = lab->ledger[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `ANNA` act = lab->ledger[ 1 ]-operator ).
    lab->team_event( `TEAM_FREE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Unclaimed` act = lab->figures[ 2 ]-col2 ).
    CLEAR zcerp_cl_99_lab=>operator.
  ENDMETHOD.

  METHOD assistant.
    lab->tab = `COPILOT`.
    lab->question = `How much stock is left?`.
    lab->copilot_ask( ).
    cl_abap_unit_assert=>assert_char_cp( exp = `W100 has 120 available*` act = lab->answer ).
    cl_abap_unit_assert=>assert_initial( lab->proposal ).
    lab->question = `Dance`.
    lab->copilot_ask( ).
    cl_abap_unit_assert=>assert_equals( exp = `Choose a supported prompt. No changes were made.` act = lab->answer ).
    " a posting is only a preview until it is confirmed
    lab->question = `Pick 2`.
    lab->copilot_ask( ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK` act = lab->proposal ).
    cl_abap_unit_assert=>assert_equals( exp = `Preview / PICK / 120 to 118 units / W100` act = lab->answer ).
    cl_abap_unit_assert=>assert_equals( exp = 120 act = lab->plant-stock ).
    lab->copilot_event( `COPILOT_CONFIRM` ).
    cl_abap_unit_assert=>assert_equals( exp = `Confirmed / PICK / Stock 118` act = lab->answer ).
    cl_abap_unit_assert=>assert_initial( lab->proposal ).
    " the preview is void once the warehouse moved on
    lab->question = `Block A12`.
    lab->copilot_ask( ).
    zcerp_cl_99_lab=>record( `STEP` ).
    lab->copilot_event( `COPILOT_CONFIRM` ).
    cl_abap_unit_assert=>assert_equals( exp = `The warehouse changed. Preview the action again.` act = lab->answer ).
    cl_abap_unit_assert=>assert_false( lab->plant-blocked ).
    lab->copilot_ask( ).
    lab->copilot_event( `COPILOT_CANCEL` ).
    cl_abap_unit_assert=>assert_equals( exp = `Cancelled.` act = lab->answer ).
    lab->copilot_event( `COPILOT_CONFIRM` ).
    cl_abap_unit_assert=>assert_false( lab->plant-blocked ).
    " a balanced trailer for the open units
    lab->question = `Optimize truck loading`.
    lab->copilot_ask( ).
    cl_abap_unit_assert=>assert_equals( exp = `LOAD` act = lab->proposal ).
    cl_abap_unit_assert=>assert_equals( exp = 12 act = lines( lab->suggested ) ).
    lab->copilot_event( `COPILOT_CONFIRM` ).
    cl_abap_unit_assert=>assert_equals( exp = 12 act = lab->plant-loaded ).
    cl_abap_unit_assert=>assert_equals( exp = 12 act = lines( zcerp_cl_99_lab=>cargo ) ).
    lab->question = `Why has my order not shipped?`.
    lab->copilot_ask( ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Order W100 / 12 open. *` act = lab->answer ).
  ENDMETHOD.

  METHOD bi_studio.
    DATA(session) = z2ui5_cl_ui5_test=>start( NEW zcerp_cl_99_lab( ) ).
    session->event( `BI` ).
    DATA(app) = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( app->boards ) ).
    cl_abap_unit_assert=>assert_equals( exp = `units by action` act = app->boards[ 1 ]-title ).
    session->set_model( path = `/GROUP_BY` val = `port` ).
    session->set_model( path = `/METRIC` val = `events` ).
    session->event( `BI_ADD` ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `events by port` act = app->boards[ 2 ]-title ).
    session->event( `STEP` ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Hamburg / *` act = app->boards[ 2 ]-bars[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = `STEP` act = app->ledger[ 1 ]-action ).
    session->event( val = `BI_REMOVE` t_arg = VALUE #( ( `1` ) ) ).
    app = CAST zcerp_cl_99_lab( session->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( app->boards ) ).
    cl_abap_unit_assert=>assert_equals( exp = `events by port` act = app->boards[ 1 ]-title ).
  ENDMETHOD.

  METHOD control_tower.
    lab->tab = `GLOBE`.
    lab->tower_show( ).
    cl_abap_unit_assert=>assert_equals( exp = `Hamburg` act = lab->figures[ 1 ]-col2 ).
    cl_abap_unit_assert=>assert_equals( exp = `No truck dispatched yet.` act = lab->dispatch_note ).
    lab->tower_event( `TOWER_PORT` ).
    cl_abap_unit_assert=>assert_equals( exp = `Closed` act = lab->figures[ 1 ]-col2 ).
    cl_abap_unit_assert=>assert_equals( exp = `Reopen Hamburg` act = lab->port_label ).
    cl_abap_unit_assert=>assert_equals( exp = `Error` act = lab->ports[ key = `HAM` ]-state ).
    lab->tower_event( `REROUTE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Rotterdam` act = lab->figures[ 1 ]-col2 ).
    cl_abap_unit_assert=>assert_equals( exp = `RTM` act = lab->lanes[ 1 ]-to ).
    lab->tower_event( `TOWER_PORT` ).
    cl_abap_unit_assert=>assert_equals( exp = `Hamburg` act = lab->figures[ 1 ]-col2 ).
    zcerp_cl_99_lab=>record( command = `LOAD` amount = 3 ).
    zcerp_cl_99_lab=>shipment = VALUE #( vehicle = `Van` via = `Hamburg` hour = lab->plant-step cargo = VALUE #( ( key = `P1` ) ( key = `P2` ) ) ).
    lab->tower_event( `STEP` ).
    cl_abap_unit_assert=>assert_equals( exp = `Last dispatch: Van / 2 pallets via Hamburg / 1 h ago` act = lab->dispatch_note ).
  ENDMETHOD.
ENDCLASS.
