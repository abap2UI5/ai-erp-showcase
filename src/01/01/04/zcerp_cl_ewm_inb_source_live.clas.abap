"! <p class="shorttext synchronized" lang="en">Inbound - the warehouse of the system</p>
"!
"! Reads the inbound deliveries of an EWM warehouse through business-api:
"! <ul>
"! <li>the deliveries with ship-from party, door, staging bay, planned
"! delivery, arrival and the status of goods receipt and putaway
"! (zabaputil_if_bus_ewm_dlv=>read_in_monitor_headers)</li>
"! <li>their items with the quantities notified, received and put away
"! (zabaputil_if_bus_ewm_dlv=>read_in_monitor_items)</li>
"! <li>the open putaway tasks of one delivery: the handling units that
"! refer to it (zabaputil_if_bus_ewm_hu=>read_refs_list on /SCWM/HUREF),
"! their open tasks (zabaputil_if_bus_ewm_wt=>read_open_list by SGUID_HU)
"! and the numbers of the products
"! (zabaputil_if_bus_ewm_stock=>read_products)</li>
"! </ul>
"! Nothing is posted. Not confirmed on a system.
CLASS zcerp_cl_ewm_inb_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_inb_source.

    "! Minutes from now to a time stamp - negative: in the past; 0 for none
    CLASS-METHODS minutes_from_now
      IMPORTING
        stamp         TYPE numeric
        now           TYPE timestampl
      RETURNING
        VALUE(result) TYPE i.

    "! A time stamp as the monitor shows it: DD.MM. HH:MM in the time zone
    "! of the user - empty for none
    CLASS-METHODS stamp_text
      IMPORTING
        stamp         TYPE numeric
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_inb_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_inb_source~deliveries_read.

    DATA lt_header  TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whrhead_in.
    DATA lt_item    TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whritem_in.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: deliveries, items, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).

    DATA(lo_dlv) = zabaputil_cl_bus_factory=>ewm_dlv( ).
    lo_dlv->read_in_monitor_headers( EXPORTING iv_lgnum    = warehouse
                                     IMPORTING et_data     = lt_header
                                               ev_is_error = lv_error
                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_dlv->read_in_monitor_items( EXPORTING iv_lgnum    = warehouse
                                   IMPORTING et_data     = lt_item
                                             ev_is_error = lv_error
                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_header INTO DATA(ls_header).
      INSERT VALUE #( delivery        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-docno )
                      supplier        = condense( ls_header-partyname )
                      supplier_no     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-partyno )
                      door            = condense( ls_header-door )
                      stage_bin       = condense( ls_header-lgpla )
                      planned_minutes = minutes_from_now( stamp = ls_header-tst_planned
                                                          now   = lv_now )
                      planned_text    = stamp_text( ls_header-tst_planned )
                      arrived         = xsdbool( ls_header-tst_arrival IS NOT INITIAL )
                      arrived_text    = stamp_text( ls_header-tst_arrival )
                      status_gr       = condense( ls_header-stat_gr )
                      status_putaway  = condense( ls_header-stat_putaway ) ) INTO TABLE deliveries.
    ENDLOOP.

    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( delivery       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-docno )
                      item           = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-itemno )
                      product        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-productno )
                      batch          = condense( ls_item-batchno )
                      quantity       = ls_item-qty
                      received       = ls_item-qty_gr
                      put_away       = ls_item-qty_putaway
                      unit           = condense( ls_item-uom )
                      status_gr      = condense( ls_item-stat_gr )
                      status_putaway = condense( ls_item-stat_putaway ) ) INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_inb_source~tasks_read.

    DATA lt_header  TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whrhead_in.
    DATA lt_ref     TYPE zabaputil_if_bus_ewm_hu=>ty_t_huref.
    DATA lt_wt      TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_o.
    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.
    DATA lt_range   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: tasks, messages.

    IF warehouse IS INITIAL OR delivery IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).

    " the document id of the delivery
    lt_range = VALUE #( ( sign   = `I`
                          option = `EQ`
                          low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = delivery
                                                                                  iv_length = 35 ) ) ).
    zabaputil_cl_bus_factory=>ewm_dlv( )->read_in_monitor_headers( EXPORTING iv_lgnum    = warehouse
                                                                             it_docno    = lt_range
                                                                   IMPORTING et_data     = lt_header
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_header IS INITIAL.
      RETURN.
    ENDIF.

    " the handling units of the delivery
    lt_range = VALUE #( ( sign   = `I`
                          option = `EQ`
                          low    = |{ lt_header[ 1 ]-docid }| ) ).
    zabaputil_cl_bus_factory=>ewm_hu( )->read_refs_list( EXPORTING it_docid    = lt_range
                                                         IMPORTING et_data     = lt_ref
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_ref IS INITIAL.
      RETURN.
    ENDIF.

    " their open tasks
    lt_range = VALUE #( FOR ls_ref IN lt_ref ( sign   = `I`
                                               option = `EQ`
                                               low    = |{ ls_ref-guid_hu }| ) ).
    SORT lt_range BY low.
    DELETE ADJACENT DUPLICATES FROM lt_range COMPARING low.
    zabaputil_cl_bus_factory=>ewm_wt( )->read_open_list( EXPORTING iv_lgnum    = warehouse
                                                                   it_selopt   = VALUE #( ( name    = `SGUID_HU`
                                                                                            t_range = lt_range ) )
                                                         IMPORTING et_data     = lt_wt
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " number of the products, in one call - a product not found stays
    " without it
    DATA(lt_matid) = lt_wt.
    DELETE lt_matid WHERE matid IS INITIAL.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_wt INTO DATA(ls_wt).
      DATA(ls_task) = VALUE zcerp_if_ewm_inb_source=>ty_s_task(
          task            = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-tanum )
          warehouse_order = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-who )
          process_type    = condense( ls_wt-procty )
          batch           = condense( ls_wt-charg )
          quantity        = ls_wt-vsola
          unit            = condense( ls_wt-altme )
          hu              = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-vlenr )
          source_bin      = condense( ls_wt-vlpla )
          dest_bin        = condense( ls_wt-nlpla )
          age             = zcerp_cl_ewm_queue_source_live=>age_of( stamp = ls_wt-created_at
                                                                    now   = lv_now ) ).
      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_wt-matid.
      IF sy-subrc = 0.
        ls_task-product = ls_product-matnr.
      ENDIF.
      INSERT ls_task INTO TABLE tasks.
    ENDLOOP.

    SORT tasks BY task.

  ENDMETHOD.

  METHOD minutes_from_now.

    DATA lv_stamp TYPE timestampl.

    IF stamp IS INITIAL.
      RETURN.
    ENDIF.
    lv_stamp = stamp.

    result = zabaputil_cl_util_util_context=>time_diff_seconds( time_from = now
                                                                time_to   = lv_stamp ) / 60.

  ENDMETHOD.

  METHOD stamp_text.

    DATA lv_stamp TYPE timestampl.

    IF stamp IS INITIAL.
      RETURN.
    ENDIF.
    lv_stamp = stamp.

    DATA(lv_date) = zabaputil_cl_util_util_context=>time_get_date_by_stampl( lv_stamp ).
    DATA(lv_time) = zabaputil_cl_util_util_context=>time_get_time_by_stampl( lv_stamp ).
    result = |{ lv_date+6(2) }.{ lv_date+4(2) }. { lv_time(2) }:{ lv_time+2(2) }|.

  ENDMETHOD.

ENDCLASS.
