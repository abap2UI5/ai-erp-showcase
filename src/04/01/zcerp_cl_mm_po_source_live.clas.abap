"! <p class="shorttext synchronized" lang="en">Purchase orders - live source</p>
"!
"! Reads and posts through business-api:
"! <ul>
"! <li>the orders of a period, their items and history
"! (zabaputil_if_bus_mm_po=>read_list, read_items_list, read_history_list)
"! and the names of their vendors (zabaputil_if_bus_ca_partner=>read_vendors_list)</li>
"! <li>one order: header and items (read), the first schedule line of each
"! item (read_schedule_list), the header text (read_texts)</li>
"! <li>the deletion flag of an item (set_deletion_flag) and the header text
"! F01 (change_texts)</li>
"! </ul>
"! Not confirmed on a system.
CLASS zcerp_cl_mm_po_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_po_source.

    "! At most that many orders, items and history rows are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.
    "! The text id of the header text
    CONSTANTS c_text_id TYPE string VALUE `F01`.

    "! The orders with their value, what was received and invoiced
    CLASS-METHODS orders_of
      IMPORTING
        headers       TYPE zabaputil_if_bus_mm_po=>ty_t_ekko
        items         TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo
        history       TYPE zabaputil_if_bus_mm_po=>ty_t_ekbe
        vendors       TYPE zabaputil_if_bus_ca_partner=>ty_t_lfa1
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_po_source=>ty_t_order.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_text,
        text_id   TYPE c LENGTH 4,
        text_form TYPE c LENGTH 2,
        text_line TYPE c LENGTH 132,
      END OF ty_s_text.
    TYPES ty_t_text TYPE STANDARD TABLE OF ty_s_text WITH EMPTY KEY.

    "! The vendors of numbers with leading zeros
    METHODS vendors_read
      IMPORTING
        lifnr         TYPE zabaputil_cl_util_util_context=>ty_t_range
      EXPORTING
        vendors       TYPE zabaputil_if_bus_ca_partner=>ty_t_lfa1
        messages      TYPE string_table.
ENDCLASS.


