"! <p class="shorttext synchronized" lang="en">Mobile SDK apps EWM - stock information</p>
"!
"! A query: one step that takes a bin, a handling unit or a product and
"! shows what is there - no posting. The process is its own step; every
"! line that names a bin, a handling unit or a product can be tapped. What
"! it shows comes from the warehouse system of the application
"! (z2ui5_if_mob_ewm_backend).
"! <ul>
"! <li>a bin: what lies on it, handling unit by handling unit - an empty
"! handling unit as well</li>
"! <li>a handling unit: the bin it is on and its content</li>
"! <li>a product: the handling units that hold it</li>
"! </ul>
"! A backend that implements z2ui5_if_mob_ewm_stock as well is asked for
"! the stock quant by quant: a bin and a product then show the stock that
"! lies loose, and a handling unit every product it holds.
"!
"! An answer shows at most c_max_lines lines - they are for a phone screen
"! - and a last line says how many there were.
CLASS z2ui5_cl_mob_ewm_stock_info DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_step.

    CONSTANTS c_id TYPE string VALUE `STOCK_INFO`.

    "! at most this many lines are shown for one query
    CONSTANTS c_max_lines TYPE i VALUE 500.

    "! @parameter io_backend | the warehouse; when it implements
    "!                         z2ui5_if_mob_ewm_stock as well, the stock is
    "!                         shown quant by quant
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO z2ui5_if_mob_ewm_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_text,
        product TYPE string,
        text    TYPE string,
      END OF ty_s_text.

    DATA mo_backend TYPE REF TO z2ui5_if_mob_ewm_backend.
    " the stock quant by quant - not bound: the backend knows handling
    " units only
    DATA mo_stock   TYPE REF TO z2ui5_if_mob_ewm_stock.
    " the answer of this roundtrip
    DATA mt_display TYPE z2ui5_if_mob_types=>ty_t_display.
    " the texts of the products read so far
    DATA mt_text    TYPE STANDARD TABLE OF ty_s_text WITH EMPTY KEY.

    " initial: the bin is not known
    METHODS answer_bin
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display
      RAISING
        z2ui5_cx_mob_error.

    " initial: the handling unit is not known
    METHODS answer_hu
      IMPORTING
        iv_warehouse  TYPE string
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display
      RAISING
        z2ui5_cx_mob_error.

    " initial: the product is not known
    METHODS answer_product
      IMPORTING
        iv_warehouse  TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display
      RAISING
        z2ui5_cx_mob_error.

    " the stock of handling units as quants - a row without a product is
    " an empty handling unit, no stock
    METHODS quants_of_hus
      IMPORTING
        it_hu         TYPE z2ui5_if_mob_ewm_backend=>ty_t_hu
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_ewm_stock=>ty_t_stock.

    " the line of one quant of a bin or a product; a loose quant links to
    " iv_loose_link: the product on a bin, the bin of a product
    METHODS quant_line
      IMPORTING
        iv_group      TYPE string
        is_stock      TYPE z2ui5_if_mob_ewm_stock=>ty_s_stock
        iv_loose_link TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_display.

    " the text of a product, read once - the product itself when it has none
    METHODS text
      IMPORTING
        iv_warehouse  TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " drops the lines beyond c_max_lines and says so
    METHODS cap
      CHANGING
        ct_display TYPE z2ui5_if_mob_types=>ty_t_display.

ENDCLASS.


