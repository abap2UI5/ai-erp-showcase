"! <p class="shorttext synchronized" lang="en">Material documents - the system</p>
"!
"! Reads and cancels through business-api: the items that match the
"! filter (zabaputil_if_bus_mm_gmvt=>read_items_list - the posting date
"! and the user by MSEG-BUDAT_MKPF and USNAM_MKPF), the headers of their
"! documents (read_list), the reversals of them (items whose SMBLN is one
"! of the documents), the short texts of the materials
"! (zabaputil_if_bus_mm_mat=>read_texts) and of the movement types
"! (zabaputil_if_bus_ca_org=>read_movement_texts_list). A reversal is one
"! call of zabaputil_if_bus_mm_gmvt=>cancel with its commit.
CLASS zcerp_cl_im_doc_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_doc_source.

    "! At most that many items are read for a list
    CONSTANTS c_max_items TYPE i VALUE 2000.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_doc_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_doc_source~documents_read.

    DATA lt_mblnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_mjahr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_budat   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_smbln   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA ls_doc     TYPE zcerp_if_im_doc_source=>ty_s_document.

    CLEAR: documents, messages.

    DATA(lo_gmvt) = zabaputil_cl_bus_factory=>mm_gmvt( ).

    IF filter-document IS NOT INITIAL.
      lt_mblnr = VALUE #( ( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( condense( filter-document ) ) ) ).
      IF filter-year IS NOT INITIAL.
        lt_mjahr = VALUE #( ( sign = `I` option = `EQ` low = condense( filter-year ) ) ).
      ENDIF.
    ELSE.
      IF filter-material IS INITIAL AND filter-plant IS INITIAL AND filter-date_from IS INITIAL.
        INSERT `Enter a material, a plant or a posting date.` INTO TABLE messages.
        RETURN.
      ENDIF.
      lt_matnr = filter-material.
      INSERT LINES OF zabaputil_cl_util_util_context=>range_alpha_in( val    = filter-material
                                                                      length = 18 ) INTO TABLE lt_matnr.
      SORT lt_matnr BY sign option low high.
      DELETE ADJACENT DUPLICATES FROM lt_matnr COMPARING sign option low high.
      IF filter-date_from IS NOT INITIAL AND filter-date_to IS NOT INITIAL.
        lt_budat = VALUE #( ( sign = `I` option = `BT` low = filter-date_from high = filter-date_to ) ).
      ELSEIF filter-date_from IS NOT INITIAL.
        lt_budat = VALUE #( ( sign = `I` option = `GE` low = filter-date_from ) ).
      ELSEIF filter-date_to IS NOT INITIAL.
        lt_budat = VALUE #( ( sign = `I` option = `LE` low = filter-date_to ) ).
      ENDIF.
      IF lt_budat IS NOT INITIAL.
        INSERT VALUE #( name = `BUDAT_MKPF` t_range = lt_budat ) INTO TABLE lt_selopt.
      ENDIF.
      IF filter-user IS NOT INITIAL.
        INSERT VALUE #( name = `USNAM_MKPF` t_range = filter-user ) INTO TABLE lt_selopt.
      ENDIF.
    ENDIF.

    lo_gmvt->read_items_list( EXPORTING it_mblnr    = lt_mblnr
                                        it_mjahr    = lt_mjahr
                                        it_matnr    = lt_matnr
                                        it_werks    = filter-plant
                                        it_bwart    = filter-movement_type
                                        it_selopt   = lt_selopt
                                        iv_max_rows = c_max_items
                              IMPORTING et_mseg     = DATA(lt_mseg)
                                        ev_is_error = lv_error
                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_mseg IS INITIAL.
      RETURN.
    ENDIF.

    " the headers of the documents found, and the documents that cancel them
    CLEAR lt_mblnr.
    LOOP AT lt_mseg INTO DATA(ls_mseg).
      IF NOT line_exists( lt_mblnr[ low = ls_mseg-mblnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_mseg-mblnr ) INTO TABLE lt_mblnr.
      ENDIF.
    ENDLOOP.
    lo_gmvt->read_list( EXPORTING it_mblnr    = lt_mblnr
                        IMPORTING et_mkpf     = DATA(lt_mkpf)
                                  ev_is_error = lv_error
                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lt_smbln = lt_mblnr.
    lo_gmvt->read_items_list( EXPORTING it_selopt = VALUE #( ( name = `SMBLN` t_range = lt_smbln ) )
                              IMPORTING et_mseg   = DATA(lt_reversal) ).

    LOOP AT lt_mkpf INTO DATA(ls_mkpf).
      " a document of another year with the same number is not one of them
      IF NOT line_exists( lt_mseg[ mblnr = ls_mkpf-mblnr mjahr = ls_mkpf-mjahr ] ).
        CONTINUE.
      ENDIF.
      CLEAR ls_doc.
      ls_doc-document     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mkpf-mblnr ).
      ls_doc-year         = ls_mkpf-mjahr.
      ls_doc-posting_date = ls_mkpf-budat.
      ls_doc-entry_date   = ls_mkpf-cpudt.
      ls_doc-entry_time   = ls_mkpf-cputm.
      ls_doc-user         = ls_mkpf-usnam.
      ls_doc-text         = ls_mkpf-bktxt.
      ls_doc-reference    = ls_mkpf-xblnr.
      " every item of the document, not only those that matched
      LOOP AT lt_mseg INTO ls_mseg WHERE mblnr = ls_mkpf-mblnr AND mjahr = ls_mkpf-mjahr.
        ls_doc-items = ls_doc-items + 1.
        " the movement types have three characters - one is not part of another
        IF NOT contains( val = ls_doc-movement_types
                         sub = |{ ls_mseg-bwart }| ).
          ls_doc-movement_types = COND #( WHEN ls_doc-movement_types IS INITIAL THEN ls_mseg-bwart
                                          ELSE |{ ls_doc-movement_types }, { ls_mseg-bwart }| ).
        ENDIF.
        IF ls_mseg-smbln IS NOT INITIAL.
          ls_doc-cancels = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mseg-smbln ).
        ENDIF.
      ENDLOOP.
      LOOP AT lt_reversal INTO DATA(ls_reversal) WHERE smbln = ls_mkpf-mblnr AND sjahr = ls_mkpf-mjahr.
        ls_doc-cancelled_by = zabaputil_cl_util_util_context=>conv_alpha_out( ls_reversal-mblnr ).
        EXIT.
      ENDLOOP.
      INSERT ls_doc INTO TABLE documents.
    ENDLOOP.

    SORT documents BY posting_date DESCENDING entry_date DESCENDING entry_time DESCENDING document DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_im_doc_source~items_read.

    DATA lt_mblnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_mjahr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bwart   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_spras   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: items, messages.

    lt_mblnr = VALUE #( ( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( condense( document ) ) ) ).
    lt_mjahr = VALUE #( ( sign = `I` option = `EQ` low = condense( year ) ) ).
    zabaputil_cl_bus_factory=>mm_gmvt( )->read_items_list( EXPORTING it_mblnr    = lt_mblnr
                                                                     it_mjahr    = lt_mjahr
                                                           IMPORTING et_mseg     = DATA(lt_mseg)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_mseg IS INITIAL.
      INSERT |Material document { document } / { year } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.

    LOOP AT lt_mseg INTO DATA(ls_mseg).
      IF NOT line_exists( lt_matnr[ low = ls_mseg-matnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_mseg-matnr ) INTO TABLE lt_matnr.
      ENDIF.
      IF NOT line_exists( lt_bwart[ low = ls_mseg-bwart ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_mseg-bwart ) INTO TABLE lt_bwart.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).
    lt_spras = VALUE #( ( sign = `I` option = `EQ` low = sy-langu ) ).
    zabaputil_cl_bus_factory=>ca_org( )->read_movement_texts_list( EXPORTING it_spras = lt_spras
                                                                             it_bwart = lt_bwart
                                                                   IMPORTING et_t156t = DATA(lt_t156t) ).
    " the text without special stock and movement indicator names a movement type
    SORT lt_t156t BY bwart sobkz kzbew kzzug kzvbr.

    SORT lt_mseg BY zeile.
    LOOP AT lt_mseg INTO ls_mseg.
      INSERT VALUE #( item          = |{ ls_mseg-zeile ALPHA = OUT }|
                      movement_type = ls_mseg-bwart
                      movement_text = VALUE #( lt_t156t[ bwart = ls_mseg-bwart ]-btext OPTIONAL )
                      material      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mseg-matnr )
                      description   = VALUE #( lt_makt[ matnr = ls_mseg-matnr ]-maktx OPTIONAL )
                      plant         = ls_mseg-werks
                      location      = ls_mseg-lgort
                      batch         = ls_mseg-charg
                      quantity      = COND #( WHEN ls_mseg-erfmg IS INITIAL THEN ls_mseg-menge ELSE ls_mseg-erfmg )
                      unit          = COND #( WHEN ls_mseg-erfme IS INITIAL THEN ls_mseg-meins ELSE ls_mseg-erfme )
                      sign          = ls_mseg-shkzg
                      cost_center   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mseg-kostl )
                      order_id      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mseg-aufnr )
                      to_plant      = ls_mseg-umwrk
                      to_location   = ls_mseg-umlgo
                      text          = ls_mseg-sgtxt ) INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_doc_source~cancel.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: reversal, is_error, messages.

    zabaputil_cl_bus_factory=>mm_gmvt( )->cancel( EXPORTING iv_mblnr        = zabaputil_cl_util_util_context=>conv_alpha_in( condense( document ) )
                                                            iv_mjahr        = condense( year )
                                                            iv_budat        = date
                                                            iv_commit       = abap_true
                                                  IMPORTING ev_mblnr_cancel = reversal
                                                            ev_is_error     = is_error
                                                            et_bapiret      = lt_bapiret ).
    IF is_error = abap_true OR reversal IS INITIAL.
      is_error = abap_true.
      CLEAR reversal.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The reversal did not result in a material document.` INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.
    reversal = zabaputil_cl_util_util_context=>conv_alpha_out( reversal ).

  ENDMETHOD.

ENDCLASS.
