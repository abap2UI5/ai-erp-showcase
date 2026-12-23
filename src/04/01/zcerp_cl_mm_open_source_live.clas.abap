"! <p class="shorttext synchronized" lang="en">Open purchase orders - live source</p>
"!
"! Reads and posts through business-api: the standard purchase orders
"! (zabaputil_if_bus_mm_po=>read_list, document category F), their items,
"! schedule lines and goods receipts (read_items_list, read_schedule_list,
"! read_history_list), the names of the vendors
"! (zabaputil_if_bus_ca_partner=>read_vendors_list); the confirmation of a
"! delivery date with zabaputil_if_bus_mm_po=>change (acknowledgment number
"! of the item, delivery date of the schedule line).
"! Not confirmed on a system.
CLASS zcerp_cl_mm_open_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_open_source.

    "! At most that many orders, items, schedule lines and receipts are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

    "! The open items: not deleted, not delivered completely, less received
    "! than ordered - with the first schedule line that is still open
    CLASS-METHODS lines_of
      IMPORTING
        headers       TYPE zabaputil_if_bus_mm_po=>ty_t_ekko
        items         TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo
        schedules     TYPE zabaputil_if_bus_mm_po=>ty_t_eket
        receipts      TYPE zabaputil_if_bus_mm_po=>ty_t_ekbe
        vendors       TYPE zabaputil_if_bus_ca_partner=>ty_t_lfa1
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_open_source=>ty_t_line.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_item,
        po_item    TYPE n LENGTH 5,
        acknowl_no TYPE c LENGTH 20,
      END OF ty_s_item,
      BEGIN OF ty_s_itemx,
        po_item    TYPE n LENGTH 5,
        po_itemx   TYPE c LENGTH 1,
        acknowl_no TYPE c LENGTH 1,
      END OF ty_s_itemx,
      BEGIN OF ty_s_schedule,
        po_item       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        delivery_date TYPE c LENGTH 10,
      END OF ty_s_schedule,
      BEGIN OF ty_s_schedulex,
        po_item       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        po_itemx      TYPE c LENGTH 1,
        sched_linex   TYPE c LENGTH 1,
        delivery_date TYPE c LENGTH 1,
      END OF ty_s_schedulex.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.
    TYPES ty_t_itemx TYPE STANDARD TABLE OF ty_s_itemx WITH EMPTY KEY.
    TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.
    TYPES ty_t_schedulex TYPE STANDARD TABLE OF ty_s_schedulex WITH EMPTY KEY.
ENDCLASS.


