" The process "Load shipment" under ABAP Unit, driven by the flow of the
" scanner app as on the device: business-api in mock mode answers with the
" sample shipments - 1122 is checked in with the deliveries 80012007 (one
" handling unit) and 80012008 (two).

CLASS ltcl_load DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_flow    TYPE REF TO z2ui5_cl_mob_flow.
    DATA mo_process TYPE REF TO z2ui5_if_mob_process.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup RAISING cx_static_check.
    METHODS teardown.
    METHODS scan
      IMPORTING
        value         TYPE string
        kind          TYPE string DEFAULT z2ui5_if_mob_types=>c_kind-unknown
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        cx_static_check.

    METHODS shipment_refused FOR TESTING RAISING cx_static_check.
    METHODS load_and_post    FOR TESTING RAISING cx_static_check.
    METHODS units            FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_load IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_process = NEW zcerp_cl_sd_mob_load( ).
    mo_flow = NEW z2ui5_cl_mob_flow( io_process = mo_process
                                        is_profile = VALUE #( )
                                        io_exit    = z2ui5_cl_mob_exit=>set_instance( ) ).
    ms_context = VALUE #( warehouse = `1000`
                          process   = zcerp_cl_sd_mob_load=>c_id ).
    mo_flow->start( CHANGING cs_context = ms_context ).

  ENDMETHOD.

  METHOD teardown.

    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

  METHOD scan.

    result = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                              kind    = kind
                                                              value   = value
                                                              raw     = value ) )
                            CHANGING  cs_context = ms_context ).

  ENDMETHOD.

  METHOD shipment_refused.

    " loaded already, without a delivery, unknown
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = scan( `1120` )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = scan( `1123` )-status ).
    DATA(ls_result) = scan( `4711` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*does not exist*`
                                         act = ls_result-message ).

  ENDMETHOD.

  METHOD load_and_post.

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = scan( `1122` )-status ).

    " a handling unit of 80012008, as the SSCC of its label
    DATA(ls_result) = scan( value = `00112345678000000217`
                            kind  = z2ui5_if_mob_types=>c_kind-hu ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_false( ls_result-complete ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*1 of 3 loaded*`
                                         act = ls_result-message ).

    " twice, and one of another shipment
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = scan( value = `112345678000000217`
                                                    kind  = z2ui5_if_mob_types=>c_kind-hu )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = scan( `80012002` )-status ).

    " not complete: the posting refuses
    cl_abap_unit_assert=>assert_true( mo_process->post( ms_context )-is_error ).

    " the delivery 80012007 as a whole, then the last handling unit
    cl_abap_unit_assert=>assert_false( scan( `80012007` )-complete ).
    ls_result = scan( value = `00112345678000000224`
                      kind  = z2ui5_if_mob_types=>c_kind-hu ).
    cl_abap_unit_assert=>assert_true( ls_result-complete ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zcerp_cl_sd_mob_load_step=>loaded_of( ms_context ) ) ).

    DATA(ls_post) = mo_process->post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    NEW zcerp_cl_sd_mob_load_backend( )->zcerp_if_sd_mob_load_backend~read_shipment(
      EXPORTING iv_shipment = `1122`
      IMPORTING es_shipment = DATA(ls_shipment) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_shipment-stage ).

    " a second posting does nothing
    ls_post = mo_process->post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*loaded already*`
                                         act = ls_post-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD units.

    DATA(lt_unit) = VALUE zcerp_if_sd_mob_load_backend=>ty_t_unit(
                              ( unit = `200` delivery = `7` is_hu = abap_true )
                              ( unit = `201` delivery = `7` is_hu = abap_true )
                              ( unit = `8` delivery = `8` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( zcerp_cl_sd_mob_load_step=>units_of_value( it_unit  = lt_unit
                                                                                                iv_value = `0007` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `201` ) )
                                        act = zcerp_cl_sd_mob_load_step=>units_of_value( it_unit  = lt_unit
                                                                                         iv_value = `00201` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_mob_load_step=>units_of_value( it_unit  = lt_unit
                                                                                     iv_value = `9` ) ).

  ENDMETHOD.

ENDCLASS.
