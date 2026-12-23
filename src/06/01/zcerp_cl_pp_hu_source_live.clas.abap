"! <p class="shorttext synchronized" lang="en">HU confirmation - business-api</p>
"!
"! Reads through business-api: the order with its item and operations
"! (zabaputil_if_bus_pp_order=>read, BAPI_PRODORD_GET_DETAIL), the handling
"! units received for it (read_hu_receipts, VEKP/VEPO) and a handling unit
"! of the warehouse (zabaputil_if_bus_ewm_hu=>read); creates an empty one
"! (zabaputil_if_bus_ewm_hu=>create). Reporting posts two steps, each with
"! its commit: the confirmation of the last operation with the yield and
"! the handling unit as external identification (zabaputil_if_bus_pp_confirm=>
"! create, BAPI_PRODORDCONF_CREATE_TT), then the goods receipt of the
"! handling unit for the order (zabaputil_if_bus_pp_order=>post_hu_receipt,
"! COWBHUWE) - with EWM it creates the inbound delivery the warehouse puts
"! away from. When the receipt fails after the confirmation, the
"! confirmation stays posted and the messages say so.
"!
"! Whether the confirmation alone triggers the goods receipt in EWM (a
"! production supply area with goods receipt on confirmation) is to be
"! checked on a system; the consumption overview of the production material
"! requests (zabaputil_if_bus_ewm_mfg=>read_pmr_overview) is not read. Without
"! a system (source=demo, and the unit tests) the same calls are answered by
"! the mock of business-api: the sample orders of plant 1000 and the sample
"! warehouse W100.
CLASS zcerp_cl_pp_hu_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_hu_source.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_hu_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_hu_source~order_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, receipts, messages.

    DATA(lv_order) = condense( order ).
    IF lv_order IS INITIAL.
      INSERT `Please scan an order.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_order
                                                                    iv_length = 12 ).
    zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr     = lv_aufnr
                                                 IMPORTING es_header    = DATA(ls_header)
                                                           et_position  = DATA(lt_position)
                                                           et_operation = DATA(lt_operation)
                                                           ev_is_error  = lv_error
                                                           et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DATA(ls_position) = VALUE #( lt_position[ 1 ] OPTIONAL ).
    DATA(ls_last) = VALUE #( lt_operation[ lines( lt_operation ) ] OPTIONAL ).

    header = VALUE #( order            = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-order_number )
                      material         = condense( ls_header-material )
                      plant            = ls_header-production_plant
                      storage_location = condense( ls_position-storage_location )
                      quantity         = ls_header-target_quantity
                      delivered        = ls_position-delivered_quantity
                      unit             = ls_header-unit
                      operation        = ls_last-operation_number
                      operation_text   = condense( ls_last-description )
                      status           = condense( ls_header-system_status )
                      released         = xsdbool( ls_header-system_status CS `REL` )
                      completed        = xsdbool( ls_header-system_status CS `TECO` OR ls_header-system_status CS `CLSD` ) ).

    INSERT VALUE #( sign = `I` option = `EQ` low = lv_aufnr ) INTO TABLE lt_aufnr.
    zabaputil_cl_bus_factory=>pp_order( )->read_hu_receipts( EXPORTING it_aufnr   = lt_aufnr
                                                             IMPORTING et_receipt = DATA(lt_receipt) ).
    SORT lt_receipt BY budat DESCENDING exidv DESCENDING.
    LOOP AT lt_receipt INTO DATA(ls_receipt).
      INSERT VALUE #( hu               = zabaputil_cl_util_util_context=>conv_alpha_out( ls_receipt-exidv )
                      quantity         = ls_receipt-vemng
                      unit             = condense( ls_receipt-vemeh )
                      storage_location = condense( ls_receipt-lgort )
                      posting_date     = ls_receipt-budat
                      user_name        = condense( ls_receipt-ernam ) ) INTO TABLE receipts.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_hu_source~hu_check.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR messages.

    IF condense( hu ) = ``.
      INSERT `Please scan or build a handling unit.` INTO TABLE messages.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum    = warehouse
                                               iv_huident  = condense( hu )
                                     IMPORTING ev_is_error = lv_error
                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_pp_hu_source~hu_create.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: hu, messages.

    zabaputil_cl_bus_factory=>ewm_hu( )->create( EXPORTING iv_lgnum    = warehouse
                                                           iv_pmat     = packaging
                                                           iv_lgpla    = bin
                                                           iv_commit   = abap_true
                                                 IMPORTING ev_huident  = DATA(lv_huident)
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF lv_error = abap_false.
      hu = zabaputil_cl_util_util_context=>conv_alpha_out( lv_huident ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_pp_hu_source~post.

    TYPES:
      BEGIN OF ty_s_ticket,
        orderid        TYPE c LENGTH 12,
        operation      TYPE c LENGTH 4,
        yield          TYPE p LENGTH 13 DECIMALS 3,
        conf_quan_unit TYPE c LENGTH 3,
        fin_conf       TYPE c LENGTH 1,
        ex_ident       TYPE c LENGTH 32,
      END OF ty_s_ticket.
    DATA lt_ticket  TYPE STANDARD TABLE OF ty_s_ticket WITH EMPTY KEY.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: messages, is_error.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = entry-order
                                                                    iv_length = 12 ).
    INSERT VALUE #( orderid        = lv_aufnr
                    operation      = entry-operation
                    yield          = entry-quantity
                    conf_quan_unit = entry-unit
                    fin_conf       = COND #( WHEN entry-final = abap_true THEN `X` )
                    ex_ident       = entry-hu ) INTO TABLE lt_ticket.
    zabaputil_cl_bus_factory=>pp_confirm( )->create( EXPORTING it_timeticket = lt_ticket
                                                               iv_commit     = abap_true
                                                     IMPORTING ev_is_error   = lv_error
                                                               et_bapiret    = lt_bapiret ).
    IF lv_error = abap_true.
      is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    INSERT |Confirmation of operation { entry-operation } posted.| INTO TABLE messages.

    zabaputil_cl_bus_factory=>pp_order( )->post_hu_receipt( EXPORTING iv_aufnr    = lv_aufnr
                                                                      iv_exidv    = entry-hu
                                                                      iv_quantity = entry-quantity
                                                                      iv_unit     = entry-unit
                                                                      iv_commit   = abap_true
                                                            IMPORTING ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      is_error = abap_true.
      INSERT `The goods receipt of the handling unit is NOT posted - the confirmation remains:` INTO TABLE messages.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT |Goods receipt of handling unit { entry-hu } posted.| INTO TABLE messages.

  ENDMETHOD.

ENDCLASS.
