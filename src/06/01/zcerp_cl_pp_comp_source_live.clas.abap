"! <p class="shorttext synchronized" lang="en">Component check - business-api</p>
"!
"! Reads the order through business-api: its master data (zabaputil_if_bus_pp_order=>
"! read_list, AUFK), its item (read_items_list, AFPO), its components
"! (read_components_list, RESB) and the texts of the materials
"! (zabaputil_if_bus_mm_mat=>read_texts). A check is kept in the own table
"! zcerp_pp_comp - one row per line of the check - and written to the
"! application log (object ZCERP_PP, subobject COMP) of technical-api.
"!
"! The table is read and written through business-api
"! (zabaputil_if_bus_ca_table); its mock starts without checks. Not confirmed
"! on a system.
CLASS zcerp_cl_pp_comp_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_comp_source.

    "! The application log of the checks
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_PP`.
    CONSTANTS c_log_subobject TYPE string VALUE `COMP`.
    "! The table of the checks
    CONSTANTS c_table TYPE string VALUE `ZCERP_PP_COMP`.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_pp_comp WITH EMPTY KEY.
    "! At most that many rows are listed
    CONSTANTS c_max_rows TYPE i VALUE 500.

    "! The mock of the table starts without checks
    CLASS-METHODS sample_register.
ENDCLASS.


CLASS zcerp_cl_pp_comp_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_comp_source~order_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, components, messages.

    DATA(lv_order) = condense( order ).
    IF lv_order IS INITIAL.
      INSERT `Please scan an order.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT VALUE #( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_order
                                                                                                 iv_length = 12 ) ) INTO TABLE lt_aufnr.

    zabaputil_cl_bus_factory=>pp_order( )->read_list( EXPORTING it_aufnr    = lt_aufnr
                                                      IMPORTING et_aufk     = DATA(lt_aufk)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    READ TABLE lt_aufk INTO DATA(ls_aufk) INDEX 1.
    IF sy-subrc <> 0.
      INSERT |Order { lv_order } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_order( )->read_items_list( EXPORTING it_aufnr = lt_aufnr
                                                            IMPORTING et_afpo  = DATA(lt_afpo) ).
    DATA(ls_afpo) = VALUE #( lt_afpo[ 1 ] OPTIONAL ).
    zabaputil_cl_bus_factory=>pp_order( )->read_components_list( EXPORTING it_aufnr    = lt_aufnr
                                                                 IMPORTING et_resb     = DATA(lt_resb)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_resb WHERE xloek = abap_true.
    SORT lt_resb BY posnr rspos.

    " the texts of the product and of the components, in one call
    INSERT VALUE #( sign = `I` option = `EQ` low = ls_afpo-matnr ) INTO TABLE lt_matnr.
    LOOP AT lt_resb INTO DATA(ls_resb).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_resb-matnr ) INTO TABLE lt_matnr.
    ENDLOOP.
    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).

    header = VALUE #( order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                      material    = condense( ls_afpo-matnr )
                      description = condense( VALUE #( lt_makt[ matnr = ls_afpo-matnr ]-maktx OPTIONAL ) )
                      plant       = ls_aufk-werks
                      quantity    = ls_afpo-psmng
                      unit        = ls_afpo-meins
                      completed   = xsdbool( ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true ) ).

    LOOP AT lt_resb INTO ls_resb.
      INSERT VALUE #( material    = condense( ls_resb-matnr )
                      description = condense( VALUE #( lt_makt[ matnr = ls_resb-matnr ]-maktx OPTIONAL ) )
                      operation   = ls_resb-vornr
                      quantity    = ls_resb-bdmng
                      unit        = ls_resb-meins
                      batch       = condense( ls_resb-charg ) ) INTO TABLE components.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_comp_source~check_save.

    DATA lt_row  TYPE ty_t_row.
    DATA lv_line TYPE n LENGTH 4.

    CLEAR: messages, is_error.

    IF results IS INITIAL.
      is_error = abap_true.
      INSERT `Nothing to save.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(ls_check) = VALUE zcerp_if_pp_comp_source=>ty_s_check( order      = order
                                                                checked_at = |{ ls_now-date }{ ls_now-time }|
                                                                user_name  = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                                results    = results ).

    LOOP AT results INTO DATA(ls_result).
      lv_line = lv_line + 1.
      INSERT VALUE #( aufnr      = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = order
                                                                                  iv_length = 12 )
                      checked_at = ls_check-checked_at
                      line_no    = lv_line
                      matnr      = ls_result-material
                      req_qty    = ls_result-required
                      scan_qty   = ls_result-scanned
                      meins      = ls_result-unit
                      outcome    = ls_result-result
                      checked_by = ls_check-user_name ) INTO TABLE lt_row.
    ENDLOOP.
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = c_table
                                                             it_data     = lt_row
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = is_error ).
    IF is_error = abap_true.
      INSERT `The check could not be saved (table ZCERP_PP_COMP).` INTO TABLE messages.
      RETURN.
    ENDIF.

    TRY.
        DATA(lo_log) = NEW zabaputil_cl_util_util_log( ).
        lo_log->info( |Component check of order { order }| ).
        LOOP AT results INTO ls_result.
          IF ls_result-result = zcerp_if_pp_comp_source=>c_result-complete.
            lo_log->success( |{ ls_result-material }: { ls_result-scanned } of { ls_result-required } { ls_result-unit }| ).
          ELSE.
            lo_log->warning( |{ ls_result-material }: { ls_result-scanned } of { ls_result-required } { ls_result-unit } - { ls_result-result }| ).
          ENDIF.
        ENDLOOP.
        lo_log->bal_save( object      = c_log_object
                          subobject   = c_log_subobject
                          id          = order
                          with_commit = abap_true ).
      CATCH cx_root.
        " the log never stops the check from being kept
        CLEAR lo_log.
    ENDTRY.

    INSERT |Check of order { order } saved ({ lines( results ) } lines).| INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_pp_comp_source~checks_read.

    DATA lt_check TYPE zcerp_if_pp_comp_source=>ty_t_check.
    DATA lt_row   TYPE ty_t_row.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = order
                                                                    iv_length = 12 ).
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read(
      EXPORTING iv_table  = c_table
                it_selopt = VALUE #( ( name    = `AUFNR`
                                       t_range = VALUE #( ( sign = 'I' option = 'EQ' low = lv_aufnr ) ) ) )
      IMPORTING et_data   = lt_row ).
    SORT lt_row BY checked_at DESCENDING line_no.
    IF lines( lt_row ) > c_max_rows.
      DELETE lt_row FROM c_max_rows + 1.
    ENDIF.
    LOOP AT lt_row INTO DATA(ls_row).
      READ TABLE lt_check ASSIGNING FIELD-SYMBOL(<ls_check>) WITH KEY checked_at = ls_row-checked_at.
      IF sy-subrc <> 0.
        INSERT VALUE #( order      = order
                        checked_at = ls_row-checked_at
                        user_name  = condense( ls_row-checked_by ) ) INTO TABLE lt_check ASSIGNING <ls_check>.
      ENDIF.
      INSERT VALUE #( material = condense( ls_row-matnr )
                      required = ls_row-req_qty
                      scanned  = ls_row-scan_qty
                      unit     = condense( ls_row-meins )
                      result   = condense( ls_row-outcome ) ) INTO TABLE <ls_check>-results.
    ENDLOOP.
    result = lt_check.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `AUFNR` ) ( `CHECKED_AT` ) ( `LINE_NO` ) )
                                             it_data  = VALUE ty_t_row( ) ).

  ENDMETHOD.

ENDCLASS.
