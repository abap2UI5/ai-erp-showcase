"! The warehouse of the EWM apps of mobile-sdk - "Stock information"
"! (z2ui5_cl_mob_ewm_stock_info) and "Move handling unit"
"! (z2ui5_cl_mob_ewm_hu_move) - as EWM answers it, through business-api
"! only. It implements their backend (z2ui5_if_mob_ewm_backend) and the
"! stock quant by quant (z2ui5_if_mob_ewm_stock), so the stock information
"! shows the stock that lies loose on a bin and every product of a
"! handling unit.
"! <ul>
"! <li>a bin: zabaputil_if_bus_ewm_stock=>read_bin; its stock and its
"! handling units as the stock app reads them (zcerp_cl_ewm_stk_source_live),
"! an empty handling unit from zabaputil_if_bus_ewm_hu=>read_by_bin</li>
"! <li>a handling unit: its header (zabaputil_if_bus_ewm_hu=>read) says
"! the bin, its items come from the stock app</li>
"! <li>a product: its number and text by its id
"! (zabaputil_if_bus_ewm_stock=>read_product_id, read_product), its stock
"! from the stock app</li>
"! </ul>
"! Handling units and products are given without leading zeros, bins and
"! products in upper case, quantities in plain notation.
"!
"! The move is what is set up for this system:
"! <ul>
"! <li>the warehouse process type of the task is the value PROCESS_TYPE
"! of the process MOVE_HU (z2ui5_if_mob_settings, on a system the table
"! zcerp_ewm_mob_par) - a process type that moves a handling unit with
"! immediate confirmation. Without it nothing is posted.</li>
"! <li>one task, created and confirmed in one call with one COMMIT
"! (zabaputil_if_bus_ewm_wt=>create_hu with SQUIT) - a separate confirm
"! would be a second LUW and could leave an open task behind</li>
"! <li>safe to call twice: the warehouse says whether an attempt went
"! through - a handling unit on the destination bin already is not moved
"! again, the confirmed task that took it there is returned
"! (read_confirmed_list); a handling unit with an open task gets no second
"! one (read_by_source_hu). The attempt id itself is not needed for it.</li>
"! </ul>
"! Every read is fresh; the texts of the products read are kept in the
"! instance - the host creates it per roundtrip. Nothing of it has run on
"! an ERP system.
CLASS zcerp_cl_ewm_mob_sdk_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_ewm_backend.
    INTERFACES z2ui5_if_mob_ewm_stock.

    "! @parameter io_settings | where the warehouse process type of a move
    "!                          is set up - not supplied:
    "!                          zcerp_cl_ewm_mob_settings (the tables of the setup)
    METHODS constructor
      IMPORTING
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_text,
        product TYPE string,
        text    TYPE string,
      END OF ty_s_text.

    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mo_source   TYPE REF TO zcerp_if_ewm_stk_source.
    " the texts of the products read so far
    DATA mt_text     TYPE STANDARD TABLE OF ty_s_text WITH EMPTY KEY.

    " the header of a handling unit - initial: it is not found
    METHODS header_read
      IMPORTING
        iv_warehouse  TYPE string
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.

    " the quants of the stock app: on a bin, in a handling unit or of a
    " product - the first of them that is given
    METHODS quants_read
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string OPTIONAL
        iv_hu         TYPE string OPTIONAL
        iv_product    TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_ewm_stock=>ty_t_stock
      RAISING
        z2ui5_cx_mob_error.

    " the confirmed task that took the handling unit to the bin - initial:
    " none is found
    METHODS task_of_move
      IMPORTING
        iv_warehouse  TYPE string
        is_header     TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " a handling unit or a product as the worker knows it
    METHODS external
      IMPORTING
        iv_value      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " the first error message of a business-api call, as an exception
    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        it_message TYPE string_table OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_sdk_backend IMPLEMENTATION.

  METHOD constructor.

    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.
    mo_source = NEW zcerp_cl_ewm_stk_source_live( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_ewm_backend~bin_exists.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_bin( EXPORTING iv_lgnum    = to_upper( condense( iv_warehouse ) )
                                                                iv_lgpla    = to_upper( condense( iv_bin ) )
                                                      IMPORTING es_bin      = DATA(ls_bin)
                                                                ev_is_error = DATA(lv_is_error) ).
    result = xsdbool( lv_is_error = abap_false AND ls_bin IS NOT INITIAL ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_ewm_backend~product_text.

    DATA(lv_product) = to_upper( condense( iv_product ) ).
    IF lv_product IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE mt_text INTO DATA(ls_text) WITH KEY product = lv_product.
    IF sy-subrc = 0.
      result = ls_text-text.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr    = lv_product
                                                             IMPORTING ev_matid    = DATA(lv_matid)
                                                                       ev_is_error = DATA(lv_is_error) ).
    IF lv_is_error = abap_false AND lv_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_product( EXPORTING iv_matid    = lv_matid
                                                            IMPORTING ev_matnr    = DATA(lv_matnr)
                                                                      ev_text     = DATA(lv_text)
                                                                      ev_is_error = lv_is_error ).
      " a product without a text is known all the same: its number stands for it
      result = COND #( WHEN lv_is_error = abap_true THEN ``
                       WHEN lv_text IS NOT INITIAL THEN condense( lv_text )
                       WHEN lv_matnr IS NOT INITIAL THEN external( lv_matnr )
                       ELSE lv_product ).
    ENDIF.
    " not known is kept as well: it is not asked for again
    INSERT VALUE #( product = lv_product
                    text    = result ) INTO TABLE mt_text.

  ENDMETHOD.

  METHOD z2ui5_if_mob_ewm_backend~hu_read.

    DATA(lv_warehouse) = to_upper( condense( iv_warehouse ) ).
    DATA(ls_header) = header_read( iv_warehouse = lv_warehouse
                                   iv_hu        = condense( iv_hu ) ).
    IF ls_header-huident IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( hu  = external( ls_header-huident )
                      bin = to_upper( condense( ls_header-lgpla ) ) ).
    " the first product it holds - z2ui5_if_mob_ewm_stock has them all
    DATA(lt_stock) = quants_read( iv_warehouse = lv_warehouse
                                  iv_hu        = result-hu ).
    READ TABLE lt_stock INTO DATA(ls_stock) INDEX 1.
    IF sy-subrc = 0.
      result-product  = ls_stock-product.
      result-quantity = ls_stock-quantity.
      result-unit     = ls_stock-unit.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_ewm_backend~hus_where.

    DATA(lv_warehouse) = to_upper( condense( iv_warehouse ) ).
    DATA(lv_bin)       = to_upper( condense( iv_bin ) ).
    DATA(lv_product)   = to_upper( condense( iv_product ) ).
    IF lv_bin IS INITIAL AND lv_product IS INITIAL.
      " not the whole warehouse
      RETURN.
    ENDIF.

    " one row per product of a handling unit
    LOOP AT quants_read( iv_warehouse = lv_warehouse
                         iv_bin       = lv_bin
                         iv_product   = lv_product ) INTO DATA(ls_stock) WHERE hu IS NOT INITIAL.
      INSERT CORRESPONDING z2ui5_if_mob_ewm_backend=>ty_s_hu( ls_stock ) INTO TABLE result.
    ENDLOOP.
    IF lv_product IS NOT INITIAL.
      RETURN.
    ENDIF.

    " a handling unit that holds nothing is on the bin all the same
    zabaputil_cl_bus_factory=>ewm_hu( )->read_by_bin( EXPORTING iv_lgnum    = lv_warehouse
                                                                iv_lgpla    = lv_bin
                                                      IMPORTING et_headers  = DATA(lt_header)
                                                                ev_is_error = DATA(lv_is_error)
                                                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_is_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The handling units on bin { lv_bin } could not be read| ).
    ENDIF.
    LOOP AT lt_header INTO DATA(ls_header) WHERE huident IS NOT INITIAL.
      DATA(lv_hu) = external( ls_header-huident ).
      IF NOT line_exists( result[ hu = lv_hu ] ).
        INSERT VALUE #( hu  = lv_hu
                        bin = lv_bin ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_ewm_stock~stock_where.

    result = quants_read( iv_warehouse = to_upper( condense( iv_warehouse ) )
                          iv_bin       = to_upper( condense( iv_bin ) )
                          iv_hu        = condense( iv_hu )
                          iv_product   = to_upper( condense( iv_product ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_ewm_backend~hu_move.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(lv_warehouse) = to_upper( condense( iv_warehouse ) ).
    DATA(lv_hu)        = condense( iv_hu ).
    DATA(lv_bin)       = to_upper( condense( iv_bin ) ).

    DATA(ls_header) = header_read( iv_warehouse = lv_warehouse
                                   iv_hu        = lv_hu ).
    IF ls_header-huident IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Handling unit { lv_hu } is not known in warehouse { lv_warehouse } - nothing posted|.
    ENDIF.

    " 1. on the destination bin: moved already, by an earlier attempt or
    " by someone else - the task that took it there
    IF to_upper( condense( ls_header-lgpla ) ) = lv_bin.
      result = task_of_move( iv_warehouse = lv_warehouse
                             is_header    = ls_header ).
      IF result IS INITIAL.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Handling unit { lv_hu } already is on bin { lv_bin } - nothing posted|.
      ENDIF.
      RETURN.
    ENDIF.

    " 2. an open task: someone else moves it already
    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_source_hu( EXPORTING iv_lgnum    = lv_warehouse
                                                                      iv_huident  = ls_header-huident
                                                            IMPORTING et_tasks    = DATA(lt_task)
                                                                      ev_is_error = DATA(lv_is_error)
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_is_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The open tasks of handling unit { lv_hu } could not be read - nothing posted| ).
    ENDIF.
    READ TABLE lt_task INTO DATA(ls_task) INDEX 1.
    IF sy-subrc = 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Handling unit { lv_hu } has the open warehouse task { zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-tanum ) } |
              && |to bin { condense( ls_task-nlpla ) } - no second task created|.
    ENDIF.

    " 3. the warehouse process type of this warehouse
    DATA(lv_process_type) = mo_settings->get_parameter( iv_warehouse = lv_warehouse
                                                        iv_process   = z2ui5_cl_mob_ewm_hu_move=>c_id
                                                        iv_name      = z2ui5_if_mob_settings=>c_parameter-process_type ).
    IF lv_process_type IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |No warehouse process type is set up for moving handling units in warehouse { lv_warehouse } - nothing posted|.
    ENDIF.

    " 4. created and confirmed in ONE call with ONE commit
    zabaputil_cl_bus_factory=>ewm_wt( )->create_hu( EXPORTING iv_lgnum    = lv_warehouse
                                                              iv_huident  = ls_header-huident
                                                              iv_procty   = lv_process_type
                                                              iv_nlpla    = lv_bin
                                                              iv_squit    = abap_true
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_tanum    = DATA(lv_task)
                                                              ev_is_error = lv_is_error
                                                              et_bapiret  = lt_bapiret ).
    IF lv_is_error = abap_true OR lv_task IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Handling unit { lv_hu } was not moved| ).
    ENDIF.
    result = zabaputil_cl_util_util_context=>conv_alpha_out( lv_task ).

  ENDMETHOD.

  METHOD header_read.

    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum   = iv_warehouse
                                                         iv_huident = iv_hu
                                               IMPORTING es_header  = result ).
    " "not found" comes as an initial header, with or without an error

  ENDMETHOD.

  METHOD quants_read.

    DATA lt_quant   TYPE zcerp_if_ewm_stk_source=>ty_t_quant.
    DATA lt_message TYPE string_table.

    IF iv_hu IS NOT INITIAL.
      mo_source->hu_read( EXPORTING warehouse     = iv_warehouse
                                    handling_unit = iv_hu
                          IMPORTING quants        = lt_quant
                                    messages      = lt_message ).
    ELSEIF iv_product IS NOT INITIAL.
      mo_source->product_read( EXPORTING warehouse = iv_warehouse
                                         product   = iv_product
                               IMPORTING quants    = lt_quant
                                         messages  = lt_message ).
    ELSEIF iv_bin IS NOT INITIAL.
      mo_source->bin_read( EXPORTING warehouse = iv_warehouse
                                     bin       = iv_bin
                           IMPORTING quants    = lt_quant
                                     messages  = lt_message ).
    ELSE.
      RETURN.
    ENDIF.
    IF lt_message IS NOT INITIAL.
      fail( it_message = lt_message
            iv_what    = `The stock could not be read` ).
    ENDIF.

    LOOP AT lt_quant INTO DATA(ls_quant) WHERE product IS NOT INITIAL.
      DATA(ls_stock) = VALUE z2ui5_if_mob_ewm_stock=>ty_s_stock(
          bin      = to_upper( condense( ls_quant-bin ) )
          hu       = external( ls_quant-handling_unit )
          product  = external( ls_quant-product )
          " 12.500 is shown as 12.5
          quantity = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_quant-quantity
                                                                                  sep_decimal = '.' )
          unit     = condense( ls_quant-unit ) ).
      " a product asked for on a bin: the stock of the bin only
      IF iv_bin IS NOT INITIAL AND ls_stock-bin <> iv_bin.
        CONTINUE.
      ENDIF.
      INSERT ls_stock INTO TABLE result.
      " the text comes along - product_text( ) need not ask for it
      IF ls_quant-description IS NOT INITIAL AND NOT line_exists( mt_text[ product = ls_stock-product ] ).
        INSERT VALUE #( product = ls_stock-product
                        text    = condense( ls_quant-description ) ) INTO TABLE mt_text.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD task_of_move.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_wt( )->read_confirmed_list(
      EXPORTING iv_lgnum    = iv_warehouse
                it_vlenr    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = is_header-huident ) )
                it_nlpla    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = is_header-lgpla ) )
      IMPORTING et_data     = DATA(lt_task)
                ev_is_error = DATA(lv_is_error)
                et_bapiret  = lt_bapiret ).
    IF lv_is_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The tasks of handling unit { external( is_header-huident ) } could not be read| ).
    ENDIF.

    " the latest of them
    SORT lt_task BY tanum DESCENDING.
    READ TABLE lt_task INTO DATA(ls_task) INDEX 1.
    IF sy-subrc = 0.
      result = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-tanum ).
    ENDIF.

  ENDMETHOD.

  METHOD external.

    result = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( condense( iv_value ) ) ).

  ENDMETHOD.

  METHOD fail.

    DATA lv_text TYPE string.

    LOOP AT it_bapiret INTO DATA(ls_bapiret) WHERE type CA 'EAX'.
      lv_text = ls_bapiret-message.
      EXIT.
    ENDLOOP.
    IF lv_text IS INITIAL.
      lv_text = VALUE #( it_message[ 1 ] OPTIONAL ).
    ENDIF.
    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = COND string( WHEN lv_text IS INITIAL THEN iv_what ELSE |{ iv_what }: { lv_text }| ).

  ENDMETHOD.

ENDCLASS.
