"! <p class="shorttext synchronized" lang="en">Stock in the warehouse - the system</p>
"!
"! Reads the stock of an EWM warehouse through business-api, the way the
"! EWM part of the stock overview (zcerp_cl_im_stock_source_live) does:
"! <ul>
"! <li>a product: its quants as the stock monitor reads them
"! (zabaputil_if_bus_ewm_stock=>read_physical_by_product)</li>
"! <li>a batch: the quants of the whole warehouse
"! (zabaputil_if_bus_ewm_stock=>read_physical), those of the batch kept -
"! business-api has no read by batch</li>
"! <li>a handling unit: its items, nested handling units included
"! (zabaputil_if_bus_ewm_hu=>read_items)</li>
"! <li>a bin: its quants (zabaputil_if_bus_ewm_stock=>read_by_bin) with the
"! handling units on it (zabaputil_if_bus_ewm_hu=>read_by_bin)</li>
"! </ul>
"! Product ids become number and text with zabaputil_if_bus_ewm_stock=>read_products.
"! What a scan is, zcerp_cl_ewm_mob_lookup_bus finds out - the lookup of the
"! scanner app, which resolves a GTIN with read_product_by_gtin. The rows
"! come in the public types of business-api (ty_t_stock_mon, ty_t_aqua,
"! ty_s_huhdr, ty_t_huitm).
"!
"! The serial numbers of a quant and the goods issue out of the warehouse
"! start from the row of the stock monitor of the quant, read again by its
"! product: read_serial_by_bin lists the serial numbers below it, scrap
"! posts the unplanned goods issue - to a storage location outside the
"! warehouse with IV_NWMLOC, to a cost centre with the account assignment
"! of c_account. Not confirmed on a system.
CLASS zcerp_cl_ewm_stk_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_stk_source.

    CONSTANTS:
      "! The account assignment category of a cost centre for the scrapping
      "! service - to be confirmed on a system
      BEGIN OF c_account,
        cost_center TYPE string VALUE `CC`,
      END OF c_account.

    "! The quant of a row of the stock monitor is this quant: bin, handling
    "! unit, product, batch and stock type are the same
    CLASS-METHODS is_same_quant
      IMPORTING
        a             TYPE zcerp_if_ewm_stk_source=>ty_s_quant
        b             TYPE zcerp_if_ewm_stk_source=>ty_s_quant
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.

    "! The row of the stock monitor of a quant - empty when it is not there
    METHODS monitor_row_read
      IMPORTING
        warehouse TYPE string
        quant     TYPE zcerp_if_ewm_stk_source=>ty_s_quant
      EXPORTING
        rows      TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon
        messages  TYPE string_table.

    DATA mt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.

    "! A row of the stock monitor as a quant
    CLASS-METHODS quant_of_monitor
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_stk_source=>ty_s_quant.

    "! What a row of stock by product id says - a handling unit item, or a
    "! quant of a bin moved into one by name: product, batch, stock type,
    "! owner, best before, quantity
    METHODS quant_of_item
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_hu=>ty_s_huitm
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_stk_source=>ty_s_quant.

    "! Number and text of the products of rows with the component MATID,
    "! in one call, kept for quant_of_item( )
    METHODS products_read
      IMPORTING
        !rows TYPE STANDARD TABLE.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_stk_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_stk_source~lookup.

    result = NEW zcerp_cl_ewm_mob_lookup_bus( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_stk_source~product_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: quants, messages.

    IF warehouse IS INITIAL OR product IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_by_product( EXPORTING iv_lgnum    = warehouse
                                                                                iv_matnr    = product
                                                                                iv_charg    = batch
                                                                      IMPORTING et_stock    = DATA(lt_stock)
                                                                                ev_is_error = lv_error
                                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_stock INTO DATA(ls_stock).
      INSERT quant_of_monitor( ls_stock ) INTO TABLE quants.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_stk_source~batch_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: quants, messages.

    DATA(lv_batch) = to_upper( condense( batch ) ).
    IF warehouse IS INITIAL OR lv_batch IS INITIAL.
      RETURN.
    ENDIF.

    " the whole warehouse: business-api reads the stock monitor by product only
    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical( EXPORTING iv_lgnum    = warehouse
                                                           IMPORTING et_stock    = DATA(lt_stock)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_stock INTO DATA(ls_stock).
      IF condense( ls_stock-charg ) = lv_batch.
        INSERT quant_of_monitor( ls_stock ) INTO TABLE quants.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_stk_source~hu_read.

    TYPES:
      BEGIN OF ty_s_hu,
        guid    TYPE zabaputil_if_bus_ewm_hu=>ty_guid,
        huident TYPE string,
      END OF ty_s_hu.
    DATA lt_hu      TYPE HASHED TABLE OF ty_s_hu WITH UNIQUE KEY guid.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: quants, messages.

    IF warehouse IS INITIAL OR handling_unit IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_hu( )->read_items( EXPORTING iv_lgnum    = warehouse
                                                               iv_huident  = handling_unit
                                                     IMPORTING es_header   = DATA(ls_header)
                                                               et_headers  = DATA(lt_headers)
                                                               et_items    = DATA(lt_items)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    " no header: the handling unit was not found
    IF lv_error = abap_true OR ls_header IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the handling units of the hierarchy, so that an item names the one it is in
    LOOP AT lt_headers INTO DATA(ls_hu).
      INSERT VALUE #( guid    = ls_hu-guid_hu
                      huident = zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-huident ) ) INTO TABLE lt_hu.
    ENDLOOP.

    DATA(lv_bin)  = condense( ls_header-lgpla ).
    DATA(lv_type) = condense( ls_header-lgtyp ).

    products_read( lt_items ).
    LOOP AT lt_items INTO DATA(ls_item).
      DATA(ls_quant) = quant_of_item( ls_item ).
      " an item without a product is a nested handling unit, not stock
      IF ls_quant-product IS INITIAL.
        CONTINUE.
      ENDIF.
      ls_quant-storage_type  = lv_type.
      ls_quant-bin           = lv_bin.
      ls_quant-handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( handling_unit ).
      ASSIGN lt_hu[ guid = ls_item-guid_parent ] TO FIELD-SYMBOL(<ls_parent>).
      IF sy-subrc = 0.
        ls_quant-handling_unit = <ls_parent>-huident.
      ENDIF.
      INSERT ls_quant INTO TABLE quants.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_stk_source~bin_read.

    TYPES:
      BEGIN OF ty_s_hu,
        guid    TYPE zabaputil_if_bus_ewm_hu=>ty_guid,
        huident TYPE string,
      END OF ty_s_hu.
    DATA lt_hu      TYPE HASHED TABLE OF ty_s_hu WITH UNIQUE KEY guid.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA ls_item    TYPE zabaputil_if_bus_ewm_hu=>ty_s_huitm.

    CLEAR: quants, messages.

    DATA(lv_bin) = to_upper( condense( bin ) ).
    IF warehouse IS INITIAL OR lv_bin IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_by_bin( EXPORTING iv_lgnum    = warehouse
                                                                   iv_lgpla    = lv_bin
                                                         IMPORTING et_stock    = DATA(lt_stock)
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the handling units on the bin - a quant in one names it as its parent
    zabaputil_cl_bus_factory=>ewm_hu( )->read_by_bin( EXPORTING iv_lgnum    = warehouse
                                                                iv_lgpla    = lv_bin
                                                      IMPORTING et_headers  = DATA(lt_headers)
                                                                ev_is_error = lv_error ).
    IF lv_error = abap_false.
      LOOP AT lt_headers INTO DATA(ls_hu).
        INSERT VALUE #( guid    = ls_hu-guid_hu
                        huident = zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-huident ) ) INTO TABLE lt_hu.
      ENDLOOP.
    ENDIF.

    products_read( lt_stock ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      " a quant has the fields of a handling unit item, but its unit is
      " named UNIT
      " the available stock holds the batch as an id only (BATCHID), so the
      " batch of a quant stays empty
      ls_item = CORRESPONDING #( ls_stock MAPPING meins = unit ).
      DATA(ls_quant) = quant_of_item( ls_item ).
      ls_quant-storage_type = condense( ls_stock-lgtyp ).
      ls_quant-bin          = lv_bin.
      ASSIGN lt_hu[ guid = ls_stock-guid_parent ] TO FIELD-SYMBOL(<ls_parent>).
      IF sy-subrc = 0.
        ls_quant-handling_unit = <ls_parent>-huident.
      ENDIF.
      INSERT ls_quant INTO TABLE quants.
    ENDLOOP.

    SORT quants BY handling_unit product batch.

  ENDMETHOD.

  METHOD is_same_quant.

    result = xsdbool( to_upper( a-bin ) = to_upper( b-bin )
                      AND condense( a-handling_unit ) = condense( b-handling_unit )
                      AND to_upper( a-product ) = to_upper( b-product )
                      AND to_upper( a-batch ) = to_upper( b-batch )
                      AND to_upper( a-stock_type ) = to_upper( b-stock_type ) ).

  ENDMETHOD.

  METHOD monitor_row_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: rows, messages.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_by_product( EXPORTING iv_lgnum    = warehouse
                                                                                iv_matnr    = quant-product
                                                                                iv_charg    = quant-batch
                                                                      IMPORTING et_stock    = DATA(lt_stock)
                                                                                ev_is_error = lv_error
                                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_stock INTO DATA(ls_stock).
      IF is_same_quant( a = quant_of_monitor( ls_stock )
                        b = quant ) = abap_true.
        INSERT ls_stock INTO TABLE rows.
        RETURN.
      ENDIF.
    ENDLOOP.

    INSERT `This stock no longer exists.` INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_ewm_stk_source~serials_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: serials, messages.

    monitor_row_read( EXPORTING warehouse = warehouse
                                quant     = quant
                      IMPORTING rows      = DATA(lt_rows)
                                messages  = messages ).
    IF lt_rows IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_serial_by_bin( EXPORTING iv_lgnum    = warehouse
                                                                          it_stock    = lt_rows
                                                                IMPORTING et_serial   = DATA(lt_serial)
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_serial INTO DATA(ls_serial) WHERE serid IS NOT INITIAL.
      INSERT condense( CONV string( ls_serial-serid ) ) INTO TABLE serials.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_stk_source~issue_post.

    " a stock row with the quantity to scrap and its unit - what the
    " parameter IT_STOCK_SEL of the scrapping service takes
    TYPES BEGIN OF ty_s_scrap.
    INCLUDE TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    TYPES scrap_quantity TYPE p LENGTH 16 DECIMALS 14.
    TYPES unit           TYPE c LENGTH 3.
    TYPES END OF ty_s_scrap.
    DATA lt_scrap   TYPE STANDARD TABLE OF ty_s_scrap WITH EMPTY KEY.
    DATA lt_serid   TYPE zabaputil_if_bus_ewm_stock=>ty_t_serid.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: document, messages, is_error.

    monitor_row_read( EXPORTING warehouse = warehouse
                                quant     = quant
                      IMPORTING rows      = DATA(lt_rows)
                                messages  = messages ).
    IF lt_rows IS INITIAL.
      is_error = abap_true.
      RETURN.
    ENDIF.

    DATA(ls_scrap) = CORRESPONDING ty_s_scrap( lt_rows[ 1 ] ).
    ls_scrap-scrap_quantity = issue-quantity.
    ls_scrap-unit           = quant-unit.
    INSERT ls_scrap INTO TABLE lt_scrap.

    LOOP AT issue-serials INTO DATA(lv_serial).
      INSERT VALUE #( lgnum = ls_scrap-lgnum
                      lgpla = ls_scrap-lgpla
                      matnr = ls_scrap-matnr
                      serid = lv_serial ) INTO TABLE lt_serid.
    ENDLOOP.

    DATA(lv_object) = to_upper( issue-object ).
    zabaputil_cl_bus_factory=>ewm_stock( )->scrap(
      EXPORTING iv_lgnum       = warehouse
                it_stock       = lt_scrap
                it_serid       = lt_serid
                iv_nwmloc      = COND string( WHEN issue-target = zcerp_if_ewm_stk_source=>c_target-location
                                              THEN lv_object )
                iv_acc_cat     = COND string( WHEN issue-target = zcerp_if_ewm_stk_source=>c_target-cost_center
                                              THEN c_account-cost_center )
                iv_acc_obj_ext = COND string( WHEN issue-target = zcerp_if_ewm_stk_source=>c_target-cost_center
                                              THEN lv_object )
                iv_itemtext    = issue-text
                iv_commit      = abap_true
      IMPORTING ev_tanum       = document
                ev_is_error    = is_error
                et_bapiret     = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      INSERT |Warehouse document { document }: { quant-product } posted out.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD quant_of_monitor.

    result = VALUE #(
        storage_type  = condense( row-lgtyp )
        bin           = condense( row-lgpla )
        handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( row-huident )
        product       = zabaputil_cl_util_util_context=>conv_alpha_out( row-matnr )
        description   = condense( row-maktx )
        batch         = condense( row-charg )
        stock_type    = condense( row-cat )
        owner         = zabaputil_cl_util_util_context=>conv_alpha_out( row-owner )
        best_before   = row-vfdat
        quantity      = row-quan
        unit          = condense( row-meins ) ).

  ENDMETHOD.

  METHOD quant_of_item.

    result = VALUE #(
        batch       = condense( row-charg )
        stock_type  = condense( row-cat )
        owner       = zabaputil_cl_util_util_context=>conv_alpha_out( row-owner )
        best_before = row-vfdat
        quantity    = row-quan
        unit        = condense( row-meins ) ).

    " number and text of the product, as products_read( ) found them
    READ TABLE mt_product INTO DATA(ls_product) WITH TABLE KEY matid = row-matid.
    IF sy-subrc = 0.
      result-product     = ls_product-matnr.
      result-description = ls_product-maktx.
    ENDIF.

  ENDMETHOD.

  METHOD products_read.

    IF rows IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = rows
                                                           IMPORTING et_product = DATA(lt_product) ).
    " a product read before stays as it is
    LOOP AT lt_product INTO DATA(ls_product).
      INSERT ls_product INTO TABLE mt_product.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
