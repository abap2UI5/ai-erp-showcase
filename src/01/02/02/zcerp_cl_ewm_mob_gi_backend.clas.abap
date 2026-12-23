"! The warehouse for the process "Goods issue", reached through business-api
"! only: zabaputil_if_bus_ewm_stock=>read_physical_by_product for the stock
"! of a product on a bin, zabaputil_if_bus_ewm_stock=>scrap for the posting
"! - the unplanned goods issue of the warehouse, with or without account
"! assignment.
"!
"! The stock rows come back as the stock monitor reads them
"! (zabaputil_if_bus_ewm_stock=>ty_s_stock_mon) and go into the posting the
"! same way - the stock to scrap of the scrapping service is such a row with
"! SCRAP_QUANTITY and UNIT.
"!
"! The consumption to a manufacturing order goes through
"! zabaputil_if_bus_ewm_mfg: read_pmr_overview for the items of its
"! production material requests, post_consumption for the posting. Nothing
"! of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_gi_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_gi_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the stock rows of a product on a bin
    METHODS rows_read
      IMPORTING
        iv_warehouse TYPE string
        iv_bin       TYPE string
        iv_product   TYPE string
      EXPORTING
        et_row       TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon
        ev_is_error  TYPE abap_bool
        et_message   TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_gi_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_gi_backend~read_items.

    CLEAR: et_item, ev_is_error, et_message.

    rows_read( EXPORTING iv_warehouse = iv_warehouse
                         iv_bin       = iv_bin
                         iv_product   = iv_product
               IMPORTING et_row       = DATA(lt_row)
                         ev_is_error  = ev_is_error
                         et_message   = et_message ).

    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( guid_stock = ls_row-guid_stock
                      product    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-matnr )
                      hu         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-huident )
                      batch      = condense( ls_row-charg )
                      quantity   = ls_row-quan
                      unit       = condense( ls_row-meins ) ) INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gi_backend~issue.

    " a stock row with the quantity to scrap and its unit - what the
    " parameter IT_STOCK_SEL of the scrapping service takes
    TYPES BEGIN OF ty_s_scrap.
    INCLUDE TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    TYPES scrap_quantity TYPE p LENGTH 16 DECIMALS 14.
    TYPES unit           TYPE c LENGTH 3.
    TYPES END OF ty_s_scrap.
    DATA lt_scrap   TYPE STANDARD TABLE OF ty_s_scrap WITH EMPTY KEY.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_document, ev_is_error, et_message.

    rows_read( EXPORTING iv_warehouse = iv_warehouse
                         iv_bin       = ``
                         iv_product   = iv_product
               IMPORTING et_row       = DATA(lt_row)
                         ev_is_error  = ev_is_error
                         et_message   = et_message ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.
    READ TABLE lt_row INTO DATA(ls_row) WITH KEY guid_stock = is_issue-guid_stock.
    IF sy-subrc <> 0.
      ev_is_error = abap_true.
      INSERT |The stock of product { iv_product } does not exist any more| INTO TABLE et_message.
      RETURN.
    ENDIF.

    DATA(ls_scrap) = CORRESPONDING ty_s_scrap( ls_row ).
    ls_scrap-scrap_quantity = is_issue-quantity.
    ls_scrap-unit           = is_issue-unit.
    INSERT ls_scrap INTO TABLE lt_scrap.

    zabaputil_cl_bus_factory=>ewm_stock( )->scrap(
      EXPORTING iv_lgnum       = iv_warehouse
                it_stock       = lt_scrap
                iv_reason      = is_issue-reason
                iv_acc_cat     = is_issue-account_category
                iv_acc_obj_ext = COND string( WHEN is_issue-account_category IS NOT INITIAL
                                              THEN to_upper( condense( is_issue-account ) ) )
                iv_commit      = abap_true
      IMPORTING ev_tanum       = ev_document
                ev_is_error    = ev_is_error
                et_bapiret     = lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_document.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.
    " posted: the success message of the scrapping service names a scrapping
    " also for a goods issue to an account - the process tells what was posted

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gi_backend~read_components.

    TYPES:
      BEGIN OF ty_s_parent,
        aufnr TYPE c LENGTH 12,
      END OF ty_s_parent.
    DATA lt_parent  TYPE STANDARD TABLE OF ty_s_parent WITH EMPTY KEY.
    DATA lt_data    TYPE zabaputil_if_bus_ewm_mfg=>ty_t_cons_overview.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_component, ev_is_error, et_message.

    DATA(lv_order) = to_upper( condense( iv_order ) ).
    IF lv_order IS INITIAL.
      RETURN.
    ENDIF.
    " an empty parent table reads every item of the warehouse
    lt_parent = VALUE #( ( aufnr = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_order
                                                                                  iv_length = 12 ) ) ).

    zabaputil_cl_bus_factory=>ewm_mfg( )->read_pmr_overview( EXPORTING iv_lgnum       = iv_warehouse
                                                                       it_data_parent = lt_parent
                                                             IMPORTING et_data        = lt_data
                                                                       ev_is_error    = ev_is_error
                                                                       et_bapiret     = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    LOOP AT lt_data INTO DATA(ls_data).
      INSERT VALUE #( request = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-docno )
                      item    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-itemno )
                      order   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-aufnr )
                      product = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-matnr )
                      batch   = condense( ls_data-charg )
                      bin     = condense( ls_data-lgpla )
                      hu      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-huident )
                      staged  = ls_data-quan
                      open    = nmax( val1 = ls_data-quan_plan - ls_data-quan_cons
                                      val2 = 0 )
                      unit    = condense( ls_data-unit ) ) INTO TABLE et_component.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gi_backend~consume.

    " the item of the production material request (IS_STATIC) and what is
    " consumed from where (IS_CHANGE) - as the service takes them
    TYPES:
      BEGIN OF ty_s_static,
        lgnum  TYPE c LENGTH 4,
        docno  TYPE c LENGTH 35,
        itemno TYPE n LENGTH 10,
      END OF ty_s_static.
    DATA ls_change  TYPE zabaputil_if_bus_ewm_mfg=>ty_s_mfg_con_chg.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    DATA(ls_static) = VALUE ty_s_static( lgnum  = iv_warehouse
                                         docno  = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = is_component-request
                                                                                                 iv_length = 35 )
                                         itemno = is_component-item ).
    ls_change = VALUE #( huident = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = is_component-hu
                                                                                  iv_length = 20 )
                         lgpla   = to_upper( is_component-bin )
                         matnr   = to_upper( is_component-product )
                         charg   = to_upper( is_component-batch )
                         quan    = iv_quantity
                         unit    = to_upper( is_component-unit ) ).
    IF is_component-hu IS INITIAL.
      CLEAR ls_change-huident.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_mfg( )->post_consumption( EXPORTING is_static   = ls_static
                                                                      is_change   = ls_change
                                                                      iv_commit   = abap_true
                                                            IMPORTING ev_is_error = ev_is_error
                                                                      et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD rows_read.

    DATA lt_stock   TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_row, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_by_product( EXPORTING iv_lgnum    = iv_warehouse
                                                                                iv_matnr    = to_upper( condense( iv_product ) )
                                                                      IMPORTING et_stock    = lt_stock
                                                                                ev_is_error = ev_is_error
                                                                                et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    " initial bin: every bin
    LOOP AT lt_stock INTO DATA(ls_stock).
      IF iv_bin IS INITIAL OR to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-lgpla ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_bin ) ).
        INSERT ls_stock INTO TABLE et_row.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
