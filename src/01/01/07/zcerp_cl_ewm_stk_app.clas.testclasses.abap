" What the stock search decides and shows, under ABAP Unit: what a scan is
" searched as - through the scan engine and the lookup of the live source,
" against the sample warehouse of business-api's mock - and how a quant
" reads. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    "! The GTIN of a bucket of sealant, as a GS1 label carries it
    CONSTANTS c_gtin TYPE string VALUE `04012345000016`.

    METHODS setup.

    "! The search a raw scan leads to, with the sample warehouse as lookup
    METHODS search_of_scan
      IMPORTING
        raw           TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_cl_ewm_stk_app=>ty_s_search
      RAISING
        cx_static_check.

    METHODS scan_bin            FOR TESTING RAISING cx_static_check.
    METHODS scan_hu             FOR TESTING RAISING cx_static_check.
    METHODS scan_product        FOR TESTING RAISING cx_static_check.
    METHODS scan_unknown_batch  FOR TESTING RAISING cx_static_check.
    METHODS scan_gs1_label      FOR TESTING RAISING cx_static_check.
    METHODS hu_wins_over_bin    FOR TESTING RAISING cx_static_check.
    METHODS nothing_to_search   FOR TESTING RAISING cx_static_check.
    METHODS rows                FOR TESTING RAISING cx_static_check.
    METHODS totals              FOR TESTING RAISING cx_static_check.
    METHODS stock_types         FOR TESTING RAISING cx_static_check.
    METHODS quantities_typed    FOR TESTING RAISING cx_static_check.
    METHODS issue_to_cost_center FOR TESTING RAISING cx_static_check.
    METHODS issue_not_complete  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD search_of_scan.

    DATA(lo_lookup) = NEW zcerp_cl_ewm_stk_source_live( )->zcerp_if_ewm_stk_source~lookup( ).
    DATA(lt_token) = NEW z2ui5_cl_mob_scan_classify( lo_lookup )->classify(
        iv_warehouse = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum )
        is_scan      = NEW z2ui5_cl_mob_scan( )->parse( raw )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                ( z2ui5_if_mob_types=>c_kind-bin )
                                ( z2ui5_if_mob_types=>c_kind-product )
                                ( z2ui5_if_mob_types=>c_kind-batch ) ) ).
    result = zcerp_cl_ewm_stk_app=>search_of( lt_token ).

  ENDMETHOD.

  METHOD scan_bin.

    DATA(ls_search) = search_of_scan( `PICK-07` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = ls_search-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK-07`
                                        act = ls_search-value ).

  ENDMETHOD.

  METHOD scan_hu.

    DATA(ls_search) = search_of_scan( `112345678000000017` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = ls_search-kind ).

  ENDMETHOD.

  METHOD scan_product.

    DATA(ls_search) = search_of_scan( `P-100` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-product
                                        act = ls_search-kind ).
    cl_abap_unit_assert=>assert_initial( ls_search-also ).

  ENDMETHOD.

  METHOD scan_unknown_batch.

    " what the warehouse does not know as an object is looked for as a batch
    DATA(ls_search) = search_of_scan( `B2024002` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-batch
                                        act = ls_search-kind ).

  ENDMETHOD.

  METHOD scan_gs1_label.

    " GTIN of the sealant and a batch on one label: the product, narrowed
    DATA(ls_search) = search_of_scan( |(01){ c_gtin }(10)B2024001| ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-product
                                        act = ls_search-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = ls_search-value ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = ls_search-batch ).

  ENDMETHOD.

  METHOD hu_wins_over_bin.

    DATA(ls_search) = zcerp_cl_ewm_stk_app=>search_of( VALUE #(
        ( element = 1 kind = z2ui5_if_mob_types=>c_kind-bin value = `4711` )
        ( element = 1 kind = z2ui5_if_mob_types=>c_kind-hu  value = `4711` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = ls_search-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `Storage bin`
                                        act = ls_search-also ).

  ENDMETHOD.

  METHOD nothing_to_search.

    DATA(ls_search) = zcerp_cl_ewm_stk_app=>search_of( VALUE #(
        ( element = 1 kind = z2ui5_if_mob_types=>c_kind-unknown value = `?` ) ) ).
    cl_abap_unit_assert=>assert_initial( ls_search-kind ).

  ENDMETHOD.

  METHOD rows.

    DATA(lt_row) = zcerp_cl_ewm_stk_app=>rows_map( VALUE #(
        ( bin = `05-01-03` product = `C-200` batch = `B2024002` stock_type = `Q4`
          best_before = `20270915` quantity = '40.250' unit = `KG` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `15.09.2027`
                                        act = lt_row[ 1 ]-best_before ).
    cl_abap_unit_assert=>assert_equals( exp = `40,25`
                                        act = lt_row[ 1 ]-quantity-number ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = lt_row[ 1 ]-quantity-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `BIN`
                                        act = lt_row[ 1 ]-bin-press ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 1 ]-handling_unit-press ).
    cl_abap_unit_assert=>assert_equals( exp = `Q4 quality inspection`
                                        act = lt_row[ 1 ]-stock_type ).
    cl_abap_unit_assert=>assert_equals( exp = `ISSUE`
                                        act = lt_row[ 1 ]-issue-press ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_row[ 1 ]-issue-press_value ).

  ENDMETHOD.

  METHOD totals.

    cl_abap_unit_assert=>assert_equals(
        exp = `45 ST, 80,25 KG`
        act = zcerp_cl_ewm_stk_app=>totals_text( VALUE #( ( quantity = 20 unit = `ST` )
                                                           ( quantity = 40 unit = `KG` )
                                                           ( quantity = 25 unit = `ST` )
                                                           ( quantity = '40.250' unit = `KG` ) ) ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_stk_app=>totals_text( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD stock_types.

    cl_abap_unit_assert=>assert_equals( exp = `F2 unrestricted`
                                        act = zcerp_cl_ewm_stk_app=>stock_type_text( `f2` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `B6 blocked`
                                        act = zcerp_cl_ewm_stk_app=>stock_type_text( `B6` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `R1`
                                        act = zcerp_cl_ewm_stk_app=>stock_type_text( `R1` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_stk_app=>stock_type_text( `` ) ).

  ENDMETHOD.

  METHOD quantities_typed.

    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = zcerp_cl_ewm_stk_app=>quantity_of( `12,5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '1250.5'
                                        act = zcerp_cl_ewm_stk_app=>quantity_of( `1.250,5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '1250.5'
                                        act = zcerp_cl_ewm_stk_app=>quantity_of( `1250.5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '3'
                                        act = zcerp_cl_ewm_stk_app=>quantity_of( ` 3 ` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_stk_app=>quantity_of( `three` ) ).

  ENDMETHOD.

  METHOD issue_to_cost_center.

    zcerp_cl_ewm_stk_app=>issue_of_fields(
      EXPORTING fields   = VALUE #( ( name = `TARGET`   value = zcerp_if_ewm_stk_source=>c_target-cost_center )
                                    ( name = `QUANTITY` value = `2` )
                                    ( name = `OBJECT`   value = ` cc-100 ` )
                                    ( name = `TEXT`     value = `Sample` ) )
                quant    = VALUE #( quantity = 20 unit = `ST` )
      IMPORTING issue    = DATA(ls_issue)
                messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `CC-100`
                                        act = ls_issue-object ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_issue-quantity ).

  ENDMETHOD.

  METHOD issue_not_complete.

    zcerp_cl_ewm_stk_app=>issue_of_fields(
      EXPORTING fields   = VALUE #( ( name = `TARGET`   value = zcerp_if_ewm_stk_source=>c_target-location )
                                    ( name = `QUANTITY` value = `25` ) )
                quant    = VALUE #( quantity = 20 unit = `ST` )
      IMPORTING messages = DATA(lt_message) ).

    " too much, and no storage location
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).

  ENDMETHOD.

ENDCLASS.
