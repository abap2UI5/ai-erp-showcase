"! The warehouse of the process "Physical inventory count" as EWM answers
"! it, through business-api only.
"!
"! The count is entered with zabaputil_if_bus_ewm_pi=>count_item, which
"! takes plain values and reads the document item itself: process type,
"! document type, stock data and location come from there.
"!
"! business-api takes the selection of read_documents as "the structure of
"! the parameter" of the EWM module behind it, and src/mob may name no EWM
"! type. That selection is therefore created with
"! zabaputil_cl_bus_ca_bapi=>function_param, which types a data object as
"! the module declares its parameter, and filled by component name; the
"! names are not checked on a system. business-api should offer a read of
"! the items of a bin with plain parameters - until then this is the one
"! place that knows that module parameter. The items come back in the
"! public type zabaputil_if_bus_ewm_pi=>ty_t_pi_item_read.
"!
"! Left out: batches, serial numbers, a zero count and "bin empty" are not
"! counted here (count_item could count a zero, the process does not ask
"! for it); an inactive item is not activated (change_status) - the bin
"! step refuses it.
"!
"! Not confirmed on a system - business-api itself is not.
CLASS zcerp_cl_ewm_mob_pi_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_pi_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the base unit of a product
    METHODS base_unit
      IMPORTING
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " the first error message of a business-api call, as an exception
    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_pi_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_pi_backend~read_items.

    DATA lt_matid   TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_stock=>ty_matid WITH EMPTY KEY.
    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.

    " the bin as a range where the selection of the system has one - the
    " rows are filtered by bin below
    zabaputil_cl_bus_factory=>ewm_pi( )->read_by_bin( EXPORTING iv_lgnum    = iv_warehouse
                                                                iv_lgpla    = iv_bin
                                                      IMPORTING et_item     = DATA(lt_items)
                                                                ev_is_error = DATA(lv_is_error)
                                                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_is_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The physical inventory of bin { iv_bin } could not be read| ).
    ENDIF.

    " the product numbers of the items, in one call - an item whose product
    " is not found stays without one
    LOOP AT lt_items INTO DATA(ls_id) WHERE data-stock_item-matid IS NOT INITIAL.
      INSERT ls_id-data-stock_item-matid INTO TABLE lt_matid.
    ENDLOOP.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    DATA(lv_bin) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_bin ) ).
    LOOP AT lt_items INTO DATA(ls_row).

      " the item data is the component DATA of a row
      IF to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( |{ ls_row-data-loc_parent-lgpla }| ) ) <> lv_bin.
        CONTINUE.
      ENDIF.
      IF ls_row-data-lgnum IS NOT INITIAL AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( |{ ls_row-data-lgnum }| ) ) <> to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_warehouse ) ).
        CONTINUE.
      ENDIF.

      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_row-data-stock_item-matid.
      DATA(lv_product) = COND string( WHEN sy-subrc = 0 THEN to_upper( condense( ls_product-matnr ) ) ).

      DATA(ls_item) = VALUE zcerp_if_ewm_mob_pi_backend=>ty_s_item(
                          doc_number = condense( ls_row-data-doc_number )
                          doc_year   = |{ ls_row-data-doc_year }|
                          item_no    = |{ ls_row-data-item_no }|
                          status     = condense( ls_row-data-doc_status )
                          bin        = iv_bin
                          product    = lv_product
                          hu         = condense( ls_row-data-hu_item-huident ) ).
      INSERT ls_item INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_pi_backend~enter_count.

    DATA lv_quantity TYPE decfloat34.
    DATA lv_unit     TYPE string.

    IF is_count-hu IS INITIAL.
      TRY.
          lv_quantity = is_count-quantity.
        CATCH cx_sy_conversion_error.
          fail( iv_what = |{ is_count-quantity } is not a quantity| ).
      ENDTRY.
      lv_unit = is_count-unit.
      IF lv_unit IS INITIAL.
        lv_unit = base_unit( is_count-product ).
      ENDIF.
    ENDIF.

    " one call, one commit - business-api reads the item, takes its stock
    " and location data, and rolls back on an error
    zabaputil_cl_bus_factory=>ewm_pi( )->count_item( EXPORTING iv_lgnum       = iv_warehouse
                                                               iv_doc_number  = is_item-doc_number
                                                               iv_doc_year    = is_item-doc_year
                                                               iv_item_no     = is_item-item_no
                                                               iv_quantity    = lv_quantity
                                                               iv_unit        = lv_unit
                                                               iv_matnr       = COND string( WHEN is_count-hu IS INITIAL THEN is_count-product )
                                                               iv_huident     = is_count-hu
                                                               iv_hu_complete = xsdbool( is_count-hu IS NOT INITIAL )
                                                               iv_commit      = abap_true
                                                     IMPORTING ev_is_error    = DATA(lv_is_error)
                                                               et_bapiret     = DATA(lt_bapiret) ).
    result-is_error = lv_is_error.
    result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD base_unit.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr    = iv_product
                                                             IMPORTING ev_matid    = DATA(lv_matid)
                                                                       ev_is_error = DATA(lv_is_error)
                                                                       et_bapiret  = DATA(lt_bapiret) ).
    IF lv_is_error = abap_true OR lv_matid IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Product { iv_product } is not known| ).
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_stock( )->read_product( EXPORTING iv_matid    = lv_matid
                                                          IMPORTING ev_unit     = result
                                                                    ev_is_error = lv_is_error
                                                                    et_bapiret  = lt_bapiret ).
    IF lv_is_error = abap_true OR result IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The base unit of product { iv_product } could not be read| ).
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
