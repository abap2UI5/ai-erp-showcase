" The access paths against the mock of business-api: the paths of the
" sample data and their test.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_cfg_source.

    METHODS setup.
    METHODS sample_paths  FOR TESTING RAISING cx_static_check.
    METHODS local_reached FOR TESTING RAISING cx_static_check.
    METHODS local_unknown FOR TESTING RAISING cx_static_check.
    METHODS rfc_checked   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_cfg_source_live( ).

  ENDMETHOD.

  METHOD sample_paths.

    mo_source->access_read( IMPORTING paths    = DATA(lt_path)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_path ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_cfg_source=>cs_kind-rfc
                                        act = lt_path[ warehouse = `W200` ]-kind ).

  ENDMETHOD.

  METHOD local_reached.

    mo_source->access_test( EXPORTING access = VALUE #( warehouse = `w100` )
                            IMPORTING is_ok  = DATA(lv_ok)
                                      text   = DATA(lv_text) ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text
                                         exp = `Warehouse W100 (*) reached in the own system.` ).

  ENDMETHOD.

  METHOD local_unknown.

    mo_source->access_test( EXPORTING access = VALUE #( warehouse = `X999`
                                                        kind      = zcerp_if_ewm_cfg_source=>cs_kind-local )
                            IMPORTING is_ok  = DATA(lv_ok)
                                      text   = DATA(lv_text) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text
                                         exp = `Warehouse X999 is not known in the own system.*` ).

  ENDMETHOD.

  METHOD rfc_checked.

    " no destination is an error before anything is called
    mo_source->access_test( EXPORTING access = VALUE #( warehouse = `W200`
                                                        kind      = zcerp_if_ewm_cfg_source=>cs_kind-rfc )
                            IMPORTING is_ok  = DATA(lv_ok)
                                      text   = DATA(lv_text) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text
                                         exp = `*no RFC destination*` ).

    " the sample data have no destination to reach
    mo_source->access_test( EXPORTING access = VALUE #( warehouse   = `W200`
                                                        kind        = `rfc`
                                                        destination = `EWM_W200` )
                            IMPORTING is_ok  = lv_ok
                                      text   = lv_text ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text
                                         exp = `Destination EWM_W200 not reachable*` ).

    mo_source->access_test( EXPORTING access = VALUE #( warehouse = `W100`
                                                        kind      = `HTTP` )
                            IMPORTING is_ok  = lv_ok
                                      text   = lv_text ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text
                                         exp = `*unknown access kind*` ).

  ENDMETHOD.

ENDCLASS.
