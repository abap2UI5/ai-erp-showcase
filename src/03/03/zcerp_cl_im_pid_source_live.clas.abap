"! <p class="shorttext synchronized" lang="en">Physical inventory documents - the system</p>
"!
"! Reads and posts through business-api: the headers of the documents
"! (zabaputil_if_bus_mm_inv=>read_list) and their items (read_items_list,
"! read) - the status of a document follows from IKPF-DSTAT and the counted
"! items -, the short texts and the valuation of the materials in the plant
"! (zabaputil_if_bus_mm_mat=>read_texts, read_valuation - VERPR for price
"! control V, STPRS otherwise, per PEINH units) and the stock of a storage
"! location as the stock overview reads it (zcerp_cl_im_stock_source_live).
"!
"! A new document is zabaputil_if_bus_mm_inv=>create with its commit; the
"! differences are post_differences with its commit - its material
"! document is read from the items of the document afterwards, as the
"! module returns none.
CLASS zcerp_cl_im_pid_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_pid_source.

    "! At most that many documents are listed
    CONSTANTS c_max_documents TYPE i VALUE 500.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the header of a new document - the fields of
    " BAPI_PHYSINV_CREATE_HEAD this class fills; business-api moves them by
    " field name
    TYPES:
      BEGIN OF ty_s_pi_head,
        plant        TYPE c LENGTH 4,
        stge_loc     TYPE c LENGTH 4,
        doc_date     TYPE d,
        plan_date    TYPE d,
        post_block   TYPE c LENGTH 1,
        phys_inv_ref TYPE c LENGTH 16,
      END OF ty_s_pi_head.

    " an item of a new document - the fields of BAPI_PHYSINV_CREATE_ITEMS
    " this class fills
    TYPES:
      BEGIN OF ty_s_pi_item,
        material TYPE c LENGTH 40,
        batch    TYPE c LENGTH 10,
      END OF ty_s_pi_item.
    TYPES ty_t_pi_item TYPE STANDARD TABLE OF ty_s_pi_item WITH EMPTY KEY.

ENDCLASS.


