"! Mock of zabaputil_if_bus_ewm_dlv
CLASS zabaputil_cl_bus_ewm_dlv_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_dlv.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The items of the inbound deliveries with what is put away and their status: what was
    "! received and still lies in a handling unit of the delivery on an interim storage type
    "! (9...: goods receipt zone, doors) is not put away yet
    CLASS-METHODS inb_items_status
      IMPORTING
        is_ewm        TYPE zabaputil_cl_bus_mock=>ty_s_ewm
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whritem_in.

    "! The status of quantities: 1 nothing, 2 a part, 9 all
    CLASS-METHODS inb_status
      IMPORTING
        iv_done       TYPE zabaputil_cl_bus_mock=>ty_ewm_quan
        iv_total      TYPE zabaputil_cl_bus_mock=>ty_ewm_quan
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_dlv=>ty_s_whritem_in-stat_gr.

    "! A component of a row given by name - initial when the row has none
    CLASS-METHODS component_get
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The value of a status of a delivery - initial: the delivery does not carry it
    METHODS status_get
      IMPORTING
        is_ewm        TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        iv_docid      TYPE zabaputil_if_bus_ewm_hu=>ty_guid
        iv_type       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_dlv_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ewm_dlv~query_by_docno.

    DATA ls_header TYPE zabaputil_if_bus_ewm_dlv=>ty_s_dlv_header.
    DATA ls_item   TYPE zabaputil_if_bus_ewm_dlv=>ty_s_dlv_item.
    DATA lv_doccat TYPE c LENGTH 3.

    CLEAR: et_headers, et_items, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_doccat = iv_doccat.
    " a delivery that does not exist is no error: it is not in the result
    LOOP AT it_docno INTO DATA(lv_docno).
      lv_docno = zabaputil_cl_bus_mock=>plain( lv_docno ).
      IF lv_docno IS INITIAL.
        CONTINUE.
      ENDIF.
      LOOP AT ls_ewm-t_dlv_header INTO DATA(ls_dlv) WHERE doccat = lv_doccat.
        IF zabaputil_cl_bus_mock=>plain( ls_dlv-docno ) <> lv_docno OR line_exists( et_headers[ docid = ls_dlv-docid ] ).
          CONTINUE.
        ENDIF.
        CLEAR ls_header.
        MOVE-CORRESPONDING ls_dlv TO ls_header.
        INSERT ls_header INTO TABLE et_headers.
        LOOP AT ls_ewm-t_dlv_item INTO DATA(ls_dlv_item) WHERE docid = ls_dlv-docid.
          CLEAR ls_item.
          MOVE-CORRESPONDING ls_dlv_item TO ls_item.
          INSERT ls_item INTO TABLE et_items.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~query_by_docid.

    CLEAR: et_headers, et_items, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `query_by_docid( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~query_by_selection.

    CLEAR: et_headers, et_items, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `query_by_selection( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_monitor_headers.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_monitor_headers( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_monitor_items.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_monitor_items( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_out_headers_list.

    DATA ls_header TYPE zabaputil_if_bus_ewm_dlv=>ty_s_proch_o.

    CLEAR: et_data, ev_is_error, et_bapiret.

    " the ranges by field name see the row of the mock: it has the warehouse number
    " (WHNO), the ship-to party and the goods issue date the public type does not carry
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_dlv_header INTO DATA(ls_dlv).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_dlv-docid
                                             it_range = it_docid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_dlv-docno
                                                 it_range = it_docno ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_dlv
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      CLEAR ls_header.
      MOVE-CORRESPONDING ls_dlv TO ls_header.
      INSERT ls_header INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_out_items_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_dlv_item INTO DATA(ls_item).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-docid
                                             it_range = it_docid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-itemid
                                                 it_range = it_itemid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-docno
                                                 it_range = it_docno ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-doccat
                                                 it_range = it_doccat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_item
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_item INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_in_headers_list.

    DATA ls_header TYPE zabaputil_if_bus_ewm_dlv=>ty_s_proch_i.

    CLEAR: et_data, ev_is_error, et_bapiret.

    " the ranges by field name see the row of the mock: it has the warehouse number
    " (WHNO), the ship-from party and the dates the public type does not carry
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_inb_header INTO DATA(ls_dlv).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_dlv-docid
                                             it_range = it_docid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_dlv-docno
                                                 it_range = it_docno ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_dlv
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      CLEAR ls_header.
      MOVE-CORRESPONDING ls_dlv TO ls_header.
      INSERT ls_header INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_in_items_list.

    DATA ls_data TYPE zabaputil_if_bus_ewm_dlv=>ty_s_proci_i.

    CLEAR: et_data, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_inb_item INTO DATA(ls_item).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-docid
                                             it_range = it_docid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-itemid
                                                 it_range = it_itemid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-docno
                                                 it_range = it_docno ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-doccat
                                                 it_range = it_doccat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_item
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      CLEAR ls_data.
      MOVE-CORRESPONDING ls_item TO ls_data.
      ls_data-stock_category = 'F2'.
      ls_data-stock_owner    = '1000'.
      INSERT ls_data INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_in_monitor_headers.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lt_stat  TYPE string_table.

    CLEAR: et_data, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(lt_item) = inb_items_status( ls_ewm ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).

    LOOP AT ls_ewm-t_inb_header INTO DATA(ls_header) WHERE whno = lv_lgnum.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_header-docno
                                             it_range = it_docno ) = abap_false.
        CONTINUE.
      ENDIF.
      " the status of the header from those of its items: all done, nothing, or a part
      CLEAR: ls_header-stat_gr, ls_header-stat_putaway.
      DO 2 TIMES.
        DATA(lv_pass) = sy-index.
        CLEAR lt_stat.
        LOOP AT lt_item INTO DATA(ls_item) WHERE docid = ls_header-docid.
          INSERT COND string( WHEN lv_pass = 1 THEN ls_item-stat_gr ELSE ls_item-stat_putaway ) INTO TABLE lt_stat.
        ENDLOOP.
        SORT lt_stat.
        DELETE ADJACENT DUPLICATES FROM lt_stat.
        DATA(lv_stat) = COND string( WHEN lt_stat IS INITIAL THEN `1`
                                     WHEN lines( lt_stat ) = 1 THEN lt_stat[ 1 ]
                                     ELSE `2` ).
        IF lv_pass = 1.
          ls_header-stat_gr = lv_stat.
        ELSE.
          ls_header-stat_putaway = lv_stat.
        ENDIF.
      ENDDO.
      IF zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_header
                                              it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_header INTO TABLE et_data.
    ENDLOOP.
    SORT et_data BY tst_planned docno.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_in_monitor_items.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_data, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).

    LOOP AT inb_items_status( ls_ewm ) INTO DATA(ls_item).
      IF NOT line_exists( ls_ewm-t_inb_header[ docid = ls_item-docid
                                               whno  = lv_lgnum ] )
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_item-docno
                                                 it_range = it_docno ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_item INTO TABLE et_data.
    ENDLOOP.
    SORT et_data BY docno itemno.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~post_goods_receipt.

    TYPES:
      BEGIN OF ty_s_receipt,
        tabix   TYPE i,
        qty     TYPE zabaputil_cl_bus_mock=>ty_ewm_quan,
        uom     TYPE c LENGTH 3,
        batchno TYPE c LENGTH 10,
        huident TYPE string,
      END OF ty_s_receipt.
    DATA lt_receipt TYPE STANDARD TABLE OF ty_s_receipt WITH EMPTY KEY.
    DATA ls_receipt TYPE ty_s_receipt.
    DATA ls_quant   TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_lgnum   TYPE c LENGTH 4.
    DATA lv_count   TYPE i.
    DATA lv_open    TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    FIELD-SYMBOLS <ls_row>  TYPE any.
    FIELD-SYMBOLS <ls_item> TYPE zabaputil_if_bus_ewm_dlv=>ty_s_whritem_in.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(lv_docno) = zabaputil_cl_bus_mock=>plain( iv_docno ).

    DATA(ls_header) = VALUE zabaputil_if_bus_ewm_dlv=>ty_s_whrhead_in( ).
    LOOP AT ls_ewm-t_inb_header INTO DATA(ls_found) WHERE whno = lv_lgnum.
      IF zabaputil_cl_bus_mock=>plain( ls_found-docno ) = lv_docno.
        ls_header = ls_found.
      ENDIF.
    ENDLOOP.
    IF ls_header IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Inbound delivery { lv_docno } does not exist in warehouse { lv_lgnum }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item to receive given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " every row is checked before anything is posted
    LOOP AT it_item ASSIGNING <ls_row>.
      IF ls_header IS INITIAL.
        EXIT.
      ENDIF.
      DATA(lv_itemno) = zabaputil_cl_bus_mock=>plain( component_get( is_row  = <ls_row>
                                                                     iv_name = `ITEMNO` ) ).
      CLEAR ls_receipt.
      LOOP AT ls_ewm-t_inb_item ASSIGNING <ls_item> WHERE docid = ls_header-docid.
        IF zabaputil_cl_bus_mock=>plain( <ls_item>-itemno ) = lv_itemno.
          ls_receipt-tabix = sy-tabix.
        ENDIF.
      ENDLOOP.
      IF ls_receipt-tabix = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_itemno } does not exist in delivery { lv_docno }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      READ TABLE ls_ewm-t_inb_item ASSIGNING <ls_item> INDEX ls_receipt-tabix.
      TRY.
          ls_receipt-qty = component_get( is_row  = <ls_row>
                                          iv_name = `QTY` ).
        CATCH cx_sy_conversion_error.
          CLEAR ls_receipt-qty.
      ENDTRY.
      ls_receipt-uom     = to_upper( component_get( is_row  = <ls_row>
                                                    iv_name = `UOM` ) ).
      ls_receipt-batchno = to_upper( component_get( is_row  = <ls_row>
                                                    iv_name = `BATCHNO` ) ).
      ls_receipt-huident = zabaputil_cl_bus_mock=>plain( component_get( is_row  = <ls_row>
                                                                        iv_name = `HUIDENT` ) ).
      IF ls_receipt-uom IS INITIAL.
        ls_receipt-uom = <ls_item>-uom.
      ENDIF.
      IF ls_receipt-batchno IS INITIAL.
        ls_receipt-batchno = <ls_item>-batchno.
      ENDIF.
      " what earlier rows of this call receive of the same item
      DATA(lv_before) = REDUCE zabaputil_cl_bus_mock=>ty_ewm_quan( INIT sum = CONV zabaputil_cl_bus_mock=>ty_ewm_quan( 0 )
                                                                    FOR r IN lt_receipt WHERE ( tabix = ls_receipt-tabix )
                                                                    NEXT sum = sum + r-qty ).
      IF ls_receipt-qty <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_itemno }: the quantity must be greater than zero|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_receipt-uom <> <ls_item>-uom.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { lv_itemno }: unit { ls_receipt-uom } is not the unit { <ls_item>-uom } of the item|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF <ls_item>-qty_gr + lv_before + ls_receipt-qty > <ls_item>-qty.
        lv_open = <ls_item>-qty - <ls_item>-qty_gr - lv_before.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { lv_itemno }: { zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_receipt-qty
                                                                                                                       sep_decimal = '.' ) } | &&
                                 |{ <ls_item>-uom } exceed the open quantity of | &&
                                 |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_open
                                                                                                  sep_decimal = '.' ) } { <ls_item>-uom }|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF <ls_item>-batchno IS NOT INITIAL AND ls_receipt-batchno <> <ls_item>-batchno.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { lv_itemno }: batch { ls_receipt-batchno } is not the batch { <ls_item>-batchno } of the item|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_receipt-huident IS INITIAL.
        " the mock tells what is put away by the handling units of the delivery
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { lv_itemno }: the mock receives into handling units only - give HUIDENT|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                iv_lgnum   = lv_lgnum
                                                iv_huident = ls_receipt-huident ) IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { ls_receipt-huident } does not exist in warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      INSERT ls_receipt INTO TABLE lt_receipt.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT lt_receipt INTO ls_receipt.
        READ TABLE ls_ewm-t_inb_item ASSIGNING <ls_item> INDEX ls_receipt-tabix.
        <ls_item>-qty_gr = <ls_item>-qty_gr + ls_receipt-qty.

        DATA(ls_product) = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = ls_ewm
                                                                   iv_matnr = <ls_item>-productno ).
        CLEAR ls_quant.
        ls_quant-lgnum         = lv_lgnum.
        ls_quant-matid         = ls_product-matid.
        ls_quant-matnr         = ls_product-matnr.
        ls_quant-maktx         = ls_product-maktx.
        ls_quant-meins         = ls_product-meins.
        ls_quant-altme         = ls_product-meins.
        ls_quant-cat           = 'F2'.
        ls_quant-owner         = '1000'.
        ls_quant-owner_role    = 'BP'.
        ls_quant-entitled      = '1000'.
        ls_quant-entitled_role = 'BP'.
        ls_quant-charg         = ls_receipt-batchno.
        LOOP AT ls_ewm-t_batch INTO DATA(ls_batch) WHERE matid = ls_product-matid AND charg = ls_receipt-batchno.
          ls_quant-batchid = ls_batch-batchid.
          ls_quant-vfdat   = ls_batch-vfdat.
        ENDLOOP.
        ls_quant-wdatu    = zabaputil_cl_bus_mock=>ewm_time( ).
        ls_quant-ui_wdatu = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
        zabaputil_cl_bus_mock=>ewm_quant_put( EXPORTING is_quant   = ls_quant
                                                        iv_huident = ls_receipt-huident
                                                        iv_quan    = ls_receipt-qty
                                              CHANGING  cs_ewm     = ls_ewm ).

        DATA(lv_guid_hu) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                              iv_lgnum   = lv_lgnum
                                                              iv_huident = ls_receipt-huident )-guid_hu.
        IF NOT line_exists( ls_ewm-t_hu_ref[ guid_hu = lv_guid_hu
                                             doccat  = 'PDI'
                                             docid   = ls_header-docid ] ).
          INSERT VALUE #( guid_hu = lv_guid_hu
                          doccat  = 'PDI'
                          docid   = ls_header-docid ) INTO TABLE ls_ewm-t_hu_ref.
        ENDIF.
        lv_count = lv_count + 1.
      ENDLOOP.

      " a goods receipt means the truck is there
      LOOP AT ls_ewm-t_inb_header ASSIGNING FIELD-SYMBOL(<ls_header>) WHERE docid = ls_header-docid AND tst_arrival IS INITIAL.
        <ls_header>-tst_arrival = zabaputil_cl_bus_mock=>ewm_time( ).
      ENDLOOP.

      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Goods receipt posted for { lv_count } item(s) of inbound delivery { lv_docno }|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_docid.

    CLEAR: ev_docid, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_docid( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~sp_query_outbound_items.

    CLEAR: et_items, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `sp_query_outbound_items( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~sp_select_outbound.

    CLEAR: et_records, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `sp_select_outbound( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~sp_select_outbound_by_relation.

    CLEAR: et_records, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `sp_select_outbound_by_relation( ) of ewm_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD inb_items_status.

    TYPES:
      BEGIN OF ty_s_left,
        docid   TYPE x LENGTH 16,
        matnr   TYPE c LENGTH 40,
        charg   TYPE c LENGTH 10,
        quan    TYPE zabaputil_cl_bus_mock=>ty_ewm_quan,
      END OF ty_s_left.
    DATA lt_left TYPE STANDARD TABLE OF ty_s_left WITH EMPTY KEY.
    FIELD-SYMBOLS <ls_left> TYPE ty_s_left.

    " what lies in a handling unit of a delivery on an interim storage type
    LOOP AT is_ewm-t_hu_ref INTO DATA(ls_ref) WHERE doccat = 'PDI'.
      LOOP AT is_ewm-t_quant INTO DATA(ls_quant) WHERE guid_parent = ls_ref-guid_hu.
        IF ls_quant-lgtyp IS INITIAL OR ls_quant-lgtyp(1) <> '9'.
          CONTINUE.
        ENDIF.
        ASSIGN lt_left[ docid = ls_ref-docid
                        matnr = ls_quant-matnr
                        charg = ls_quant-charg ] TO <ls_left>.
        IF sy-subrc <> 0.
          INSERT VALUE #( docid = ls_ref-docid
                          matnr = ls_quant-matnr
                          charg = ls_quant-charg ) INTO TABLE lt_left ASSIGNING <ls_left>.
        ENDIF.
        <ls_left>-quan = <ls_left>-quan + ls_quant-quan.
      ENDLOOP.
    ENDLOOP.

    " what is left goes to the items in their order; the rest of what was received is put away
    result = is_ewm-t_inb_item.
    SORT result BY docid itemno.
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_item>).
      DATA(lv_waiting) = CONV zabaputil_cl_bus_mock=>ty_ewm_quan( 0 ).
      ASSIGN lt_left[ docid = <ls_item>-docid
                      matnr = <ls_item>-productno
                      charg = <ls_item>-batchno ] TO <ls_left>.
      IF sy-subrc = 0.
        lv_waiting = nmin( val1 = <ls_left>-quan
                           val2 = <ls_item>-qty_gr ).
        <ls_left>-quan = <ls_left>-quan - lv_waiting.
      ENDIF.
      <ls_item>-qty_putaway  = <ls_item>-qty_gr - lv_waiting.
      <ls_item>-stat_gr      = inb_status( iv_done  = <ls_item>-qty_gr
                                           iv_total = <ls_item>-qty ).
      <ls_item>-stat_putaway = inb_status( iv_done  = <ls_item>-qty_putaway
                                           iv_total = <ls_item>-qty ).
    ENDLOOP.

  ENDMETHOD.

  METHOD inb_status.

    IF iv_done <= 0.
      result = '1'.
    ELSEIF iv_done < iv_total.
      result = '2'.
    ELSE.
      result = '9'.
    ENDIF.

  ENDMETHOD.

  METHOD component_get.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_row TO FIELD-SYMBOL(<lv_value>).
    IF sy-subrc = 0.
      result = condense( CONV string( <lv_value> ) ).
    ENDIF.

  ENDMETHOD.

  METHOD status_get.

    DATA lv_type TYPE c LENGTH 3.

    lv_type = iv_type.
    LOOP AT is_ewm-t_dlv_status INTO DATA(ls_status) WHERE docid = iv_docid AND status_type = lv_type.
      result = ls_status-status_value.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~read_out_status_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    LOOP AT it_docno INTO DATA(lv_docno).
      lv_docno = zabaputil_cl_bus_mock=>plain( lv_docno ).
      LOOP AT ls_ewm-t_dlv_status INTO DATA(ls_status).
        IF zabaputil_cl_bus_mock=>plain( ls_status-docno ) = lv_docno.
          INSERT ls_status INTO TABLE et_data.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_dlv~post_goods_issue.

    DATA lt_docid TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_hu=>ty_guid WITH EMPTY KEY.
    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    IF it_docno IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No delivery given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_docno INTO DATA(lv_docno).
      lv_docno = zabaputil_cl_bus_mock=>plain( lv_docno ).
      DATA(lv_found) = abap_false.
      LOOP AT ls_ewm-t_dlv_header INTO DATA(ls_dlv) WHERE whno = lv_lgnum.
        IF zabaputil_cl_bus_mock=>plain( ls_dlv-docno ) <> lv_docno.
          CONTINUE.
        ENDIF.
        lv_found = abap_true.
        IF status_get( is_ewm   = ls_ewm
                       iv_docid = ls_dlv-docid
                       iv_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-goods_issue ) = zabaputil_if_bus_ewm_dlv=>cs_status_value-completed.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Goods issue of delivery { lv_docno } is already posted|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF status_get( is_ewm   = ls_ewm
                           iv_docid = ls_dlv-docid
                           iv_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-picking ) <> zabaputil_if_bus_ewm_dlv=>cs_status_value-completed.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Delivery { lv_docno } is not picked completely|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSE.
          DATA(lv_loading) = status_get( is_ewm   = ls_ewm
                                         iv_docid = ls_dlv-docid
                                         iv_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-loading ).
          IF lv_loading = zabaputil_if_bus_ewm_dlv=>cs_status_value-not_started
              OR lv_loading = zabaputil_if_bus_ewm_dlv=>cs_status_value-partly.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Delivery { lv_docno } is not loaded completely|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ELSE.
            INSERT ls_dlv-docid INTO TABLE lt_docid.
          ENDIF.
        ENDIF.
      ENDLOOP.
      IF lv_found = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Delivery { lv_docno } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    " all or nothing
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_dlv_status ASSIGNING FIELD-SYMBOL(<ls_status>)
           WHERE status_type = zabaputil_if_bus_ewm_dlv=>cs_status_type-goods_issue.
        IF line_exists( lt_docid[ table_line = <ls_status>-docid ] ).
          <ls_status>-status_value = zabaputil_if_bus_ewm_dlv=>cs_status_value-completed.
        ENDIF.
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      LOOP AT it_docno INTO lv_docno.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Goods issue of delivery { zabaputil_cl_bus_mock=>plain( lv_docno ) } posted|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
