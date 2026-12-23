"! The warehouse for the process "Change stock type", reached through
"! business-api only: zabaputil_if_bus_ewm_stock=>read_physical_by_product
"! for the stock of a product on a bin, zabaputil_if_bus_ewm_hu=>read for
"! the bin of a handling unit and zabaputil_if_bus_ewm_stock=>change_stock_type
"! for the posting change, with ONE commit. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_chg_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_chg_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the first error message of a business-api call, as an exception
    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_chg_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_chg_backend~read_items.

    DATA lt_stock   TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_by_product( EXPORTING iv_lgnum    = iv_warehouse
                                                                                iv_matnr    = to_upper( condense( iv_product ) )
                                                                      IMPORTING et_stock    = lt_stock
                                                                                ev_is_error = lv_error
                                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The stock of product { iv_product } could not be read| ).
    ENDIF.

    DATA(lv_bin) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_bin ) ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      IF to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-lgpla ) ) <> lv_bin.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( guid_stock  = ls_stock-guid_stock
                      guid_parent = ls_stock-guid_parent
                      product     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-matnr )
                      hu          = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-huident )
                      batch       = condense( ls_stock-charg )
                      cat         = condense( ls_stock-cat )
                      quantity    = ls_stock-quan
                      unit        = condense( ls_stock-meins ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chg_backend~read_hu_bin.

    DATA ls_header  TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                         iv_huident  = iv_hu
                                               IMPORTING es_header   = ls_header
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_header IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Handling unit { iv_hu } not found in warehouse { iv_warehouse }| ).
    ENDIF.
    result = condense( ls_header-lgpla ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chg_backend~change.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_stock( )->change_stock_type( EXPORTING iv_lgnum       = iv_warehouse
                                                                         iv_guid_stock  = is_item-guid_stock
                                                                         iv_guid_parent = is_item-guid_parent
                                                                         iv_quantity    = iv_quantity
                                                                         iv_unit        = is_item-unit
                                                                         iv_cat         = iv_cat
                                                                         iv_commit      = abap_true
                                                               IMPORTING ev_tanum       = result-document
                                                                         ev_is_error    = result-is_error
                                                                         et_bapiret     = lt_bapiret ).
    result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF result-is_error = abap_true.
      CLEAR result-document.
    ENDIF.

  ENDMETHOD.

  METHOD fail.

    DATA lv_text TYPE string.

    LOOP AT it_bapiret INTO DATA(ls_bapiret) WHERE type CA 'EAX'.
      lv_text = ls_bapiret-message.
      EXIT.
    ENDLOOP.
    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = COND string( WHEN lv_text IS INITIAL THEN iv_what ELSE |{ iv_what }: { lv_text }| ).

  ENDMETHOD.

ENDCLASS.
