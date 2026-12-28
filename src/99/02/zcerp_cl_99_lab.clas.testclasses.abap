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
        ( `VISION` ) ( `BI` ) ( `OFFLINE` ) ( `TEAM` ) ( `COPILOT` ) ).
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
ENDCLASS.
