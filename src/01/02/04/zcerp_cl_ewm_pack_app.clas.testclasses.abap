" What the packing station decides, under ABAP Unit: which item a scan
" packs from, what a scan of a label says, numbers as typed and the content
" of a package in words - and that what the app starts with for source=demo
" exists in the sample warehouse of business-api. The screen itself is run
" on the test backend.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_pack_source=>ty_t_item.

    METHODS numbers_as_typed    FOR TESTING RAISING cx_static_check.
    METHODS item_by_product     FOR TESTING RAISING cx_static_check.
    METHODS item_by_batch       FOR TESTING RAISING cx_static_check.
    METHODS item_too_little     FOR TESTING RAISING cx_static_check.
    METHODS item_unknown        FOR TESTING RAISING cx_static_check.
    METHODS scan_of_a_label     FOR TESTING RAISING cx_static_check.
    METHODS scan_plain_value    FOR TESTING RAISING cx_static_check.
    METHODS content_in_words    FOR TESTING RAISING cx_static_check.
    METHODS packaging_chosen    FOR TESTING RAISING cx_static_check.
    METHODS demo_station        FOR TESTING RAISING cx_static_check.
    METHODS demo_scan_packs     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD items.

    result = VALUE #( ( source_hu = `HU1` stock_id = `S1` product = `P-100` quantity = 2 unit = `ST` )
                      ( source_hu = `HU2` stock_id = `S2` product = `P-100` quantity = 6 unit = `ST` )
                      ( source_hu = `HU1` stock_id = `S3` product = `C-200` batch = `B1` quantity = 1 unit = `ST` )
                      ( source_hu = `HU2` stock_id = `S4` product = `C-200` batch = `B2` quantity = 3 unit = `ST` ) ).

  ENDMETHOD.

  METHOD numbers_as_typed.

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = zcerp_cl_ewm_pack_app=>number_of( `2` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '2.4'
                                        act = zcerp_cl_ewm_pack_app=>number_of( ` 2,4 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '0.75'
                                        act = zcerp_cl_ewm_pack_app=>number_of( `0.75` ) ).
    " not a number
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_ewm_pack_app=>number_of( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_ewm_pack_app=>number_of( `2 kg` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_ewm_pack_app=>number_of( `1,2,3` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_ewm_pack_app=>number_of( `-3` ) ).

  ENDMETHOD.

  METHOD item_by_product.

    " the first item that has the quantity: 2 from the first, 4 from the second
    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = items( )
                                                scan     = VALUE #( product = `p-100` )
                                                quantity = 2
                                      IMPORTING index    = DATA(lv_index) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lv_index ).

    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = items( )
                                                scan     = VALUE #( product = `P-100` )
                                                quantity = 4
                                      IMPORTING index    = lv_index ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_index ).

  ENDMETHOD.

  METHOD item_by_batch.

    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = items( )
                                                scan     = VALUE #( product = `C-200` batch = `b2` )
                                                quantity = 1
                                      IMPORTING index    = DATA(lv_index) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lv_index ).

    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = items( )
                                                scan     = VALUE #( product = `C-200` batch = `B9` )
                                                quantity = 1
                                      IMPORTING index    = lv_index
                                                message  = DATA(lv_message) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lv_index ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*batch B9*`
                                         act = lv_message ).

  ENDMETHOD.

  METHOD item_too_little.

    " 8 lie open in all, but no single item has 7
    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = items( )
                                                scan     = VALUE #( product = `P-100` )
                                                quantity = 7
                                      IMPORTING index    = DATA(lv_index)
                                                message  = DATA(lv_message) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lv_index ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*only 8*`
                                         act = lv_message ).

  ENDMETHOD.

  METHOD item_unknown.

    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = items( )
                                                scan     = VALUE #( product = `X-1` )
                                                quantity = 1
                                      IMPORTING index    = DATA(lv_index)
                                                message  = DATA(lv_message) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lv_index ).
    cl_abap_unit_assert=>assert_equals( exp = `X-1 is not to be packed here.`
                                        act = lv_message ).

  ENDMETHOD.

  METHOD scan_of_a_label.

    " GTIN resolved to the product, batch and quantity from the same label
    DATA(ls_scan) = zcerp_cl_ewm_pack_app=>scan_of( VALUE #(
        ( element = 1 kind = z2ui5_if_mob_types=>c_kind-product  value = `c-200` ai = `01` unit = `ST` )
        ( element = 2 kind = z2ui5_if_mob_types=>c_kind-batch    value = `b2` ai = `10` )
        ( element = 3 kind = z2ui5_if_mob_types=>c_kind-quantity value = `3` ai = `30` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = ls_scan-product ).
    cl_abap_unit_assert=>assert_equals( exp = `B2`
                                        act = ls_scan-batch ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_scan-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `ST`
                                        act = ls_scan-unit ).

  ENDMETHOD.

  METHOD scan_plain_value.

    " a plain value the warehouse did not know comes back as a batch guess:
    " no product, no batch - the app then looks for it as typed
    DATA(ls_scan) = zcerp_cl_ewm_pack_app=>scan_of( VALUE #(
        ( element = 1 kind = z2ui5_if_mob_types=>c_kind-batch value = `X-1` ) ) ).
    cl_abap_unit_assert=>assert_initial( ls_scan ).

    ls_scan = zcerp_cl_ewm_pack_app=>scan_of( VALUE #(
        ( element = 1 kind = z2ui5_if_mob_types=>c_kind-product value = `P-100` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_scan-product ).
    cl_abap_unit_assert=>assert_initial( ls_scan-quantity ).

  ENDMETHOD.

  METHOD content_in_words.

    cl_abap_unit_assert=>assert_equals( exp = `empty`
                                        act = zcerp_cl_ewm_pack_app=>content_text( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `4 ST P-100, 1,5 KG C-200`
        act = zcerp_cl_ewm_pack_app=>content_text( VALUE #( ( product = `P-100` quantity = 4 unit = `ST` )
                                                            ( product = `C-200` quantity = '1.5' unit = `KG` ) ) ) ).

  ENDMETHOD.

  METHOD packaging_chosen.

    cl_abap_unit_assert=>assert_equals( exp = `PK-BOX-M`
                                        act = zcerp_cl_ewm_pack_app=>packaging_of( key  = `PK-BOX-M`
                                                                                   text = `anything` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PK-BOX-M`
                                        act = zcerp_cl_ewm_pack_app=>packaging_of( key  = ``
                                                                                   text = `PK-Box-M - Box M` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `VERP01`
                                        act = zcerp_cl_ewm_pack_app=>packaging_of( key  = ``
                                                                                   text = ` verp01 ` ) ).

  ENDMETHOD.

  METHOD demo_station.

    " the station the app signs on at for source=demo, and every packaging
    " material its list offers: the mock of business-api knows them
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_ewm_pack_source( NEW zcerp_cl_ewm_pack_source_live( ) ).
    lo_source->station_read( EXPORTING warehouse   = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum )
                                       workstation = zabaputil_cl_bus_mock=>sample_start( `EWM_PACK_WORKSTATION` )
                             IMPORTING station     = DATA(ls_station)
                                       packagings  = DATA(lt_packaging)
                                       messages    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( ls_station-bin ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_packaging ) ).
    LOOP AT lt_packaging INTO DATA(ls_packaging).
      " the key, and the key the app takes from the text of its list when it is typed
      cl_abap_unit_assert=>assert_equals( exp = ls_packaging-material
                                          act = zcerp_cl_ewm_pack_app=>packaging_of(
                                                    key  = ``
                                                    text = |{ ls_packaging-material } - { ls_packaging-description }| ) ).
      lo_source->package_create( EXPORTING station       = ls_station
                                           packaging     = ls_packaging-material
                                 IMPORTING handling_unit = DATA(lv_hu)
                                           messages      = lt_message ).
      cl_abap_unit_assert=>assert_initial( lt_message ).
      cl_abap_unit_assert=>assert_not_initial( lv_hu ).
    ENDLOOP.

  ENDMETHOD.

  METHOD demo_scan_packs.

    " a GS1 label of the sample warehouse through the scan engine, as the
    " app does it: the GTIN names the product, the item is found and packed
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_ewm_pack_source( NEW zcerp_cl_ewm_pack_source_live( ) ).
    lo_source->station_read( EXPORTING warehouse   = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum )
                                       workstation = zabaputil_cl_bus_mock=>sample_start( `EWM_PACK_WORKSTATION` )
                             IMPORTING station     = DATA(ls_station)
                                       packagings  = DATA(lt_packaging) ).
    lo_source->work_read( EXPORTING station = ls_station
                                    value   = `340063810000005013`
                          IMPORTING items   = DATA(lt_item) ).

    DATA(lt_token) = NEW z2ui5_cl_mob_scan_classify( lo_source->lookup( ) )->classify(
        iv_warehouse = ls_station-warehouse
        is_scan      = NEW z2ui5_cl_mob_scan( )->parse( `]C10104006381000208` )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product )
                                ( z2ui5_if_mob_types=>c_kind-batch ) ) ).
    DATA(ls_scan) = zcerp_cl_ewm_pack_app=>scan_of( lt_token ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = ls_scan-product ).

    zcerp_cl_ewm_pack_app=>item_find( EXPORTING items    = lt_item
                                                scan     = ls_scan
                                                quantity = 2
                                      IMPORTING index    = DATA(lv_index)
                                                message  = DATA(lv_message) ).
    cl_abap_unit_assert=>assert_initial( lv_message ).
    cl_abap_unit_assert=>assert_not_initial( lv_index ).

    lo_source->package_create( EXPORTING station       = ls_station
                                         packaging     = lt_packaging[ 1 ]-material
                               IMPORTING handling_unit = DATA(lv_hu) ).
    lo_source->item_pack( EXPORTING station  = ls_station
                                    item     = lt_item[ lv_index ]
                                    quantity = 2
                                    package  = lv_hu
                          IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    " a plain product number of the warehouse is a product, too
    lt_token = NEW z2ui5_cl_mob_scan_classify( lo_source->lookup( ) )->classify(
        iv_warehouse = ls_station-warehouse
        is_scan      = NEW z2ui5_cl_mob_scan( )->parse( `P-100` )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product )
                                ( z2ui5_if_mob_types=>c_kind-batch ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = zcerp_cl_ewm_pack_app=>scan_of( lt_token )-product ).

  ENDMETHOD.

ENDCLASS.
