"! <p class="shorttext synchronized" lang="en">Purchasing analysis - live source</p>
"!
"! Reads through business-api: the requisition items of the period
"! (zabaputil_if_bus_mm_preq=>read_list, by BADAT), the orders of the period
"! with their items and history (zabaputil_if_bus_mm_po=>read_list,
"! read_items_list, read_history_list) and the names of the vendors
"! (zabaputil_if_bus_ca_partner=>read_vendors_list).
"! Not confirmed on a system.
CLASS zcerp_cl_mm_ana_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_ana_source.

    "! At most that many rows are read per list
    CONSTANTS c_max_rows TYPE i VALUE 5000.

    "! The spend per vendor: the net value of the items not deleted
    CLASS-METHODS spend_of
      IMPORTING
        headers       TYPE zabaputil_if_bus_mm_po=>ty_t_ekko
        items         TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo
        vendors       TYPE zabaputil_if_bus_ca_partner=>ty_t_lfa1
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_ana_source=>ty_t_spend.

    "! The order items received and invoiced, by their history
    CLASS-METHODS flow_of
      IMPORTING
        requisitions  TYPE i
        items         TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo
        history       TYPE zabaputil_if_bus_mm_po=>ty_t_ekbe
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_ana_source=>ty_s_flow.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_ana_source_live IMPLEMENTATION.

  METHOD spend_of.

    LOOP AT headers INTO DATA(ls_ekko).
      DATA(lv_vendor) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_spend>) WITH KEY vendor = lv_vendor.
      IF sy-subrc <> 0.
        DATA(ls_lfa1) = VALUE #( vendors[ lifnr = ls_ekko-lifnr ] OPTIONAL ).
        INSERT VALUE #( vendor   = lv_vendor
                        name     = COND #( WHEN ls_lfa1-name1 IS NOT INITIAL THEN condense( ls_lfa1-name1 )
                                           ELSE lv_vendor )
                        city     = condense( ls_lfa1-ort01 )
                        currency = condense( ls_ekko-waers ) ) INTO TABLE result ASSIGNING <ls_spend>.
      ENDIF.
      <ls_spend>-orders = <ls_spend>-orders + 1.
      LOOP AT items INTO DATA(ls_ekpo) WHERE ebeln = ls_ekko-ebeln AND loekz IS INITIAL.
        <ls_spend>-value = <ls_spend>-value + COND zcerp_if_mm_ana_source=>ty_amount(
                                                  WHEN ls_ekpo-peinh > 1
                                                  THEN ls_ekpo-menge * ls_ekpo-netpr / ls_ekpo-peinh
                                                  ELSE ls_ekpo-menge * ls_ekpo-netpr ).
      ENDLOOP.
    ENDLOOP.
    SORT result BY value DESCENDING vendor.

  ENDMETHOD.

  METHOD flow_of.

    result-requisitions = requisitions.
    LOOP AT items INTO DATA(ls_ekpo) WHERE loekz IS INITIAL.
      result-ordered = result-ordered + 1.
      IF line_exists( history[ ebeln = ls_ekpo-ebeln ebelp = ls_ekpo-ebelp vgabe = '1' ] ).
        result-received = result-received + 1.
      ENDIF.
      IF line_exists( history[ ebeln = ls_ekpo-ebeln ebelp = ls_ekpo-ebelp vgabe = '2' ] ).
        result-invoiced = result-invoiced + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_ana_source~figures_read.

    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: spend, flow, messages.
    DATA(lt_from) = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                        ( sign = `I` option = `GE` low = CONV string( date_from ) ) ).

    zabaputil_cl_bus_factory=>mm_preq( )->read_list(
      EXPORTING it_selopt    = VALUE #( ( name = `BADAT` t_range = lt_from ) )
                iv_max_rows  = c_max_rows
      IMPORTING et_eban      = DATA(lt_eban)
                ev_is_error  = DATA(lv_error)
                et_bapiret   = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_eban WHERE loekz IS NOT INITIAL.

    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    " the standard orders - no scheduling agreements (category L)
    lo_po->read_list( EXPORTING it_bedat    = lt_from
                                it_selopt   = VALUE #( ( name    = `BSTYP`
                                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = `F` ) ) ) )
                                iv_max_rows = c_max_rows
                      IMPORTING et_ekko     = DATA(lt_ekko)
                                ev_is_error = lv_error
                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_ekko IS INITIAL.
      flow-requisitions = lines( lt_eban ).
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
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_po->read_history_list( EXPORTING it_ebeln    = lt_ebeln
                                        iv_max_rows = c_max_rows
                              IMPORTING et_ekbe     = DATA(lt_ekbe)
                                        ev_is_error = lv_error
                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    spend = spend_of( headers = lt_ekko
                      items   = lt_ekpo
                      vendors = lt_lfa1 ).
    flow = flow_of( requisitions = lines( lt_eban )
                    items        = lt_ekpo
                    history      = lt_ekbe ).

  ENDMETHOD.

ENDCLASS.
