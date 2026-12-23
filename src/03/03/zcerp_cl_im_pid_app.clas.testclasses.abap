" What the physical inventory documents compute and create, under ABAP
" Unit. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_im_pid_source=>ty_t_item.

    METHODS doc_rows        FOR TESTING RAISING cx_static_check.
    METHODS item_rows       FOR TESTING RAISING cx_static_check.
    METHODS totals          FOR TESTING RAISING cx_static_check.
    METHODS waterfall       FOR TESTING RAISING cx_static_check.
    METHODS waterfall_empty FOR TESTING RAISING cx_static_check.
    METHODS new_items       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD items.

    " 2 pumps less, 12 m of cable more, a batch without difference, one not
    " counted and one posted
    result = VALUE #(
      ( item = `1` material = `P-100` book = 35 counted_qty = 33 unit = `PC` counted = abap_true price = 185 currency = `EUR` )
      ( item = `2` material = `R-300` book = 640 counted_qty = 652 unit = `M` counted = abap_true price = '7.8' currency = `EUR` )
      ( item = `3` material = `C-200` batch = `B1` book = 15 counted_qty = 15 unit = `KG` counted = abap_true price = '8.4' )
      ( item = `4` material = `V-500` book = 300 unit = `PC` price = 64 )
      ( item = `5` material = `P-109` book = 4 counted_qty = 5 unit = `PC` counted = abap_true posted = abap_true
        mat_doc = `4900000200` price = 310 ) ).

  ENDMETHOD.

  METHOD doc_rows.

    DATA(lt_row) = zcerp_cl_im_pid_app=>doc_rows( VALUE #(
        ( document = `100000106` year = `2026` plant = `1000` location = `0002` planned = '20261204' items = 4 counted = 4
          status = zcerp_if_im_pid_source=>cs_status-counted )
        ( document = `100000101` year = `2026` items = 3 status = zcerp_if_im_pid_source=>cs_status-open ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `1000 / 0002`
                                        act = lt_row[ 1 ]-place ).
    cl_abap_unit_assert=>assert_equals( exp = `04.12.2026`
                                        act = lt_row[ 1 ]-planned ).
    cl_abap_unit_assert=>assert_equals( exp = `4 / 4`
                                        act = lt_row[ 1 ]-progress ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `open`
                                        act = lt_row[ 2 ]-status-text ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 2 ]-planned ).

  ENDMETHOD.

  METHOD item_rows.

    DATA(lt_row) = zcerp_cl_im_pid_app=>item_rows( items( ) ).
    cl_abap_unit_assert=>assert_equals( exp = -2
                                        act = lt_row[ 1 ]-difference ).
    cl_abap_unit_assert=>assert_equals( exp = '-370.00'
                                        act = lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `counted, difference open`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `counted, no difference`
                                        act = lt_row[ 3 ]-status ).
    " not counted: no difference
    cl_abap_unit_assert=>assert_initial( lt_row[ 4 ]-difference ).
    cl_abap_unit_assert=>assert_equals( exp = `not counted`
                                        act = lt_row[ 4 ]-status ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_row[ 5 ]-status
                                         exp = `posted (4900000200)` ).

  ENDMETHOD.

  METHOD totals.

    DATA(ls_total) = zcerp_cl_im_pid_app=>totals( items( ) ).
    " the counted items: 35 * 185 + 640 * 7.8 + 15 * 8.4 + 4 * 310
    cl_abap_unit_assert=>assert_equals( exp = '12833.00'
                                        act = ls_total-book ).
    cl_abap_unit_assert=>assert_equals( exp = '33.60'
                                        act = ls_total-difference ).
    cl_abap_unit_assert=>assert_equals( exp = ls_total-book + ls_total-difference
                                        act = ls_total-counted ).
    " the posted item is not to post again
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_total-to_post ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR`
                                        act = ls_total-currency ).

  ENDMETHOD.

  METHOD waterfall.

    DATA(ls_chart) = zcerp_cl_im_pid_app=>chart_waterfall( items( ) ).
    cl_abap_unit_assert=>assert_not_initial( ls_chart ).
    " book value, the three items that differ, counted value
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Book value`
                                        act = ls_chart-data-labels[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `Count value`
                                        act = ls_chart-data-labels[ 5 ] ).

  ENDMETHOD.

  METHOD waterfall_empty.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_pid_app=>chart_waterfall( VALUE #( ( item = `1` material = `V-500` book = 3 ) ) ) ).

  ENDMETHOD.

  METHOD new_items.

    DATA(lt_item) = zcerp_cl_im_pid_app=>new_items( VALUE #(
        ( selected = abap_true material = `P-100` )
        ( selected = abap_false material = `V-500` )
        ( selected = abap_true material = `C-200` batch = `B1` )
        ( selected = abap_true material = `C-200` batch = `B2` )
        ( selected = abap_true material = `P-100` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `B2`
                                        act = lt_item[ 3 ]-batch ).

  ENDMETHOD.

ENDCLASS.
