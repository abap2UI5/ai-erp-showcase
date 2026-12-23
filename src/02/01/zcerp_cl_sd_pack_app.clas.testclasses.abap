" What the packing desk shows of a delivery, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mt_items    TYPE zcerp_if_sd_pack_source=>ty_t_item.
    DATA mt_hus      TYPE zcerp_if_sd_pack_source=>ty_t_hu.
    DATA mt_contents TYPE zcerp_if_sd_pack_source=>ty_t_content.

    METHODS setup.

    METHODS items_open_and_packed FOR TESTING RAISING cx_static_check.
    METHODS items_after_gi        FOR TESTING RAISING cx_static_check.
    METHODS hus_as_tree           FOR TESTING RAISING cx_static_check.
    METHODS content_of_one_hu     FOR TESTING RAISING cx_static_check.
    METHODS progress              FOR TESTING RAISING cx_static_check.
    METHODS quantities_typed      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD setup.

    mt_items = VALUE #(
      ( item = `10` material = `P-109` description = `Pump` quantity = 3 unit = `ST` )
      ( item = `20` material = `C-200` description = `Sealant` batch = `B1` quantity = '42.5' unit = `KG` ) ).
    mt_hus = VALUE #(
      ( handling_unit = `P1` packaging = `PAL-EU` description = `Euro pallet` )
      ( handling_unit = `K1` packaging = `BOX-L`    parent = `P1` ) ).
    mt_contents = VALUE #(
      ( handling_unit = `K1` kind = zcerp_if_sd_pack_source=>cs_kind-material item = `10` material = `P-109`
        quantity = 2 unit = `ST` )
      ( handling_unit = `K1` kind = zcerp_if_sd_pack_source=>cs_kind-material item = `20` material = `C-200`
        batch = `B1` quantity = '42.5' unit = `KG` )
      ( handling_unit = `P1` kind = zcerp_if_sd_pack_source=>cs_kind-hu sub_hu = `K1` quantity = 1 ) ).

  ENDMETHOD.

  METHOD items_open_and_packed.

    DATA(lt_row) = zcerp_cl_sd_pack_app=>item_rows( items    = mt_items
                                                    contents = mt_contents ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_row[ 1 ]-packed ).
    cl_abap_unit_assert=>assert_equals( exp = `1 ST`
                                        act = lt_row[ 1 ]-open ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 1 ]-open_state ).
    cl_abap_unit_assert=>assert_true( lt_row[ 1 ]-can_pack ).
    " packed completely: nothing to press, and the batch is named
    cl_abap_unit_assert=>assert_equals( exp = `packed`
                                        act = lt_row[ 2 ]-open ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-open_state ).
    cl_abap_unit_assert=>assert_false( lt_row[ 2 ]-can_pack ).
    cl_abap_unit_assert=>assert_equals( exp = `42,5`
                                        act = lt_row[ 2 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `Sealant, batch B1`
                                        act = lt_row[ 2 ]-description ).

  ENDMETHOD.

  METHOD items_after_gi.

    DATA(lt_row) = zcerp_cl_sd_pack_app=>item_rows( items    = mt_items
                                                    contents = mt_contents
                                                    can_edit = abap_false ).
    cl_abap_unit_assert=>assert_false( lt_row[ 1 ]-can_pack ).

  ENDMETHOD.

  METHOD hus_as_tree.

    DATA(lt_row) = zcerp_cl_sd_pack_app=>hu_rows( hus      = mt_hus
                                                  contents = mt_contents
                                                  current  = `K1` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P1`
                                        act = lt_row[ 1 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Euro pallet (PAL-EU)`
                                        act = lt_row[ 1 ]-packaging ).
    cl_abap_unit_assert=>assert_equals( exp = `HU K1`
                                        act = lt_row[ 1 ]-content_text ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-highlight ).
    " the carton below its pallet, marked as the one chosen
    cl_abap_unit_assert=>assert_equals( exp = `› K1`
                                        act = lt_row[ 2 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `BOX-L`
                                        act = lt_row[ 2 ]-packaging ).
    cl_abap_unit_assert=>assert_equals( exp = `2 ST P-109, 42,5 KG C-200`
                                        act = lt_row[ 2 ]-content_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Information`
                                        act = lt_row[ 2 ]-highlight ).

    " an empty handling unit says so, and no highlight is ever empty
    lt_row = zcerp_cl_sd_pack_app=>hu_rows( hus      = VALUE #( ( handling_unit = `K9` packaging = `BOX-S`    ) )
                                            contents = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `empty`
                                        act = lt_row[ 1 ]-content_text ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-highlight ).

  ENDMETHOD.

  METHOD content_of_one_hu.

    DATA(lt_row) = zcerp_cl_sd_pack_app=>content_rows( items         = mt_items
                                                       hus           = mt_hus
                                                       contents      = mt_contents
                                                       handling_unit = `K1` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-109`
                                        act = lt_row[ 1 ]-object-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Item 10 Pump`
                                        act = lt_row[ 1 ]-object-text ).
    " the id points into the contents, so a row can be unpacked
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_row[ 1 ]-id ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_row[ 2 ]-id ).

    lt_row = zcerp_cl_sd_pack_app=>content_rows( items         = mt_items
                                                 hus           = mt_hus
                                                 contents      = mt_contents
                                                 handling_unit = `P1` ).
    cl_abap_unit_assert=>assert_equals( exp = `K1`
                                        act = lt_row[ 1 ]-object-title ).
    cl_abap_unit_assert=>assert_equals( exp = `BOX-L`
                                        act = lt_row[ 1 ]-object-text ).
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = lt_row[ 1 ]-id ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 1 ]-quantity ).

  ENDMETHOD.

  METHOD progress.

    cl_abap_unit_assert=>assert_equals( exp = `1 of 2 items packed`
                                        act = zcerp_cl_sd_pack_app=>progress_text( items    = mt_items
                                                                                  contents = mt_contents ) ).

  ENDMETHOD.

  METHOD quantities_typed.

    zcerp_cl_sd_pack_app=>quantity_of( EXPORTING val      = ` 2,5 `
                                       IMPORTING quantity = DATA(lv_quantity)
                                                 valid    = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '2.5'
                                        act = lv_quantity ).
    zcerp_cl_sd_pack_app=>quantity_of( EXPORTING val      = `12`
                                       IMPORTING quantity = lv_quantity
                                                 valid    = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lv_quantity ).
    zcerp_cl_sd_pack_app=>quantity_of( EXPORTING val   = `two`
                                       IMPORTING valid = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    zcerp_cl_sd_pack_app=>quantity_of( EXPORTING val      = `1.000,5`
                                       IMPORTING quantity = lv_quantity
                                                 valid    = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '1000.5'
                                        act = lv_quantity ).
    zcerp_cl_sd_pack_app=>quantity_of( EXPORTING val   = `1,2.3.4`
                                       IMPORTING valid = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    zcerp_cl_sd_pack_app=>quantity_of( EXPORTING val   = `-1`
                                       IMPORTING valid = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).

  ENDMETHOD.

ENDCLASS.
