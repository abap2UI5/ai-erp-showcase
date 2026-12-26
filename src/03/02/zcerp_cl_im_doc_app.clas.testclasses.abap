" What the material documents show and allow, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows_status        FOR TESTING RAISING cx_static_check.
    METHODS item_rows          FOR TESTING RAISING cx_static_check.
    METHODS cancel_allowed     FOR TESTING RAISING cx_static_check.
    METHODS cancel_not_allowed FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows_status.

    DATA(lt_row) = zcerp_cl_im_doc_app=>rows_map( VALUE #(
        ( document = `4900000001` year = `2026` posting_date = '20261203' items = 2 movement_types = `201` )
        ( document = `4900000002` year = `2026` cancelled_by = `4900000003` )
        ( document = `4900000003` year = `2026` cancels = `4900000002` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4900000001/2026`
                                        act = lt_row[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `03.12.2026`
                                        act = lt_row[ 1 ]-posted ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_row[ 1 ]-items ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 2 ]-status-state ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_row[ 2 ]-status-text
                                         exp = `*4900000003*` ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 3 ]-status-state ).

  ENDMETHOD.

  METHOD item_rows.

    DATA(lt_row) = zcerp_cl_im_doc_app=>item_rows_map( VALUE #(
        ( item = `1` movement_type = `201` movement_text = `GI for cost center` material = `V-500` plant = `1000`
          location = `0001` quantity = 8 unit = `PC` sign = `H` cost_center = `4200` )
        ( item = `2` movement_type = `311` material = `P-100` plant = `1000` location = `0001`
          quantity = '2.5' unit = `PC` sign = `H` to_location = `0002` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `201 GI for cost center`
                                        act = lt_row[ 1 ]-movement ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 1 ]-state ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_row[ 1 ]-quantity
                                         exp = `-8*` ).
    cl_abap_unit_assert=>assert_equals( exp = `Cost center 4200`
                                        act = lt_row[ 1 ]-account ).
    cl_abap_unit_assert=>assert_equals( exp = `1000 / 0001 to 1000 / 0002`
                                        act = lt_row[ 2 ]-place ).

  ENDMETHOD.

  METHOD cancel_allowed.

    DATA lv_reason TYPE string.

    DATA(lv_ok) = zcerp_cl_im_doc_app=>cancel_check( EXPORTING document = VALUE #( document = `4900000001` )
                                                               items    = VALUE #( ( movement_type = `201` ) )
                                                     IMPORTING reason   = lv_reason ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
    cl_abap_unit_assert=>assert_initial( lv_reason ).

  ENDMETHOD.

  METHOD cancel_not_allowed.

    DATA lv_reason TYPE string.

    cl_abap_unit_assert=>assert_false( zcerp_cl_im_doc_app=>cancel_check(
        EXPORTING document = VALUE #( cancelled_by = `4900000009` )
                  items    = VALUE #( ( movement_type = `201` ) )
        IMPORTING reason   = lv_reason ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_reason ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_im_doc_app=>cancel_check(
        EXPORTING document = VALUE #( cancels = `4900000001` )
                  items    = VALUE #( ( movement_type = `202` ) ) ) ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_im_doc_app=>cancel_check(
        EXPORTING document = VALUE #( document = `4900000005` )
                  items    = VALUE #( ( movement_type = `601` ) )
        IMPORTING reason   = lv_reason ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_reason
                                         exp = `*shipping*` ).

  ENDMETHOD.

ENDCLASS.
