" The labels are drawn as PDF: one page per handling unit or bin.

CLASS ltcl_form DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS hu_label   FOR TESTING RAISING cx_static_check.
    METHODS bin_label  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_form IMPLEMENTATION.

  METHOD hu_label.

    DATA(lv_pdf) = zcerp_cl_ewm_lbl_form=>hu_labels(
        warehouse = `W100`
        hus       = VALUE #( ( hu = `340063810000005013` bin = `PACK-01` storage_type = `8010` packaging = `PK-TOTE` ) )
        items     = VALUE #( ( hu = `340063810000005013` product = `P-100` description = `Screw`
                               batch = `B1` quantity = `12` unit = `ST` ) ) ).
    " %PDF
    DATA lv_head TYPE xstring.
    lv_head = lv_pdf(4).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '25504446' )
                                        act = lv_head ).

  ENDMETHOD.

  METHOD bin_label.

    DATA(lv_pdf) = zcerp_cl_ewm_lbl_form=>bin_labels(
        warehouse = `W100`
        bins      = VALUE #( ( bin = `01-01-02` storage_type = `0010` aisle = `01` )
                             ( bin = `01-01-03` storage_type = `0010` aisle = `01` ) ) ).
    DATA lv_head TYPE xstring.
    lv_head = lv_pdf(4).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '25504446' )
                                        act = lv_head ).

  ENDMETHOD.

ENDCLASS.
