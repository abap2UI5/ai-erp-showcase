" The lookup of the scan engine against the mock of business-api: the same
" class, the same calls as on a system - only the factory of business-api
" returns its mock, so the sample warehouse W100 says what a scanned value
" is and nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_lookup TYPE REF TO zcerp_cl_ewm_mob_lookup_bus.

    METHODS setup.

    METHODS values_are_found_as_scanned FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS only_the_kinds_asked_for FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS gtin_names_the_product FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS an_answer_is_asked_once FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_lookup = NEW #( ).

  ENDMETHOD.

  METHOD values_are_found_as_scanned.

    " lower case, the leading zeros of a label
    DATA(lt_hit) = mo_lookup->z2ui5_if_mob_lookup~identify(
        iv_warehouse = c_warehouse
        it_value     = VALUE #( ( `gr-zone` ) ( `800001` ) ( `000800002` ) ( `p-100` ) ( `nothing` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                ( z2ui5_if_mob_types=>c_kind-hu )
                                ( z2ui5_if_mob_types=>c_kind-product ) ) ).

    " one hit per value that exists, with the value as it was scanned
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_hit ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = lt_hit[ value = `gr-zone` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = lt_hit[ value = `800001` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = lt_hit[ value = `000800002` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-product
                                        act = lt_hit[ value = `p-100` ]-kind ).

  ENDMETHOD.

  METHOD only_the_kinds_asked_for.

    " a bin is no handling unit, and what another warehouse has is not here
    cl_abap_unit_assert=>assert_initial( mo_lookup->z2ui5_if_mob_lookup~identify(
        iv_warehouse = c_warehouse
        it_value     = VALUE #( ( `GR-ZONE` ) ( `09-09-09` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) ) ) ).
    cl_abap_unit_assert=>assert_initial( mo_lookup->z2ui5_if_mob_lookup~identify(
        iv_warehouse = `XXXX`
        it_value     = VALUE #( ( `GR-ZONE` ) ( `800001` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                ( z2ui5_if_mob_types=>c_kind-hu ) ) ) ).

  ENDMETHOD.

  METHOD gtin_names_the_product.

    " an EAN-13 as a GS1 barcode carries it: 14 digits
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = mo_lookup->z2ui5_if_mob_lookup~resolve_gtin( `04006381333931` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = mo_lookup->z2ui5_if_mob_lookup~resolve_gtin_unit( `04006381333931` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = mo_lookup->z2ui5_if_mob_lookup~resolve_gtin_unit( `4012345000016` ) ).

    " unknown is no error: the classifier keeps the GTIN
    cl_abap_unit_assert=>assert_initial( mo_lookup->z2ui5_if_mob_lookup~resolve_gtin( `04000000000000` ) ).
    cl_abap_unit_assert=>assert_initial( mo_lookup->z2ui5_if_mob_lookup~resolve_gtin( `` ) ).

  ENDMETHOD.

  METHOD an_answer_is_asked_once.

    " "not found" is an answer and comes with a message of business-api:
    " asked twice, it is there once
    mo_lookup->z2ui5_if_mob_lookup~resolve_gtin( `04000000000000` ).
    DATA(lv_messages) = lines( mo_lookup->get_messages( ) ).
    cl_abap_unit_assert=>assert_differs( exp = 0
                                         act = lv_messages ).

    mo_lookup->z2ui5_if_mob_lookup~resolve_gtin( `04000000000000` ).
    cl_abap_unit_assert=>assert_equals( exp = lv_messages
                                        act = lines( mo_lookup->get_messages( ) ) ).

    mo_lookup->clear_cache( ).
    cl_abap_unit_assert=>assert_initial( mo_lookup->get_messages( ) ).
    mo_lookup->z2ui5_if_mob_lookup~resolve_gtin( `04000000000000` ).
    cl_abap_unit_assert=>assert_equals( exp = lv_messages
                                        act = lines( mo_lookup->get_messages( ) ) ).

  ENDMETHOD.

ENDCLASS.
