"! <p class="shorttext synchronized" lang="en">Physical inventory - the warehouse of the system</p>
"!
"! Reads the physical inventory of an EWM warehouse through business-api:
"! <ul>
"! <li>the items of its documents, every bin of the warehouse
"! (zabaputil_if_bus_ewm_pi=>read_by_bin on /LIME/PI_QUERY_DOC_IT_HEAD), with
"! the number and text of their products (zabaputil_if_bus_ewm_stock=>read_products)</li>
"! <li>the book quantity of an item: the physical stock of its product on
"! its bin now (zabaputil_if_bus_ewm_stock=>read_physical)</li>
"! <li>the storage bins with the date of their last count - the field IDATU
"! of /SCWM/LAGP (zabaputil_if_bus_ewm_bin=>read_list)</li>
"! </ul>
"! The counted quantity and the difference of an item are not read:
"! business-api has no reader for them yet. Not confirmed on
"! a system.
CLASS zcerp_cl_ewm_pi_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_pi_source.

    "! At most that many bins are read
    CONSTANTS c_max_bins TYPE i VALUE 20000.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_pi_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_pi_source~items_read.

    TYPES:
      BEGIN OF ty_s_book,
        lgpla TYPE c LENGTH 18,
        matid TYPE x LENGTH 16,
        quan  TYPE zcerp_if_ewm_pi_source=>ty_quantity,
        meins TYPE c LENGTH 3,
      END OF ty_s_book.
    DATA lt_book    TYPE HASHED TABLE OF ty_s_book WITH UNIQUE KEY lgpla matid.
    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.
    DATA lt_matid   TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_stock=>ty_matid WITH EMPTY KEY.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: items, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_lgnum) = to_upper( warehouse ).

    zabaputil_cl_bus_factory=>ewm_pi( )->read_by_bin( EXPORTING iv_lgnum    = lv_lgnum
                                                      IMPORTING et_item     = DATA(lt_item)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_item IS INITIAL.
      RETURN.
    ENDIF.

    " number and text of the products, in one call
    LOOP AT lt_item INTO DATA(ls_item) WHERE data-stock_item-matid IS NOT INITIAL.
      INSERT ls_item-data-stock_item-matid INTO TABLE lt_matid.
    ENDLOOP.
    SORT lt_matid.
    DELETE ADJACENT DUPLICATES FROM lt_matid.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    " the book quantity: the stock of a product on a bin, added up over its quants
    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical( EXPORTING iv_lgnum    = lv_lgnum
                                                           IMPORTING et_stock    = DATA(lt_stock)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
      INSERT `The book quantities are missing.` INTO TABLE messages.
    ENDIF.
    LOOP AT lt_stock INTO DATA(ls_stock).
      ASSIGN lt_book[ lgpla = ls_stock-lgpla matid = ls_stock-matid ] TO FIELD-SYMBOL(<ls_book>).
      IF sy-subrc <> 0.
        INSERT VALUE #( lgpla = ls_stock-lgpla
                        matid = ls_stock-matid
                        meins = ls_stock-meins ) INTO TABLE lt_book ASSIGNING <ls_book>.
      ENDIF.
      <ls_book>-quan = <ls_book>-quan + ls_stock-quan.
    ENDLOOP.

    LOOP AT lt_item INTO ls_item.
      DATA(ls_data) = ls_item-data.
      DATA(ls_row) = VALUE zcerp_if_ewm_pi_source=>ty_s_item(
          document     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-doc_number )
          year         = |{ ls_data-doc_year }|
          item         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-item_no )
          doc_type     = condense( ls_data-doc_type )
          process_type = condense( ls_data-process_type )
          status       = condense( ls_data-doc_status )
          storage_type = condense( ls_data-loc_parent-lgtyp )
          bin          = condense( ls_data-loc_parent-lgpla )
          hu           = zabaputil_cl_util_util_context=>conv_alpha_out( ls_data-hu_item-huident )
          count_user   = condense( ls_data-count_user ) ).
      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_data-stock_item-matid.
      IF sy-subrc = 0.
        ls_row-product     = condense( ls_product-matnr ).
        ls_row-description = condense( ls_product-maktx ).
        ls_row-unit        = condense( ls_product-meins ).
      ENDIF.
      READ TABLE lt_book INTO DATA(ls_book) WITH TABLE KEY lgpla = ls_data-loc_parent-lgpla
                                                           matid = ls_data-stock_item-matid.
      IF sy-subrc = 0 AND ls_data-stock_item-matid IS NOT INITIAL.
        ls_row-book_quantity = ls_book-quan.
        ls_row-unit          = condense( ls_book-meins ).
      ENDIF.
      INSERT ls_row INTO TABLE items.
    ENDLOOP.
    SORT items BY year DESCENDING document item.

  ENDMETHOD.

  METHOD zcerp_if_ewm_pi_source~bins_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_stamp   TYPE timestamp.

    CLEAR: bins, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list( EXPORTING iv_lgnum    = to_upper( warehouse )
                                                               iv_max_rows = c_max_bins
                                                     IMPORTING et_data     = DATA(lt_bin)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_bin INTO DATA(ls_bin).
      DATA(ls_row) = VALUE zcerp_if_ewm_pi_source=>ty_s_bin( bin          = condense( ls_bin-lgpla )
                                                            storage_type = condense( ls_bin-lgtyp ) ).
      IF ls_bin-idatu IS NOT INITIAL.
        " a time stamp: its first eight digits are the day
        lv_stamp = trunc( ls_bin-idatu ).
        ls_row-last_count = substring( val = |{ lv_stamp }|
                                       len = 8 ).
      ENDIF.
      INSERT ls_row INTO TABLE bins.
    ENDLOOP.
    SORT bins BY storage_type bin.
    IF lines( lt_bin ) >= c_max_bins.
      INSERT |There are more than { c_max_bins } storage bins - the figures are incomplete.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
