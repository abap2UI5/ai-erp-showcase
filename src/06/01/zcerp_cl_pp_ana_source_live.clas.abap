"! <p class="shorttext synchronized" lang="en">Confirmation analysis - the confirmations of the system</p>
"!
"! Reads the confirmations to analyse through business-api:
"! <ul>
"! <li>the work centers of the plant (zabaputil_if_bus_pp_order=>
"! read_work_centers_list, CRHD) - the names of the confirmations' ARBID</li>
"! <li>the confirmations of the plant and the posting dates
"! (zabaputil_if_bus_pp_confirm=>read_list, AFRU) without the cancelled ones
"! and the cancellations, the texts of the reasons for scrap
"! (read_reasons_list, TRUGT)</li>
"! <li>their orders: quantity and basic dates (read_headers_list, AFKO), the
"! material (read_items_list, AFPO) and the last operation of the routing
"! (read_operations_list, AFVC)</li>
"! </ul>
"! The machine time is the second activity of a confirmation (ISM02) in
"! minutes. Without a system (source=demo, and the unit tests) the same
"! calls are answered by the mock of business-api: the confirmations of the
"! sample orders of plant 1000.
CLASS zcerp_cl_pp_ana_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_ana_source.

    "! The analysis reads at most that many confirmations - more: narrow the filter
    CONSTANTS c_max_rows TYPE i VALUE 5000.

  PROTECTED SECTION.
    "! The orders of the confirmations with quantity, dates, material and
    "! their last operation
    METHODS orders_read
      IMPORTING
        confirmations TYPE zcerp_if_pp_ana_source=>ty_t_confirmation
      EXPORTING
        orders        TYPE zcerp_if_pp_ana_source=>ty_t_order
        messages      TYPE string_table.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_ana_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_ana_source~confirmations_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_arbpl   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_arbid   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_budat   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: confirmations, orders, messages.

    IF filter-plant IS INITIAL.
      INSERT `Please enter a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.
    lt_werks = CORRESPONDING #( filter-plant ).
    lt_arbpl = CORRESPONDING #( filter-work_center ).

    zabaputil_cl_bus_factory=>pp_order( )->read_work_centers_list( EXPORTING it_werks    = lt_werks
                                                                             it_arbpl    = lt_arbpl
                                                                   IMPORTING et_crhd     = DATA(lt_crhd)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_crhd BY objid.
    IF lt_arbpl IS NOT INITIAL.
      IF lt_crhd IS INITIAL.
        RETURN.
      ENDIF.
      LOOP AT lt_crhd INTO DATA(ls_crhd).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_crhd-objid ) INTO TABLE lt_arbid.
      ENDLOOP.
      INSERT VALUE #( name = `ARBID` t_range = CORRESPONDING #( lt_arbid ) ) INTO TABLE lt_selopt.
    ENDIF.
    INSERT VALUE #( name = `WERKS` t_range = CORRESPONDING #( lt_werks ) ) INTO TABLE lt_selopt.

    IF filter-date_from IS NOT INITIAL AND filter-date_to IS NOT INITIAL.
      INSERT VALUE #( sign = `I` option = `BT` low = filter-date_from high = filter-date_to ) INTO TABLE lt_budat.
    ELSEIF filter-date_from IS NOT INITIAL.
      INSERT VALUE #( sign = `I` option = `GE` low = filter-date_from ) INTO TABLE lt_budat.
    ELSEIF filter-date_to IS NOT INITIAL.
      INSERT VALUE #( sign = `I` option = `LE` low = filter-date_to ) INTO TABLE lt_budat.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_confirm( )->read_list( EXPORTING it_budat    = lt_budat
                                                                  it_selopt   = lt_selopt
                                                                  iv_max_rows = c_max_rows + 1
                                                        IMPORTING et_afru     = DATA(lt_afru)
                                                                  ev_is_error = lv_error
                                                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_afru ) > c_max_rows.
      INSERT |More than { c_max_rows } confirmations - please narrow the period or the work center.| INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_confirm( )->read_reasons_list( EXPORTING it_werks = lt_werks
                                                                IMPORTING et_trugt = DATA(lt_trugt) ).

    LOOP AT lt_afru INTO DATA(ls_afru).
      " a cancelled confirmation and its cancellation do not count
      IF ls_afru-stokz IS NOT INITIAL OR ls_afru-stzhl IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      READ TABLE lt_crhd INTO ls_crhd WITH KEY objid = ls_afru-arbid BINARY SEARCH.
      DATA(lv_work_center) = COND string( WHEN sy-subrc = 0 THEN condense( ls_crhd-arbpl ) ELSE `-` ).
      DATA(ls_out) = VALUE zcerp_if_pp_ana_source=>ty_s_confirmation(
          order        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_afru-aufnr )
          operation    = ls_afru-vornr
          work_center  = lv_work_center
          date         = ls_afru-budat
          yield        = ls_afru-lmnga
          scrap        = ls_afru-xmnga
          unit         = ls_afru-meinh
          reason       = condense( ls_afru-grund )
          machine_time = SWITCH #( ls_afru-ile02
                                   WHEN 'H'   THEN ls_afru-ism02 * 60
                                   WHEN 'S'   THEN ls_afru-ism02 / 60
                                   ELSE ls_afru-ism02 )
          final        = xsdbool( ls_afru-aueru IS NOT INITIAL ) ).
      LOOP AT lt_trugt INTO DATA(ls_trugt) WHERE grund = ls_afru-grund.
        ls_out-reason_text = ls_trugt-grdtx.
        EXIT.
      ENDLOOP.
      INSERT ls_out INTO TABLE confirmations.
    ENDLOOP.
    SORT confirmations BY date order operation.

    orders_read( EXPORTING confirmations = confirmations
                 IMPORTING orders        = orders
                           messages      = messages ).
    IF messages IS NOT INITIAL.
      CLEAR: confirmations, orders.
    ENDIF.

  ENDMETHOD.

  METHOD orders_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_aufpl   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: orders, messages.

    LOOP AT confirmations INTO DATA(ls_confirmation).
      DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_confirmation-order
                                                                      iv_length = 12 ).
      IF NOT line_exists( lt_aufnr[ low = lv_aufnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_aufnr ) INTO TABLE lt_aufnr.
      ENDIF.
    ENDLOOP.
    IF lt_aufnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_order( )->read_headers_list( EXPORTING it_aufnr    = lt_aufnr
                                                              IMPORTING et_afko     = DATA(lt_afko)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>pp_order( )->read_items_list( EXPORTING it_aufnr    = lt_aufnr
                                                            IMPORTING et_afpo     = DATA(lt_afpo)
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_afko INTO DATA(ls_afko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_afko-aufpl ) INTO TABLE lt_aufpl.
    ENDLOOP.
    IF lt_aufpl IS NOT INITIAL.
      zabaputil_cl_bus_factory=>pp_order( )->read_operations_list( EXPORTING it_aufpl    = lt_aufpl
                                                                   IMPORTING et_afvc     = DATA(lt_afvc)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
    ENDIF.
    SORT lt_afvc BY aufpl vornr DESCENDING.

    LOOP AT lt_afko INTO ls_afko.
      DATA(ls_order) = VALUE zcerp_if_pp_ana_source=>ty_s_order(
          order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_afko-aufnr )
          quantity    = ls_afko-gamng
          unit        = ls_afko-gmein
          start_date  = ls_afko-gstrp
          finish_date = ls_afko-gltrp ).
      LOOP AT lt_afpo INTO DATA(ls_afpo) WHERE aufnr = ls_afko-aufnr.
        ls_order-material = zabaputil_cl_util_util_context=>conv_alpha_out( ls_afpo-matnr ).
        EXIT.
      ENDLOOP.
      " the highest operation number of the routing
      LOOP AT lt_afvc INTO DATA(ls_afvc) WHERE aufpl = ls_afko-aufpl.
        ls_order-last_operation = ls_afvc-vornr.
        EXIT.
      ENDLOOP.
      INSERT ls_order INTO TABLE orders.
    ENDLOOP.
    SORT orders BY order.

  ENDMETHOD.

ENDCLASS.
