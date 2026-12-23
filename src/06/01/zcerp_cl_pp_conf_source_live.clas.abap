"! <p class="shorttext synchronized" lang="en">Confirmation - the orders of the system</p>
"!
"! Reads and posts confirmations of production orders through business-api:
"! <ul>
"! <li>the order and its operations as the list of orders reads them
"! (zcerp_cl_pp_ord_source_live), with scrap and final confirmation from
"! the confirmations (zabaputil_if_bus_pp_confirm=>read_list)</li>
"! <li>the proposal: zabaputil_if_bus_pp_confirm=>read_proposal - yield,
"! the first three activities</li>
"! <li>posting: the proposal again for the quantities entered, for the
"! goods movements it determines (backflush, goods receipt), then
"! zabaputil_if_bus_pp_confirm=>create with commit</li>
"! <li>cancelling: zabaputil_if_bus_pp_confirm=>cancel with commit</li>
"! <li>the reasons for scrap of the plant, in the logon language:
"! zabaputil_if_bus_pp_confirm=>read_reasons_list</li>
"! </ul>
"! Whether the goods movements of the proposal are what the plant expects
"! is to be confirmed on a system. Without a system (source=demo, and the
"! unit tests) the same calls are answered by the mock of business-api: the
"! sample orders of plant 1000, the same as the list of orders reads.
CLASS zcerp_cl_pp_conf_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_conf_source.

    "! The final confirmation flag of a time ticket: X final, blank partial
    CLASS-METHODS final_flag
      IMPORTING
        final         TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

    " the time ticket handed to business-api - the fields this class fills,
    " named as in zabaputil_if_bus_pp_confirm=>ty_s_timeticket
    TYPES:
      BEGIN OF ty_s_timeticket,
        orderid         TYPE c LENGTH 12,
        operation       TYPE c LENGTH 4,
        fin_conf        TYPE c LENGTH 1,
        postg_date      TYPE d,
        dev_reason      TYPE c LENGTH 4,
        conf_text       TYPE c LENGTH 40,
        conf_quan_unit  TYPE c LENGTH 3,
        yield           TYPE p LENGTH 13 DECIMALS 3,
        scrap           TYPE p LENGTH 13 DECIMALS 3,
        conf_acti_unit1 TYPE c LENGTH 3,
        conf_activity1  TYPE p LENGTH 13 DECIMALS 3,
        conf_acti_unit2 TYPE c LENGTH 3,
        conf_activity2  TYPE p LENGTH 13 DECIMALS 3,
        conf_acti_unit3 TYPE c LENGTH 3,
        conf_activity3  TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_timeticket.
    TYPES ty_t_timeticket TYPE STANDARD TABLE OF ty_s_timeticket WITH EMPTY KEY.

    "! The time ticket of an entry
    METHODS ticket_of
      IMPORTING
        entry         TYPE zcerp_if_pp_conf_source=>ty_s_entry
      RETURNING
        VALUE(result) TYPE ty_t_timeticket.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_conf_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_conf_source~order_read.

    DATA lt_aufnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: header, operations, messages.

    DATA(lo_orders) = CAST zcerp_if_pp_ord_source( NEW zcerp_cl_pp_ord_source_live( ) ).
    lo_orders->order_read( EXPORTING order      = order
                           IMPORTING header     = DATA(ls_order)
                                     operations = DATA(lt_operation)
                                     messages   = messages ).
    IF messages IS NOT INITIAL.
      RETURN.
    ENDIF.

    header = CORRESPONDING #( ls_order ).

    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( order ) iv_length = 12 ) ) INTO TABLE lt_aufnr.
    zabaputil_cl_bus_factory=>pp_confirm( )->read_list( EXPORTING it_aufnr = lt_aufnr
                                                        IMPORTING et_afru  = DATA(lt_afru) ).

    LOOP AT lt_operation INTO DATA(ls_operation).
      DATA(ls_result) = CORRESPONDING zcerp_if_pp_conf_source=>ty_s_operation( ls_operation ).
      " neither a cancelled confirmation nor the cancellation itself counts
      LOOP AT lt_afru INTO DATA(ls_afru)
           WHERE vornr = ls_operation-operation AND stokz IS INITIAL AND stzhl IS INITIAL.
        ls_result-scrap = ls_result-scrap + ls_afru-xmnga.
        IF ls_afru-aueru = abap_true.
          ls_result-final = abap_true.
        ENDIF.
      ENDLOOP.
      INSERT ls_result INTO TABLE operations.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_conf_source~proposal_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: entry, messages.

    zabaputil_cl_bus_factory=>pp_confirm( )->read_proposal( EXPORTING it_timeticket = ticket_of( VALUE #( order     = order
                                                                      operation = operation
                                                                      yield     = yield ) )
                                                            IMPORTING et_timeticket = DATA(lt_ticket)
                                                                      ev_is_error   = lv_error
                                                                      et_bapiret    = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    READ TABLE lt_ticket INTO DATA(ls_ticket) INDEX 1.
    IF sy-subrc <> 0.
      INSERT |No proposal for order { order }, operation { operation }.| INTO TABLE messages.
      RETURN.
    ENDIF.

    entry = VALUE #( order     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ticket-orderid )
                     operation = ls_ticket-operation
                     yield     = ls_ticket-yield
                     scrap     = ls_ticket-scrap
                     unit      = ls_ticket-conf_quan_unit
                     setup     = ls_ticket-conf_activity1
                     machine   = ls_ticket-conf_activity2
                     labor     = ls_ticket-conf_activity3
                     time_unit = ls_ticket-conf_acti_unit1
                     final     = xsdbool( ls_ticket-fin_conf = abap_true ) ).

  ENDMETHOD.

  METHOD zcerp_if_pp_conf_source~confirm.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: confirmation, messages, is_error.

    DATA(lt_ticket) = ticket_of( entry ).

    " the goods movements the system determines for these quantities - they
    " go back into the posting as business-api returned them
    zabaputil_cl_bus_factory=>pp_confirm( )->read_proposal( EXPORTING it_timeticket    = lt_ticket
                                                            IMPORTING et_goodsmovement = DATA(lt_goodsmovement)
                                                                      et_link          = DATA(lt_link)
                                                                      ev_is_error      = lv_error
                                                                      et_bapiret       = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      is_error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_confirm( )->create( EXPORTING it_timeticket    = lt_ticket
                                                               it_goodsmovement = lt_goodsmovement
                                                               it_link          = lt_link
                                                               iv_commit        = abap_true
                                                     IMPORTING et_detail_return = DATA(lt_detail)
                                                               ev_is_error      = is_error
                                                               et_bapiret       = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_true.
      RETURN.
    ENDIF.

    READ TABLE lt_detail INTO DATA(ls_detail) INDEX 1.
    IF sy-subrc = 0.
      confirmation = |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_detail-conf_no ) }/{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_detail-conf_cnt ) }|.
    ENDIF.
    IF messages IS INITIAL.
      INSERT |Confirmation { confirmation } for order { entry-order }, operation { entry-operation } posted.|
             INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_pp_conf_source~confirmations_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: confirmations, messages.

    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( order ) iv_length = 12 ) ) INTO TABLE lt_aufnr.
    zabaputil_cl_bus_factory=>pp_confirm( )->read_list( EXPORTING it_aufnr    = lt_aufnr
                                                        IMPORTING et_afru     = DATA(lt_afru)
                                                                  ev_is_error = lv_error
                                                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the confirmations themselves - a cancellation is a row of its own
    " (stzhl), the confirmation it cancels carries stokz
    LOOP AT lt_afru INTO DATA(ls_afru) WHERE stzhl IS INITIAL.
      INSERT VALUE #( confirmation = zabaputil_cl_util_util_context=>conv_alpha_out( ls_afru-rueck )
                      counter      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_afru-rmzhl )
                      operation    = ls_afru-vornr
                      yield        = ls_afru-lmnga
                      scrap        = ls_afru-xmnga
                      unit         = ls_afru-meinh
                      posting_date = ls_afru-budat
                      created_by   = ls_afru-ernam
                      final        = xsdbool( ls_afru-aueru = abap_true )
                      cancelled    = xsdbool( ls_afru-stokz IS NOT INITIAL ) ) INTO TABLE confirmations.
    ENDLOOP.

    SORT confirmations BY posting_date DESCENDING confirmation DESCENDING counter DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_pp_conf_source~cancel.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>pp_confirm( )->cancel( EXPORTING iv_rueck    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( confirmation ) iv_length = 10 )
                                                               iv_rmzhl    = counter
                                                               iv_budat    = zabaputil_cl_util_util_context=>time_get_user_now( )-date
                                                               iv_commit   = abap_true
                                                     IMPORTING ev_is_error = is_error
                                                               et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT |Confirmation { confirmation }/{ counter } reversed.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD ticket_of.

    DATA ls_ticket LIKE LINE OF result.

    ls_ticket-orderid    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( entry-order ) iv_length = 12 ).
    ls_ticket-operation  = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( entry-operation ) iv_length = 4 ).
    ls_ticket-yield      = entry-yield.
    ls_ticket-scrap      = entry-scrap.
    ls_ticket-dev_reason = entry-scrap_reason.
    ls_ticket-fin_conf   = final_flag( entry-final ).
    ls_ticket-postg_date = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
    ls_ticket-conf_text  = entry-text.
    IF entry-unit IS NOT INITIAL.
      ls_ticket-conf_quan_unit = entry-unit.
    ENDIF.
    " the activities only when given: else the system proposes them
    IF entry-setup > 0 OR entry-machine > 0 OR entry-labor > 0.
      ls_ticket-conf_activity1  = entry-setup.
      ls_ticket-conf_activity2  = entry-machine.
      ls_ticket-conf_activity3  = entry-labor.
      ls_ticket-conf_acti_unit1 = entry-time_unit.
      ls_ticket-conf_acti_unit2 = entry-time_unit.
      ls_ticket-conf_acti_unit3 = entry-time_unit.
    ENDIF.
    INSERT ls_ticket INTO TABLE result.

  ENDMETHOD.

  METHOD zcerp_if_pp_conf_source~reasons_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_spras   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: reasons, messages.

    IF plant IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = to_upper( condense( plant ) ) ) INTO TABLE lt_werks.
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = sy-langu ) INTO TABLE lt_spras.
    zabaputil_cl_bus_factory=>pp_confirm( )->read_reasons_list( EXPORTING it_werks    = lt_werks
                                                                          it_spras    = lt_spras
                                                                IMPORTING et_trugt    = DATA(lt_trugt)
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_trugt INTO DATA(ls_trugt).
      INSERT VALUE #( reason = condense( ls_trugt-grund )
                      text   = condense( ls_trugt-grdtx ) ) INTO TABLE reasons.
    ENDLOOP.
    SORT reasons BY reason.

  ENDMETHOD.

  METHOD final_flag.

    result = COND #( WHEN final = abap_true THEN `X` ELSE `` ).

  ENDMETHOD.

ENDCLASS.