CLASS zcerp_cl_mm_open_source_live IMPLEMENTATION.

  METHOD lines_of.

    LOOP AT items INTO DATA(ls_ekpo) WHERE loekz <> 'L' AND elikz IS INITIAL.
      DATA(ls_ekko) = VALUE #( headers[ ebeln = ls_ekpo-ebeln ] OPTIONAL ).
      IF ls_ekko IS INITIAL OR ls_ekko-bstyp <> 'F' OR ls_ekko-loekz IS NOT INITIAL.
        CONTINUE.
      ENDIF.

      DATA(ls_line) = VALUE zcerp_if_mm_open_source=>ty_s_line(
          order        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekpo-ebeln )
          item         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekpo-ebelp )
          order_date   = ls_ekko-bedat
          vendor       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr )
          vendor_name  = condense( VALUE #( vendors[ lifnr = ls_ekko-lifnr ]-name1 OPTIONAL ) )
          material     = condense( ls_ekpo-matnr )
          text         = condense( ls_ekpo-txz01 )
          unit         = condense( ls_ekpo-meins )
          ordered      = ls_ekpo-menge
          price        = COND #( WHEN ls_ekpo-peinh > 1 THEN ls_ekpo-netpr / ls_ekpo-peinh ELSE ls_ekpo-netpr )
          currency     = condense( ls_ekko-waers )
          confirmation = condense( ls_ekpo-labnr ) ).

      LOOP AT receipts INTO DATA(ls_receipt) WHERE ebeln = ls_ekpo-ebeln AND ebelp = ls_ekpo-ebelp AND vgabe = '1'.
        ls_line-received = ls_line-received + COND zcerp_if_mm_open_source=>ty_quantity(
                                                  WHEN ls_receipt-shkzg = 'H' THEN 0 - ls_receipt-menge
                                                  ELSE ls_receipt-menge ).
      ENDLOOP.
      IF ls_line-received >= ls_line-ordered.
        CONTINUE.
      ENDIF.

      " the first schedule line that is not received in full - else the first one
      DATA(lv_found) = abap_false.
      LOOP AT schedules INTO DATA(ls_eket) WHERE ebeln = ls_ekpo-ebeln AND ebelp = ls_ekpo-ebelp.
        IF lv_found = abap_false OR ( ls_eket-wemng < ls_eket-menge AND ls_eket-eindt < ls_line-delivery ).
          ls_line-sched_line = zabaputil_cl_util_util_context=>conv_alpha_out( ls_eket-etenr ).
          ls_line-delivery   = ls_eket-eindt.
          ls_line-previous   = ls_eket-altdt.
          lv_found = xsdbool( ls_eket-wemng < ls_eket-menge ).
        ENDIF.
      ENDLOOP.

      IF ls_ekko-frgrl IS NOT INITIAL OR ls_ekko-frgke = 'B'.
        ls_line-blocked    = abap_true.
        ls_line-block_text = `Release missing`.
      ELSEIF ls_ekpo-loekz = 'S'.
        ls_line-blocked    = abap_true.
        ls_line-block_text = `Item blocked`.
      ENDIF.
      INSERT ls_line INTO TABLE result.
    ENDLOOP.
    SORT result BY delivery order item.

  ENDMETHOD.

  METHOD zcerp_if_mm_open_source~lines_read.

    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: lines, messages.

    " the vendors with their leading zeros - a pattern as it is
    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    lo_po->read_list( EXPORTING it_lifnr    = zabaputil_cl_util_util_context=>range_alpha_in( vendor )
                                it_selopt   = VALUE #( ( name    = `BSTYP`
                                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = `F` ) ) ) )
                                iv_max_rows = c_max_rows
                      IMPORTING et_ekko     = DATA(lt_ekko)
                                ev_is_error = DATA(lv_error)
                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_ekko WHERE bstyp <> 'F'.
    IF lt_ekko IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO DATA(ls_ekko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-ebeln ) INTO TABLE lt_ebeln.
      IF NOT line_exists( lt_lifnr[ low = ls_ekko-lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.

    lo_po->read_items_list( EXPORTING it_ebeln    = lt_ebeln
                                      iv_max_rows = c_max_rows
                            IMPORTING et_ekpo     = DATA(lt_ekpo)
                                      ev_is_error = lv_error
                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false.
      lo_po->read_schedule_list( EXPORTING it_ebeln    = lt_ebeln
                                           iv_max_rows = c_max_rows
                                 IMPORTING et_eket     = DATA(lt_eket)
                                           ev_is_error = lv_error
                                           et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_false.
      lo_po->read_history_list( EXPORTING it_ebeln    = lt_ebeln
                                          it_vgabe    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                            ( sign = `I` option = `EQ` low = `1` ) )
                                          iv_max_rows = c_max_rows
                                IMPORTING et_ekbe     = DATA(lt_ekbe)
                                          ev_is_error = lv_error
                                          et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_false.
      zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                  IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                            ev_is_error = lv_error
                                                                            et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    lines = lines_of( headers   = lt_ekko
                      items     = lt_ekpo
                      schedules = lt_eket
                      receipts  = lt_ekbe
                      vendors   = lt_lfa1 ).

  ENDMETHOD.

  METHOD zcerp_if_mm_open_source~delivery_confirm.

    DATA lt_item      TYPE ty_t_item.
    DATA lt_itemx     TYPE ty_t_itemx.
    DATA lt_schedule  TYPE ty_t_schedule.
    DATA lt_schedulex TYPE ty_t_schedulex.

    CLEAR: messages, is_error.

    IF delivery IS INITIAL.
      INSERT VALUE #( type = `Error` text = `Please enter a delivery date.` ) INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    DATA(lv_item) = CONV ty_s_item-po_item( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = item
                                                                                            iv_length = 5 ) ).
    DATA(lv_line) = CONV ty_s_schedule-sched_line( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = sched_line
                                                                                                   iv_length = 4 ) ).
    IF confirmation IS NOT INITIAL.
      lt_item = VALUE #( ( po_item = lv_item acknowl_no = confirmation ) ).
      lt_itemx = VALUE #( ( po_item = lv_item po_itemx = abap_true acknowl_no = abap_true ) ).
    ENDIF.
    " the external format of the date - on a system it follows the settings of the user
    lt_schedule = VALUE #( ( po_item       = lv_item
                             sched_line    = lv_line
                             delivery_date = zabaputil_cl_util_util_context=>conv_date_to_string( val    = delivery
                                                                                                  format = `DD.MM.YYYY` ) ) ).
    lt_schedulex = VALUE #( ( po_item       = lv_item
                              sched_line    = lv_line
                              po_itemx      = abap_true
                              sched_linex   = abap_true
                              delivery_date = abap_true ) ).

    zabaputil_cl_bus_factory=>mm_po( )->change( EXPORTING iv_ebeln     = zabaputil_cl_util_util_context=>conv_alpha_in( order )
                                                          it_item      = lt_item
                                                          it_itemx     = lt_itemx
                                                          it_schedule  = lt_schedule
                                                          it_schedulex = lt_schedulex
                                                          iv_commit    = abap_true
                                                IMPORTING ev_is_error  = is_error
                                                          et_bapiret   = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

ENDCLASS.
