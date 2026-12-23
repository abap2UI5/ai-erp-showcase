"! <p class="shorttext synchronized" lang="en">Maintenance notifications - of the system</p>
"!
"! Reads and posts maintenance notifications through business-api:
"! <ul>
"! <li>the list: notification headers by date (zabaputil_if_bus_pm_notif=>
"! read_list, QMEL), then each notification (read: object, breakdown,
"! downtime, status, the damage and object part of its first item), the
"! text of its equipment (zabaputil_if_bus_pm_equi=>read) and whether its
"! order is released (zabaputil_if_bus_pm_order=>read_list, AUFK)</li>
"! <li>posting: a maintenance order for a notification and its release
"! (zabaputil_if_bus_pm_order=>maintain), the completion of a notification
"! (zabaputil_if_bus_pm_notif=>close) - each one call with commit</li>
"! </ul>
"! QMEL holds neither the plant nor the object of a notification: the list
"! reads every notification of the period once more and keeps those of the
"! plants (the select-option, in ABAP) - on a system with many notifications a read of QMIH in
"! business-api would be cheaper. Without a system
"! (source=demo, and the unit tests) the same calls are answered by the mock
"! of business-api: plant 1000 with 24 notifications.
CLASS zcerp_cl_pm_ntf_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_ntf_source.

    "! The list reads at most that many notifications - more: a shorter period
    CONSTANTS c_max_notifs TYPE i VALUE 300.
    "! The order type of a new maintenance order
    CONSTANTS c_order_type TYPE string VALUE `PM01`.
    "! The work center of a new order when the notification names none
    CONSTANTS c_work_center TYPE string VALUE `MECH`.

  PROTECTED SECTION.

    " What BAPI_ALM_ORDER_MAINTAIN takes, named like the ERP fields
    TYPES:
      BEGIN OF ty_s_method,
        refnumber  TYPE n LENGTH 6,
        objecttype TYPE c LENGTH 15,
        method     TYPE c LENGTH 32,
        objectkey  TYPE c LENGTH 90,
      END OF ty_s_method,
      BEGIN OF ty_s_header,
        orderid     TYPE c LENGTH 12,
        order_type  TYPE c LENGTH 4,
        planplant   TYPE c LENGTH 4,
        plant       TYPE c LENGTH 4,
        mn_wk_ctr   TYPE c LENGTH 8,
        notif_no    TYPE c LENGTH 12,
        short_text  TYPE c LENGTH 40,
        start_date  TYPE d,
        finish_date TYPE d,
      END OF ty_s_header,
      BEGIN OF ty_s_operation,
        activity             TYPE c LENGTH 4,
        control_key          TYPE c LENGTH 4,
        work_cntr            TYPE c LENGTH 8,
        plant                TYPE c LENGTH 4,
        description          TYPE c LENGTH 40,
        duration_normal      TYPE p LENGTH 5 DECIMALS 1,
        duration_normal_unit TYPE c LENGTH 3,
      END OF ty_s_operation.
    TYPES ty_t_method TYPE STANDARD TABLE OF ty_s_method WITH EMPTY KEY.
    TYPES ty_t_header TYPE STANDARD TABLE OF ty_s_header WITH EMPTY KEY.
    TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

    "! What maintain( ) said, as texts, and success: the text of the success
    METHODS maintain_messages
      IMPORTING
        bapiret       TYPE zabaputil_cl_util_util_context=>ty_t_bapiret
        is_error      TYPE abap_bool
        success       TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_ntf_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_ntf_source~notifs_read.

    TYPES:
      BEGIN OF ty_s_text,
        equipment TYPE string,
        text      TYPE string,
      END OF ty_s_text.
    DATA lt_qmdat   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_text    TYPE STANDARD TABLE OF ty_s_text WITH EMPTY KEY.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA ls_notif   TYPE zcerp_if_pm_ntf_source=>ty_s_notif.

    CLEAR: notifs, messages.

    IF filter-from IS INITIAL.
      INSERT `Please enter the day from which the notifications are read.` INTO TABLE messages.
      RETURN.
    ENDIF.
    IF filter-to IS INITIAL.
      INSERT VALUE #( sign = `I` option = `GE` low = filter-from ) INTO TABLE lt_qmdat.
    ELSE.
      INSERT VALUE #( sign = `I` option = `BT` low = filter-from high = filter-to ) INTO TABLE lt_qmdat.
    ENDIF.

    DATA(lo_notif) = zabaputil_cl_bus_factory=>pm_notif( ).
    lo_notif->read_list( EXPORTING it_qmdat    = lt_qmdat
                                   iv_max_rows = c_max_notifs
                         IMPORTING et_qmel     = DATA(lt_qmel)
                                   ev_is_error = lv_error
                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_qmel INTO DATA(ls_qmel).
      lo_notif->read( EXPORTING iv_qmnum    = ls_qmel-qmnum
                      IMPORTING es_header   = DATA(ls_header)
                                et_item     = DATA(lt_item)
                                ev_is_error = lv_error ).
      IF lv_error = abap_true.
        CONTINUE.
      ENDIF.
      IF zabaputil_cl_util_util_context=>range_check( val   = ls_header-maintplant
                                                      range = filter-plant ) = abap_false.
        CONTINUE.
      ENDIF.

      CLEAR ls_notif.
      ls_notif-notif       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-notif_no ).
      ls_notif-notif_type  = ls_header-notif_type.
      ls_notif-text        = ls_header-short_text.
      ls_notif-priority    = ls_header-priority.
      ls_notif-date        = ls_header-notif_date.
      ls_notif-reported_by = ls_header-reportedby.
      ls_notif-equipment   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-equipment ).
      ls_notif-funct_loc   = ls_header-funct_loc.
      ls_notif-breakdown   = ls_header-breakdown.
      ls_notif-downtime    = ls_header-downtime.
      ls_notif-order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-orderid ).
      ls_notif-completed   = xsdbool( ls_header-sys_status CS `NOCO` ).
      ls_notif-completed_on = ls_header-compdate.
      LOOP AT lt_item INTO DATA(ls_item) WHERE delete_flag IS INITIAL.
        ls_notif-damage_code = ls_item-d_code.
        ls_notif-damage      = ls_item-txt_probcd.
        ls_notif-part_code   = ls_item-dl_code.
        ls_notif-part        = ls_item-txt_objptcd.
        EXIT.
      ENDLOOP.

      IF ls_notif-equipment IS NOT INITIAL.
        READ TABLE lt_text INTO DATA(ls_text) WITH KEY equipment = ls_notif-equipment.
        IF sy-subrc <> 0.
          zabaputil_cl_bus_factory=>pm_equi( )->read( EXPORTING iv_equnr   = ls_header-equipment
                                                      IMPORTING es_general = DATA(ls_general) ).
          ls_text = VALUE #( equipment = ls_notif-equipment
                             text      = ls_general-descript ).
          INSERT ls_text INTO TABLE lt_text.
        ENDIF.
        ls_notif-equipment_text = ls_text-text.
      ENDIF.

      IF ls_header-orderid IS NOT INITIAL.
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_header-orderid ) INTO TABLE lt_aufnr.
      ENDIF.
      INSERT ls_notif INTO TABLE notifs.
    ENDLOOP.

    " which of the orders are released - one read for all of them
    IF lt_aufnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>pm_order( )->read_list( EXPORTING it_aufnr = lt_aufnr
                                                        IMPORTING et_aufk  = DATA(lt_aufk) ).
      LOOP AT notifs ASSIGNING FIELD-SYMBOL(<ls_notif>) WHERE order IS NOT INITIAL.
        LOOP AT lt_aufk INTO DATA(ls_aufk).
          IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr ) = <ls_notif>-order.
            <ls_notif>-order_released = xsdbool( ls_aufk-phas1 = abap_true OR ls_aufk-phas2 = abap_true ).
          ENDIF.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    SORT notifs BY date DESCENDING notif DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_pm_ntf_source~order_create.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: order, messages, is_error.

    DATA(lv_qmnum) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                    iv_length = 12 ).
    zabaputil_cl_bus_factory=>pm_notif( )->read( EXPORTING iv_qmnum    = lv_qmnum
                                                 IMPORTING es_header   = DATA(ls_notif)
                                                           ev_is_error = is_error
                                                           et_bapiret  = lt_bapiret ).
    IF is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DATA(lv_plant) = COND string( WHEN ls_notif-planplant IS NOT INITIAL THEN ls_notif-planplant ELSE ls_notif-maintplant ).
    " a new order has a temporary number until it is saved
    DATA(lt_method) = VALUE ty_t_method( ( refnumber = 1 objecttype = `HEADER`    method = `CREATE` objectkey = `%00000000001` )
                                         ( refnumber = 1 objecttype = `OPERATION` method = `CREATE` objectkey = `%000000000010010` )
                                         ( method = `SAVE` ) ).
    DATA(lt_header) = VALUE ty_t_header( ( orderid     = `%00000000001`
                                           order_type  = c_order_type
                                           planplant   = lv_plant
                                           plant       = ls_notif-maintplant
                                           mn_wk_ctr   = c_work_center
                                           notif_no    = lv_qmnum
                                           short_text  = ls_notif-short_text
                                           start_date  = start
                                           finish_date = start ) ).
    DATA(lt_operation) = VALUE ty_t_operation( ( activity             = `0010`
                                                 control_key          = `PM01`
                                                 work_cntr            = c_work_center
                                                 plant                = ls_notif-maintplant
                                                 description          = ls_notif-short_text
                                                 duration_normal      = 2
                                                 duration_normal_unit = `H` ) ).

    zabaputil_cl_bus_factory=>pm_order( )->maintain( EXPORTING it_methods   = lt_method
                                                               it_header    = lt_header
                                                               it_operation = lt_operation
                                                               iv_commit    = abap_true
                                                     IMPORTING et_numbers   = DATA(lt_number)
                                                               ev_is_error  = is_error
                                                               et_bapiret   = lt_bapiret ).
    IF is_error = abap_false AND lt_number IS NOT INITIAL.
      order = zabaputil_cl_util_util_context=>conv_alpha_out( lt_number[ 1 ]-aufnr_new ).
    ENDIF.
    messages = maintain_messages( bapiret  = lt_bapiret
                                  is_error = is_error
                                  success  = |Order { order } for notification { zabaputil_cl_util_util_context=>conv_alpha_out( lv_qmnum ) } created.| ).

  ENDMETHOD.

  METHOD zcerp_if_pm_ntf_source~order_release.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = order
                                                                    iv_length = 12 ).
    zabaputil_cl_bus_factory=>pm_order( )->maintain( EXPORTING it_methods  = VALUE ty_t_method( ( refnumber  = 1
                                                                                                  objecttype = `HEADER`
                                                                                                  method     = `RELEASE`
                                                                                                  objectkey  = lv_aufnr )
                                                                                                ( method = `SAVE` ) )
                                                               iv_commit   = abap_true
                                                     IMPORTING ev_is_error = is_error
                                                               et_bapiret  = lt_bapiret ).
    messages = maintain_messages( bapiret  = lt_bapiret
                                  is_error = is_error
                                  success  = |Order { zabaputil_cl_util_util_context=>conv_alpha_out( lv_aufnr ) } released.| ).

  ENDMETHOD.

  METHOD zcerp_if_pm_ntf_source~notif_close.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    DATA(lv_qmnum) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                    iv_length = 12 ).
    zabaputil_cl_bus_factory=>pm_notif( )->close( EXPORTING iv_qmnum    = lv_qmnum
                                                            iv_date     = date
                                                            iv_time     = time
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_is_error = is_error
                                                            et_bapiret  = lt_bapiret ).
    messages = maintain_messages( bapiret  = lt_bapiret
                                  is_error = is_error
                                  success  = |Notification { zabaputil_cl_util_util_context=>conv_alpha_out( lv_qmnum ) } completed.| ).

  ENDMETHOD.

  METHOD maintain_messages.

    IF is_error = abap_true.
      result = zabaputil_cl_util_util_context=>msg_get_texts( bapiret ).
      IF result IS INITIAL.
        INSERT `The posting failed.` INTO TABLE result.
      ENDIF.
    ELSE.
      INSERT success INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
