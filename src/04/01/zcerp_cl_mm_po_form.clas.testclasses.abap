" The purchase order under ABAP Unit: the layout names only what the form
" has, and a filled order prints as a PDF - with and without a header text.

CLASS ltcl_form DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS order
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_mm_po_form.

    METHODS names_what_it_has FOR TESTING RAISING cx_static_check.
    METHODS prints            FOR TESTING RAISING cx_static_check.
    METHODS prints_without_note FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_form IMPLEMENTATION.

  METHOD order.

    result = NEW #( ).
    result->order         = `4500000109`.
    result->order_date    = `27.11.2026`.
    result->vendor        = `100040`.
    result->vendor_name   = `Supplier 004`.
    result->vendor_street = `Street 011 21`.
    result->vendor_city   = `86159 Augsburg`.
    result->purch_group   = `001`.
    result->payment_terms = `0001`.
    result->incoterms     = `FCA Plant 1000`.
    result->delivery_to   = `Plant 1000, storage location 0001`.
    result->total         = `9.800,00`.
    result->currency      = `EUR`.
    result->note          = `The delivery date is binding.`.
    result->t_items = VALUE #( ( item = `10` material = `S-400` text = `Control cabinet` quantity = `4` unit = `PC`
                                 price = `2.450,00` value = `9.800,00` delivery = `11.12.2026` ) ).

  ENDMETHOD.

  METHOD names_what_it_has.

    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_pdf_form=>check( val  = zcerp_cl_mm_po_form=>layout( )
                                                                            data = order( ) ) ).

  ENDMETHOD.

  METHOD prints.

    DATA lv_pdf  TYPE xstring.
    DATA lv_head TYPE x LENGTH 4.
    CONSTANTS lc_pdf TYPE x LENGTH 4 VALUE '25504446'.

    lv_pdf = zabapdoc_cl_adoc_pdf_form=>print( order( ) ).

    cl_abap_unit_assert=>assert_not_initial( lv_pdf ).
    " %PDF - the first four bytes
    lv_head = lv_pdf.
    cl_abap_unit_assert=>assert_equals( exp = lc_pdf
                                        act = lv_head ).

  ENDMETHOD.

  METHOD prints_without_note.

    DATA(lo_form) = order( ).
    CLEAR lo_form->note.

    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_pdf_form=>print( lo_form ) ).

  ENDMETHOD.

ENDCLASS.
