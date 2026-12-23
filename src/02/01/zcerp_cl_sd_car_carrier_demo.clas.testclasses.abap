" The test mode under ABAP Unit: it checks and builds like Standard parcel and
" answers the way the service answers.

CLASS ltcl_demo DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mi_carrier TYPE REF TO zcerp_if_sd_car_carrier.

    METHODS setup.
    METHODS shipment
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_s_shipment.

    METHODS registered       FOR TESTING RAISING cx_static_check.
    METHODS refused_address  FOR TESTING RAISING cx_static_check.
    METHODS checked_first    FOR TESTING RAISING cx_static_check.
    METHODS tracking_numbers FOR TESTING RAISING cx_static_check.
    METHODS test_mode_said   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_demo IMPLEMENTATION.

  METHOD setup.

    mi_carrier = NEW zcerp_cl_sd_car_carrier_demo( ).

  ENDMETHOD.

  METHOD shipment.

    result = VALUE #( reference = `80013001`
                      product   = `S01STD`
                      consignee = VALUE #( name1       = `Customer 001`
                                           street      = `Street 003`
                                           house       = `5`
                                           postal_code = `34117`
                                           city        = `Kassel`
                                           country     = `DE` )
                      t_parcel  = VALUE #( ( handling_unit = `HU1` weight = '12.4' )
                                           ( handling_unit = `HU2` weight = '4.25' ) ) ).

  ENDMETHOD.

  METHOD registered.

    DATA(ls_result) = mi_carrier->ship( shipment( ) ).

    cl_abap_unit_assert=>assert_false( ls_result-error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_result-t_label ) ).
    cl_abap_unit_assert=>assert_equals( exp = `HU2`
                                        act = ls_result-t_label[ 2 ]-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `00340434008001300102`
                                        act = ls_result-t_label[ 2 ]-tracking ).
    " a PDF in base64: %PDF- is JVBERi0
    cl_abap_unit_assert=>assert_true( xsdbool( ls_result-t_label[ 1 ]-label CP `JVBERi0*` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PDF`
                                        act = ls_result-t_label[ 1 ]-format ).
    " the request is the one the service would get
    cl_abap_unit_assert=>assert_true( xsdbool( ls_result-request CS `"billingNumber":"33333333330101"` ) ).

  ENDMETHOD.

  METHOD refused_address.

    DATA(ls_shipment) = shipment( ).
    ls_shipment-consignee-postal_code = zcerp_cl_sd_car_carrier_demo=>c_refused.

    DATA(ls_result) = mi_carrier->ship( ls_shipment ).

    cl_abap_unit_assert=>assert_true( ls_result-error ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_label ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists(
        ls_result-messages[ table_line = `Package HU1: The postal code of the consignee is invalid.` ] ) ) ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-request ).

  ENDMETHOD.

  METHOD checked_first.

    " no parcel: refused before anything is built
    DATA(ls_shipment) = shipment( ).
    CLEAR ls_shipment-t_parcel.

    DATA(ls_result) = mi_carrier->ship( ls_shipment ).

    cl_abap_unit_assert=>assert_true( ls_result-error ).
    cl_abap_unit_assert=>assert_initial( ls_result-request ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `The shipment has no package.` ) )
                                        act = mi_carrier->check( ls_shipment ) ).

  ENDMETHOD.

  METHOD tracking_numbers.

    cl_abap_unit_assert=>assert_equals( exp = `00340434008001300101`
                                        act = zcerp_cl_sd_car_carrier_demo=>tracking_of( reference = `80013001`
                                                                                         position  = 1 ) ).
    " a reference that is no number
    cl_abap_unit_assert=>assert_equals( exp = `00340434000000000012`
                                        act = zcerp_cl_sd_car_carrier_demo=>tracking_of( reference = `ABC`
                                                                                         position  = 12 ) ).

  ENDMETHOD.

  METHOD test_mode_said.

    DATA(ls_info) = mi_carrier->describe( ).
    cl_abap_unit_assert=>assert_true( ls_info-test ).
    cl_abap_unit_assert=>assert_equals( exp = `DEMO`
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( ls_info-t_product ) ).

  ENDMETHOD.

ENDCLASS.
