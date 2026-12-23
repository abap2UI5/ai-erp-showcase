"! Mock of zabaputil_if_bus_mm_bom
"!
"! read( ) reads the material BOMs of the test data of zabaputil_cl_bus_mock
"! (mm_md_get) - the two pumps of plant 1000. The lists are not mocked.
CLASS zabaputil_cl_bus_mm_bom_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_bom.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_bom_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_mm_bom~read.

    DATA lv_stlnr TYPE c LENGTH 8.
    DATA lv_stlal TYPE c LENGTH 2.

    CLEAR: et_stko, et_stpo, ev_is_error, et_bapiret.

    DATA(ls_mm_md) = zabaputil_cl_bus_mock=>mm_md_get( ).
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    DATA(lv_werks) = to_upper( condense( iv_werks ) ).
    DATA(lv_stlan) = condense( iv_stlan ).
    DATA(lv_alt) = zabaputil_cl_bus_mock=>plain( iv_stlal ).

    " the assignment of the material - the first alternative when none is given
    LOOP AT ls_mm_md-t_mast INTO DATA(ls_mast) WHERE werks = lv_werks AND stlan = lv_stlan.
      IF zabaputil_cl_bus_mock=>plain( ls_mast-matnr ) = lv_matnr
          AND ( lv_alt IS INITIAL OR zabaputil_cl_bus_mock=>plain( ls_mast-stlal ) = lv_alt ).
        lv_stlnr = ls_mast-stlnr.
        lv_stlal = ls_mast-stlal.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF lv_stlnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } has no BOM in plant { lv_werks }, usage { lv_stlan }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " the values in the external format, as the BOM API gives them
      LOOP AT ls_mm_md-t_stko INTO DATA(ls_stko) WHERE stlnr = lv_stlnr AND stlal = lv_stlal AND datuv <= iv_datuv.
        INSERT VALUE #( bom_no     = ls_stko-stlnr
                        valid_from = |{ ls_stko-datuv+6(2) }.{ ls_stko-datuv+4(2) }.{ ls_stko-datuv(4) }|
                        delete_ind = ls_stko-loekz
                        base_quan  = condense( |{ ls_stko-bmeng }| )
                        base_unit  = ls_stko-bmein
                        bom_status = ls_stko-stlst
                        bom_text   = ls_stko-stktx
                        laboratory = ls_stko-labor
                        created_on = |{ ls_stko-andat+6(2) }.{ ls_stko-andat+4(2) }.{ ls_stko-andat(4) }|
                        created_by = ls_stko-annam ) INTO TABLE et_stko.
      ENDLOOP.
      IF et_stko IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The BOM of material { lv_matnr } is not valid on { iv_datuv }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      LOOP AT ls_mm_md-t_stpo INTO DATA(ls_stpo) WHERE stlnr = lv_stlnr AND datuv <= iv_datuv AND lkenz IS INITIAL.
        INSERT VALUE #( item_categ = ls_stpo-postp
                        item_no    = ls_stpo-posnr
                        component  = ls_stpo-idnrk
                        comp_qty   = condense( |{ ls_stpo-menge }| )
                        comp_unit  = ls_stpo-meins
                        fixed_qty  = ls_stpo-fmeng
                        item_text1 = ls_stpo-potx1
                        item_text2 = ls_stpo-potx2
                        sortstring = ls_stpo-sortf
                        rel_cost   = ls_stpo-sanka
                        rel_prod   = ls_stpo-sanin
                        spare_part = ls_stpo-erskz
                        issue_loc  = ls_stpo-lgort
                        supplyarea = ls_stpo-prvbe
                        item_node  = ls_stpo-stlkn
                        item_count = ls_stpo-stpoz
                        bom_no     = ls_stpo-stlnr
                        valid_from = |{ ls_stpo-datuv+6(2) }.{ ls_stpo-datuv+4(2) }.{ ls_stpo-datuv(4) }| ) INTO TABLE et_stpo.
      ENDLOOP.
      SORT et_stpo BY item_no.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_bom~read_links_list.

    CLEAR: et_mast, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_links_list( ) of mm_bom is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_bom~read_headers_list.

    CLEAR: et_stko, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_headers_list( ) of mm_bom is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_bom~read_items_list.

    CLEAR: et_stpo, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_items_list( ) of mm_bom is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
