"! <p class="shorttext synchronized" lang="en">Rework - business-api and own table</p>
"!
"! Reads the order through business-api - header and operations
"! (zabaputil_if_bus_pp_order=>read, BAPI_PRODORD_GET_DETAIL), the rework
"! confirmed so far (zabaputil_if_bus_pp_confirm=>read_list, AFRU-RMNGA),
"! the reasons of the plant (read_reasons_list, TRUGT) and its work centers
"! (read_work_centers_list, CRHD). Rework is posted as a time ticket with
"! the rework quantity (zabaputil_if_bus_pp_confirm=>create,
"! BAPI_PRODORDCONF_CREATE_TT, field REWORK) and kept in the own table
"! zcerp_pp_rework under the number and counter of that confirmation, with
"! the work center it is done at and whether it is done; the application log
"! (object ZCERP_PP, subobject REWORK) gets a line.
"!
"! The table is read and written through business-api
"! (zabaputil_if_bus_ca_table); its mock starts with two open rework rows
"! (sample_rework( )). Not confirmed on a system.
CLASS zcerp_cl_pp_rew_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_rew_source.

    "! The application log of the rework
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_PP`.
    CONSTANTS c_log_subobject TYPE string VALUE `REWORK`.
    "! The table of the rework
    CONSTANTS c_table TYPE string VALUE `ZCERP_PP_REWORK`.

    "! The rework the sample data start with
    CLASS-METHODS sample_rework
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_rew_source=>ty_t_rework.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_pp_rework WITH EMPTY KEY.
    "! At most that many rows are listed
    CONSTANTS c_max_rows TYPE i VALUE 500.

    "! The rows of sample_rework( ) for the mock of the table
    CLASS-METHODS sample_register.

    "! The row of the table of a rework
    CLASS-METHODS row_of
      IMPORTING
        rework        TYPE zcerp_if_pp_rew_source=>ty_s_rework
      RETURNING
        VALUE(result) TYPE zcerp_pp_rework.

    METHODS log_write
      IMPORTING
        text TYPE string
        id   TYPE string.
ENDCLASS.


CLASS zcerp_cl_pp_rew_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_rew_source~order_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_spras   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, operations, reasons, work_centers, messages.

    DATA(lv_order) = condense( order ).
    IF lv_order IS INITIAL.
      INSERT `Please scan an order.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_order
                                                                    iv_length = 12 ).

    zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr     = lv_aufnr
                                                 IMPORTING es_header    = DATA(ls_header)
                                                           et_operation = DATA(lt_operation)
                                                           ev_is_error  = lv_error
                                                           et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    header = VALUE #( order     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-order_number )
                      material  = condense( ls_header-material )
                      plant     = ls_header-production_plant
                      quantity  = ls_header-target_quantity
                      unit      = ls_header-unit
                      status    = condense( ls_header-system_status )
                      released  = xsdbool( ls_header-system_status CS `REL` )
                      completed = xsdbool( ls_header-system_status CS `TECO` OR ls_header-system_status CS `CLSD` ) ).
    LOOP AT lt_operation INTO DATA(ls_operation).
      INSERT VALUE #( operation   = ls_operation-operation_number
                      description = condense( ls_operation-description )
                      work_center = condense( ls_operation-work_center ) ) INTO TABLE operations.
    ENDLOOP.

    " the rework confirmed so far - neither cancelled nor a cancellation
    INSERT VALUE #( sign = `I` option = `EQ` low = lv_aufnr ) INTO TABLE lt_aufnr.
    zabaputil_cl_bus_factory=>pp_confirm( )->read_list( EXPORTING it_aufnr = lt_aufnr
                                                        IMPORTING et_afru  = DATA(lt_afru) ).
    LOOP AT lt_afru INTO DATA(ls_afru) WHERE stokz IS INITIAL AND stzhl IS INITIAL.
      header-rework = header-rework + ls_afru-rmnga.
    ENDLOOP.

    INSERT VALUE #( sign = `I` option = `EQ` low = header-plant ) INTO TABLE lt_werks.
    INSERT VALUE #( sign = `I` option = `EQ` low = sy-langu ) INTO TABLE lt_spras.
    zabaputil_cl_bus_factory=>pp_confirm( )->read_reasons_list( EXPORTING it_werks = lt_werks
                                                                          it_spras = lt_spras
                                                                IMPORTING et_trugt = DATA(lt_trugt) ).
    LOOP AT lt_trugt INTO DATA(ls_trugt).
      INSERT VALUE #( key  = condense( ls_trugt-grund )
                      text = condense( ls_trugt-grdtx ) ) INTO TABLE reasons.
    ENDLOOP.

    zabaputil_cl_bus_factory=>pp_order( )->read_work_centers_list( EXPORTING it_werks = lt_werks
                                                                   IMPORTING et_crhd  = DATA(lt_crhd) ).
    SORT lt_crhd BY arbpl.
    LOOP AT lt_crhd INTO DATA(ls_crhd).
      INSERT VALUE #( key  = condense( ls_crhd-arbpl )
                      text = condense( ls_crhd-arbpl ) ) INTO TABLE work_centers.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_rew_source~rework_record.

    TYPES:
      BEGIN OF ty_s_ticket,
        orderid        TYPE c LENGTH 12,
        operation      TYPE c LENGTH 4,
        rework         TYPE p LENGTH 13 DECIMALS 3,
        conf_quan_unit TYPE c LENGTH 3,
        dev_reason     TYPE c LENGTH 4,
        conf_text      TYPE c LENGTH 40,
        work_cntr      TYPE c LENGTH 8,
      END OF ty_s_ticket.
    DATA lt_ticket  TYPE STANDARD TABLE OF ty_s_ticket WITH EMPTY KEY.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: id, messages, is_error.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = entry-order
                                                                    iv_length = 12 ).
    INSERT VALUE #( orderid        = lv_aufnr
                    operation      = entry-operation
                    rework         = entry-quantity
                    conf_quan_unit = entry-unit
                    dev_reason     = entry-reason
                    conf_text      = entry-text ) INTO TABLE lt_ticket.
    zabaputil_cl_bus_factory=>pp_confirm( )->create( EXPORTING it_timeticket    = lt_ticket
                                                               iv_commit        = abap_true
                                                     IMPORTING et_detail_return = DATA(lt_detail)
                                                               ev_is_error      = lv_error
                                                               et_bapiret       = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF lv_error = abap_true.
      is_error = abap_true.
      RETURN.
    ENDIF.
    DATA(ls_detail) = VALUE #( lt_detail[ 1 ] OPTIONAL ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr  = lv_aufnr
                                                 IMPORTING es_header = DATA(ls_header) ).
    DATA(ls_rework) = VALUE zcerp_if_pp_rew_source=>ty_s_rework(
        id         = |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_detail-conf_no ) }/{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_detail-conf_cnt ) }|
        plant      = ls_header-production_plant
        material   = condense( ls_header-material )
        entry      = entry
        created_at = |{ ls_now-date }{ ls_now-time }|
        created_by = zabaputil_cl_util_util_context=>context_get_user_tech( ) ).
    ls_rework-entry-order = zabaputil_cl_util_util_context=>conv_alpha_out( lv_aufnr ).
    id = ls_rework-id.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = c_table
                                                             it_data     = VALUE ty_t_row( ( row_of( ls_rework ) ) )
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = lv_error ).
    IF lv_error = abap_true.
      " the confirmation is posted - only the list misses the row
      INSERT `The rework is confirmed but could not be written to the list (table ZCERP_PP_REWORK).`
             INTO TABLE messages.
      RETURN.
    ENDIF.
    log_write( text = |Rework { entry-quantity } { entry-unit } of order { entry-order }/{ entry-operation } at { entry-work_center }: { entry-text }|
               id   = id ).

  ENDMETHOD.

  METHOD zcerp_if_pp_rew_source~rework_list.

    DATA lt_row    TYPE ty_t_row.
    DATA lt_selopt TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.

    lt_selopt = VALUE #( ( name    = `WERKS`
                           t_range = VALUE #( ( sign = 'I' option = 'EQ' low = plant ) ) ) ).
    IF open_only = abap_true.
      INSERT VALUE #( name    = `DONE`
                      t_range = VALUE #( ( sign = 'I' option = 'EQ' low = abap_false ) ) ) INTO TABLE lt_selopt.
    ENDIF.
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table  = c_table
                                                           it_selopt = lt_selopt
                                                 IMPORTING et_data   = lt_row ).
    SORT lt_row BY created_at DESCENDING.
    IF lines( lt_row ) > c_max_rows.
      DELETE lt_row FROM c_max_rows + 1.
    ENDIF.
    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( id         = |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-rueck ) }/{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-rmzhl ) }|
                      plant      = condense( ls_row-werks )
                      material   = condense( ls_row-matnr )
                      entry      = VALUE #( order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-aufnr )
                                            operation   = condense( ls_row-vornr )
                                            quantity    = ls_row-menge
                                            unit        = condense( ls_row-meins )
                                            reason      = condense( ls_row-grund )
                                            text        = condense( ls_row-ltext )
                                            work_center = condense( ls_row-arbpl ) )
                      created_at = ls_row-created_at
                      created_by = condense( ls_row-created_by )
                      done       = ls_row-done
                      done_at    = ls_row-done_at
                      done_by    = condense( ls_row-done_by ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_rew_source~rework_done.

    DATA lv_rueck TYPE c LENGTH 10.
    DATA lv_rmzhl TYPE c LENGTH 8.
    DATA lv_user  TYPE c LENGTH 12.
    DATA lt_row   TYPE ty_t_row.

    CLEAR: messages, is_error.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    lv_user = zabaputil_cl_util_util_context=>context_get_user_tech( ).

    SPLIT id AT `/` INTO lv_rueck lv_rmzhl.
    lv_rueck = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_rueck
                                                              iv_length = 10 ).
    lv_rmzhl = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_rmzhl
                                                              iv_length = 8 ).
    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table    = c_table
                              it_selopt   = VALUE #( ( name    = `RUECK`
                                                       t_range = VALUE #( ( sign = 'I' option = 'EQ' low = lv_rueck ) ) )
                                                     ( name    = `RMZHL`
                                                       t_range = VALUE #( ( sign = 'I' option = 'EQ' low = lv_rmzhl ) ) ) )
                              iv_max_rows = 1
                    IMPORTING et_data     = lt_row ).
    IF lt_row IS INITIAL.
      is_error = abap_true.
      INSERT |Rework { id } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.
    IF lt_row[ 1 ]-done = abap_true.
      is_error = abap_true.
      INSERT |Rework { id } is already done.| INTO TABLE messages.
      RETURN.
    ENDIF.

    lt_row[ 1 ]-done    = abap_true.
    lt_row[ 1 ]-done_at = |{ ls_now-date }{ ls_now-time }|.
    lt_row[ 1 ]-done_by = lv_user.
    li_table->modify( EXPORTING iv_table    = c_table
                                it_data     = lt_row
                                iv_commit   = abap_true
                      IMPORTING ev_is_error = is_error ).
    IF is_error = abap_true.
      INSERT |Rework { id } could not be set to done (table ZCERP_PP_REWORK).| INTO TABLE messages.
      RETURN.
    ENDIF.
    log_write( text = |Rework { id } done|
               id   = id ).
    INSERT |Rework { id } is done.| INTO TABLE messages.

  ENDMETHOD.

  METHOD log_write.

    TRY.
        DATA(lo_log) = NEW zabaputil_cl_util_util_log( ).
        lo_log->success( text ).
        lo_log->bal_save( object      = c_log_object
                          subobject   = c_log_subobject
                          id          = id
                          with_commit = abap_true ).
      CATCH cx_root.
        " the log never stops the rework from being kept
        RETURN.
    ENDTRY.

  ENDMETHOD.

  METHOD sample_rework.

    result = VALUE #( plant = `1000`
      ( id = `4713/9` material = `P-100` created_at = `20261202093000` created_by = `MEIER`
        entry = VALUE #( order = `1000101` operation = `0030` quantity = 2 unit = `PC` reason = `0001`
                         text = `Housing leaks - re-turn the sealing surface` work_center = `TURN-01` ) )
      ( id = `4732/9` material = `V-500` created_at = `20261202141500` created_by = `SCHULZ`
        entry = VALUE #( order = `1000103` operation = `0020` quantity = 4 unit = `PC` reason = `0002`
                         text = `Regrind the valve seat, inspect again` work_center = `ASSY-02` ) ) ).

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_row TYPE ty_t_row.

    LOOP AT sample_rework( ) INTO DATA(ls_rework).
      INSERT row_of( ls_rework ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `RUECK` ) ( `RMZHL` ) )
                                             it_data  = lt_row ).

  ENDMETHOD.

  METHOD row_of.

    DATA lv_rueck TYPE string.
    DATA lv_rmzhl TYPE string.

    SPLIT rework-id AT `/` INTO lv_rueck lv_rmzhl.
    result = VALUE #( rueck      = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_rueck
                                                                                  iv_length = 10 )
                      rmzhl      = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_rmzhl
                                                                                  iv_length = 8 )
                      aufnr      = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = rework-entry-order
                                                                                  iv_length = 12 )
                      vornr      = rework-entry-operation
                      werks      = rework-plant
                      matnr      = rework-material
                      menge      = rework-entry-quantity
                      meins      = rework-entry-unit
                      grund      = rework-entry-reason
                      ltext      = rework-entry-text
                      arbpl      = rework-entry-work_center
                      created_at = rework-created_at
                      created_by = rework-created_by
                      done       = rework-done
                      done_at    = rework-done_at
                      done_by    = rework-done_by ).

  ENDMETHOD.

ENDCLASS.
