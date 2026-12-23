" The certificate under ABAP Unit: the layout names only what the form has,
" and a provisional certificate prints.

CLASS ltcl_form DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS names_what_it_has FOR TESTING RAISING cx_static_check.
    METHODS prints            FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_form IMPLEMENTATION.

  METHOD names_what_it_has.

    DATA(lo_cert) = NEW zcerp_cl_qm_cert_form( ).
    lo_cert->lot = `40000000110`.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_pdf_form=>check( val  = zcerp_cl_qm_cert_form=>layout( )
                                                                            data = lo_cert ) ).

  ENDMETHOD.

  METHOD prints.

    DATA(lo_cert) = NEW zcerp_cl_qm_cert_form( ).
    lo_cert->lot         = `40000000110`.
    lo_cert->material    = `SHAFT-20`.
    lo_cert->decision    = `not made yet`.
    lo_cert->provisional = `Provisional`.
    lo_cert->t_chars     = VALUE #( ( char = `0010` text = `Diameter` mean = `19,998` valuation = `OK` ) ).

    CONSTANTS lc_pdf TYPE x LENGTH 4 VALUE '25504446'.
    DATA lv_head TYPE x LENGTH 4.
    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_cert ).
    lv_head = lv_pdf.
    " %PDF
    cl_abap_unit_assert=>assert_equals( exp = lc_pdf
                                        act = lv_head ).

  ENDMETHOD.

ENDCLASS.
