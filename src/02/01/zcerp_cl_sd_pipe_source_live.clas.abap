"! <p class="shorttext synchronized" lang="en">Order processing - quotations, orders and their deliveries</p>
"!
"! Reads through business-api: the quotations (category B) and orders
"! (category C) of the period by their document date
"! (zabaputil_if_bus_sd_order=>read_list), the names of their customers
"! (zabaputil_if_bus_ca_partner=>read_customers_list), the items of the
"! orders (read_items_list), the deliveries below each order item from the
"! document flow (zabaputil_if_bus_sd_dlv=>read_flow_list, category J),
"! their goods issue (read_goods_issue_status) and the invoices that follow
"! them (read_flow_list, category M) - without the cancelled ones
"! (zabaputil_if_bus_sd_bill=>read_list, VBRK-FKSTO).
"!
"! Posts through business-api: a delivery for the open items of an order
"! (create_from_order), the goods issue of its deliveries
"! (post_goods_issue) and their invoices
"! (zabaputil_if_bus_sd_bill=>create_from_delivery), each with its commit.
"! Not confirmed on a system.
CLASS zcerp_cl_sd_pipe_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_pipe_source.

    "! At most that many quotations and orders are read
    CONSTANTS c_max_rows TYPE i VALUE 2000.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! The rows of the document flow from the documents on, of one category
    METHODS flow_of
      IMPORTING
        documents     TYPE zabaputil_cl_util_util_context=>ty_t_range
        category      TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa.

    "! The invoices that are not cancelled among the flow rows of category M
    "! - the rows of a cancelled invoice are left out
    METHODS invoices_active
      IMPORTING
        flow          TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa.

    "! A range of one value
    CLASS-METHODS eq
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.
ENDCLASS.


