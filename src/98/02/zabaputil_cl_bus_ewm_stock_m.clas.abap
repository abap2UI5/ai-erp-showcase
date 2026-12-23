"! Mock of zabaputil_if_bus_ewm_stock
CLASS zabaputil_cl_bus_ewm_stock_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_stock.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_stock_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ewm_stock~read_product_id.

    DATA lv_matnr TYPE c LENGTH 40.

    CLEAR: ev_matid, ev_is_error, et_bapiret.

    lv_matnr = to_upper( condense( iv_matnr ) ).
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_product INTO DATA(ls_product) WHERE matnr = lv_matnr.
      ev_matid = ls_product-matid.
    ENDLOOP.
    IF ev_matid IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Product { lv_matnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_product.

    CLEAR: ev_matnr, ev_text, ev_unit, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_product INTO DATA(ls_product) WHERE matid = iv_matid.
      ev_matnr = ls_product-matnr.
      ev_text  = ls_product-maktx.
      ev_unit  = ls_product-meins.
    ENDLOOP.
    IF ev_matnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Product not found`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_bin.

    CLEAR: es_bin, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    DATA(ls_bin) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = zabaputil_cl_bus_mock=>ms_ewm
                                                       iv_lgnum = iv_lgnum
                                                       iv_lgpla = iv_lgpla ).
    IF ls_bin IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_lgpla } not found in warehouse { iv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      MOVE-CORRESPONDING ls_bin TO es_bin.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_by_bin.

    DATA ls_stock TYPE zabaputil_if_bus_ewm_stock=>ty_s_aqua.
    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_lgpla TYPE c LENGTH 18.

    CLEAR: et_stock, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    lv_lgpla = iv_lgpla.
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_quant INTO DATA(ls_quant) WHERE lgnum = lv_lgnum AND lgpla = lv_lgpla.
      CLEAR ls_stock.
      MOVE-CORRESPONDING ls_quant TO ls_stock.
      ls_stock-unit = ls_quant-meins.
      INSERT ls_stock INTO TABLE et_stock.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_physical.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_stock, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_quant INTO DATA(ls_quant) WHERE lgnum = lv_lgnum.
      " weight and volume as the stock monitor shows them, from the product
      zabaputil_cl_bus_mock=>ewm_quant_measure( EXPORTING is_ewm   = zabaputil_cl_bus_mock=>ms_ewm
                                                CHANGING  cs_quant = ls_quant ).
      INSERT ls_quant INTO TABLE et_stock.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_material.

    CLEAR: es_material, es_global, et_uom, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_material( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~convert_quantity.

    CLEAR: ev_quan, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `convert_quantity( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~change.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~post_goods_movement.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `post_goods_movement( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_serial_requirement.

    CLEAR: ev_stock, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_serial_requirement( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_entitled.

    CLEAR: ev_entitled, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_entitled( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_product_master.

    CLEAR: es_product, ev_is_error, et_bapiret.

    " the gross weight and the volume of the base unit, as the test data keep them -
    " in kilograms and cubic metres
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_product INTO DATA(ls_product) WHERE matid = iv_matid.
      es_product-matid = ls_product-matid.
      es_product-matnr = ls_product-matnr.
      es_product-maktx = ls_product-maktx.
      es_product-meins = ls_product-meins.
      es_product-brgew = ls_product-brgew.
      es_product-ntgew = ls_product-brgew.
      es_product-gewei = 'KG'.
      es_product-volum = ls_product-volum.
      es_product-voleh = 'M3'.
    ENDLOOP.
    IF es_product IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Product not found`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_physical_by_product.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_charg TYPE c LENGTH 10.
    DATA lv_matid TYPE zabaputil_if_bus_ewm_stock=>ty_matid.

    CLEAR: et_stock, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    lv_lgnum = iv_lgnum.
    lv_charg = iv_charg.
    lv_matid = iv_matid.
    IF lv_matid IS INITIAL.
      IF iv_matnr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No product given`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        lv_matid = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = zabaputil_cl_bus_mock=>ms_ewm
                                                           iv_matnr = iv_matnr )-matid.
        IF lv_matid IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Product { iv_matnr } does not exist|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_matid IS NOT INITIAL.
      LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_quant INTO DATA(ls_quant) WHERE lgnum = lv_lgnum AND matid = lv_matid.
        IF lv_charg IS NOT INITIAL AND ls_quant-charg <> lv_charg.
          CONTINUE.
        ENDIF.
        zabaputil_cl_bus_mock=>ewm_quant_measure( EXPORTING is_ewm   = zabaputil_cl_bus_mock=>ms_ewm
                                                  CHANGING  cs_quant = ls_quant ).
        INSERT ls_quant INTO TABLE et_stock.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_product_by_gtin.

    DATA lt_gtin  TYPE zabaputil_cl_bus_mock=>ty_t_ewm_gtin.
    DATA lv_gtin  TYPE string.
    DATA lv_short TYPE string.
    DATA lv_meinh TYPE c LENGTH 3.

    CLEAR: ev_matnr, ev_unit, ev_matid, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    lv_gtin  = condense( iv_gtin ).
    lv_meinh = iv_unit.

    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_gtin INTO DATA(ls_gtin) WHERE gtin = lv_gtin.
      INSERT ls_gtin INTO TABLE lt_gtin.
    ENDLOOP.
    IF lt_gtin IS INITIAL AND strlen( lv_gtin ) = 14 AND lv_gtin(1) = '0'.
      " a GS1 barcode carries an EAN-13 with a leading zero
      lv_short = lv_gtin+1.
      LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_gtin INTO ls_gtin WHERE gtin = lv_short.
        INSERT ls_gtin INTO TABLE lt_gtin.
      ENDLOOP.
    ENDIF.
    IF lv_meinh IS NOT INITIAL.
      DELETE lt_gtin WHERE meinh <> lv_meinh.
    ENDIF.
    SORT lt_gtin BY matid meinh.
    DELETE ADJACENT DUPLICATES FROM lt_gtin COMPARING matid meinh.

    IF lt_gtin IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |GTIN { lv_gtin } not found|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lines( lt_gtin ) > 1.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |GTIN { lv_gtin } is assigned to more than one product or unit|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ls_gtin = lt_gtin[ 1 ].
      ev_unit  = condense( ls_gtin-meinh ).
      ev_matid = ls_gtin-matid.
      LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_product INTO DATA(ls_product) WHERE matid = ls_gtin-matid.
        ev_matnr = condense( ls_product-matnr ).
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_serial_by_bin.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA ls_stock TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    CLEAR: et_serial, ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    " a stock row of any shape - what it has of a stock monitor row counts
    LOOP AT it_stock ASSIGNING FIELD-SYMBOL(<ls_row>).
      CLEAR ls_stock.
      MOVE-CORRESPONDING <ls_row> TO ls_stock.
      LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_serial INTO DATA(ls_serial) WHERE lgnum = lv_lgnum.
        IF ls_stock-guid_stock IS NOT INITIAL.
          IF ls_serial-guid_stock <> ls_stock-guid_stock.
            CONTINUE.
          ENDIF.
        ELSEIF ls_serial-lgpla <> ls_stock-lgpla
            OR ( ls_stock-matid IS NOT INITIAL AND ls_serial-matid <> ls_stock-matid )
            OR ( ls_stock-matnr IS NOT INITIAL AND zabaputil_cl_bus_mock=>plain( ls_serial-matnr ) <> zabaputil_cl_bus_mock=>plain( ls_stock-matnr ) )
            OR ( ls_stock-huident IS NOT INITIAL AND zabaputil_cl_bus_mock=>plain( ls_serial-huident ) <> zabaputil_cl_bus_mock=>plain( ls_stock-huident ) ).
          CONTINUE.
        ENDIF.
        INSERT ls_serial INTO TABLE et_serial.
      ENDLOOP.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_packspecs.

    CLEAR: et_packspecs, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_packspecs( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~scrap.

    DATA lv_lgnum   TYPE c LENGTH 4.
    DATA ls_stock   TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_quan    TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lt_serid   TYPE zabaputil_if_bus_ewm_stock=>ty_t_serid.
    DATA ls_serid   TYPE zabaputil_if_bus_ewm_stock=>ty_s_serid.
    DATA lv_count   TYPE i.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).

    LOOP AT it_serid ASSIGNING FIELD-SYMBOL(<ls_serid_row>).
      CLEAR ls_serid.
      MOVE-CORRESPONDING <ls_serid_row> TO ls_serid.
      INSERT ls_serid INTO TABLE lt_serid.
    ENDLOOP.

    IF it_stock IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No stock to scrap`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_acc_cat IS NOT INITIAL AND iv_acc_obj_ext IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Account assignment category { iv_acc_cat } needs an account assignment object|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " every row is checked before anything is posted - all or nothing
    LOOP AT it_stock ASSIGNING FIELD-SYMBOL(<ls_row>).
      CLEAR ls_stock.
      MOVE-CORRESPONDING <ls_row> TO ls_stock.
      ASSIGN COMPONENT `SCRAP_QUANTITY` OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_scrap>).
      IF sy-subrc = 0.
        lv_quan = <lv_scrap>.
      ELSE.
        lv_quan = 0.
      ENDIF.

      READ TABLE ls_ewm-t_quant ASSIGNING <ls_quant> WITH KEY guid_stock = ls_stock-guid_stock.
      IF sy-subrc <> 0 OR <ls_quant>-lgnum <> lv_lgnum.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Stock of { ls_stock-matnr } on storage bin { ls_stock-lgpla } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF lv_quan <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |No quantity to scrap of { <ls_quant>-matnr }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF lv_quan > <ls_quant>-quan.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Only { CONV decfloat34( <ls_quant>-quan ) } { <ls_quant>-meins } of { <ls_quant>-matnr } on storage bin { <ls_quant>-lgpla }|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      " a serialized quant goes out with one serial number per piece, each of it
      lv_count = 0.
      LOOP AT ls_ewm-t_serial TRANSPORTING NO FIELDS WHERE guid_stock = <ls_quant>-guid_stock.
        lv_count = lv_count + 1.
      ENDLOOP.
      IF lv_count = 0.
        CONTINUE.
      ENDIF.
      lv_count = 0.
      LOOP AT lt_serid INTO ls_serid.
        IF ls_serid-matnr IS NOT INITIAL
            AND zabaputil_cl_bus_mock=>plain( ls_serid-matnr ) <> zabaputil_cl_bus_mock=>plain( <ls_quant>-matnr ).
          CONTINUE.
        ENDIF.
        IF NOT line_exists( ls_ewm-t_serial[ guid_stock = <ls_quant>-guid_stock serid = ls_serid-serid ] ).
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Serial number { ls_serid-serid } is not in this stock|
                                                             CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
        lv_count = lv_count + 1.
      ENDLOOP.
      IF lv_count <> lv_quan.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |{ <ls_quant>-matnr } needs one serial number per piece: { CONV decfloat34( lv_quan ) } expected, { lv_count } given|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT it_stock ASSIGNING <ls_row>.
        CLEAR ls_stock.
        MOVE-CORRESPONDING <ls_row> TO ls_stock.
        ASSIGN COMPONENT `SCRAP_QUANTITY` OF STRUCTURE <ls_row> TO <lv_scrap>.
        IF sy-subrc = 0.
          lv_quan = <lv_scrap>.
        ENDIF.
        READ TABLE ls_ewm-t_quant ASSIGNING <ls_quant> WITH KEY guid_stock = ls_stock-guid_stock.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        LOOP AT lt_serid INTO ls_serid.
          DELETE ls_ewm-t_serial WHERE guid_stock = <ls_quant>-guid_stock AND serid = ls_serid-serid.
        ENDLOOP.
        <ls_quant>-quan  = <ls_quant>-quan - lv_quan.
        <ls_quant>-quana = <ls_quant>-quan.
        IF <ls_quant>-quan <= 0.
          DELETE ls_ewm-t_quant WHERE guid_stock = ls_stock-guid_stock.
        ENDIF.
      ENDLOOP.
      " the warehouse document of the posting
      ls_ewm-last_tanum = ls_ewm-last_tanum + 1.
      ev_tanum = zabaputil_cl_bus_mock=>plain( ls_ewm-last_tanum ).
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Stock scrapped, warehouse document { ev_tanum }|
                                                         iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~find_packspec.

    CLEAR: et_packspec, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `find_packspec( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_next_stock_type.

    CLEAR: ev_cat, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_next_stock_type( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_packspec_content.

    CLEAR: et_content, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_packspec_content( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~maintain_products.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `maintain_products( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_available_by_product.

    CLEAR: et_stock, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_available_by_product( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_batch.

    CLEAR: es_batch, et_val_num, et_val_char, et_val_curr, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_batch( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~determine_quantity_class.

    CLEAR: ev_quancla, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `determine_quantity_class( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_external_products.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_external_products( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~lock_products.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `lock_products( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~unlock_products.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `unlock_products( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_product_ids.

    CLEAR: et_matid, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_product_ids( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_batch_ids.

    CLEAR: et_batchid, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_batch_ids( ) of ewm_stock is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_products.

    DATA lv_matid TYPE zabaputil_if_bus_ewm_stock=>ty_matid.
    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_matid> TYPE any.

    CLEAR: et_product, ev_is_error, et_bapiret.

    IF it_matid IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No product id given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    DATA(lt_product) = zabaputil_cl_bus_mock=>ms_ewm-t_product.
    " a row is the product id itself or a structure with the component MATID
    LOOP AT it_matid ASSIGNING <ls_row>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT 'MATID' OF STRUCTURE <ls_row> TO <lv_matid>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        lv_matid = <lv_matid>.
      ELSE.
        lv_matid = <ls_row>.
      ENDIF.
      IF lv_matid IS INITIAL OR line_exists( et_product[ matid = lv_matid ] ).
        CONTINUE.
      ENDIF.
      READ TABLE lt_product INTO DATA(ls_product) WITH KEY matid = lv_matid.
      IF sy-subrc <> 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Product { lv_matid } not found|
                                                                     iv_type    = 'W'
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( matid = ls_product-matid
                      matnr = zabaputil_cl_bus_mock=>plain( ls_product-matnr )
                      maktx = ls_product-maktx
                      meins = ls_product-meins ) INTO TABLE et_product.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_stock~read_physical_hu_volume.

    TYPES:
      BEGIN OF ty_s_hu,
        huident TYPE string,
        volume  TYPE decfloat34,
        unit    TYPE c LENGTH 3,
        quan    TYPE decfloat34,
      END OF ty_s_hu.
    DATA lt_hu    TYPE HASHED TABLE OF ty_s_hu WITH UNIQUE KEY huident.
    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_hu    TYPE string.

    CLEAR: et_stock, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    IF lv_lgnum IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No warehouse number given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " the net volume of every handling unit of the warehouse and the quantity it holds
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_hu INTO DATA(ls_hu) WHERE lgnum = lv_lgnum AND n_volume > 0.
      INSERT VALUE #( huident = zabaputil_cl_bus_mock=>plain( ls_hu-huident )
                      volume  = ls_hu-n_volume
                      unit    = ls_hu-unit_gv ) INTO TABLE lt_hu.
    ENDLOOP.
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_quant INTO DATA(ls_quant) WHERE lgnum = lv_lgnum AND huident IS NOT INITIAL.
      " the key in a variable: a read by the table key, not a search of every line
      lv_hu = zabaputil_cl_bus_mock=>plain( ls_quant-huident ).
      READ TABLE lt_hu ASSIGNING FIELD-SYMBOL(<ls_hu>) WITH TABLE KEY huident = lv_hu.
      IF sy-subrc = 0.
        <ls_hu>-quan = <ls_hu>-quan + ls_quant-quan.
      ENDIF.
    ENDLOOP.

    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_quant INTO ls_quant WHERE lgnum = lv_lgnum.
      CLEAR: ls_quant-volum, ls_quant-unit_v.
      IF ls_quant-huident IS NOT INITIAL.
        lv_hu = zabaputil_cl_bus_mock=>plain( ls_quant-huident ).
        READ TABLE lt_hu ASSIGNING <ls_hu> WITH TABLE KEY huident = lv_hu.
        IF sy-subrc = 0 AND <ls_hu>-quan > 0.
          ls_quant-volum  = <ls_hu>-volume * ls_quant-quan / <ls_hu>-quan.
          ls_quant-unit_v = <ls_hu>-unit.
        ENDIF.
      ENDIF.
      INSERT ls_quant INTO TABLE et_stock.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.


  METHOD zabaputil_if_bus_ewm_stock~change_stock_type.

    DATA lv_lgnum  TYPE c LENGTH 4.
    DATA lv_cat    TYPE c LENGTH 2.
    DATA lv_unit   TYPE c LENGTH 3.
    DATA lv_guid   TYPE zabaputil_if_bus_ewm_stock=>ty_matid.
    DATA lv_parent TYPE zabaputil_if_bus_ewm_stock=>ty_matid.
    DATA lv_quan   TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA ls_quant  TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_found  TYPE abap_bool.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    lv_lgnum  = to_upper( condense( iv_lgnum ) ).
    lv_cat    = to_upper( condense( iv_cat ) ).
    lv_unit   = to_upper( condense( iv_unit ) ).
    lv_guid   = iv_guid_stock.
    lv_parent = iv_guid_parent.
    lv_quan   = iv_quantity.
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).

    LOOP AT ls_ewm-t_quant INTO ls_quant WHERE lgnum = lv_lgnum AND guid_stock = lv_guid AND guid_parent = lv_parent.
      lv_found = abap_true.
      EXIT.
    ENDLOOP.
    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The stock does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      IF lv_cat IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No stock type given`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_cat = ls_quant-cat.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The stock has the stock type { lv_cat } already|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF lv_quan <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_quan > ls_quant-quan.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The quantity is greater than the stock`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF lv_unit <> ls_quant-meins.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { lv_unit } is not the unit { ls_quant-meins } of the stock|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF line_exists( ls_ewm-t_serial[ guid_stock = lv_guid ] ).
        " the serial numbers would have to follow the quantity
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Stock with serial numbers is not mocked`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_quant ASSIGNING <ls_quant> WHERE guid_stock = lv_guid AND guid_parent = lv_parent.
        <ls_quant>-quan  = <ls_quant>-quan - lv_quan.
        <ls_quant>-quana = <ls_quant>-quan.
      ENDLOOP.
      DELETE ls_ewm-t_quant WHERE guid_stock = lv_guid AND guid_parent = lv_parent AND quan <= 0.
      " the same place, the new stock type: added to a quant that has it already
      ls_quant-cat = lv_cat.
      zabaputil_cl_bus_mock=>ewm_quant_put( EXPORTING is_quant   = ls_quant
                                                      iv_huident = ls_quant-huident
                                                      iv_lgpla   = ls_quant-lgpla
                                                      iv_quan    = lv_quan
                                            CHANGING  cs_ewm     = ls_ewm ).
      " the warehouse document of the posting change
      ls_ewm-last_tanum = ls_ewm-last_tanum + 1.
      ev_tanum = zabaputil_cl_bus_mock=>plain( ls_ewm-last_tanum ).
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Stock type changed to { lv_cat }, warehouse document { ev_tanum }|
                                                         iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
