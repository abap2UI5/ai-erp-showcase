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
ENDCLASS.
