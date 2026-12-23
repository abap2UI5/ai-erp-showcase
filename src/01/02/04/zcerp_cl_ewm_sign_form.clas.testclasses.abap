" The delivery note under ABAP Unit: the layout names only what the form
" has, and a filled note prints as a PDF - with and without a signature.

CLASS ltcl_form DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    " a PNG of one pixel with an alpha channel, as the signature field sends it
    CONSTANTS c_png TYPE xstring VALUE
      '89504E470D0A1A0A0000000D49484452000000010000000108060000001F15C4890000000D4944415478DA636460F85F0F0002870180EB47BA920000000049454E44AE426082'.

    METHODS note
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_ewm_sign_form.

    METHODS names_what_it_has  FOR TESTING RAISING cx_static_check.
    METHODS text_is_the_layout FOR TESTING RAISING cx_static_check.
    METHODS prints_signed      FOR TESTING RAISING cx_static_check.
    METHODS prints_unsigned    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_form IMPLEMENTATION.

  METHOD note.

    result = NEW #( ).
    result->delivery    = `80004711`.
    result->warehouse   = `W100`.
    result->ship_to     = `Customer 011`.
    result->goods_issue = `02.12.2026`.
    result->driver      = `K. Driver`.
    result->signed_at   = `02.12.2026 14:05`.
    result->t_items = VALUE #( ( item = `10` product = `P-100` description = `Pump, cast iron`
                                 quantity = `12` unit = `ST` )
                               ( item = `20` product = `C-200` description = `Sealant`
                                 batch = `B2024001` quantity = `22,5` unit = `KG` ) ).

  ENDMETHOD.

  METHOD names_what_it_has.

    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_pdf_form=>check( val  = zcerp_cl_ewm_sign_form=>layout( )
                                                                            data = note( ) ) ).

  ENDMETHOD.

  METHOD text_is_the_layout.

    DATA lo_note TYPE REF TO zabapdoc_if_adoc_pdf_data.

    lo_note = note( ).
    DATA(ls_form) = zabapdoc_cl_adoc_pdf_form=>parse( lo_note->get( ) ).
    cl_abap_unit_assert=>assert_equals( exp = lines( zcerp_cl_ewm_sign_form=>layout( )-t_element )
                                        act = lines( ls_form-t_element ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Delivery note {DELIVERY}`
                                        act = ls_form-header ).

  ENDMETHOD.

  METHOD prints_signed.

    DATA(lo_note) = note( ).
    lo_note->signature = c_png.
    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_note ).
    DATA(lv_head) = lv_pdf(5).
    " %PDF-
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '255044462D' )
                                        act = lv_head ).
    " the PNG makes the file larger than the note without it
    cl_abap_unit_assert=>assert_true( xsdbool( xstrlen( lv_pdf ) > xstrlen( zabapdoc_cl_adoc_pdf_form=>print( note( ) ) ) ) ).

  ENDMETHOD.

  METHOD prints_unsigned.

    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( note( ) ).
    DATA(lv_head) = lv_pdf(5).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '255044462D' )
                                        act = lv_head ).

  ENDMETHOD.

ENDCLASS.
