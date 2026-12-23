" What the delivery note app decides, under ABAP Unit: the signature it
" takes, what is missing before saving, the form it fills and the list it
" shows. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    " a PNG of one pixel as the signature field sends it
    CONSTANTS c_data_url TYPE string VALUE
      `data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==`.

    METHODS signature_from_url FOR TESTING RAISING cx_static_check.
    METHODS no_png_no_signature FOR TESTING RAISING cx_static_check.
    METHODS what_is_missing    FOR TESTING RAISING cx_static_check.
    METHODS form_of_a_delivery FOR TESTING RAISING cx_static_check.
    METHODS rows_of_deliveries FOR TESTING RAISING cx_static_check.
    METHODS texts              FOR TESTING RAISING cx_static_check.
    METHODS note_of_the_demo   FOR TESTING RAISING cx_static_check.
    METHODS rows_of_the_demo   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD signature_from_url.

    DATA(lv_png) = zcerp_cl_ewm_sign_app=>signature_png( c_data_url ).
    cl_abap_unit_assert=>assert_equals( exp = 70
                                        act = xstrlen( lv_png ) ).
    DATA(lv_head) = lv_png(4).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '89504E47' )
                                        act = lv_head ).

  ENDMETHOD.

  METHOD no_png_no_signature.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_app=>signature_png( `` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_app=>signature_png( `data:image/png;base64,` ) ).
    " a JPEG is no signature of the field
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_app=>signature_png( `data:image/jpeg;base64,/9j/4AAQ` ) ).
    " base64 that is no PNG
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_app=>signature_png( `data:image/png;base64,SGFsbG8gV2VsdA==` ) ).

  ENDMETHOD.

  METHOD what_is_missing.

    DATA(lv_png) = zcerp_cl_ewm_sign_app=>signature_png( c_data_url ).

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_app=>note_check( driver    = `K. Driver`
                                                                          signature = lv_png ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter the driver's name.`
                                        act = zcerp_cl_ewm_sign_app=>note_check( driver    = `  `
                                                                                signature = lv_png ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Sign in the field.`
                                        act = zcerp_cl_ewm_sign_app=>note_check( driver    = `K. Driver`
                                                                                signature = VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_ewm_sign_app=>note_check( driver    = ``
                                                                              signature = VALUE #( ) ) ).

  ENDMETHOD.

  METHOD form_of_a_delivery.

    DATA(lo_form) = zcerp_cl_ewm_sign_app=>form_fill(
        delivery  = VALUE #( delivery = `80004711` warehouse = `W100` ship_to = `Customer 006`
                             goods_issue = '20261202' )
        items     = VALUE #( ( item = `10` product = `P-100` quantity = 12 unit = `ST` )
                             ( item = `20` product = `C-200` quantity = '22.500' unit = `KG` ) )
        driver    = `K. Driver`
        signed_at = `02.12.2026 14:05`
        signature = zcerp_cl_ewm_sign_app=>signature_png( c_data_url ) ).

    cl_abap_unit_assert=>assert_equals( exp = `02.12.2026`
                                        act = lo_form->goods_issue ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_form->t_items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `22,5`
                                        act = lo_form->t_items[ 2 ]-quantity ).
    cl_abap_unit_assert=>assert_not_initial( lo_form->signature ).

    " and the form prints it
    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).
    DATA(lv_head) = lv_pdf(5).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '255044462D' )
                                        act = lv_head ).

  ENDMETHOD.

  METHOD rows_of_deliveries.

    DATA(lt_row) = zcerp_cl_ewm_sign_app=>rows_map( VALUE #(
        ( delivery = `80004711` goods_issue = '20261202' )
        ( delivery = `80004714` signed = abap_true signed_by = `M. Example` )
        ( delivery = `80004715` signed = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `open`
                                        act = lt_row[ 1 ]-status-text ).
    " the state of an ObjectStatus is never empty
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `02.12.2026`
                                        act = lt_row[ 1 ]-goods_issue ).
    cl_abap_unit_assert=>assert_equals( exp = `signed by M. Example`
                                        act = lt_row[ 2 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `signed`
                                        act = lt_row[ 3 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_row[ 2 ]-id ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 2 ]-goods_issue ).

  ENDMETHOD.

  METHOD texts.

    cl_abap_unit_assert=>assert_equals( exp = `Delivery_note_80004711.pdf`
                                        act = zcerp_cl_ewm_sign_app=>file_name( ` 80004711 ` ) ).

  ENDMETHOD.

  METHOD note_of_the_demo.

    " the whole way of a save, without the screen: form, PDF, store - on the
    " source of the app, which reads the sample warehouse of business-api
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_ewm_sign_source( NEW zcerp_cl_ewm_sign_source_live( ) ).
    DATA(ls_filter) = VALUE zcerp_if_ewm_sign_source=>ty_s_filter( warehouse = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum )
                                                                   delivery  = VALUE #( ( sign = `I` option = `EQ` low = `80004712` ) ) ).
    lo_source->deliveries_read( EXPORTING filter     = ls_filter
                                IMPORTING deliveries = DATA(lt_delivery) ).
    lo_source->items_read( EXPORTING delivery = lt_delivery[ 1 ]
                           IMPORTING items    = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_not_initial( lt_item ).
    DATA(lo_form) = zcerp_cl_ewm_sign_app=>form_fill( delivery  = lt_delivery[ 1 ]
                                                      items     = lt_item
                                                      driver    = `K. Driver`
                                                      signed_at = `02.12.2026 14:05`
                                                      signature = zcerp_cl_ewm_sign_app=>signature_png( c_data_url ) ).
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_item )
                                        act = lines( lo_form->t_items ) ).
    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).
    lo_source->note_store( EXPORTING delivery  = lt_delivery[ 1 ]
                                     driver    = `K. Driver`
                                     file_name = zcerp_cl_ewm_sign_app=>file_name( lt_delivery[ 1 ]-delivery )
                                     pdf       = lv_pdf
                           IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    lo_source->deliveries_read( EXPORTING filter     = ls_filter
                                IMPORTING deliveries = lt_delivery ).
    cl_abap_unit_assert=>assert_true( lt_delivery[ 1 ]-signed ).

  ENDMETHOD.

  METHOD rows_of_the_demo.

    " the list the app starts with on the sample warehouse, and how a
    " stored note shows in it
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_ewm_sign_source( NEW zcerp_cl_ewm_sign_source_live( ) ).
    DATA(ls_filter) = VALUE zcerp_if_ewm_sign_source=>ty_s_filter( warehouse = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum ) ).
    lo_source->deliveries_read( EXPORTING filter     = ls_filter
                                IMPORTING deliveries = DATA(lt_delivery) ).
    DATA(lt_row) = zcerp_cl_ewm_sign_app=>rows_map( lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `open`
                                        act = lt_row[ 1 ]-status-text ).

    lo_source->note_store( EXPORTING delivery  = lt_delivery[ 2 ]
                                     driver    = `K. Driver`
                                     file_name = zcerp_cl_ewm_sign_app=>file_name( lt_delivery[ 2 ]-delivery )
                                     pdf       = CONV xstring( `255044462D` ) ).
    lo_source->deliveries_read( EXPORTING filter     = ls_filter
                                IMPORTING deliveries = lt_delivery ).
    lt_row = zcerp_cl_ewm_sign_app=>rows_map( lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `signed by K. Driver`
                                        act = lt_row[ 2 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-status-state ).

  ENDMETHOD.

ENDCLASS.
