" The live source of the HU confirmation under ABAP Unit, against the mock
" of business-api: the sample order 1000101 of plant 1000 with its two
" handling units received, a new handling unit in the sample warehouse W100
" and reporting it - confirmation and goods receipt.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_hu_source.

    METHODS setup.
    METHODS order_read     FOR TESTING RAISING cx_static_check.
    METHODS create_and_post FOR TESTING RAISING cx_static_check.
    METHODS post_refused   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_hu_source_live( ).

  ENDMETHOD.

  METHOD order_read.

    mo_source->order_read( EXPORTING order    = `1000101`
                           IMPORTING header   = DATA(ls_header)
                                     receipts = DATA(lt_receipt)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_header-material ).
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = ls_header-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = ls_header-delivered ).
    cl_abap_unit_assert=>assert_equals( exp = `0030`
                                        act = ls_header-operation ).
    cl_abap_unit_assert=>assert_true( ls_header-released ).
    " the latest first
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_receipt ) ).
    cl_abap_unit_assert=>assert_equals( exp = `340063810000006026`
                                        act = lt_receipt[ 1 ]-hu ).

    mo_source->order_read( EXPORTING order    = `4711`
                           IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD create_and_post.

    mo_source->hu_create( EXPORTING warehouse = `W100`
                                    packaging = `PK-PALLET`
                                    bin       = `GR-01`
                          IMPORTING hu        = DATA(lv_hu)
                                    messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lv_hu ).
    mo_source->hu_check( EXPORTING warehouse = `W100`
                                   hu        = lv_hu
                         IMPORTING messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    mo_source->post( EXPORTING entry    = VALUE #( order = `1000101` operation = `0030` hu = lv_hu quantity = 10 unit = `PC` )
                     IMPORTING messages = lt_message
                               is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).

    mo_source->order_read( EXPORTING order    = `1000101`
                           IMPORTING header   = DATA(ls_header)
                                     receipts = DATA(lt_receipt) ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_header-delivered ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_receipt ) ).

  ENDMETHOD.

  METHOD post_refused.

    " a handling unit already received
    mo_source->post( EXPORTING entry    = VALUE #( order = `1000101` operation = `0030` hu = `340063810000006019` quantity = 5 unit = `PC` )
                     IMPORTING messages = DATA(lt_message)
                               is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->hu_check( EXPORTING warehouse = `W100`
                                   hu        = `999999`
                         IMPORTING messages  = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