CLASS zcerp_cl_im_pid_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_pid_source~documents_read.

    DATA lt_iblnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA ls_doc     TYPE zcerp_if_im_pid_source=>ty_s_document.

    CLEAR: documents, messages.

    DATA(lo_inv) = zabaputil_cl_bus_factory=>mm_inv( ).
    lo_inv->read_list( EXPORTING it_werks    = filter-plant
                                 it_lgort    = filter-location
                                 iv_max_rows = c_max_documents
                       IMPORTING et_ikpf     = DATA(lt_ikpf)
                                 ev_is_error = lv_error
                                 et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_ikpf IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_ikpf INTO DATA(ls_ikpf).
      IF NOT line_exists( lt_iblnr[ low = ls_ikpf-iblnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ikpf-iblnr ) INTO TABLE lt_iblnr.
      ENDIF.
    ENDLOOP.
    lo_inv->read_items_list( EXPORTING it_iblnr = lt_iblnr
                             IMPORTING et_iseg  = DATA(lt_iseg) ).

    LOOP AT lt_ikpf INTO ls_ikpf.
      CLEAR ls_doc.
      ls_doc-document  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ikpf-iblnr ).
      ls_doc-year      = ls_ikpf-gjahr.
      ls_doc-plant     = ls_ikpf-werks.
      ls_doc-location  = ls_ikpf-lgort.
      ls_doc-planned   = ls_ikpf-gidat.
      ls_doc-posted_on = ls_ikpf-budat.
      ls_doc-reference = ls_ikpf-xblni.
      ls_doc-user      = ls_ikpf-usnam.
      ls_doc-blocked   = xsdbool( ls_ikpf-sperr IS NOT INITIAL ).
      LOOP AT lt_iseg INTO DATA(ls_iseg) WHERE iblnr = ls_ikpf-iblnr AND gjahr = ls_ikpf-gjahr AND xloek IS INITIAL.
        ls_doc-items = ls_doc-items + 1.
        IF ls_iseg-xzael IS NOT INITIAL.
          ls_doc-counted = ls_doc-counted + 1.
        ENDIF.
      ENDLOOP.
      ls_doc-status = COND #( WHEN ls_ikpf-dstat = `X` THEN zcerp_if_im_pid_source=>cs_status-posted
                              WHEN ls_doc-counted = 0 THEN zcerp_if_im_pid_source=>cs_status-open
                              WHEN ls_doc-counted < ls_doc-items THEN zcerp_if_im_pid_source=>cs_status-counting
                              ELSE zcerp_if_im_pid_source=>cs_status-counted ).
      IF filter-status IS NOT INITIAL AND filter-status <> ls_doc-status.
        CONTINUE.
      ENDIF.
      INSERT ls_doc INTO TABLE documents.
    ENDLOOP.

    SORT documents BY year DESCENDING document DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_im_pid_source~items_read.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_price   TYPE zcerp_if_im_pid_source=>ty_amount.

    CLEAR: items, messages.

    zabaputil_cl_bus_factory=>mm_inv( )->read( EXPORTING iv_iblnr    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( document )
                                                                                                                       iv_length = 10 )
                                                         iv_gjahr    = condense( year )
                                               IMPORTING es_ikpf     = DATA(ls_ikpf)
                                                         et_iseg     = DATA(lt_iseg)
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF ls_ikpf IS INITIAL.
      INSERT |Inventory document { document } / { year } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.

    DELETE lt_iseg WHERE xloek IS NOT INITIAL.
    LOOP AT lt_iseg INTO DATA(ls_iseg).
      IF NOT line_exists( lt_matnr[ low = ls_iseg-matnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_iseg-matnr ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS NOT INITIAL.
      DATA(lo_mat) = zabaputil_cl_bus_factory=>mm_mat( ).
      lo_mat->read_texts( EXPORTING it_matnr = lt_matnr
                          IMPORTING et_makt  = DATA(lt_makt) ).
      lo_mat->read_valuation( EXPORTING it_matnr     = lt_matnr
                                        iv_bwkey     = ls_ikpf-werks
                              IMPORTING et_valuation = DATA(lt_valuation) ).
    ENDIF.

    SORT lt_iseg BY zeili.
    LOOP AT lt_iseg INTO ls_iseg.
      DATA(ls_value) = VALUE #( lt_valuation[ matnr = ls_iseg-matnr ] OPTIONAL ).
      lv_price = COND #( WHEN ls_value-vprsv = `V` THEN ls_value-verpr ELSE ls_value-stprs ).
      IF ls_value-peinh > 1.
        lv_price = lv_price / ls_value-peinh.
      ENDIF.
      INSERT VALUE #( item        = |{ ls_iseg-zeili ALPHA = OUT }|
                      material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-matnr )
                      description = VALUE #( lt_makt[ matnr = ls_iseg-matnr ]-maktx OPTIONAL )
                      batch       = ls_iseg-charg
                      book        = ls_iseg-buchm
                      counted_qty = ls_iseg-menge
                      unit        = ls_iseg-meins
                      counted     = xsdbool( ls_iseg-xzael IS NOT INITIAL )
                      posted      = xsdbool( ls_iseg-xdiff IS NOT INITIAL )
                      mat_doc     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-mblnr )
                      price       = lv_price
                      currency    = ls_value-waers ) INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_pid_source~stock_read.

    CLEAR: stock, messages.

    DATA(lv_plant)    = to_upper( condense( plant ) ).
    DATA(lv_location) = to_upper( condense( location ) ).
    IF lv_plant IS INITIAL OR lv_location IS INITIAL.
      INSERT `Enter a plant and a storage location.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lo_stock) = NEW zcerp_cl_im_stock_source_live( ).
    lo_stock->zcerp_if_im_stock_source~stock_read(
      EXPORTING filter   = VALUE #( plant    = VALUE #( ( sign = `I` option = `EQ` low = lv_plant ) )
                                    location = VALUE #( ( sign = `I` option = `EQ` low = lv_location ) ) )
      IMPORTING stock    = DATA(lt_stock)
                messages = messages ).

    LOOP AT lt_stock INTO DATA(ls_stock) WHERE special IS INITIAL.
      INSERT VALUE #( material     = ls_stock-material
                      description  = ls_stock-description
                      batch        = ls_stock-batch
                      unrestricted = ls_stock-unrestricted
                      inspection   = ls_stock-inspection
                      blocked      = ls_stock-blocked
                      unit         = ls_stock-unit ) INTO TABLE stock.
    ENDLOOP.
    SORT stock BY material batch.

  ENDMETHOD.

  METHOD zcerp_if_im_pid_source~create.

    DATA lt_item    TYPE ty_t_pi_item.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: document, year, is_error, messages.

    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( material = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( ls_item-material ) )
                                                                                iv_length = 18 )
                      batch    = to_upper( condense( ls_item-batch ) ) ) INTO TABLE lt_item.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_inv( )->create(
      EXPORTING is_header   = VALUE ty_s_pi_head( plant        = to_upper( condense( header-plant ) )
                                                  stge_loc     = to_upper( condense( header-location ) )
                                                  doc_date     = zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                                                  plan_date    = header-planned
                                                  post_block   = header-block
                                                  phys_inv_ref = header-reference )
                it_item     = lt_item
                iv_commit   = abap_true
      IMPORTING ev_iblnr    = document
                ev_gjahr    = year
                ev_is_error = is_error
                et_bapiret  = lt_bapiret ).

    IF is_error = abap_true OR document IS INITIAL.
      is_error = abap_true.
      CLEAR: document, year.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `Creating did not result in an inventory document.` INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.
    document = zabaputil_cl_util_util_context=>conv_alpha_out( document ).

  ENDMETHOD.

  METHOD zcerp_if_im_pid_source~post.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: mat_doc, is_error, messages.

    DATA(lv_iblnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( document )
                                                                    iv_length = 10 ).
    DATA(lo_inv) = zabaputil_cl_bus_factory=>mm_inv( ).
    lo_inv->post_differences( EXPORTING iv_iblnr    = lv_iblnr
                                        iv_gjahr    = condense( year )
                                        iv_budat    = date
                                        iv_commit   = abap_true
                              IMPORTING ev_is_error = is_error
                                        et_bapiret  = lt_bapiret ).
    IF is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The differences were not posted.` INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    " the module returns no material document - the items name it, the
    " newest one is this posting
    lo_inv->read( EXPORTING iv_iblnr = lv_iblnr
                            iv_gjahr = condense( year )
                  IMPORTING et_iseg  = DATA(lt_iseg) ).
    DELETE lt_iseg WHERE mblnr IS INITIAL.
    SORT lt_iseg BY mjahr DESCENDING mblnr DESCENDING.
    LOOP AT lt_iseg INTO DATA(ls_iseg).
      mat_doc = zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-mblnr ).
      EXIT.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