CLASS zcerp_cl_mm_po_source_live IMPLEMENTATION.

  METHOD orders_of.

    LOOP AT headers INTO DATA(ls_ekko).
      DATA(ls_order) = VALUE zcerp_if_mm_po_source=>ty_s_order(
          order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-ebeln )
          vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr )
          vendor_name = condense( VALUE #( vendors[ lifnr = ls_ekko-lifnr ]-name1 OPTIONAL ) )
          date        = ls_ekko-bedat
          purch_group = condense( ls_ekko-ekgrp )
          currency    = condense( ls_ekko-waers ) ).
      LOOP AT items INTO DATA(ls_ekpo) WHERE ebeln = ls_ekko-ebeln AND loekz IS INITIAL.
        ls_order-items = ls_order-items + 1.
        ls_order-value = ls_order-value + ls_ekpo-netwr.
      ENDLOOP.
      LOOP AT history INTO DATA(ls_ekbe) WHERE ebeln = ls_ekko-ebeln.
        DATA(lv_sign) = COND i( WHEN ls_ekbe-shkzg = 'H' THEN -1 ELSE 1 ).
        CASE ls_ekbe-vgabe.
          WHEN '1'.
            ls_order-received_value = ls_order-received_value + lv_sign * ls_ekbe-wrbtr.
          WHEN '2'.
            ls_order-invoiced_value = ls_order-invoiced_value + lv_sign * ls_ekbe-wrbtr.
        ENDCASE.
      ENDLOOP.
      INSERT ls_order INTO TABLE result.
    ENDLOOP.
    SORT result BY date DESCENDING order DESCENDING.

  ENDMETHOD.

  METHOD vendors_read.

    CLEAR: vendors, messages.
    IF lifnr IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lifnr
                                                                IMPORTING et_lfa1     = vendors
                                                                          ev_is_error = DATA(lv_error)
                                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_mm_po_source~orders_read.

    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bedat TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: orders, messages.

    IF date_from IS NOT INITIAL OR date_to IS NOT INITIAL.
      lt_bedat = VALUE #( ( sign = `I` option = `BT` low = CONV string( date_from )
                            high = COND #( WHEN date_to IS INITIAL THEN `99991231` ELSE CONV string( date_to ) ) ) ).
    ENDIF.
    zabaputil_cl_bus_factory=>mm_po( )->read_list( EXPORTING it_lifnr    = zabaputil_cl_util_util_context=>range_alpha_in( vendor )
                                                             it_bedat    = lt_bedat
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
    IF lt_ekko IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO DATA(ls_ekko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-ebeln ) INTO TABLE lt_ebeln.
    ENDLOOP.
    zabaputil_cl_bus_factory=>mm_po( )->read_items_list( EXPORTING it_ebeln    = lt_ebeln
                                                                   iv_max_rows = c_max_rows
                                                         IMPORTING et_ekpo     = DATA(lt_ekpo)
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " only the orders with an item of the materials
    IF material IS NOT INITIAL.
      DATA(lt_matnr) = material.
      LOOP AT lt_matnr ASSIGNING FIELD-SYMBOL(<ls_matnr>).
        <ls_matnr>-low  = to_upper( condense( <ls_matnr>-low ) ).
        <ls_matnr>-high = to_upper( condense( <ls_matnr>-high ) ).
      ENDLOOP.
      LOOP AT lt_ekko INTO ls_ekko.
        DATA(lv_tabix) = sy-tabix.
        DATA(lv_found) = abap_false.
        LOOP AT lt_ekpo INTO DATA(ls_ekpo) WHERE ebeln = ls_ekko-ebeln.
          IF zabaputil_cl_util_util_context=>range_check( val   = ls_ekpo-matnr
                                                          range = lt_matnr ) = abap_true.
            lv_found = abap_true.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_found = abap_false.
          DELETE lt_ekko INDEX lv_tabix.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_po( )->read_history_list( EXPORTING it_ebeln    = lt_ebeln
                                                                     iv_max_rows = c_max_rows
                                                           IMPORTING et_ekbe     = DATA(lt_ekbe)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO ls_ekko.
      IF NOT line_exists( lt_lifnr[ low = ls_ekko-lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    vendors_read( EXPORTING lifnr    = lt_lifnr
                  IMPORTING vendors  = DATA(lt_lfa1)
                            messages = messages ).
    IF messages IS NOT INITIAL.
      RETURN.
    ENDIF.

    orders = orders_of( headers = lt_ekko
                        items   = lt_ekpo
                        history = lt_ekbe
                        vendors = lt_lfa1 ).

  ENDMETHOD.

  METHOD zcerp_if_mm_po_source~order_read.

    CLEAR: header, items, text, messages.

    DATA(lv_ebeln) = zabaputil_cl_util_util_context=>conv_alpha_in( order ).
    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    lo_po->read( EXPORTING iv_ebeln    = lv_ebeln
                 IMPORTING es_header   = DATA(ls_header)
                           et_item     = DATA(lt_item)
                           ev_is_error = DATA(lv_error)
                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DATA(lt_ebeln) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_ebeln ) ).
    lo_po->read_schedule_list( EXPORTING it_ebeln    = lt_ebeln
                               IMPORTING et_eket     = DATA(lt_eket)
                                         ev_is_error = lv_error
                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_po->read_history_list( EXPORTING it_ebeln    = lt_ebeln
                              IMPORTING et_ekbe     = DATA(lt_ekbe)
                                        ev_is_error = lv_error
                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_po->read_texts( EXPORTING iv_ebeln       = lv_ebeln
                       IMPORTING et_header_text = DATA(lt_text)
                                 ev_is_error    = lv_error
                                 et_bapiret     = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    vendors_read( EXPORTING lifnr    = VALUE #( ( sign = `I` option = `EQ` low = ls_header-vendor ) )
                  IMPORTING vendors  = DATA(lt_lfa1)
                            messages = messages ).
    IF messages IS NOT INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_lfa1) = VALUE #( lt_lfa1[ 1 ] OPTIONAL ).

    header = VALUE #( order         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-po_number )
                      date          = ls_header-doc_date
                      doc_type      = condense( ls_header-doc_type )
                      purch_org     = condense( ls_header-purch_org )
                      purch_group   = condense( ls_header-pur_group )
                      currency      = condense( ls_header-currency )
                      payment_terms = condense( ls_header-pmnttrms )
                      incoterms     = condense( |{ ls_header-incoterms1 } { ls_header-incoterms2 }| )
                      created_by    = condense( ls_header-created_by )
                      vendor        = VALUE #( vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-vendor )
                                               name        = condense( ls_lfa1-name1 )
                                               street      = condense( ls_lfa1-stras )
                                               postal_code = condense( ls_lfa1-pstlz )
                                               city        = condense( ls_lfa1-ort01 )
                                               country     = condense( ls_lfa1-land1 ) ) ).

    LOOP AT lt_item INTO DATA(ls_item).
      DATA(ls_out) = VALUE zcerp_if_mm_po_source=>ty_s_item(
          item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-po_item )
          material = condense( ls_item-material )
          text     = condense( ls_item-short_text )
          quantity = ls_item-quantity
          unit     = condense( ls_item-po_unit )
          price    = COND #( WHEN ls_item-price_unit > 1 THEN ls_item-net_price / ls_item-price_unit ELSE ls_item-net_price )
          plant    = condense( ls_item-plant )
          deleted  = xsdbool( ls_item-delete_ind IS NOT INITIAL )
          requisition = COND #( WHEN ls_item-preq_no IS NOT INITIAL
                                THEN |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-preq_no ) }/| &&
                                     |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-preq_item ) }| ) ).
      ls_out-value = ls_out-quantity * ls_out-price.
      LOOP AT lt_eket INTO DATA(ls_eket) WHERE ebelp = ls_item-po_item.
        ls_out-delivery = ls_eket-eindt.
        EXIT.
      ENDLOOP.
      LOOP AT lt_ekbe INTO DATA(ls_ekbe) WHERE ebelp = ls_item-po_item.
        DATA(lv_quantity) = COND zcerp_if_mm_po_source=>ty_quantity( WHEN ls_ekbe-shkzg = 'H' THEN 0 - ls_ekbe-menge
                                                                     ELSE ls_ekbe-menge ).
        CASE ls_ekbe-vgabe.
          WHEN '1'.
            ls_out-received = ls_out-received + lv_quantity.
          WHEN '2'.
            ls_out-invoiced = ls_out-invoiced + lv_quantity.
        ENDCASE.
      ENDLOOP.
      INSERT ls_out INTO TABLE items.
    ENDLOOP.

    LOOP AT lt_text INTO DATA(ls_text) WHERE text_id = c_text_id.
      text = COND #( WHEN text IS INITIAL THEN condense( ls_text-text_line )
                     ELSE |{ text }\n{ condense( ls_text-text_line ) }| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_po_source~deletion_flag_set.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>mm_po( )->set_deletion_flag(
        EXPORTING iv_ebeln    = zabaputil_cl_util_util_context=>conv_alpha_in( order )
                  iv_ebelp    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = item
                                                                               iv_length = 5 )
                  iv_flag     = flag
                  iv_commit   = abap_true
        IMPORTING ev_is_error = is_error
                  et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_po_source~text_change.

    DATA lt_text TYPE ty_t_text.

    CLEAR: messages, is_error.

    SPLIT replace( val  = text
                   sub  = |\r|
                   with = ``
                   occ  = 0 ) AT |\n| INTO TABLE DATA(lt_line).
    LOOP AT lt_line INTO DATA(lv_line).
      INSERT VALUE #( text_id   = c_text_id
                      text_form = `*`
                      text_line = lv_line ) INTO TABLE lt_text.
    ENDLOOP.
    " one empty line takes the text away
    IF lt_text IS INITIAL.
      INSERT VALUE #( text_id   = c_text_id
                      text_form = `*` ) INTO TABLE lt_text.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_po( )->change_texts( EXPORTING iv_ebeln       = zabaputil_cl_util_util_context=>conv_alpha_in( order )
                                                                it_header_text = lt_text
                                                                iv_commit      = abap_true
                                                      IMPORTING ev_is_error    = is_error
                                                                et_bapiret     = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

ENDCLASS.
