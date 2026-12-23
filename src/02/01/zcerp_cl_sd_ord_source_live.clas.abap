"! <p class="shorttext synchronized" lang="en">Sales order overview - the orders of the system</p>
"!
"! Reads sales orders through business-api: the headers by range
"! (zabaputil_if_bus_sd_order=>read_list, category C - no quotations), the names of their customers
"! (zabaputil_if_bus_ca_partner=>read_customers_list), the items and the
"! partners of one order with their names (read_items_list,
"! read_partners_with_names) and the document flow below it
"! (zabaputil_if_bus_sd_dlv=>read_flow_list): first what follows the
"! order, then what follows its deliveries.
"!
"! The overall status is read from the order header (field gbstk), where
"! ERP keeps it. A system that keeps it elsewhere gives none, and
"! "only open orders" then leaves no order out.
CLASS zcerp_cl_sd_ord_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_ord_source.

    "! The list stops at that many orders
    CONSTANTS c_max_rows TYPE i VALUE 500.

  PROTECTED SECTION.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_ord_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_ord_source~orders_read.

    DATA lt_vbeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_kunnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_auart TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_audat TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_cust  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: orders, messages.

    " order and customer numbers with leading zeros to ten places, as stored
    lt_vbeln = CORRESPONDING #( zabaputil_cl_util_util_context=>range_alpha_in( filter-sales_order ) ).
    lt_kunnr = CORRESPONDING #( zabaputil_cl_util_util_context=>range_alpha_in( filter-customer ) ).
    lt_auart = CORRESPONDING #( filter-order_type ).
    IF filter-date_from IS NOT INITIAL OR filter-date_to IS NOT INITIAL.
      INSERT VALUE #( sign   = `I`
                      option = `BT`
                      low    = filter-date_from
                      high   = COND #( WHEN filter-date_to IS INITIAL THEN '99991231' ELSE filter-date_to ) )
             INTO TABLE lt_audat.
    ENDIF.

    IF lt_vbeln IS INITIAL AND lt_kunnr IS INITIAL AND lt_audat IS INITIAL.
      INSERT `Enter a sales order, a customer or a date.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_order( )->read_list( EXPORTING it_vbeln    = lt_vbeln
                                                                it_kunnr    = lt_kunnr
                                                                it_auart    = lt_auart
                                                                it_audat    = lt_audat
                                                                " orders only - not the quotations, contracts ... of VBAK
                                                                it_selopt   = VALUE #( ( name    = `VBTYP`
                                                                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = `C` ) ) ) )
                                                                iv_max_rows = c_max_rows
                                                      IMPORTING et_vbak     = DATA(lt_vbak)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_vbak INTO DATA(ls_vbak).
      DATA(ls_order) = VALUE zcerp_if_sd_ord_source=>ty_s_order(
          sales_order = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-vbeln )
          order_type  = ls_vbak-auart
          sales_org   = ls_vbak-vkorg
          customer    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-kunnr )
          order_date  = ls_vbak-audat
          net_value   = ls_vbak-netwr
          currency    = ls_vbak-waerk
          " the header of ERP has the status, the one of ERP leaves it initial
          status      = ls_vbak-gbstk ).
      IF filter-open_only = abap_true AND ls_order-status = zcerp_if_sd_ord_source=>cs_status-done.
        CONTINUE.
      ENDIF.
      INSERT ls_order INTO TABLE orders.
      IF NOT line_exists( lt_cust[ low = ls_vbak-kunnr ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_vbak-kunnr ) INTO TABLE lt_cust.
      ENDIF.
    ENDLOOP.

    IF lt_cust IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_cust
                                                                    IMPORTING et_kna1  = DATA(lt_kna1) ).
      LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
        DATA(lv_kunnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = <ls_order>-customer iv_length = 10 ).
        LOOP AT lt_kna1 INTO DATA(ls_kna1) WHERE kunnr = lv_kunnr.
          <ls_order>-customer_name = ls_kna1-name1.
          EXIT.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    SORT orders BY order_date DESCENDING sales_order DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_sd_ord_source~order_read.

    DATA lt_vbeln  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbelv  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error  TYPE abap_bool.

    CLEAR: items, partners, flow, messages.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = sales_order iv_length = 10 ).
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = lv_vbeln ) INTO TABLE lt_vbeln.

    zabaputil_cl_bus_factory=>sd_order( )->read_items_list( EXPORTING it_vbeln    = lt_vbeln
                                                            IMPORTING et_vbap     = DATA(lt_vbap)
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " an order has items: none, no order
    IF lt_vbap IS INITIAL.
      INSERT |Sales order { sales_order } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.
    LOOP AT lt_vbap INTO DATA(ls_vbap).
      INSERT VALUE #( item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbap-posnr )
                      material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbap-matnr )
                      description = ls_vbap-arktx
                      quantity    = ls_vbap-kwmeng
                      unit        = ls_vbap-vrkme
                      plant       = ls_vbap-werks
                      net_value   = ls_vbap-netwr
                      currency    = ls_vbap-waerk ) INTO TABLE items.
    ENDLOOP.
    SORT items BY item.

    " the partners of the header, with the names of customers and vendors
    zabaputil_cl_bus_factory=>sd_order( )->read_partners_with_names( EXPORTING it_vbeln   = lt_vbeln
                                                                               iv_header  = abap_true
                                                                     IMPORTING et_partner = DATA(lt_vbpa) ).
    LOOP AT lt_vbpa INTO DATA(ls_vbpa).
      DATA(ls_partner) = VALUE zcerp_if_sd_ord_source=>ty_s_partner( function = ls_vbpa-parvw
                                                                     name     = ls_vbpa-name1 ).
      ls_partner-partner = zabaputil_cl_util_util_context=>conv_alpha_out( COND string( WHEN ls_vbpa-kunnr IS NOT INITIAL THEN ls_vbpa-kunnr
                                                                                        WHEN ls_vbpa-lifnr IS NOT INITIAL THEN ls_vbpa-lifnr
                                                                                        ELSE ls_vbpa-pernr ) ).
      INSERT ls_partner INTO TABLE partners.
    ENDLOOP.

    " the flow: what follows the order, then what follows its deliveries -
    " the table has a row per item, the flow one per document
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = lv_vbeln ) INTO TABLE lt_vbelv.
    DO 2 TIMES.
      zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbelv    = lt_vbelv
                                                           IMPORTING et_vbfa     = DATA(lt_vbfa)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      CLEAR lt_vbelv.
      LOOP AT lt_vbfa INTO DATA(ls_vbfa).
        DATA(ls_link) = VALUE zcerp_if_sd_ord_source=>ty_s_link( predecessor = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbfa-vbelv )
                                                                 document    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbfa-vbeln )
                                                                 category    = ls_vbfa-vbtyp_n
                                                                 created_on  = ls_vbfa-erdat ).
        IF line_exists( flow[ predecessor = ls_link-predecessor
                              document    = ls_link-document
                              category    = ls_link-category ] ).
          CONTINUE.
        ENDIF.
        INSERT ls_link INTO TABLE flow.
        IF ls_vbfa-vbtyp_n = `J` AND NOT line_exists( lt_vbelv[ low = ls_vbfa-vbeln ] ).
          INSERT VALUE #( sign   = `I`
                          option = `EQ`
                          low    = ls_vbfa-vbeln ) INTO TABLE lt_vbelv.
        ENDIF.
      ENDLOOP.
      IF lt_vbelv IS INITIAL.
        EXIT.
      ENDIF.
    ENDDO.

  ENDMETHOD.

ENDCLASS.