CLASS zcerp_cl_sd_pipe_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_pipe_source~documents_read.

    DATA lt_audat  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbtyp  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_order  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_cust   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_dlv    TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error  TYPE abap_bool.

    CLEAR: documents, items, deliveries, messages.

    INSERT VALUE #( sign   = `I`
                    option = `BT`
                    low    = date_from
                    high   = COND #( WHEN date_to IS INITIAL THEN '99991231' ELSE date_to ) ) INTO TABLE lt_audat.
    lt_vbtyp = VALUE #( sign = `I` option = `EQ`
                        ( low = zcerp_if_sd_pipe_source=>cs_kind-quotation )
                        ( low = zcerp_if_sd_pipe_source=>cs_kind-order ) ).

    zabaputil_cl_bus_factory=>sd_order( )->read_list( EXPORTING it_audat    = lt_audat
                                                                it_selopt   = VALUE #( ( name = `VBTYP` t_range = lt_vbtyp ) )
                                                                iv_max_rows = c_max_rows
                                                      IMPORTING et_vbak     = DATA(lt_vbak)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_vbak INTO DATA(ls_vbak).
      INSERT VALUE #( document   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-vbeln )
                      kind       = condense( ls_vbak-vbtyp )
                      doc_type   = ls_vbak-auart
                      customer   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-kunnr )
                      created_on = ls_vbak-audat
                      net_value  = ls_vbak-netwr
                      currency   = ls_vbak-waerk
                      status     = ls_vbak-gbstk
                      reference  = COND #( WHEN ls_vbak-vgbel IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-vgbel ) ) )
             INTO TABLE documents.
      IF NOT line_exists( lt_cust[ low = ls_vbak-kunnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_vbak-kunnr ) INTO TABLE lt_cust.
      ENDIF.
      IF condense( ls_vbak-vbtyp ) = zcerp_if_sd_pipe_source=>cs_kind-order.
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_vbak-vbeln ) INTO TABLE lt_order.
      ENDIF.
    ENDLOOP.

    IF lt_cust IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_cust
                                                                    IMPORTING et_kna1  = DATA(lt_kna1) ).
      LOOP AT documents ASSIGNING FIELD-SYMBOL(<ls_document>).
        DATA(lv_kunnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = <ls_document>-customer
                                                                         iv_length = 10 ).
        <ls_document>-customer_name = VALUE #( lt_kna1[ kunnr = lv_kunnr ]-name1 OPTIONAL ).
        IF <ls_document>-customer_name IS INITIAL.
          <ls_document>-customer_name = <ls_document>-customer.
        ENDIF.
      ENDLOOP.
    ENDIF.
    SORT documents BY created_on DESCENDING document DESCENDING.

    IF lt_order IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_order( )->read_items_list( EXPORTING it_vbeln    = lt_order
                                                            IMPORTING et_vbap     = DATA(lt_vbap)
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the deliveries below the order items, their goods issue and invoice
    DATA(lt_j) = flow_of( documents = lt_order
                          category  = `J` ).
    LOOP AT lt_j INTO DATA(ls_j).
      IF NOT line_exists( lt_dlv[ low = ls_j-vbeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_j-vbeln ) INTO TABLE lt_dlv.
      ENDIF.
    ENDLOOP.
    IF lt_dlv IS NOT INITIAL.
      zabaputil_cl_bus_factory=>sd_dlv( )->read_goods_issue_status( EXPORTING it_vbeln  = lt_dlv
                                                                    IMPORTING et_status = DATA(lt_status) ).
      DATA(lt_m) = invoices_active( flow_of( documents = lt_dlv
                                             category  = `M` ) ).
    ENDIF.
    LOOP AT lt_j INTO ls_j.
      DATA(lv_order)    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_j-vbelv ).
      DATA(lv_delivery) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_j-vbeln ).
      IF line_exists( deliveries[ document = lv_order delivery = lv_delivery ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( document    = lv_order
                      delivery    = lv_delivery
                      created_on  = ls_j-erdat
                      goods_issue = xsdbool( VALUE #( lt_status[ vbeln = ls_j-vbeln ]-wbstk OPTIONAL ) = `C` )
                      invoice     = COND #( WHEN line_exists( lt_m[ vbelv = ls_j-vbeln ] )
                                            THEN zabaputil_cl_util_util_context=>conv_alpha_out( lt_m[ vbelv = ls_j-vbeln ]-vbeln ) ) )
             INTO TABLE deliveries.
    ENDLOOP.

    LOOP AT lt_vbap INTO DATA(ls_vbap).
      DATA(ls_item) = VALUE zcerp_if_sd_pipe_source=>ty_s_item(
          document    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbap-vbeln )
          item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbap-posnr )
          material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbap-matnr )
          description = ls_vbap-arktx
          quantity    = ls_vbap-kwmeng
          unit        = ls_vbap-vrkme
          net_value   = ls_vbap-netwr ).
      LOOP AT lt_j INTO ls_j WHERE vbelv = ls_vbap-vbeln AND posnv = ls_vbap-posnr.
        DATA(ls_delivery) = VALUE #( deliveries[ document = ls_item-document
                                                 delivery = zabaputil_cl_util_util_context=>conv_alpha_out( ls_j-vbeln ) ] OPTIONAL ).
        ls_item-delivered = ls_item-delivered + ls_j-rfmng.
        IF ls_delivery-goods_issue = abap_true.
          ls_item-issued = ls_item-issued + ls_j-rfmng.
        ENDIF.
        IF ls_delivery-invoice IS NOT INITIAL.
          ls_item-invoiced = ls_item-invoiced + ls_j-rfmng.
        ENDIF.
      ENDLOOP.
      INSERT ls_item INTO TABLE items.
    ENDLOOP.
    SORT items BY document item.

  ENDMETHOD.

  METHOD zcerp_if_sd_pipe_source~delivery_create.

    TYPES:
      BEGIN OF ty_s_ref,
        ref_doc    TYPE c LENGTH 10,
        ref_item   TYPE n LENGTH 6,
        dlv_qty    TYPE zcerp_if_sd_pipe_source=>ty_quantity,
        sales_unit TYPE c LENGTH 3,
      END OF ty_s_ref.
    DATA lt_ref   TYPE STANDARD TABLE OF ty_s_ref WITH EMPTY KEY.
    DATA lv_open  TYPE zcerp_if_sd_pipe_source=>ty_quantity.
    DATA lv_error TYPE abap_bool.

    CLEAR: delivery, messages, error.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = sales_order
                                                                     iv_length = 10 ).
    zabaputil_cl_bus_factory=>sd_order( )->read_items_list( EXPORTING it_vbeln    = eq( lv_vbeln )
                                                            IMPORTING et_vbap     = DATA(lt_vbap)
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      error    = abap_true.
      RETURN.
    ENDIF.
    DATA(lt_j) = flow_of( documents = eq( lv_vbeln )
                          category  = `J` ).
    LOOP AT lt_vbap INTO DATA(ls_vbap).
      lv_open = ls_vbap-kwmeng.
      LOOP AT lt_j INTO DATA(ls_j) WHERE posnv = ls_vbap-posnr.
        lv_open = lv_open - ls_j-rfmng.
      ENDLOOP.
      IF lv_open > 0.
        INSERT VALUE #( ref_doc    = ls_vbap-vbeln
                        ref_item   = ls_vbap-posnr
                        dlv_qty    = lv_open
                        sales_unit = ls_vbap-vrkme ) INTO TABLE lt_ref.
      ENDIF.
    ENDLOOP.
    IF lt_ref IS INITIAL.
      INSERT |Sales order { sales_order } has no open item.| INTO TABLE messages.
      error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_dlv( )->create_from_order(
      EXPORTING iv_due_date = zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                it_item     = lt_ref
                iv_commit   = abap_true
      IMPORTING ev_vbeln    = DATA(lv_delivery)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      error    = abap_true.
      RETURN.
    ENDIF.
    delivery = zabaputil_cl_util_util_context=>conv_alpha_out( lv_delivery ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pipe_source~goods_issue_post.

    DATA lt_dlv   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: posted, messages, error.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = sales_order
                                                                     iv_length = 10 ).
    LOOP AT flow_of( documents = eq( lv_vbeln )
                     category  = `J` ) INTO DATA(ls_j).
      IF NOT line_exists( lt_dlv[ low = ls_j-vbeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_j-vbeln ) INTO TABLE lt_dlv.
      ENDIF.
    ENDLOOP.
    IF lt_dlv IS INITIAL.
      INSERT |Sales order { sales_order } has no delivery yet.| INTO TABLE messages.
      error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_dlv( )->read_goods_issue_status( EXPORTING it_vbeln  = lt_dlv
                                                                  IMPORTING et_status = DATA(lt_status) ).
    LOOP AT lt_status INTO DATA(ls_status) WHERE wbstk <> `C`.
      DATA(lv_delivery) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_status-vbeln ).
      zabaputil_cl_bus_factory=>sd_dlv( )->post_goods_issue( EXPORTING iv_vbeln    = ls_status-vbeln
                                                                       iv_commit   = abap_true
                                                             IMPORTING ev_is_error = lv_error
                                                                       et_bapiret  = DATA(lt_bapiret) ).
      IF lv_error = abap_true.
        error = abap_true.
        LOOP AT zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO DATA(lv_text).
          INSERT |Delivery { lv_delivery }: { lv_text }| INTO TABLE messages.
        ENDLOOP.
      ELSE.
        INSERT lv_delivery INTO TABLE posted.
      ENDIF.
    ENDLOOP.
    IF posted IS INITIAL AND error = abap_false.
      INSERT |All deliveries of sales order { sales_order } have their goods issue.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_pipe_source~invoice_create.

    DATA lt_dlv   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: invoices, messages, error.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = sales_order
                                                                     iv_length = 10 ).
    LOOP AT flow_of( documents = eq( lv_vbeln )
                     category  = `J` ) INTO DATA(ls_j).
      IF NOT line_exists( lt_dlv[ low = ls_j-vbeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_j-vbeln ) INTO TABLE lt_dlv.
      ENDIF.
    ENDLOOP.
    IF lt_dlv IS INITIAL.
      INSERT |Sales order { sales_order } has no delivery yet.| INTO TABLE messages.
      error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_dlv( )->read_goods_issue_status( EXPORTING it_vbeln  = lt_dlv
                                                                  IMPORTING et_status = DATA(lt_status) ).
    DATA(lt_m) = invoices_active( flow_of( documents = lt_dlv
                                           category  = `M` ) ).
    LOOP AT lt_status INTO DATA(ls_status).
      DATA(lv_delivery) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_status-vbeln ).
      IF line_exists( lt_m[ vbelv = ls_status-vbeln ] ).
        CONTINUE.
      ENDIF.
      IF ls_status-wbstk <> `C`.
        INSERT |Delivery { lv_delivery }: post the goods issue first.| INTO TABLE messages.
        error = abap_true.
        CONTINUE.
      ENDIF.
      zabaputil_cl_bus_factory=>sd_bill( )->create_from_delivery( EXPORTING iv_vbeln_vl = ls_status-vbeln
                                                                            iv_commit   = abap_true
                                                                  IMPORTING ev_vbeln    = DATA(lv_invoice)
                                                                            ev_is_error = lv_error
                                                                            et_bapiret  = DATA(lt_bapiret) ).
      IF lv_error = abap_true.
        error = abap_true.
        LOOP AT zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO DATA(lv_text).
          INSERT |Delivery { lv_delivery }: { lv_text }| INTO TABLE messages.
        ENDLOOP.
      ELSE.
        INSERT zabaputil_cl_util_util_context=>conv_alpha_out( lv_invoice ) INTO TABLE invoices.
      ENDIF.
    ENDLOOP.
    IF invoices IS INITIAL AND error = abap_false.
      INSERT |All deliveries of sales order { sales_order } are billed.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD invoices_active.

    DATA lt_inv TYPE zabaputil_cl_util_util_context=>ty_t_range.

    LOOP AT flow INTO DATA(ls_flow).
      IF NOT line_exists( lt_inv[ low = ls_flow-vbeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_flow-vbeln ) INTO TABLE lt_inv.
      ENDIF.
    ENDLOOP.
    IF lt_inv IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_bill( )->read_list( EXPORTING it_vbeln = lt_inv
                                                               it_fksto = eq( `X` )
                                                     IMPORTING et_vbrk  = DATA(lt_cancelled) ).
    LOOP AT flow INTO ls_flow.
      IF NOT line_exists( lt_cancelled[ vbeln = ls_flow-vbeln ] ).
        INSERT ls_flow INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD flow_of.

    IF documents IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbelv   = documents
                                                                   it_vbtyp_n = eq( category )
                                                         IMPORTING et_vbfa    = result ).

  ENDMETHOD.

  METHOD eq.

    result = VALUE #( ( sign = `I` option = `EQ` low = val ) ).

  ENDMETHOD.

ENDCLASS.