CLASS z2ui5_cl_mob_ewm_stock_info IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF io_backend IS INSTANCE OF z2ui5_if_mob_ewm_stock.
      mo_stock = CAST #( io_backend ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id             = c_id
                      title          = `Stock information`
                      kind           = z2ui5_if_mob_types=>c_process_kind-info
                      needs_resource = abap_false
                      area           = z2ui5_if_mob_ewm_backend=>c_area
                      sort           = 10 ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = VALUE #( ( me ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " a query has no work to fetch
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    IF mt_display IS INITIAL.
      result-is_error = abap_true.
      INSERT `Scan a bin, a handling unit or a product` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    result-t_display = mt_display.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = `QUERY`
                      instruction = `Scan a bin, a handling unit or a product`
                      label       = `Bin, handling unit or product`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                             ( z2ui5_if_mob_types=>c_kind-hu )
                                             ( z2ui5_if_mob_types=>c_kind-product ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA lv_what TYPE string.

    CLEAR mt_display.
    DATA(lv_value)     = to_upper( condense( is_token-value ) ).
    DATA(lv_warehouse) = is_context-warehouse.
    IF lv_value IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Nothing was scanned` ).
      RETURN.
    ENDIF.

    CASE is_token-kind.
      WHEN z2ui5_if_mob_types=>c_kind-bin.
        lv_what    = |Bin { lv_value }|.
        mt_display = answer_bin( iv_warehouse = lv_warehouse
                                 iv_bin       = lv_value ).
      WHEN z2ui5_if_mob_types=>c_kind-hu.
        lv_what    = |Handling unit { lv_value }|.
        mt_display = answer_hu( iv_warehouse = lv_warehouse
                                iv_hu        = lv_value ).
      WHEN z2ui5_if_mob_types=>c_kind-product.
        lv_what    = |Product { lv_value }|.
        mt_display = answer_product( iv_warehouse = lv_warehouse
                                     iv_product   = lv_value ).
    ENDCASE.

    IF mt_display IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = COND #( WHEN lv_what IS INITIAL
                                          THEN |{ lv_value } is not a bin, a handling unit or a product|
                                          ELSE |{ lv_what } is not known in warehouse { lv_warehouse }| ) ).
      RETURN.
    ENDIF.
    cap( CHANGING ct_display = mt_display ).
    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = lv_value ).

  ENDMETHOD.

  METHOD answer_bin.

    IF mo_backend->bin_exists( iv_warehouse = iv_warehouse
                               iv_bin       = iv_bin ) = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_group) = |Bin { iv_bin }|.
    DATA(lt_hu)    = mo_backend->hus_where( iv_warehouse = iv_warehouse
                                            iv_bin       = iv_bin ).
    DATA(lt_stock) = COND #( WHEN mo_stock IS BOUND
                             THEN mo_stock->stock_where( iv_warehouse = iv_warehouse
                                                         iv_bin       = iv_bin )
                             ELSE quants_of_hus( lt_hu ) ).

    LOOP AT lt_stock INTO DATA(ls_stock).
      INSERT quant_line( iv_group      = lv_group
                         is_stock      = ls_stock
                         iv_loose_link = z2ui5_if_mob_types=>c_kind-product ) INTO TABLE result.
    ENDLOOP.

    " a handling unit that holds nothing is on the bin all the same
    LOOP AT lt_hu INTO DATA(ls_hu) WHERE hu IS NOT INITIAL.
      IF NOT line_exists( lt_stock[ hu = ls_hu-hu ] ).
        INSERT VALUE #( group      = lv_group
                        label      = |Handling unit { ls_hu-hu } on { iv_bin }|
                        value      = `empty`
                        link_kind  = z2ui5_if_mob_types=>c_kind-hu
                        link_value = ls_hu-hu ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

    IF result IS INITIAL.
      result = VALUE #( ( group = lv_group
                          label = `The bin is empty` ) ).
    ENDIF.

  ENDMETHOD.

  METHOD answer_hu.

    DATA(ls_hu) = mo_backend->hu_read( iv_warehouse = iv_warehouse
                                       iv_hu        = iv_hu ).
    IF ls_hu-hu IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_group) = |Handling unit { ls_hu-hu }|.
    IF ls_hu-bin IS INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `Bin`
                      value = `on no bin` ) INTO TABLE result.
    ELSE.
      INSERT VALUE #( group      = lv_group
                      label      = `Bin`
                      value      = ls_hu-bin
                      link_kind  = z2ui5_if_mob_types=>c_kind-bin
                      link_value = ls_hu-bin ) INTO TABLE result.
    ENDIF.

    DATA(lt_stock) = COND #( WHEN mo_stock IS BOUND
                             THEN mo_stock->stock_where( iv_warehouse = iv_warehouse
                                                         iv_hu        = ls_hu-hu )
                             ELSE quants_of_hus( VALUE #( ( ls_hu ) ) ) ).
    IF lt_stock IS INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `The handling unit is empty` ) INTO TABLE result.
      RETURN.
    ENDIF.

    LOOP AT lt_stock INTO DATA(ls_stock).
      INSERT VALUE #( group      = lv_group
                      label      = text( iv_warehouse = iv_warehouse
                                         iv_product   = ls_stock-product )
                      value      = |{ ls_stock-product } { ls_stock-quantity }|
                      unit       = ls_stock-unit
                      link_kind  = z2ui5_if_mob_types=>c_kind-product
                      link_value = ls_stock-product ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD answer_product.

    DATA(lv_text) = mo_backend->product_text( iv_warehouse = iv_warehouse
                                              iv_product   = iv_product ).
    IF lv_text IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( product = iv_product
                    text    = lv_text ) INTO TABLE mt_text.

    DATA(lv_group) = |{ iv_product } - { lv_text }|.
    DATA(lt_stock) = COND #( WHEN mo_stock IS BOUND
                             THEN mo_stock->stock_where( iv_warehouse = iv_warehouse
                                                         iv_product   = iv_product )
                             ELSE quants_of_hus( mo_backend->hus_where( iv_warehouse = iv_warehouse
                                                                        iv_product   = iv_product ) ) ).

    LOOP AT lt_stock INTO DATA(ls_stock).
      INSERT quant_line( iv_group      = lv_group
                         is_stock      = ls_stock
                         iv_loose_link = z2ui5_if_mob_types=>c_kind-bin ) INTO TABLE result.
    ENDLOOP.

    IF result IS INITIAL.
      result = VALUE #( ( group = lv_group
                          label = COND #( WHEN mo_stock IS BOUND
                                          THEN |No stock of the product in warehouse { iv_warehouse }|
                                          ELSE `No handling unit holds the product` ) ) ).
    ENDIF.

  ENDMETHOD.

  METHOD quants_of_hus.

    LOOP AT it_hu INTO DATA(ls_hu) WHERE product IS NOT INITIAL.
      INSERT VALUE #( bin      = ls_hu-bin
                      hu       = ls_hu-hu
                      product  = ls_hu-product
                      quantity = ls_hu-quantity
                      unit     = ls_hu-unit ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD quant_line.

    result = VALUE #( group = iv_group
                      value = |{ is_stock-product } { is_stock-quantity }|
                      unit  = is_stock-unit ).
    IF is_stock-hu IS NOT INITIAL.
      result-label      = COND #( WHEN is_stock-bin IS INITIAL
                                  THEN |Handling unit { is_stock-hu }|
                                  ELSE |Handling unit { is_stock-hu } on { is_stock-bin }| ).
      result-link_kind  = z2ui5_if_mob_types=>c_kind-hu.
      result-link_value = is_stock-hu.
      RETURN.
    ENDIF.

    result-label      = |Loose on { is_stock-bin }|.
    result-link_kind  = iv_loose_link.
    result-link_value = COND #( WHEN iv_loose_link = z2ui5_if_mob_types=>c_kind-bin
                                THEN is_stock-bin
                                ELSE is_stock-product ).

  ENDMETHOD.

  METHOD text.

    READ TABLE mt_text INTO DATA(ls_text) WITH KEY product = iv_product.
    IF sy-subrc <> 0.
      ls_text = VALUE #( product = iv_product
                         text    = mo_backend->product_text( iv_warehouse = iv_warehouse
                                                             iv_product   = iv_product ) ).
      INSERT ls_text INTO TABLE mt_text.
    ENDIF.
    result = COND #( WHEN ls_text-text IS INITIAL THEN iv_product ELSE ls_text-text ).

  ENDMETHOD.

  METHOD cap.

    DATA(lv_count) = lines( ct_display ).
    IF lv_count <= c_max_lines.
      RETURN.
    ENDIF.
    DATA(lv_group) = ct_display[ 1 ]-group.
    DATA(lv_from)  = c_max_lines + 1.
    DELETE ct_display FROM lv_from TO lv_count.
    INSERT VALUE #( group = lv_group
                    label = |Only the first { c_max_lines } of { lv_count } lines are shown| ) INTO TABLE ct_display.

  ENDMETHOD.

ENDCLASS.
