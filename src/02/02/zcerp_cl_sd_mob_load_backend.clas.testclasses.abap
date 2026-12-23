" The backend of "Load shipment" under ABAP Unit: business-api in mock mode
" answers with the sample shipments.

CLASS ltcl_backend DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_backend TYPE REF TO zcerp_if_sd_mob_load_backend.

    METHODS setup.
    METHODS read    FOR TESTING RAISING cx_static_check.
    METHODS unknown FOR TESTING RAISING cx_static_check.
    METHODS status  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_backend IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_sd_mob_load_backend( ).

  ENDMETHOD.

  METHOD read.

    mo_backend->read_shipment( EXPORTING iv_shipment = `0000001122`
                               IMPORTING es_shipment = DATA(ls_shipment)
                                         ev_is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `1122`
                                        act = ls_shipment-shipment ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_shipment-stage ).
    cl_abap_unit_assert=>assert_equals( exp = `Carrier 001`
                                        act = ls_shipment-carrier_name ).
    " one handling unit of 80012007, two of 80012008
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_shipment-t_unit ) ).
    cl_abap_unit_assert=>assert_equals( exp = `80012008`
                                        act = ls_shipment-t_unit[ unit = `112345678000000224` ]-delivery ).

  ENDMETHOD.

  METHOD unknown.

    mo_backend->read_shipment( EXPORTING iv_shipment = `4711`
                               IMPORTING ev_is_error = DATA(lv_error)
                                         et_message  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `112345678000000200` ) )
                                        act = mo_backend->find_hus( VALUE #( ( `112345678000000200` ) ( `4711` ) ) ) ).

  ENDMETHOD.

  METHOD status.

    mo_backend->set_loading_end( EXPORTING iv_shipment = `1123`
                                 IMPORTING ev_is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_backend->read_shipment( EXPORTING iv_shipment = `1123`
                               IMPORTING es_shipment = DATA(ls_shipment) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_shipment-stage ).

  ENDMETHOD.

ENDCLASS.
