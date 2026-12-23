" The packing station against the mock of business-api: the same class, the
" same calls as on a system - only the factory of business-api returns its
" mocks, so the sample warehouse W100 answers and takes the postings. Its
" work center PACK stands on the bin PACK-01; a tote and the two handling
" units of the delivery 80000123 wait there.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    CONSTANTS c_tote     TYPE string VALUE `340063810000005013`.
    CONSTANTS c_delivery TYPE string VALUE `80000123`.

    DATA mo_source  TYPE REF TO zcerp_if_ewm_pack_source.
    DATA ms_station TYPE zcerp_if_ewm_pack_source=>ty_s_station.

    METHODS setup.

    METHODS station_known       FOR TESTING RAISING cx_static_check.
    METHODS station_unknown     FOR TESTING RAISING cx_static_check.
    METHODS station_incomplete  FOR TESTING RAISING cx_static_check.
    METHODS tote_and_delivery   FOR TESTING RAISING cx_static_check.
    METHODS items_of_the_tote   FOR TESTING RAISING cx_static_check.
    METHODS unknown_scan        FOR TESTING RAISING cx_static_check.
    METHODS pack_and_close      FOR TESTING RAISING cx_static_check.
    METHODS pack_all_of_an_item FOR TESTING RAISING cx_static_check.
    METHODS pack_of_a_delivery  FOR TESTING RAISING cx_static_check.
    METHODS pack_too_much       FOR TESTING RAISING cx_static_check.
    METHODS create_refused      FOR TESTING RAISING cx_static_check.
    METHODS close_refused       FOR TESTING RAISING cx_static_check.
    METHODS lookup_knows_gtin   FOR TESTING RAISING cx_static_check.
    METHODS guid_as_text        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_pack_source_live( ).
    mo_source->station_read( EXPORTING warehouse   = `w100`
                                       workstation = `pack`
                             IMPORTING station     = ms_station ).

  ENDMETHOD.

  METHOD station_known.

    mo_source->station_read( EXPORTING warehouse   = `W100`
                                       workstation = `PACK`
                             IMPORTING station     = DATA(ls_station)
                                       packagings  = DATA(lt_packaging)
                                       messages    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `PACK-01`
                                        act = ls_station-bin ).
    " as typed in lower case in setup
    cl_abap_unit_assert=>assert_equals( exp = ls_station
                                        act = ms_station ).
    " the packaging materials of the work center, from the mock of business-api
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_packaging ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_packaging[ material = `PK-BAG` ] ) ) ).
    cl_abap_unit_assert=>assert_not_initial( lt_packaging[ 1 ]-description ).

  ENDMETHOD.

  METHOD station_unknown.

    mo_source->station_read( EXPORTING warehouse   = `W100`
                                       workstation = `PK99`
                             IMPORTING station     = DATA(ls_station)
                                       messages    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_station ).

    " the work center of another warehouse
    mo_source->station_read( EXPORTING warehouse   = `W200`
                                       workstation = `PACK`
                             IMPORTING station     = ls_station
                                       messages    = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_station ).

  ENDMETHOD.

  METHOD station_incomplete.

    mo_source->station_read( EXPORTING warehouse   = `W100`
                                       workstation = ` `
                             IMPORTING station     = DATA(ls_station)
                                       messages    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_initial( ls_station ).

  ENDMETHOD.

  METHOD tote_and_delivery.

    mo_source->work_read( EXPORTING station   = ms_station
                                    value     = c_tote
                          IMPORTING kind      = DATA(lv_kind)
                                    reference = DATA(lv_reference)
                                    items     = DATA(lt_item)
                                    messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_pack_source=>c_work-hu
                                        act = lv_kind ).
    cl_abap_unit_assert=>assert_equals( exp = c_tote
                                        act = lv_reference ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).

    " a delivery with leading zeros, both of its handling units
    mo_source->work_read( EXPORTING station   = ms_station
                                    value     = `0080000123`
                          IMPORTING kind      = lv_kind
                                    reference = lv_reference
                                    items     = lt_item
                                    messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_pack_source=>c_work-delivery
                                        act = lv_kind ).
    cl_abap_unit_assert=>assert_equals( exp = c_delivery
                                        act = lv_reference ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `340063810000005020`
                                        act = lt_item[ product = `P-100` ]-source_hu ).
    cl_abap_unit_assert=>assert_equals( exp = `340063810000005037`
                                        act = lt_item[ product = `R-300` ]-source_hu ).

  ENDMETHOD.

  METHOD items_of_the_tote.

    " the product as the user reads it, its text, batch, quantity and unit
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = DATA(lt_item) ).
    DATA(ls_item) = lt_item[ product = `C-200` ].
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = ls_item-batch ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_item-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_item-unit ).
    cl_abap_unit_assert=>assert_not_initial( ls_item-description ).
    cl_abap_unit_assert=>assert_equals( exp = c_tote
                                        act = ls_item-source_hu ).
    " the stock item is its GUID as 32 hex digits
    cl_abap_unit_assert=>assert_equals( exp = 32
                                        act = strlen( ls_item-stock_id ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lt_item[ product = `P-100` ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_item[ product = `P-100` ]-unit ).

  ENDMETHOD.

  METHOD unknown_scan.

    mo_source->work_read( EXPORTING station  = ms_station
                                    value    = `NOTHING`
                          IMPORTING kind     = DATA(lv_kind)
                                    items    = DATA(lt_item)
                                    messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_initial( lv_kind ).

    " digits that are neither a handling unit nor a delivery
    mo_source->work_read( EXPORTING station  = ms_station
                                    value    = `89999999`
                          IMPORTING items    = lt_item
                                    messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_item ).

    " nothing scanned: nothing to say
    mo_source->work_read( EXPORTING station  = ms_station
                                    value    = `  `
                          IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD pack_and_close.

    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = DATA(lt_item) ).
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = `pk-box-s`
                               IMPORTING handling_unit = DATA(lv_hu)
                                         messages      = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lv_hu ).

    " 3 of the 4 pumps: one is left in the tote
    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `P-100` ]
                                    quantity = 3
                                    package  = lv_hu
                          IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_item[ product = `P-100` ]-quantity ).

    " the package is a handling unit of the station, with what went into it
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = lv_hu
                          IMPORTING kind    = DATA(lv_kind)
                                    items   = DATA(lt_packed) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_pack_source=>c_work-hu
                                        act = lv_kind ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_packed ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_packed[ 1 ]-quantity ).

    mo_source->package_close( EXPORTING station       = ms_station
                                        handling_unit = lv_hu
                                        weight        = '4.2'
                                        weight_unit   = `kg`
                              IMPORTING warnings      = DATA(lt_warning)
                                        messages      = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_warning ).

    " closing wrote the weight and completed the handling unit
    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum   = `W100`
                                                         iv_huident = lv_hu
                                               IMPORTING es_header  = DATA(ls_header) ).
    cl_abap_unit_assert=>assert_equals( exp = '4.2'
                                        act = ls_header-g_weight ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = condense( ls_header-unit_gw ) ).
    cl_abap_unit_assert=>assert_true( ls_header-copst ).
    cl_abap_unit_assert=>assert_equals( exp = `PACK-01`
                                        act = condense( ls_header-lgpla ) ).

    " a closed package takes nothing more
    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `P-100` ]
                                    quantity = 1
                                    package  = lv_hu
                          IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD pack_all_of_an_item.

    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = DATA(lt_item) ).
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = `PK-BOX-M`
                               IMPORTING handling_unit = DATA(lv_hu) ).

    " a part of a quantity with decimals, then the rest: the item is gone
    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `C-200` ]
                                    quantity = '1.5'
                                    package  = lv_hu
                          IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = '3.5'
                                        act = lt_item[ product = `C-200` ]-quantity ).

    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `C-200` ]
                                    quantity = '3.5'
                                    package  = lv_hu
                          IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_item[ product = `C-200` ] ) ) ).

    " both parts lie in the package as one stock item
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = lv_hu
                          IMPORTING items   = DATA(lt_packed) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_packed ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_packed[ 1 ]-quantity ).

  ENDMETHOD.

  METHOD pack_of_a_delivery.

    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_delivery
                          IMPORTING items   = DATA(lt_item) ).
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = `PK-BOX-M`
                               IMPORTING handling_unit = DATA(lv_hu) ).
    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `P-100` ]
                                    quantity = 6
                                    package  = lv_hu
                          IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    " packed stock is gone from what the delivery still has to pack
    mo_source->work_read( EXPORTING station  = ms_station
                                    value    = c_delivery
                          IMPORTING items    = lt_item
                                    messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_item[ product = `P-100` ] ) ) ).

  ENDMETHOD.

  METHOD pack_too_much.

    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = DATA(lt_item) ).
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = `PK-BAG`
                               IMPORTING handling_unit = DATA(lv_hu) ).
    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `V-500` ]
                                    quantity = 5
                                    package  = lv_hu
                          IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " nothing moved
    mo_source->work_read( EXPORTING station = ms_station
                                    value   = c_tote
                          IMPORTING items   = lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_item[ product = `V-500` ]-quantity ).

    " a package that does not exist
    mo_source->item_pack( EXPORTING station  = ms_station
                                    item     = lt_item[ product = `V-500` ]
                                    quantity = 1
                                    package  = `899999`
                          IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD create_refused.

    " no packaging chosen
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = ``
                               IMPORTING handling_unit = DATA(lv_hu)
                                         messages      = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_equals( exp = `Choose a packaging material.`
                                        act = lt_message[ 1 ] ).
    cl_abap_unit_assert=>assert_initial( lv_hu ).

    " a packaging material the warehouse does not have
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = `PALETTE`
                               IMPORTING handling_unit = lv_hu
                                         messages      = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( lv_hu ).

  ENDMETHOD.

  METHOD close_refused.

    " a package that does not exist
    mo_source->package_close( EXPORTING station       = ms_station
                                        handling_unit = `899999`
                                        weight        = 1
                                        weight_unit   = `KG`
                              IMPORTING messages      = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " closed once: not a second time
    mo_source->package_create( EXPORTING station       = ms_station
                                         packaging     = `PK-BOX-M`
                               IMPORTING handling_unit = DATA(lv_hu) ).
    mo_source->package_close( EXPORTING station       = ms_station
                                        handling_unit = lv_hu
                                        weight        = 1
                                        weight_unit   = `KG`
                              IMPORTING messages      = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    mo_source->package_close( EXPORTING station       = ms_station
                                        handling_unit = lv_hu
                                        weight        = 2
                                        weight_unit   = `KG`
                              IMPORTING messages      = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD lookup_knows_gtin.

    " the lookup of the scan engine asks the same warehouse
    DATA(lo_lookup) = mo_source->lookup( ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = lo_lookup->resolve_gtin( `04006381000208` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lo_lookup->resolve_gtin_unit( `04006381000208` ) ).
    cl_abap_unit_assert=>assert_initial( lo_lookup->resolve_gtin( `04006381999999` ) ).

    DATA(lt_hit) = lo_lookup->identify( iv_warehouse = `W100`
                                        it_value     = VALUE #( ( `P-100` ) ( `XYZ` ) )
                                        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_hit ) ).

    lt_hit = lo_lookup->identify( iv_warehouse = `W100`
                                  it_value     = VALUE #( ( c_tote ) ( `PACK-01` ) )
                                  it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                                          ( z2ui5_if_mob_types=>c_kind-bin ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hit ) ).

  ENDMETHOD.

  METHOD guid_as_text.

    " the stock item goes to the app as text and comes back as the GUID
    DATA(lv_guid) = zabaputil_cl_bus_mock=>guid( iv_area   = 2
                                                 iv_number = 11 ).
    DATA(lv_text) = zcerp_cl_ewm_pack_source_live=>guid_text( lv_guid ).
    cl_abap_unit_assert=>assert_equals( exp = 32
                                        act = strlen( lv_text ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_guid
                                        act = zcerp_cl_ewm_pack_source_live=>guid_of( lv_text ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_guid
                                        act = zcerp_cl_ewm_pack_source_live=>guid_of( to_lower( lv_text ) ) ).
    " what is no GUID is none
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_pack_source_live=>guid_of( `S01` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_pack_source_live=>guid_of( `` ) ).

  ENDMETHOD.

ENDCLASS.
