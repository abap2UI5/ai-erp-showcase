"! <p class="shorttext synchronized" lang="en">Activity allocation - live source</p>
"!
"! Reads the cost centers, the prices of their activity types
"! (zabaputil_if_bus_co_cctr: read_list, read_activity_prices) and the
"! released internal orders (zabaputil_if_bus_co_order=>read_list) through
"! business-api, and checks and posts a direct activity allocation
"! (zabaputil_if_bus_co_alloc: check, post - BAPI_ACC_ACTIVITY_ALLOC_CHECK
"! and _POST, as KB21N does). Not confirmed on a system.
CLASS zcerp_cl_co_alloc_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_co_alloc_source.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " The header of an allocation, named like the fields of BAPIDOCHDRP
    TYPES:
      BEGIN OF ty_s_bapi_header,
        co_area    TYPE c LENGTH 4,
        docdate    TYPE d,
        postgdate  TYPE d,
        doc_hdr_tx TYPE c LENGTH 50,
      END OF ty_s_bapi_header.

    " A line of an allocation, named like the fields of BAPIAAITM
    TYPES:
      BEGIN OF ty_s_bapi_item,
        send_cctr  TYPE c LENGTH 10,
        acttype    TYPE c LENGTH 6,
        actvty_qty TYPE p LENGTH 15 DECIMALS 3,
        activityun TYPE c LENGTH 3,
        rec_cctr   TYPE c LENGTH 10,
        rec_order  TYPE c LENGTH 12,
        seg_text   TYPE c LENGTH 50,
      END OF ty_s_bapi_item.
    TYPES ty_t_bapi_item TYPE STANDARD TABLE OF ty_s_bapi_item WITH EMPTY KEY.

    "! The header and lines as the BAPI takes them
    METHODS bapi_input
      IMPORTING
        area   TYPE string
        header TYPE zcerp_if_co_alloc_source=>ty_s_header
        items  TYPE zcerp_if_co_alloc_source=>ty_t_item
      EXPORTING
        es_header TYPE ty_s_bapi_header
        et_item   TYPE ty_t_bapi_item.

ENDCLASS.


CLASS zcerp_cl_co_alloc_source_live IMPLEMENTATION.

  METHOD zcerp_if_co_alloc_source~master_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: cost_centers, activities, orders, messages.

    DATA(lt_area) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = area ) ).
    DATA(lo_cctr) = zabaputil_cl_bus_factory=>co_cctr( ).

    lo_cctr->read_list( EXPORTING it_kokrs    = lt_area
                        IMPORTING et_csks     = DATA(lt_csks)
                                  ev_is_error = lv_error
                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_csks INTO DATA(ls_csks).
      INSERT VALUE #( cost_center = zabaputil_cl_util_util_context=>conv_alpha_out( ls_csks-kostl )
                      text        = condense( ls_csks-ktext ) ) INTO TABLE cost_centers.
    ENDLOOP.
    SORT cost_centers BY cost_center.

    lo_cctr->read_activity_prices( EXPORTING iv_kokrs    = area
                                             iv_gjahr    = year
                                   IMPORTING et_price    = DATA(lt_price)
                                             ev_is_error = lv_error
                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_price INTO DATA(ls_price).
      INSERT VALUE #( cost_center   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_price-costcenter )
                      activity_type = condense( ls_price-acttype )
                      text          = condense( ls_price-acttype_text )
                      unit          = condense( ls_price-activityun )
                      price         = ls_price-price
                      price_unit    = nmax( val1 = 1
                                            val2 = CONV i( ls_price-price_unit ) )
                      currency      = condense( ls_price-currency ) ) INTO TABLE activities.
    ENDLOOP.
    SORT activities BY cost_center activity_type.

    zabaputil_cl_bus_factory=>co_order( )->read_list(
        EXPORTING it_kokrs    = lt_area
                  it_autyp    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = `01` ) )
        IMPORTING et_aufk     = DATA(lt_aufk)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " released, neither completed technically nor closed
    LOOP AT lt_aufk INTO DATA(ls_aufk) WHERE phas1 = abap_true AND phas2 = abap_false AND phas3 = abap_false.
      INSERT VALUE #( order = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                      text  = condense( ls_aufk-ktext ) ) INTO TABLE orders.
    ENDLOOP.
    SORT orders BY order.

  ENDMETHOD.

  METHOD zcerp_if_co_alloc_source~check.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    bapi_input( EXPORTING area      = area
                          header    = header
                          items     = items
                IMPORTING es_header = DATA(ls_header)
                          et_item   = DATA(lt_item) ).
    zabaputil_cl_bus_factory=>co_alloc( )->check( EXPORTING is_header   = ls_header
                                                            it_item     = lt_item
                                                  IMPORTING ev_is_error = is_error
                                                            et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_t( lt_bapiret ).

  ENDMETHOD.

  METHOD zcerp_if_co_alloc_source~post.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: document, messages, is_error.

    bapi_input( EXPORTING area      = area
                          header    = header
                          items     = items
                IMPORTING es_header = DATA(ls_header)
                          et_item   = DATA(lt_item) ).
    zabaputil_cl_bus_factory=>co_alloc( )->post( EXPORTING is_header          = ls_header
                                                           it_item            = lt_item
                                                           iv_ignore_warnings = ignore_warnings
                                                           iv_commit          = abap_true
                                                 IMPORTING ev_belnr           = document
                                                           ev_is_error        = is_error
                                                           et_bapiret         = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_t( lt_bapiret ).
    IF is_error = abap_true.
      CLEAR document.
    ENDIF.

  ENDMETHOD.

  METHOD bapi_input.

    es_header = VALUE #( co_area    = area
                         docdate    = header-posting_date
                         postgdate  = header-posting_date
                         doc_hdr_tx = header-text ).
    CLEAR et_item.
    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( send_cctr  = zabaputil_cl_util_util_context=>conv_alpha_in( ls_item-sender )
                      acttype    = to_upper( condense( ls_item-activity_type ) )
                      actvty_qty = ls_item-quantity
                      activityun = to_upper( condense( ls_item-unit ) )
                      rec_cctr   = COND #( WHEN ls_item-rec_cost_center IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_alpha_in( ls_item-rec_cost_center ) )
                      rec_order  = COND #( WHEN ls_item-rec_order IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_item-rec_order
                                                                                               iv_length = 12 ) )
                      seg_text   = ls_item-text ) INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
