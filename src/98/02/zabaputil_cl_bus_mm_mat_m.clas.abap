"! Mock of zabaputil_if_bus_mm_mat
CLASS zabaputil_cl_bus_mm_mat_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_mat.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_mat_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_mm_mat~read.

    DATA lv_found TYPE abap_bool.

    CLEAR: es_mara, es_marc, ev_is_error, et_bapiret.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    DATA(lv_werks) = zabaputil_cl_bus_mock=>plain( iv_werks ).

    LOOP AT ls_mm-t_mara INTO DATA(ls_mara).
      IF zabaputil_cl_bus_mock=>plain( ls_mara-matnr ) = lv_matnr.
        es_mara = ls_mara.
        lv_found = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.

    " a product of the sample warehouse is a material as well, as read_list( ) has it
    IF lv_found = abap_false.
      LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_product INTO DATA(ls_product).
        IF zabaputil_cl_bus_mock=>plain( ls_product-matnr ) = lv_matnr.
          es_mara = VALUE #( matnr = ls_product-matnr
                             meins = ls_product-meins
                             mtart = COND #( WHEN ls_product-matnr CP 'PK-*' THEN 'VERP' ELSE 'HAWA' ) ).
          lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_werks IS NOT INITIAL.
      lv_found = abap_false.
      LOOP AT ls_mm-t_marc INTO DATA(ls_marc) WHERE werks = lv_werks.
        IF zabaputil_cl_bus_mock=>plain( ls_marc-matnr ) = lv_matnr.
          es_marc = ls_marc.
          lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_found = abap_false.
        CLEAR es_mara.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } is not maintained in plant { lv_werks }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~change.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~change_weight.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    DATA(lv_gewei) = to_upper( condense( iv_gewei ) ).

    FIELD-SYMBOLS <ls_mara> LIKE LINE OF ls_mm-t_mara.
    LOOP AT ls_mm-t_mara ASSIGNING FIELD-SYMBOL(<ls_mara_hit>).
      IF zabaputil_cl_bus_mock=>plain( <ls_mara_hit>-matnr ) = lv_matnr.
        ASSIGN <ls_mara_hit> TO <ls_mara>.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF <ls_mara> IS NOT ASSIGNED.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF iv_brgew < 0 OR iv_ntgew < 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `A weight cannot be negative`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF iv_ntgew > iv_brgew.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The net weight is more than the gross weight`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_gewei IS INITIAL AND iv_brgew > 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a weight unit`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      <ls_mara>-brgew = iv_brgew.
      <ls_mara>-ntgew = iv_ntgew.
      <ls_mara>-gewei = lv_gewei.
      <ls_mara>-laeda = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      <ls_mara>-aenam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } changed|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~change_mrp_controller.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    DATA(lv_werks) = to_upper( condense( iv_werks ) ).

    FIELD-SYMBOLS <ls_marc> LIKE LINE OF ls_mm-t_marc.
    LOOP AT ls_mm-t_marc ASSIGNING FIELD-SYMBOL(<ls_marc_hit>) WHERE werks = lv_werks.
      IF zabaputil_cl_bus_mock=>plain( <ls_marc_hit>-matnr ) = lv_matnr.
        ASSIGN <ls_marc_hit> TO <ls_marc>.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF <ls_marc> IS NOT ASSIGNED.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } is not maintained in plant { lv_werks }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF strlen( condense( iv_dispo ) ) > 3.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |MRP controller { condense( iv_dispo ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      <ls_marc>-dispo = to_upper( condense( iv_dispo ) ).
      zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } changed in plant { lv_werks }|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~set_deletion_flag.

    DATA lv_found TYPE abap_bool.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    DATA(lv_werks) = to_upper( condense( iv_werks ) ).
    DATA(lv_flag) = COND abap_bool( WHEN iv_flag = abap_true THEN 'X' ).

    " client wide: the general data; with a plant: the plant data of that plant
    IF lv_werks IS INITIAL.
      LOOP AT ls_mm-t_mara ASSIGNING FIELD-SYMBOL(<ls_mara>).
        IF zabaputil_cl_bus_mock=>plain( <ls_mara>-matnr ) = lv_matnr.
          <ls_mara>-lvorm = lv_flag.
          lv_found = abap_true.
        ENDIF.
      ENDLOOP.
    ELSE.
      LOOP AT ls_mm-t_marc ASSIGNING FIELD-SYMBOL(<ls_marc>) WHERE werks = lv_werks.
        IF zabaputil_cl_bus_mock=>plain( <ls_marc>-matnr ) = lv_matnr.
          <ls_marc>-lvorm = lv_flag.
          lv_found = abap_true.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = COND #( WHEN lv_werks IS INITIAL THEN |Material { lv_matnr } does not exist|
                                       ELSE |Material { lv_matnr } is not maintained in plant { lv_werks }| )
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = COND #( WHEN iv_flag = abap_true THEN |Material { lv_matnr } is flagged for deletion|
                                       ELSE |Deletion flag of material { lv_matnr } removed| )
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_texts.

    DATA ls_makt TYPE zabaputil_if_bus_mm_mat=>ty_s_makt.

    CLEAR: et_makt, ev_is_error, et_bapiret.

    " the materials of the mock are the products of the sample warehouse; they have one
    " text, whatever the language. A material that does not exist is no error: it is
    " not in the result
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_product INTO DATA(ls_product).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_product-matnr
                                             it_range = it_matnr ) = abap_false.
        CONTINUE.
      ENDIF.
      CLEAR ls_makt.
      ls_makt-matnr = ls_product-matnr.
      ls_makt-spras = 'E'.
      ls_makt-maktx = ls_product-maktx.
      ls_makt-maktg = to_upper( ls_product-maktx ).
      INSERT ls_makt INTO TABLE et_makt.
    ENDLOOP.
    " and the materials of inventory management that are no product of the warehouse
    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_makt INTO ls_makt.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_makt-matnr
                                             it_range = it_matnr ) = abap_true
          AND NOT line_exists( et_makt[ matnr = ls_makt-matnr ] ).
        INSERT ls_makt INTO TABLE et_makt.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_units.

    DATA lv_meinh TYPE c LENGTH 3.

    CLEAR: et_marm, ev_is_error, et_bapiret.

    " the units of measure besides the base unit: those of the warehouse sample
    " and those sales and distribution weighs by; a material without one is no error
    lv_meinh = to_upper( condense( iv_meinh ) ).
    DATA(lt_marm) = zabaputil_cl_bus_mock=>ewm_get( )-t_marm.
    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_marm INTO DATA(ls_sd).
      IF NOT line_exists( lt_marm[ matnr = ls_sd-matnr meinh = ls_sd-meinh ] ).
        INSERT ls_sd INTO TABLE lt_marm.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_marm INTO DATA(ls_marm).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_marm-matnr
                                             it_range = it_matnr ) = abap_false
          OR ( lv_meinh IS NOT INITIAL AND ls_marm-meinh <> lv_meinh ).
        CONTINUE.
      ENDIF.
      INSERT ls_marm INTO TABLE et_marm.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_valuation.

    DATA lv_bwkey TYPE c LENGTH 4.
    DATA lv_bwtar TYPE c LENGTH 10.

    CLEAR: et_valuation, ev_is_error, et_bapiret.

    lv_bwkey = to_upper( condense( iv_bwkey ) ).
    lv_bwtar = to_upper( condense( iv_bwtar ) ).
    IF lv_bwkey IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a valuation area`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " the valuation of the plant; a material not valuated there is no error
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_valuation INTO DATA(ls_valuation)
         WHERE bwkey = lv_bwkey AND bwtar = lv_bwtar.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_valuation-matnr
                                             it_range = it_matnr ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_valuation INTO TABLE et_valuation.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_stock.

    CLEAR: et_mard, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_stock( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_batch_stock.

    DATA ls_mchb  TYPE zabaputil_if_bus_mm_mat=>ty_s_mchb.
    DATA lt_stock TYPE zabaputil_if_bus_mm_mat=>ty_t_stock_overview.

    CLEAR: et_mchb, ev_is_error, et_bapiret.

    " the plant's own stock of the batches - without a material nothing, as MCHB
    IF it_matnr IS NOT INITIAL.
      lt_stock = zabaputil_cl_bus_mock=>mm_get( )-t_stock.
      LOOP AT lt_stock INTO DATA(ls_stock).
        IF ls_stock-charg IS INITIAL OR ls_stock-sobkz IS NOT INITIAL
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_stock-matnr
                                               it_range = it_matnr ) = abap_false
            OR ( iv_werks IS NOT INITIAL AND ls_stock-werks <> iv_werks )
            OR ( iv_lgort IS NOT INITIAL AND ls_stock-lgort <> iv_lgort ).
          CONTINUE.
        ENDIF.
        CLEAR ls_mchb.
        ls_mchb-matnr = ls_stock-matnr.
        ls_mchb-werks = ls_stock-werks.
        ls_mchb-lgort = ls_stock-lgort.
        ls_mchb-charg = ls_stock-charg.
        ls_mchb-clabs = ls_stock-labst.
        ls_mchb-cinsm = ls_stock-insme.
        ls_mchb-cspem = ls_stock-speme.
        INSERT ls_mchb INTO TABLE et_mchb.
      ENDLOOP.
      SORT et_mchb BY matnr werks lgort charg.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_description.

    DATA lt_matnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_makt  TYPE zabaputil_if_bus_mm_mat=>ty_t_makt.

    CLEAR: es_makt, ev_maktx, ev_is_error, et_bapiret.

    " the text read_texts( ) has for the material
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = zabaputil_cl_bus_mock=>plain( iv_matnr ) ) INTO TABLE lt_matnr.
    zabaputil_if_bus_mm_mat~read_texts( EXPORTING it_matnr = lt_matnr
                                                  iv_spras = iv_spras
                                        IMPORTING et_makt  = lt_makt ).
    IF lt_makt IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Material { zabaputil_cl_bus_mock=>plain( iv_matnr ) } has no short text|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      es_makt  = lt_makt[ 1 ].
      ev_maktx = condense( es_makt-maktx ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~convert_unit.

    DATA lv_out   TYPE decfloat34.
    DATA lv_known TYPE abap_bool.

    CLEAR: ev_menge, ev_is_error, et_bapiret.

    " units of mass only, by their factor to the kilogram
    zabaputil_cl_bus_mock=>weight_convert( EXPORTING iv_weight = iv_menge
                                                     iv_from   = iv_meins_in
                                                     iv_to     = iv_meins_out
                                           IMPORTING ev_weight = lv_out
                                                     ev_known  = lv_known ).
    IF lv_known = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ iv_meins_in } cannot be converted to { iv_meins_out }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ev_menge = lv_out.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_list.

    DATA ls_mara TYPE zabaputil_if_bus_mm_mat=>ty_s_mara.

    CLEAR: et_mara, ev_is_error, et_bapiret.

    DATA(lt_mm_mara) = zabaputil_cl_bus_mock=>mm_get( )-t_mara.

    " the materials are the products of the sample warehouse; the packaging materials
    " (PK-...) are of type VERP, the others trading goods
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_product INTO DATA(ls_product).
      IF iv_max_rows > 0 AND lines( et_mara ) >= iv_max_rows.
        EXIT.
      ENDIF.
      CLEAR ls_mara.
      ls_mara-matnr = ls_product-matnr.
      ls_mara-meins = ls_product-meins.
      ls_mara-mtart = COND #( WHEN ls_product-matnr CP 'PK-*' THEN 'VERP' ELSE 'HAWA' ).
      " batch management as inventory management has it
      READ TABLE lt_mm_mara INTO DATA(ls_mm_mara) WITH KEY matnr = ls_product-matnr.
      IF sy-subrc = 0.
        ls_mara-xchpf = ls_mm_mara-xchpf.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-matnr
                                             it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-mtart
                                                 it_range = it_mtart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-matkl
                                                 it_range = it_matkl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-ean11
                                                 it_range = it_ean11 ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_mara
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_mara INTO TABLE et_mara.
    ENDLOOP.
    " and the materials of inventory management that are no product of the warehouse
    LOOP AT lt_mm_mara INTO ls_mara.
      IF ( iv_max_rows > 0 AND lines( et_mara ) >= iv_max_rows ) OR line_exists( et_mara[ matnr = ls_mara-matnr ] ).
        CONTINUE.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-matnr
                                             it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-mtart
                                                 it_range = it_mtart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-matkl
                                                 it_range = it_matkl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mara-ean11
                                                 it_range = it_ean11 ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_mara
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_mara INTO TABLE et_mara.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_plant_list.

    CLEAR: et_marc, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_marc INTO DATA(ls_marc).
      IF iv_max_rows > 0 AND lines( et_marc ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_marc-matnr
                                             it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_marc-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_marc
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_marc INTO TABLE et_marc.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_so_stock_list.

    CLEAR: et_mska, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_so_stock_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_vendor_stock_list.

    CLEAR: et_mslb, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_vendor_stock_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_cust_stock_list.

    CLEAR: et_msku, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_cust_stock_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_consign_stock_list.

    CLEAR: et_mkol, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_consign_stock_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_so_valuation_list.

    CLEAR: et_ebew, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_so_valuation_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_project_stock_list.

    CLEAR: et_mspr, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_project_stock_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_documents_list.

    CLEAR: et_drad, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_documents_list( ) of mm_mat is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_mat~read_stock_overview.

    CLEAR: et_stock, ev_is_error, et_bapiret.

    IF it_matnr IS INITIAL AND it_werks IS INITIAL AND it_lgort IS INITIAL AND it_charg IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give at least one range: the whole stock is not read`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_stock INTO DATA(ls_stock).
        " a storage location given leaves out the stock without one (at the vendor, at
        " the customer), a batch given the stock without one
        IF ( it_lgort IS NOT INITIAL AND ls_stock-lgort IS INITIAL )
            OR ( it_charg IS NOT INITIAL AND ls_stock-charg IS INITIAL )
            OR ( iv_special = abap_false AND ls_stock-sobkz IS NOT INITIAL )
            OR ( iv_zero = abap_false AND ls_stock-labst = 0 AND ls_stock-insme = 0 AND ls_stock-speme = 0 ).
          CONTINUE.
        ENDIF.
        IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_stock-matnr
                                               it_range = it_matnr ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_stock-werks
                                                   it_range = it_werks ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_stock-lgort
                                                   it_range = it_lgort ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_stock-charg
                                                   it_range = it_charg ) = abap_false.
          CONTINUE.
        ENDIF.
        INSERT ls_stock INTO TABLE et_stock.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
