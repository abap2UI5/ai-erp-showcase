"! <p class="shorttext synchronized" lang="en">Production orders - the orders of the system</p>
"!
"! Reads and posts production orders through business-api:
"! <ul>
"! <li>the list: order master data (zabaputil_if_bus_pp_order=>read_list, AUFK,
"! order category 10, open ones by the phase flags), the order items for
"! material, quantities and finish date (read_items_list, AFPO), the
"! system status of each order (zabaputil_if_bus_ca_status=>read), the
"! material availability (read_availability) and the material texts
"! (zabaputil_if_bus_mm_mat=>read_texts)</li>
"! <li>production scheduler and start date from the order headers
"! (read_headers_list, AFKO), the work center of the first operation from
"! the operations (read_operations_list, AFVC) and the work centers
"! (read_work_centers_list, CRHD) - a range of either selects the orders
"! the same way, before the list is read</li>
"! <li>one order: read( ) for the operations, the components
"! (read_components_list, RESB) and the yield confirmed so far
"! (zabaputil_if_bus_pp_confirm=>read_list, AFRU)</li>
"! <li>posting: release, check_availability, complete_technically - each
"! one call with commit</li>
"! </ul>
"! Header and operations of one order come typed
"! (zabaputil_if_bus_pp_order=>ty_s_header, ty_t_operation); that the system
"! fills the fields read here is to be confirmed on a system. Without a
"! system (source=demo, and the unit tests) the same calls are answered by
"! the mock of business-api: the six sample orders of plant 1000.
CLASS zcerp_cl_pp_ord_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_ord_source.

    "! The list reads at most that many orders - more: narrow the filter
    CONSTANTS c_max_orders TYPE i VALUE 500.

  PROTECTED SECTION.

    "! The system status text of an order (STATUS_TEXT_EDIT)
    CLASS-METHODS status_text
      IMPORTING
        objnr         TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! What the availability check said about the orders, from their system
    "! status (zabaputil_if_bus_pp_order=>read_availability): MSPT missing
    "! parts, MACM material committed, else not known
    METHODS availability_set
      CHANGING
        orders TYPE zcerp_if_pp_ord_source=>ty_t_order.

    "! The short texts of materials, by material number as stored
    METHODS texts_set
      CHANGING
        orders TYPE zcerp_if_pp_ord_source=>ty_t_order.

    "! The orders of the scheduler and work center ranges of the filter, as
    "! a range of order numbers - with is_restricted = abap_false where
    "! neither is given
    METHODS orders_selected
      IMPORTING
        filter        TYPE zcerp_if_pp_ord_source=>ty_s_filter
      EXPORTING
        aufnr         TYPE zabaputil_cl_util_util_context=>ty_t_range
        is_restricted TYPE abap_bool
        messages      TYPE string_table.

    "! Scheduler, start date and the work center of the first operation of
    "! the orders - from the order headers and the operations
    METHODS details_set
      CHANGING
        orders   TYPE zcerp_if_pp_ord_source=>ty_t_order
        messages TYPE string_table.

    "! A posting on one order: the call, the commit, the messages
    METHODS post
      IMPORTING
        order    TYPE string
        action   TYPE string
      EXPORTING
        messages TYPE string_table
        is_error TYPE abap_bool.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_ord_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_ord_source~orders_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_autyp   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_found   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: orders, messages.

    IF filter-plant IS INITIAL AND filter-order IS INITIAL
        AND filter-scheduler IS INITIAL AND filter-work_center IS INITIAL.
      INSERT `Please enter a plant, an order, a production scheduler or a work center.` INTO TABLE messages.
      RETURN.
    ENDIF.

    " production orders only; an order number with leading zeros to 12
    " places, as stored
    INSERT VALUE #( sign = `I` option = `EQ` low = `10` ) INTO TABLE lt_autyp.
    lt_aufnr = CORRESPONDING #( zabaputil_cl_util_util_context=>range_alpha_in( val    = filter-order
                                                                                length = 12 ) ).
    lt_werks = CORRESPONDING #( filter-plant ).

    " scheduler and work center are not in AUFK: the orders they select
    orders_selected( EXPORTING filter        = filter
                     IMPORTING aufnr         = DATA(lt_selected)
                               is_restricted = DATA(lv_restricted)
                               messages      = messages ).
    IF messages IS NOT INITIAL.
      RETURN.
    ENDIF.
    IF lv_restricted = abap_true.
      IF lt_selected IS INITIAL.
        RETURN.
      ENDIF.
      " both ranges apply: the order range is checked in AUFK as a field
      " of its own (it_selopt), the selected orders are it_aufnr
      IF lt_aufnr IS NOT INITIAL.
        INSERT VALUE #( name    = `AUFNR`
                        t_range = CORRESPONDING #( lt_aufnr ) ) INTO TABLE lt_selopt.
      ENDIF.
      lt_aufnr = lt_selected.
    ENDIF.

    " the phase flags of AUFK: PHAS1 released, PHAS2 technically completed,
    " PHAS3 closed - so the list leaves the finished orders in the system
    CASE filter-status.
      WHEN zcerp_if_pp_ord_source=>c_status-open.
        INSERT VALUE #( name = `PHAS2` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
        INSERT VALUE #( name = `PHAS3` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
      WHEN zcerp_if_pp_ord_source=>c_status-created.
        INSERT VALUE #( name = `PHAS1` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
        INSERT VALUE #( name = `PHAS2` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
        INSERT VALUE #( name = `PHAS3` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
      WHEN zcerp_if_pp_ord_source=>c_status-released.
        INSERT VALUE #( name = `PHAS1` t_range = VALUE #( ( sign = `I` option = `EQ` low = `X` ) ) ) INTO TABLE lt_selopt.
        INSERT VALUE #( name = `PHAS2` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
        INSERT VALUE #( name = `PHAS3` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
    ENDCASE.

    zabaputil_cl_bus_factory=>pp_order( )->read_list( EXPORTING it_aufnr    = lt_aufnr
                                                                it_autyp    = lt_autyp
                                                                it_werks    = lt_werks
                                                                it_selopt   = lt_selopt
                                                                iv_max_rows = c_max_orders + 1
                                                      IMPORTING et_aufk     = DATA(lt_aufk)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_aufk ) > c_max_orders.
      INSERT |More than { c_max_orders } orders - please narrow the status or the plant.| INTO TABLE messages.
      RETURN.
    ENDIF.
    IF lt_aufk IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_aufk INTO DATA(ls_aufk).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_aufk-aufnr ) INTO TABLE lt_found.
    ENDLOOP.

    " material, quantities and finish date are in the order item
    zabaputil_cl_bus_factory=>pp_order( )->read_items_list( EXPORTING it_aufnr    = lt_found
                                                            IMPORTING et_afpo     = DATA(lt_afpo)
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_afpo BY aufnr posnr.

    LOOP AT lt_aufk INTO ls_aufk.
      DATA(ls_order) = VALUE zcerp_if_pp_ord_source=>ty_s_order(
          order      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
          order_type = ls_aufk-auart
          plant      = ls_aufk-werks
          released   = xsdbool( ls_aufk-phas1 = abap_true )
          completed  = xsdbool( ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true ) ).

      READ TABLE lt_afpo INTO DATA(ls_afpo) WITH KEY aufnr = ls_aufk-aufnr BINARY SEARCH.
      IF sy-subrc = 0.
        ls_order-material    = ls_afpo-matnr.
        ls_order-quantity    = ls_afpo-psmng.
        ls_order-delivered   = ls_afpo-wemng.
        ls_order-unit        = ls_afpo-meins.
        ls_order-finish_date = ls_afpo-dgltp.
      ENDIF.
      IF filter-finish_to IS NOT INITIAL
          AND ls_order-finish_date IS NOT INITIAL AND ls_order-finish_date > filter-finish_to.
        CONTINUE.
      ENDIF.

      ls_order-status = status_text( ls_aufk-objnr ).
      INSERT ls_order INTO TABLE orders.
    ENDLOOP.

    details_set( CHANGING orders   = orders
                          messages = messages ).
    IF messages IS NOT INITIAL.
      CLEAR orders.
      RETURN.
    ENDIF.

    texts_set( CHANGING orders = orders ).
    availability_set( CHANGING orders = orders ).

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
      <ls_order>-material = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_order>-material ).
    ENDLOOP.
    SORT orders BY finish_date order.

  ENDMETHOD.

  METHOD orders_selected.

    DATA lt_fevor   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_arbpl   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_arbid   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_aufpl   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: aufnr, is_restricted, messages.

    IF filter-scheduler IS INITIAL AND filter-work_center IS INITIAL.
      RETURN.
    ENDIF.
    is_restricted = abap_true.

    lt_fevor = CORRESPONDING #( filter-scheduler ).
    lt_arbpl = CORRESPONDING #( filter-work_center ).
    lt_werks = CORRESPONDING #( filter-plant ).

    " the work centers, their operations and the routing numbers of these
    IF lt_arbpl IS NOT INITIAL.
      zabaputil_cl_bus_factory=>pp_order( )->read_work_centers_list( EXPORTING it_arbpl    = lt_arbpl
                                                                               it_werks    = lt_werks
                                                                     IMPORTING et_crhd     = DATA(lt_crhd)
                                                                               ev_is_error = lv_error
                                                                               et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      LOOP AT lt_crhd INTO DATA(ls_crhd).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_crhd-objid ) INTO TABLE lt_arbid.
      ENDLOOP.
      IF lt_arbid IS INITIAL.
        RETURN.
      ENDIF.

      zabaputil_cl_bus_factory=>pp_order( )->read_operations_list( EXPORTING it_arbid    = lt_arbid
                                                                   IMPORTING et_afvc     = DATA(lt_afvc)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      LOOP AT lt_afvc INTO DATA(ls_afvc).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_afvc-aufpl ) INTO TABLE lt_aufpl.
      ENDLOOP.
      SORT lt_aufpl.
      DELETE ADJACENT DUPLICATES FROM lt_aufpl.
      IF lt_aufpl IS INITIAL.
        RETURN.
      ENDIF.
    ENDIF.

    " the order headers of these routings and of the scheduler
    zabaputil_cl_bus_factory=>pp_order( )->read_headers_list( EXPORTING it_fevor    = lt_fevor
                                                                        it_aufpl    = lt_aufpl
                                                                        iv_max_rows = c_max_orders + 1
                                                              IMPORTING et_afko     = DATA(lt_afko)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_afko ) > c_max_orders.
      INSERT |More than { c_max_orders } orders for the work center or production scheduler - please narrow the selection.| INTO TABLE messages.
      RETURN.
    ENDIF.
    LOOP AT lt_afko INTO DATA(ls_afko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_afko-aufnr ) INTO TABLE aufnr.
    ENDLOOP.

  ENDMETHOD.

  METHOD details_set.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_aufpl   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_arbid   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    IF orders IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT orders INTO DATA(ls_order).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( ls_order-order )
                                                                              iv_length = 12 ) ) INTO TABLE lt_aufnr.
    ENDLOOP.

    zabaputil_cl_bus_factory=>pp_order( )->read_headers_list( EXPORTING it_aufnr    = lt_aufnr
                                                              IMPORTING et_afko     = DATA(lt_afko)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_afko BY aufnr.
    LOOP AT lt_afko INTO DATA(ls_afko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_afko-aufpl ) INTO TABLE lt_aufpl.
    ENDLOOP.

    " the operations of the orders in their order, and their work centers
    IF lt_aufpl IS NOT INITIAL.
      zabaputil_cl_bus_factory=>pp_order( )->read_operations_list( EXPORTING it_aufpl    = lt_aufpl
                                                                   IMPORTING et_afvc     = DATA(lt_afvc)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      SORT lt_afvc BY aufpl vornr.
      LOOP AT lt_afvc INTO DATA(ls_afvc) WHERE arbid IS NOT INITIAL.
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_afvc-arbid ) INTO TABLE lt_arbid.
      ENDLOOP.
      SORT lt_arbid.
      DELETE ADJACENT DUPLICATES FROM lt_arbid.
    ENDIF.
    IF lt_arbid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>pp_order( )->read_work_centers_list( EXPORTING it_objid    = lt_arbid
                                                                     IMPORTING et_crhd     = DATA(lt_crhd)
                                                                               ev_is_error = lv_error
                                                                               et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      SORT lt_crhd BY objid.
    ENDIF.

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
      DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( <ls_order>-order )
                                                                      iv_length = 12 ).
      READ TABLE lt_afko INTO ls_afko WITH KEY aufnr = lv_aufnr BINARY SEARCH.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      <ls_order>-scheduler  = ls_afko-fevor.
      <ls_order>-start_date = ls_afko-gstrp.
      " the work center of the first operation
      READ TABLE lt_afvc INTO ls_afvc WITH KEY aufpl = ls_afko-aufpl BINARY SEARCH.
      IF sy-subrc = 0.
        READ TABLE lt_crhd INTO DATA(ls_crhd) WITH KEY objid = ls_afvc-arbid BINARY SEARCH.
        IF sy-subrc = 0.
          <ls_order>-work_center = ls_crhd-arbpl.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD texts_set.

    DATA lt_matnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    LOOP AT orders INTO DATA(ls_order) WHERE material IS NOT INITIAL.
      IF NOT line_exists( lt_matnr[ low = ls_order-material ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_order-material ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).
    LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
      LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = <ls_order>-material.
        <ls_order>-description = ls_makt-maktx.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_ord_source~order_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_order   TYPE zcerp_if_pp_ord_source=>ty_t_order.

    CLEAR: header, operations, components, messages.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( order )
                                                                    iv_length = 12 ).
    INSERT VALUE #( sign = `I` option = `EQ` low = lv_aufnr ) INTO TABLE lt_aufnr.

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
      INSERT |Production order { order } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr     = lv_aufnr
                                                 IMPORTING es_header    = DATA(ls_header)
                                                           et_operation = DATA(lt_operation)
                                                           ev_is_error  = lv_error
                                                           et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    header = VALUE #( order        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                      order_type   = ls_aufk-auart
                      plant        = ls_aufk-werks
                      released     = xsdbool( ls_aufk-phas1 = abap_true )
                      completed    = xsdbool( ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true )
                      scheduler    = ls_header-production_scheduler
                      start_date   = ls_header-start_date
                      status       = status_text( ls_aufk-objnr ) ).
    DATA(lt_header) = VALUE zcerp_if_pp_ord_source=>ty_t_order( ( header ) ).
    availability_set( CHANGING orders = lt_header ).
    header-availability = lt_header[ 1 ]-availability.

    zabaputil_cl_bus_factory=>pp_order( )->read_items_list( EXPORTING it_aufnr = lt_aufnr
                                                            IMPORTING et_afpo  = DATA(lt_afpo) ).
    READ TABLE lt_afpo INTO DATA(ls_afpo) INDEX 1.
    IF sy-subrc = 0.
      header-material    = ls_afpo-matnr.
      header-quantity    = ls_afpo-psmng.
      header-delivered   = ls_afpo-wemng.
      header-unit        = ls_afpo-meins.
      header-finish_date = ls_afpo-dgltp.
    ENDIF.

    " the yield confirmed so far, per operation: neither a cancelled
    " confirmation nor the cancellation itself counts
    zabaputil_cl_bus_factory=>pp_confirm( )->read_list( EXPORTING it_aufnr = lt_aufnr
                                                        IMPORTING et_afru  = DATA(lt_afru) ).

    LOOP AT lt_operation ASSIGNING FIELD-SYMBOL(<ls_operation>).
      DATA(ls_operation) = VALUE zcerp_if_pp_ord_source=>ty_s_operation(
          operation   = <ls_operation>-operation_number
          description = condense( <ls_operation>-description )
          work_center = <ls_operation>-work_center
          quantity    = <ls_operation>-quantity
          unit        = <ls_operation>-operation_measure_unit ).
      IF ls_operation-unit IS INITIAL.
        ls_operation-unit = header-unit.
      ENDIF.
      LOOP AT lt_afru INTO DATA(ls_afru)
           WHERE vornr = ls_operation-operation AND stokz IS INITIAL AND stzhl IS INITIAL.
        ls_operation-yield = ls_operation-yield + ls_afru-lmnga.
      ENDLOOP.
      IF header-work_center IS INITIAL.
        header-work_center = ls_operation-work_center.
      ENDIF.
      INSERT ls_operation INTO TABLE operations.
    ENDLOOP.

    zabaputil_cl_bus_factory=>pp_order( )->read_components_list( EXPORTING it_aufnr = lt_aufnr
                                                                 IMPORTING et_resb  = DATA(lt_resb) ).
    LOOP AT lt_resb INTO DATA(ls_resb) WHERE xloek IS INITIAL.
      INSERT VALUE #( item      = ls_resb-posnr
                      material  = ls_resb-matnr
                      operation = ls_resb-vornr
                      quantity  = ls_resb-bdmng
                      withdrawn = ls_resb-enmng
                      unit      = ls_resb-meins
                      location  = ls_resb-lgort
                      batch     = ls_resb-charg ) INTO TABLE components.
      IF NOT line_exists( lt_matnr[ low = ls_resb-matnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_resb-matnr ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.

    " the material texts of the header and of the components at once
    lt_order = VALUE #( ( header ) ).
    LOOP AT components INTO DATA(ls_component).
      INSERT VALUE #( material = ls_component-material ) INTO TABLE lt_order.
    ENDLOOP.
    texts_set( CHANGING orders = lt_order ).
    header-description = lt_order[ 1 ]-description.
    LOOP AT components ASSIGNING FIELD-SYMBOL(<ls_component>).
      <ls_component>-description = lt_order[ sy-tabix + 1 ]-description.
      <ls_component>-material    = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_component>-material ).
    ENDLOOP.
    header-material = zabaputil_cl_util_util_context=>conv_alpha_out( header-material ).

  ENDMETHOD.

  METHOD zcerp_if_pp_ord_source~release.

    post( EXPORTING order    = order
                    action   = `RELEASE`
          IMPORTING messages = messages
                    is_error = is_error ).

  ENDMETHOD.

  METHOD zcerp_if_pp_ord_source~availability_check.

    post( EXPORTING order    = order
                    action   = `CHECK`
          IMPORTING messages = messages
                    is_error = is_error ).

  ENDMETHOD.

  METHOD zcerp_if_pp_ord_source~complete.

    post( EXPORTING order    = order
                    action   = `COMPLETE`
          IMPORTING messages = messages
                    is_error = is_error ).

  ENDMETHOD.

  METHOD post.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( order )
                                                                    iv_length = 12 ).
    DATA(lv_order) = zabaputil_cl_util_util_context=>conv_alpha_out( lv_aufnr ).

    CASE action.
      WHEN `RELEASE`.
        zabaputil_cl_bus_factory=>pp_order( )->release( EXPORTING iv_aufnr    = lv_aufnr
                                                                  iv_commit   = abap_true
                                                        IMPORTING ev_is_error = is_error
                                                                  et_bapiret  = lt_bapiret ).
      WHEN `CHECK`.
        zabaputil_cl_bus_factory=>pp_order( )->check_availability( EXPORTING iv_aufnr    = lv_aufnr
                                                                             iv_commit   = abap_true
                                                                   IMPORTING ev_is_error = is_error
                                                                             et_bapiret  = lt_bapiret ).
      WHEN `COMPLETE`.
        zabaputil_cl_bus_factory=>pp_order( )->complete_technically( EXPORTING iv_aufnr    = lv_aufnr
                                                                               iv_commit   = abap_true
                                                                     IMPORTING ev_is_error = is_error
                                                                               et_bapiret  = lt_bapiret ).
    ENDCASE.

    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT SWITCH string( action
                            WHEN `RELEASE`  THEN |Order { lv_order } released.|
                            WHEN `CHECK`    THEN |Availability for order { lv_order } checked.|
                            WHEN `COMPLETE` THEN |Order { lv_order } technically completed.| )
             INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD status_text.

    zabaputil_cl_bus_factory=>ca_status( )->read( EXPORTING iv_objnr       = objnr
                                                  IMPORTING ev_text_system = result ).
    result = condense( result ).

  ENDMETHOD.

  METHOD availability_set.

    DATA lt_aufnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    LOOP AT orders INTO DATA(ls_order).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( ls_order-order )
                                                                              iv_length = 12 ) ) INTO TABLE lt_aufnr.
    ENDLOOP.
    IF lt_aufnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_order( )->read_availability( EXPORTING it_aufnr        = lt_aufnr
                                                              IMPORTING et_availability = DATA(lt_availability) ).

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
      DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( <ls_order>-order )
                                                                      iv_length = 12 ).
      <ls_order>-availability = zcerp_if_pp_ord_source=>c_avail-unknown.
      LOOP AT lt_availability INTO DATA(ls_availability) WHERE aufnr = lv_aufnr.
        <ls_order>-availability = SWITCH #( ls_availability-stat
                                            WHEN `I0004` THEN zcerp_if_pp_ord_source=>c_avail-missing
                                            WHEN `I0340` THEN zcerp_if_pp_ord_source=>c_avail-ok
                                            ELSE zcerp_if_pp_ord_source=>c_avail-unknown ).
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
