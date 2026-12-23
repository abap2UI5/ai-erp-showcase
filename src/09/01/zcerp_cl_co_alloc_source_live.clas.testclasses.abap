" The live source of the activity allocation against the mock of
" business-api: the sample controlling area 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.

    METHODS master        FOR TESTING RAISING cx_static_check.
    METHODS check_ok      FOR TESTING RAISING cx_static_check.
    METHODS check_error   FOR TESTING RAISING cx_static_check.
    METHODS posted        FOR TESTING RAISING cx_static_check.
    METHODS warning_stops FOR TESTING RAISING cx_static_check.

    METHODS source
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_alloc_source.

    METHODS header
      RETURNING
        VALUE(result) TYPE zcerp_if_co_alloc_source=>ty_s_header.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD source.

    result = NEW zcerp_cl_co_alloc_source_live( ).

  ENDMETHOD.

  METHOD header.

    result = VALUE #( posting_date = '20261130'
                      text         = `Test` ).

  ENDMETHOD.

  METHOD master.

    source( )->master_read( EXPORTING area         = `1000`
                                      year         = `2026`
                            IMPORTING cost_centers = DATA(lt_cost_center)
                                      activities   = DATA(lt_activity)
                                      orders       = DATA(lt_order)
                                      messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_cost_center ) ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = xsdbool( line_exists( lt_activity[ cost_center   = `4500`
                                                                                 activity_type = `ITSTD` ] ) ) ).
    " released and open: not the one completed technically, nor the closed one
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = xsdbool( line_exists( lt_order[ order = `400103` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = xsdbool( line_exists( lt_order[ order = `400104` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = xsdbool( line_exists( lt_order[ order = `400106` ] ) ) ).

  ENDMETHOD.

  METHOD check_ok.

    source( )->check( EXPORTING area     = `1000`
                                header   = header( )
                                items    = VALUE #( ( sender = `4500` activity_type = `ITSTD` quantity = 10
                                                      unit = `H` rec_cost_center = `4100` )
                                                    ( sender = `4500` activity_type = `ITSTD` quantity = 4
                                                      unit = `H` rec_order = `400103` ) )
                      IMPORTING messages = DATA(lt_message)
                                is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = xsdbool( line_exists( lt_message[ type = `E` ] ) ) ).

  ENDMETHOD.

  METHOD check_error.

    source( )->check( EXPORTING area     = `1000`
                                header   = header( )
                                items    = VALUE #( ( sender = `4500` activity_type = `NONE` quantity = 1
                                                      rec_cost_center = `4100` ) )
                      IMPORTING messages = DATA(lt_message)
                                is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD posted.

    source( )->post( EXPORTING area     = `1000`
                               header   = header( )
                               items    = VALUE #( ( sender = `4500` activity_type = `ITSTD` quantity = 10
                                                     unit = `H` rec_cost_center = `4100` ) )
                     IMPORTING document = DATA(lv_document)
                               is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).

  ENDMETHOD.

  METHOD warning_stops.

    " an order completed technically only warns - posted only when told to
    DATA(lt_item) = VALUE zcerp_if_co_alloc_source=>ty_t_item( ( sender = `4200` activity_type = `REPSTD` quantity = 2
                                                                 unit = `H` rec_order = `400104` ) ).
    source( )->post( EXPORTING area     = `1000`
                               header   = header( )
                               items    = lt_item
                     IMPORTING document = DATA(lv_document)
                               messages = DATA(lt_message)
                               is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = xsdbool( line_exists( lt_message[ type = `W` ] ) ) ).

    source( )->post( EXPORTING area            = `1000`
                               header          = header( )
                               items           = lt_item
                               ignore_warnings = abap_true
                     IMPORTING document        = lv_document
                               is_error        = lv_error ).

    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).

  ENDMETHOD.

ENDCLASS.
