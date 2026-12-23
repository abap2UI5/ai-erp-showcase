" The live source of the relocation with a purchase requisition under ABAP
" Unit, against the mock of business-api: the same calls as on a system,
" answered by the stock of plants 1000 and 2000 of the sample data.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_reloc_source.

    METHODS setup.
    METHODS unrestricted
      IMPORTING
        plant         TYPE string
        location      TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_im_reloc_source=>ty_quantity.

    METHODS material        FOR TESTING RAISING cx_static_check.
    METHODS material_none   FOR TESTING RAISING cx_static_check.
    METHODS stock           FOR TESTING RAISING cx_static_check.
    METHODS locations       FOR TESTING RAISING cx_static_check.
    METHODS post_plant      FOR TESTING RAISING cx_static_check.
    METHODS post_location   FOR TESTING RAISING cx_static_check.
    METHODS post_too_much   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_reloc_source_live( ).

  ENDMETHOD.

  METHOD unrestricted.

    mo_source->stock_read( EXPORTING material = `P-100`
                                     plant    = plant
                           IMPORTING stock    = DATA(lt_stock) ).
    result = VALUE #( lt_stock[ location = location ]-unrestricted OPTIONAL ).

  ENDMETHOD.

  METHOD material.

    mo_source->material_read( EXPORTING material = `c-200`
                              IMPORTING result   = DATA(ls_material)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = ls_material-material ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_material-unit ).
    cl_abap_unit_assert=>assert_true( ls_material-batches ).
    cl_abap_unit_assert=>assert_not_initial( ls_material-description ).

  ENDMETHOD.

  METHOD material_none.

    mo_source->material_read( EXPORTING material = `X-999`
                              IMPORTING result   = DATA(ls_material) ).
    cl_abap_unit_assert=>assert_initial( ls_material ).

  ENDMETHOD.

  METHOD stock.

    mo_source->stock_read( EXPORTING material = `P-100`
                                     plant    = `1000`
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the sales order stock is not the plant's own
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = lt_stock[ 1 ]-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = lt_stock[ 1 ]-location ).

  ENDMETHOD.

  METHOD locations.

    mo_source->locations_read( EXPORTING plants    = VALUE #( ( `1000` ) ( `2000` ) )
                               IMPORTING locations = DATA(lt_location) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_location[ plant = `2000` location = `0001` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_location[ plant = `1000` location = `0002` ] ) ) ).

  ENDMETHOD.

  METHOD post_plant.

    mo_source->post( EXPORTING request     = VALUE #( material = `P-100` quantity = 5 unit = `PC`
                                                      from_plant = `1000` from_location = `0001`
                                                      to_plant = `2000` to_location = `0001`
                                                      cost_center = `4200` requester = `WORKSHOP`
                                                      replenish = abap_true
                                                      delivery_date = CONV d( zabaputil_cl_util_util_context=>time_get_utc_now( )-date + 14 ) )
                     IMPORTING document    = DATA(lv_document)
                               year        = DATA(lv_year)
                               requisition = DATA(lv_requisition)
                               is_error    = DATA(lv_error)
                               messages    = DATA(lt_message)
                               warnings    = DATA(lt_warning) ).

    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_initial( act = lt_warning
                                         msg = concat_lines_of( lt_warning ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lv_year ).
    cl_abap_unit_assert=>assert_not_initial( lv_requisition ).
    cl_abap_unit_assert=>assert_equals( exp = 115
                                        act = unrestricted( plant    = `1000`
                                                            location = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 53
                                        act = unrestricted( plant    = `2000`
                                                            location = `0001` ) ).

    " the requisition replenishes the giving storage location
    zabaputil_cl_bus_factory=>mm_preq( )->read_list(
      EXPORTING it_banfn = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                               ( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( lv_requisition ) ) )
      IMPORTING et_eban  = DATA(lt_eban) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_eban ) ).
    DATA(ls_eban) = lt_eban[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = CONV string( ls_eban-werks ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = CONV string( ls_eban-lgort ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_eban-menge ).
    cl_abap_unit_assert=>assert_equals( exp = `WORKSHOP`
                                        act = CONV string( ls_eban-afnam ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4200`
                                        act = CONV string( ls_eban-bednr ) ).

  ENDMETHOD.

  METHOD post_location.

    mo_source->post( EXPORTING request     = VALUE #( material = `P-100` quantity = 20 unit = `PC`
                                                      from_plant = `1000` from_location = `0001`
                                                      to_plant = `1000` to_location = `0002`
                                                      cost_center = `4200` requester = `WORKSHOP` )
                     IMPORTING document    = DATA(lv_document)
                               requisition = DATA(lv_requisition)
                               is_error    = DATA(lv_error)
                               messages    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    " none asked for
    cl_abap_unit_assert=>assert_initial( lv_requisition ).
    cl_abap_unit_assert=>assert_equals( exp = 55
                                        act = unrestricted( plant    = `1000`
                                                            location = `0002` ) ).

  ENDMETHOD.

  METHOD post_too_much.

    mo_source->post( EXPORTING request     = VALUE #( material = `P-100` quantity = 9999 unit = `PC`
                                                      from_plant = `1000` from_location = `0001`
                                                      to_plant = `2000` to_location = `0001`
                                                      replenish = abap_true )
                     IMPORTING document    = DATA(lv_document)
                               requisition = DATA(lv_requisition)
                               is_error    = DATA(lv_error)
                               messages    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_initial( lv_requisition ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
