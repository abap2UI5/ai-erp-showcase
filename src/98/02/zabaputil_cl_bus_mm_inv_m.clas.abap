"! Mock of zabaputil_if_bus_mm_inv
"!
"! The documents of the test data (zabaputil_cl_bus_mock=>mm_inv_get( )). The book
"! quantity of an item (BUCHM) is the stock of the test data of inventory management
"! when the document is created and, unless the book inventory is frozen, again when
"! it is counted. post_differences( ) posts the difference of every counted item that
"! is not posted yet - 701 where more was counted, 702 where less - as one material
"! document in the test data of inventory management, and the stock with it.
CLASS zabaputil_cl_bus_mm_inv_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_inv.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A field of a structure by its name, as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The book quantity of an item: the stock of its stock type in the test data of
    "! inventory management - 0 where there is none
    METHODS book_get
      IMPORTING
        is_iseg       TYPE zabaputil_if_bus_mm_inv=>ty_s_iseg
        is_mm         TYPE zabaputil_cl_bus_mock=>ty_s_mm
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_mm_inv=>ty_s_iseg-buchm.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_inv_m IMPLEMENTATION.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD book_get.

    LOOP AT is_mm-t_stock INTO DATA(ls_stock)
         WHERE werks = is_iseg-werks AND lgort = is_iseg-lgort AND charg = is_iseg-charg AND sobkz = is_iseg-sobkz.
      IF zabaputil_cl_bus_mock=>plain( ls_stock-matnr ) = zabaputil_cl_bus_mock=>plain( is_iseg-matnr ).
        result = SWITCH #( is_iseg-bstar WHEN '2' THEN ls_stock-insme WHEN '3' THEN ls_stock-speme ELSE ls_stock-labst ).
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_inv~create.

    DATA ls_ikpf  TYPE zabaputil_if_bus_mm_inv=>ty_s_ikpf.
    DATA ls_iseg  TYPE zabaputil_if_bus_mm_inv=>ty_s_iseg.
    DATA lt_iseg  TYPE zabaputil_if_bus_mm_inv=>ty_t_iseg.
    DATA lv_date  TYPE string.
    DATA lv_plain TYPE string.
    FIELD-SYMBOLS <ls_item> TYPE any.

    CLEAR: ev_iblnr, ev_gjahr, ev_is_error, et_bapiret.

    DATA(ls_mm_inv) = zabaputil_cl_bus_mock=>mm_inv_get( ).
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    ls_ikpf-vgart = 'IB'.
    ls_ikpf-werks = to_upper( field_get( is_data = is_header
                                         iv_name = 'PLANT' ) ).
    ls_ikpf-lgort = to_upper( field_get( is_data = is_header
                                         iv_name = 'STGE_LOC' ) ).
    ls_ikpf-sobkz = to_upper( field_get( is_data = is_header
                                         iv_name = 'SPEC_STOCK' ) ).
    ls_ikpf-sperr = field_get( is_data = is_header
                               iv_name = 'POST_BLOCK' ).
    ls_ikpf-xbufi = field_get( is_data = is_header
                               iv_name = 'FREEZEBOOKINV' ).
    ls_ikpf-invnu = field_get( is_data = is_header
                               iv_name = 'PHYS_INV_NO' ).
    ls_ikpf-xblni = field_get( is_data = is_header
                               iv_name = 'PHYS_INV_REF' ).
    ls_ikpf-keord = field_get( is_data = is_header
                               iv_name = 'GROUPING_TYPE' ).
    ls_ikpf-usnam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
    " a date that is not given is today
    ls_ikpf-bldat = lv_today.
    lv_date = field_get( is_data = is_header
                         iv_name = 'DOC_DATE' ).
    IF strlen( lv_date ) = 8 AND lv_date CO '0123456789' AND lv_date <> '00000000'.
      ls_ikpf-bldat = lv_date.
    ENDIF.
    ls_ikpf-gidat = ls_ikpf-bldat.
    lv_date = field_get( is_data = is_header
                         iv_name = 'PLAN_DATE' ).
    IF strlen( lv_date ) = 8 AND lv_date CO '0123456789' AND lv_date <> '00000000'.
      ls_ikpf-gidat = lv_date.
    ENDIF.
    ls_ikpf-gjahr = ls_ikpf-gidat(4).

    IF ls_ikpf-werks IS INITIAL OR ls_ikpf-lgort IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Plant and storage location are required`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_item ASSIGNING <ls_item>.
      CLEAR ls_iseg.
      ls_iseg-zeili = sy-tabix.
      ls_iseg-gjahr = ls_ikpf-gjahr.
      ls_iseg-werks = ls_ikpf-werks.
      ls_iseg-lgort = ls_ikpf-lgort.
      ls_iseg-sobkz = ls_ikpf-sobkz.
      ls_iseg-usnam = ls_ikpf-usnam.
      ls_iseg-matnr = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'MATERIAL' ) ).
      ls_iseg-charg = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'BATCH' ) ).
      ls_iseg-bstar = field_get( is_data = <ls_item>
                                 iv_name = 'STOCK_TYPE' ).
      ls_iseg-meins = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'ALT_UNIT' ) ).
      " a sales order that is only zeros is none
      lv_plain = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_item>
                                                          iv_name = 'SALES_ORD' ) ).
      IF lv_plain IS NOT INITIAL.
        ls_iseg-kdauf = zabaputil_cl_util_util_context=>conv_alpha_in( lv_plain ).
        lv_plain = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_item>
                                                            iv_name = 'S_ORD_ITEM' ) ).
        IF lv_plain CO '0123456789'.
          ls_iseg-kdpos = lv_plain.
        ENDIF.
      ENDIF.
      IF ls_iseg-bstar IS INITIAL.
        ls_iseg-bstar = '1'.
      ENDIF.
      ls_iseg-buchm = book_get( is_iseg = ls_iseg
                                is_mm   = ls_mm ).
      IF ls_iseg-matnr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { sy-tabix } names no material|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      INSERT ls_iseg INTO TABLE lt_iseg.
    ENDLOOP.

    " all items or no document
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      ls_mm_inv-last_iblnr = ls_mm_inv-last_iblnr + 1.
      ls_ikpf-iblnr = ls_mm_inv-last_iblnr.
      INSERT ls_ikpf INTO TABLE ls_mm_inv-t_ikpf.
      LOOP AT lt_iseg INTO ls_iseg.
        ls_iseg-iblnr = ls_ikpf-iblnr.
        INSERT ls_iseg INTO TABLE ls_mm_inv-t_iseg.
      ENDLOOP.
      zabaputil_cl_bus_mock=>mm_inv_set( is_mm_inv = ls_mm_inv
                                         iv_commit = iv_commit ).
      ev_iblnr = ls_ikpf-iblnr.
      ev_gjahr = ls_ikpf-gjahr.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { zabaputil_cl_bus_mock=>plain( ls_ikpf-iblnr ) } created|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_inv~count.

    DATA lv_quan   TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_zero   TYPE abap_bool.
    DATA lv_item   TYPE string.
    DATA lv_serial TYPE i.
    DATA lv_open   TYPE abap_bool.
    FIELD-SYMBOLS <ls_item>   TYPE any.
    FIELD-SYMBOLS <ls_serial> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_inv) = zabaputil_cl_bus_mock=>mm_inv_get( ).
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lt_marc) = ls_mm-t_marc.
    DATA(lv_iblnr) = zabaputil_cl_bus_mock=>plain( iv_iblnr ).
    DATA(lv_gjahr) = zabaputil_cl_bus_mock=>plain( iv_gjahr ).

    FIELD-SYMBOLS <ls_ikpf> LIKE LINE OF ls_mm_inv-t_ikpf.
    FIELD-SYMBOLS <ls_iseg> LIKE LINE OF ls_mm_inv-t_iseg.
    LOOP AT ls_mm_inv-t_ikpf ASSIGNING FIELD-SYMBOL(<ls_ikpf_hit>).
      IF zabaputil_cl_bus_mock=>plain( <ls_ikpf_hit>-iblnr ) = lv_iblnr AND zabaputil_cl_bus_mock=>plain( <ls_ikpf_hit>-gjahr ) = lv_gjahr.
        ASSIGN <ls_ikpf_hit> TO <ls_ikpf>.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF <ls_ikpf> IS NOT ASSIGNED.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { lv_iblnr } { lv_gjahr } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF <ls_ikpf>-dstat IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { lv_iblnr } is posted already|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " every item is checked first: all of them are counted, or none
      LOOP AT it_item ASSIGNING <ls_item>.
        lv_item = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_item>
                                                           iv_name = 'ITEM' ) ).
        lv_zero = xsdbool( field_get( is_data = <ls_item>
                                      iv_name = 'ZERO_COUNT' ) IS NOT INITIAL ).
        TRY.
            lv_quan = field_get( is_data = <ls_item>
                                 iv_name = 'ENTRY_QNT' ).
          CATCH cx_root.
            lv_quan = -1.
        ENDTRY.
        UNASSIGN <ls_iseg>.
        LOOP AT ls_mm_inv-t_iseg ASSIGNING FIELD-SYMBOL(<ls_iseg_hit>)
             WHERE iblnr = <ls_ikpf>-iblnr AND gjahr = <ls_ikpf>-gjahr AND xloek IS INITIAL.
          IF zabaputil_cl_bus_mock=>plain( <ls_iseg_hit>-zeili ) = lv_item.
            ASSIGN <ls_iseg_hit> TO <ls_iseg>.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF <ls_iseg> IS NOT ASSIGNED.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item } does not exist in document { lv_iblnr }|
                                                             CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
        IF lv_quan < 0 OR ( lv_zero = abap_false AND lv_quan = 0 ).
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Item { lv_item }: enter a quantity or set the zero count|
            CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
        " a material with a serial number profile needs a serial number per piece
        IF lv_zero = abap_false AND line_exists( lt_marc[ matnr = <ls_iseg>-matnr werks = <ls_iseg>-werks ] )
            AND lt_marc[ matnr = <ls_iseg>-matnr werks = <ls_iseg>-werks ]-sernp IS NOT INITIAL.
          lv_serial = 0.
          LOOP AT it_serial ASSIGNING <ls_serial>.
            IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_serial>
                                                        iv_name = 'ITEM' ) ) = lv_item.
              lv_serial = lv_serial + 1.
            ENDIF.
          ENDLOOP.
          IF lv_serial <> lv_quan.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Item { lv_item }: { lv_serial } serial numbers for a quantity of { lv_quan }|
              CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
        ENDIF.
      ENDLOOP.

      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        LOOP AT it_item ASSIGNING <ls_item>.
          lv_item = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_item>
                                                             iv_name = 'ITEM' ) ).
          lv_zero = xsdbool( field_get( is_data = <ls_item>
                                        iv_name = 'ZERO_COUNT' ) IS NOT INITIAL ).
          lv_quan = field_get( is_data = <ls_item>
                               iv_name = 'ENTRY_QNT' ).
          LOOP AT ls_mm_inv-t_iseg ASSIGNING <ls_iseg>
               WHERE iblnr = <ls_ikpf>-iblnr AND gjahr = <ls_ikpf>-gjahr AND xloek IS INITIAL.
            IF zabaputil_cl_bus_mock=>plain( <ls_iseg>-zeili ) = lv_item.
              IF <ls_ikpf>-xbufi IS INITIAL.
                <ls_iseg>-buchm = book_get( is_iseg = <ls_iseg>
                                            is_mm   = ls_mm ).
              ENDIF.
              <ls_iseg>-xzael = 'X'.
              <ls_iseg>-xnull = COND #( WHEN lv_zero = abap_true THEN 'X' ELSE ' ' ).
              <ls_iseg>-menge = COND #( WHEN lv_zero = abap_true THEN 0 ELSE lv_quan ).
              <ls_iseg>-erfmg = <ls_iseg>-menge.
              <ls_iseg>-erfme = <ls_iseg>-meins.
              <ls_iseg>-zldat = iv_date.
              <ls_iseg>-usnaz = zabaputil_cl_util_util_context=>context_get_user_tech( ).
              EXIT.
            ENDIF.
          ENDLOOP.
        ENDLOOP.
        " the count status of the document: counted in part (A) or completely (X)
        lv_open = abap_false.
        LOOP AT ls_mm_inv-t_iseg TRANSPORTING NO FIELDS
             WHERE iblnr = <ls_ikpf>-iblnr AND gjahr = <ls_ikpf>-gjahr AND xloek IS INITIAL AND xzael IS INITIAL.
          lv_open = abap_true.
          EXIT.
        ENDLOOP.
        <ls_ikpf>-zstat = COND #( WHEN lv_open = abap_true THEN 'A' ELSE 'X' ).
        <ls_ikpf>-zldat = iv_date.
        zabaputil_cl_bus_mock=>mm_inv_set( is_mm_inv = ls_mm_inv
                                           iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Count of document { lv_iblnr } entered|
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_inv~post_differences.

    DATA lv_diff  TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_after TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_found TYPE abap_bool.
    DATA lv_open  TYPE abap_bool.
    DATA lv_mblnr TYPE n LENGTH 10.
    DATA lv_zeili TYPE n LENGTH 3.
    DATA ls_mkpf  TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA ls_mseg  TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA ls_new   TYPE zabaputil_if_bus_mm_mat=>ty_s_stock_overview.
    DATA lr_stock TYPE REF TO zabaputil_if_bus_mm_mat=>ty_s_stock_overview.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    DATA(ls_mm_inv) = zabaputil_cl_bus_mock=>mm_inv_get( ).
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_iblnr) = zabaputil_cl_bus_mock=>plain( iv_iblnr ).
    DATA(lv_gjahr) = zabaputil_cl_bus_mock=>plain( iv_gjahr ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    " the default sy-datum is not reached in an interface when transpiled
    DATA(lv_budat) = COND d( WHEN iv_budat IS INITIAL THEN ls_now-date ELSE iv_budat ).

    FIELD-SYMBOLS <ls_ikpf> LIKE LINE OF ls_mm_inv-t_ikpf.
    LOOP AT ls_mm_inv-t_ikpf ASSIGNING FIELD-SYMBOL(<ls_ikpf_hit>).
      IF zabaputil_cl_bus_mock=>plain( <ls_ikpf_hit>-iblnr ) = lv_iblnr AND zabaputil_cl_bus_mock=>plain( <ls_ikpf_hit>-gjahr ) = lv_gjahr.
        ASSIGN <ls_ikpf_hit> TO <ls_ikpf>.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF <ls_ikpf> IS NOT ASSIGNED.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { lv_iblnr } { lv_gjahr } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF <ls_ikpf>-dstat = 'X'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { lv_iblnr } is posted already|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF <ls_ikpf>-sperr IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { lv_iblnr } is blocked for posting|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " the counted items not posted yet: their difference moves the stock
      LOOP AT ls_mm_inv-t_iseg ASSIGNING FIELD-SYMBOL(<ls_iseg>)
           WHERE iblnr = <ls_ikpf>-iblnr AND gjahr = <ls_ikpf>-gjahr AND xloek IS INITIAL
             AND xzael IS NOT INITIAL AND xdiff IS INITIAL.
        lv_found = abap_true.
        lv_diff = <ls_iseg>-menge - <ls_iseg>-buchm.
        IF lv_diff = 0.
          CONTINUE.
        ENDIF.
        CLEAR lr_stock.
        LOOP AT ls_mm-t_stock REFERENCE INTO DATA(lr_stock_hit)
             WHERE werks = <ls_iseg>-werks AND lgort = <ls_iseg>-lgort AND charg = <ls_iseg>-charg AND sobkz = <ls_iseg>-sobkz.
          IF zabaputil_cl_bus_mock=>plain( lr_stock_hit->matnr ) = zabaputil_cl_bus_mock=>plain( <ls_iseg>-matnr ).
            lr_stock = lr_stock_hit.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lr_stock IS NOT BOUND.
          CLEAR ls_new.
          ls_new-matnr = <ls_iseg>-matnr.
          ls_new-werks = <ls_iseg>-werks.
          ls_new-lgort = <ls_iseg>-lgort.
          ls_new-charg = <ls_iseg>-charg.
          ls_new-sobkz = <ls_iseg>-sobkz.
          ls_new-meins = <ls_iseg>-meins.
          INSERT ls_new INTO TABLE ls_mm-t_stock REFERENCE INTO lr_stock.
        ENDIF.
        lv_after = SWITCH #( <ls_iseg>-bstar WHEN '2' THEN lr_stock->insme WHEN '3' THEN lr_stock->speme ELSE lr_stock->labst ) + lv_diff.
        IF lv_after < 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( <ls_iseg>-zeili ) }: the stock of { zabaputil_cl_bus_mock=>plain( <ls_iseg>-matnr ) } | &&
                                   |is less than the difference|
            CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
        CASE <ls_iseg>-bstar.
          WHEN '2'.
            lr_stock->insme = lv_after.
          WHEN '3'.
            lr_stock->speme = lv_after.
          WHEN OTHERS.
            lr_stock->labst = lv_after.
        ENDCASE.
        CLEAR ls_mseg.
        ls_mseg-bwart = COND #( WHEN lv_diff > 0 THEN '701' ELSE '702' ).
        ls_mseg-shkzg = COND #( WHEN lv_diff > 0 THEN 'S' ELSE 'H' ).
        ls_mseg-matnr = <ls_iseg>-matnr.
        ls_mseg-werks = <ls_iseg>-werks.
        ls_mseg-lgort = <ls_iseg>-lgort.
        ls_mseg-charg = <ls_iseg>-charg.
        ls_mseg-sobkz = <ls_iseg>-sobkz.
        ls_mseg-menge = abs( lv_diff ).
        ls_mseg-meins = <ls_iseg>-meins.
        ls_mseg-erfmg = ls_mseg-menge.
        ls_mseg-erfme = ls_mseg-meins.
        ls_mseg-grund = <ls_iseg>-grund.
        " the item of the document it comes from, until the number is known
        ls_mseg-line_id = <ls_iseg>-zeili.
        INSERT ls_mseg INTO TABLE ls_mm-t_mseg.
      ENDLOOP.
      IF lv_found = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Physical inventory document { lv_iblnr } has no counted item to post|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF lv_found = abap_true AND zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the items added above get the material document
      IF line_exists( ls_mm-t_mseg[ mblnr = space ] ).
        ls_mm-last_mblnr = ls_mm-last_mblnr + 1.
        lv_mblnr = ls_mm-last_mblnr.
        ls_mkpf-mblnr = lv_mblnr.
        ls_mkpf-mjahr = lv_budat(4).
        ls_mkpf-vgart = 'WI'.
        ls_mkpf-blart = 'WI'.
        ls_mkpf-bldat = lv_budat.
        ls_mkpf-budat = lv_budat.
        ls_mkpf-cpudt = ls_now-date.
        ls_mkpf-cputm = ls_now-time.
        ls_mkpf-usnam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        ls_mkpf-xblnr = <ls_ikpf>-iblnr.
        INSERT ls_mkpf INTO TABLE ls_mm-t_mkpf.
        DATA(lv_zeile) = 0.
        LOOP AT ls_mm-t_mseg ASSIGNING FIELD-SYMBOL(<ls_mseg>) WHERE mblnr IS INITIAL.
          lv_zeile = lv_zeile + 1.
          <ls_mseg>-mblnr      = ls_mkpf-mblnr.
          <ls_mseg>-mjahr      = ls_mkpf-mjahr.
          <ls_mseg>-zeile      = lv_zeile.
          <ls_mseg>-budat_mkpf = ls_mkpf-budat.
          <ls_mseg>-cpudt_mkpf = ls_mkpf-cpudt.
          <ls_mseg>-cputm_mkpf = ls_mkpf-cputm.
          <ls_mseg>-usnam_mkpf = ls_mkpf-usnam.
          <ls_mseg>-xblnr_mkpf = ls_mkpf-xblnr.
          " the item number in its own type - LINE_ID is longer
          lv_zeili = <ls_mseg>-line_id.
          LOOP AT ls_mm_inv-t_iseg ASSIGNING <ls_iseg>
               WHERE iblnr = <ls_ikpf>-iblnr AND gjahr = <ls_ikpf>-gjahr AND zeili = lv_zeili.
            <ls_iseg>-mblnr = ls_mkpf-mblnr.
            <ls_iseg>-mjahr = ls_mkpf-mjahr.
            <ls_iseg>-zeile = lv_zeile.
          ENDLOOP.
          CLEAR <ls_mseg>-line_id.
        ENDLOOP.
      ENDIF.
      " every counted item is posted now, with or without a difference
      lv_open = abap_false.
      LOOP AT ls_mm_inv-t_iseg ASSIGNING <ls_iseg>
           WHERE iblnr = <ls_ikpf>-iblnr AND gjahr = <ls_ikpf>-gjahr AND xloek IS INITIAL.
        IF <ls_iseg>-xzael IS INITIAL.
          lv_open = abap_true.
        ELSE.
          <ls_iseg>-xdiff = 'X'.
        ENDIF.
      ENDLOOP.
      <ls_ikpf>-dstat = COND #( WHEN lv_open = abap_true THEN 'A' ELSE 'X' ).
      <ls_ikpf>-budat = lv_budat.
      zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                     iv_commit = iv_commit ).
      zabaputil_cl_bus_mock=>mm_inv_set( is_mm_inv = ls_mm_inv
                                         iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Differences of document { lv_iblnr } posted|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_inv~read.

    CLEAR: es_ikpf, et_iseg, ev_is_error, et_bapiret.

    DATA(ls_mm_inv) = zabaputil_cl_bus_mock=>mm_inv_get( ).
    DATA(lv_iblnr) = zabaputil_cl_bus_mock=>plain( iv_iblnr ).
    DATA(lv_gjahr) = zabaputil_cl_bus_mock=>plain( iv_gjahr ).

    LOOP AT ls_mm_inv-t_ikpf INTO DATA(ls_ikpf).
      IF lv_iblnr IS NOT INITIAL AND zabaputil_cl_bus_mock=>plain( ls_ikpf-iblnr ) = lv_iblnr
          AND zabaputil_cl_bus_mock=>plain( ls_ikpf-gjahr ) = lv_gjahr.
        es_ikpf = ls_ikpf.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF es_ikpf IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Physical inventory document { lv_iblnr } { lv_gjahr } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_mm_inv-t_iseg INTO DATA(ls_iseg) WHERE iblnr = es_ikpf-iblnr AND gjahr = es_ikpf-gjahr.
        INSERT ls_iseg INTO TABLE et_iseg.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_inv~read_list.

    CLEAR: et_ikpf, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_inv_get( )-t_ikpf INTO DATA(ls_ikpf).
      IF iv_max_rows > 0 AND lines( et_ikpf ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-iblnr
                                             it_range = it_iblnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-gjahr
                                                 it_range = it_gjahr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-sobkz
                                                 it_range = it_sobkz ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-bldat
                                                 it_range = it_bldat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ikpf-zldat
                                                 it_range = it_zldat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ikpf
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ikpf INTO TABLE et_ikpf.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_inv~read_items_list.

    CLEAR: et_iseg, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_inv_get( )-t_iseg INTO DATA(ls_iseg).
      IF iv_max_rows > 0 AND lines( et_iseg ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-iblnr
                                             it_range = it_iblnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-gjahr
                                                 it_range = it_gjahr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-zeili
                                                 it_range = it_zeili ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iseg-charg
                                                 it_range = it_charg ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_iseg
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_iseg INTO TABLE et_iseg.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
