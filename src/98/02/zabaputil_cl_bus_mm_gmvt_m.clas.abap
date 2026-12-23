"! Mock of zabaputil_if_bus_mm_gmvt
"!
"! A posting changes the stock of inventory management in the test data
"! (zabaputil_cl_bus_mock=>mm_get( )): every item of a document, or none, and the
"! document is kept (MKPF, MSEG). It checks what the module checks first - the
"! material in the plant, the storage location, the batch of a material with
"! batches, the base unit, the stock that leaves - and knows the movement types of
"! transfer postings (301, 311, 321, 322, 343, 344), goods issues (201, 261 and,
"! with GM code 03, any other), the initial entry of stock (561 and, with GM
"! code 05, any other receipt) and the goods receipt for a purchase order item
"! (GM code 01, 101), which is written into the history of the order (mm_pur_get,
"! EKBE) - the quantity still open is not checked. create( ) keeps the header of
"! BAPI2017_GM_HEAD_01 (dates, text, reference) and the item text. cancel( ) posts
"! the reverse of every item of a document - the movement type that follows (202 for
"! 201, 312 for 311), or the one before for an even one (321 for 322) - and refers to
"! it (SMBLN); a goods issue for a delivery (601) is reversed in shipping, not here.
CLASS zabaputil_cl_bus_mm_gmvt_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_gmvt.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! a quantity of a posting
    TYPES ty_quan TYPE p LENGTH 13 DECIMALS 3.

    "! A field of a structure by its name, as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Posts one material document - all of its items or none - and stores it
    "! @parameter iv_code  | the GM code: with 03 a movement type the mock does not know is a goods issue,
    "!                       with 05 a receipt
    "! @parameter is_head  | BUDAT, BLDAT, BKTXT and XBLNR of the header, where given
    "! @parameter ev_mblnr | the material document - initial: nothing was posted, ct_bapiret says why
    METHODS post
      IMPORTING
        it_mseg    TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg
        iv_code    TYPE clike
        is_head    TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf OPTIONAL
      EXPORTING
        ev_mblnr   TYPE string
        ev_mjahr   TYPE string
      CHANGING
        cs_mm      TYPE zabaputil_cl_bus_mock=>ty_s_mm
        ct_bapiret TYPE STANDARD TABLE.

    "! Posts a document of one item and keeps the test data
    METHODS post_single
      IMPORTING
        is_mseg    TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg
        iv_code    TYPE clike
        iv_commit  TYPE abap_bool
      EXPORTING
        ev_mblnr   TYPE string
        ev_mjahr   TYPE string
      CHANGING
        ct_bapiret TYPE STANDARD TABLE.

    "! The goods receipts of a posted document in the history of their purchase orders
    METHODS po_history_add
      IMPORTING
        it_mseg  TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg
        iv_mblnr TYPE string
        iv_mjahr TYPE string.

    "! Changes the stock by one item - what is wrong with it is added to ct_bapiret
    "! @parameter ev_shkzg | S where the stock only comes in, else H
    METHODS item_post
      IMPORTING
        is_mseg    TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg
        iv_code    TYPE clike
      EXPORTING
        ev_shkzg   TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg-shkzg
      CHANGING
        cs_mm      TYPE zabaputil_cl_bus_mock=>ty_s_mm
        ct_bapiret TYPE STANDARD TABLE.

    "! Adds a quantity to a stock type of the plant's own stock - a new row where there
    "! is none; taking more than there is, is an error
    "! @parameter iv_type | L unrestricted, Q quality inspection, S blocked
    "! @parameter iv_quan | negative: the stock leaves
    METHODS stock_add
      IMPORTING
        iv_matnr   TYPE clike
        iv_werks   TYPE clike
        iv_lgort   TYPE clike
        iv_charg   TYPE clike
        iv_meins   TYPE clike
        iv_type    TYPE clike
        iv_quan    TYPE ty_quan
      CHANGING
        cs_mm      TYPE zabaputil_cl_bus_mock=>ty_s_mm
        ct_bapiret TYPE STANDARD TABLE.

    "! Keeps a material document of items already posted: the next number, the header
    "! (with BUDAT, BLDAT, BKTXT and XBLNR of is_head where given) and the items
    METHODS document_add
      IMPORTING
        it_mseg  TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg
        is_head  TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf OPTIONAL
      EXPORTING
        ev_mblnr TYPE string
        ev_mjahr TYPE string
      CHANGING
        cs_mm    TYPE zabaputil_cl_bus_mock=>ty_s_mm.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_gmvt_m IMPLEMENTATION.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD post.

    DATA ls_mseg  TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA lt_mseg  TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg.
    DATA lv_shkzg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg-shkzg.

    CLEAR: ev_mblnr, ev_mjahr.

    " the items change a copy: an error in one leaves the stock as it was
    DATA(ls_mm) = cs_mm.
    IF it_mseg IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.
    LOOP AT it_mseg INTO ls_mseg.
      item_post( EXPORTING is_mseg    = ls_mseg
                           iv_code    = iv_code
                 IMPORTING ev_shkzg   = lv_shkzg
                 CHANGING  cs_mm      = ls_mm
                           ct_bapiret = ct_bapiret ).
      IF ls_mseg-shkzg IS INITIAL.
        ls_mseg-shkzg = lv_shkzg.
      ENDIF.
      INSERT ls_mseg INTO TABLE lt_mseg.
    ENDLOOP.
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( ct_bapiret ) = abap_true.
      RETURN.
    ENDIF.

    document_add( EXPORTING it_mseg  = lt_mseg
                            is_head  = is_head
                  IMPORTING ev_mblnr = ev_mblnr
                            ev_mjahr = ev_mjahr
                  CHANGING  cs_mm    = ls_mm ).
    cs_mm = ls_mm.
    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material document { ev_mblnr } posted|
                                                                 iv_type    = 'S'
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD document_add.

    DATA ls_mkpf TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    CLEAR: ev_mblnr, ev_mjahr.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    cs_mm-last_mblnr = cs_mm-last_mblnr + 1.
    ls_mkpf-mblnr = cs_mm-last_mblnr.
    ls_mkpf-vgart = 'WA'.
    ls_mkpf-blart = 'WA'.
    ls_mkpf-budat = COND #( WHEN is_head-budat IS INITIAL THEN ls_now-date ELSE is_head-budat ).
    ls_mkpf-bldat = COND #( WHEN is_head-bldat IS INITIAL THEN ls_mkpf-budat ELSE is_head-bldat ).
    ls_mkpf-mjahr = ls_mkpf-budat(4).
    ls_mkpf-cpudt = ls_now-date.
    ls_mkpf-cputm = ls_now-time.
    ls_mkpf-bktxt = is_head-bktxt.
    ls_mkpf-xblnr = is_head-xblnr.
    ls_mkpf-usnam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
    INSERT ls_mkpf INTO TABLE cs_mm-t_mkpf.
    LOOP AT it_mseg INTO ls_mseg.
      ls_mseg-mblnr      = ls_mkpf-mblnr.
      ls_mseg-mjahr      = ls_mkpf-mjahr.
      ls_mseg-zeile      = sy-tabix.
      ls_mseg-budat_mkpf = ls_mkpf-budat.
      ls_mseg-cpudt_mkpf = ls_mkpf-cpudt.
      ls_mseg-cputm_mkpf = ls_mkpf-cputm.
      ls_mseg-usnam_mkpf = ls_mkpf-usnam.
      ls_mseg-xblnr_mkpf = ls_mkpf-xblnr.
      INSERT ls_mseg INTO TABLE cs_mm-t_mseg.
    ENDLOOP.

    ev_mblnr = ls_mkpf-mblnr.
    ev_mjahr = ls_mkpf-mjahr.

  ENDMETHOD.

  METHOD post_single.

    CLEAR: ev_mblnr, ev_mjahr.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    post( EXPORTING it_mseg    = VALUE #( ( is_mseg ) )
                    iv_code    = iv_code
          IMPORTING ev_mblnr   = ev_mblnr
                    ev_mjahr   = ev_mjahr
          CHANGING  cs_mm      = ls_mm
                    ct_bapiret = ct_bapiret ).
    IF ev_mblnr IS NOT INITIAL.
      zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                     iv_commit = iv_commit ).
    ENDIF.

  ENDMETHOD.

  METHOD item_post.

    DATA ls_mara  TYPE zabaputil_if_bus_mm_mat=>ty_s_mara.
    DATA lv_quan  TYPE ty_quan.
    DATA lv_from  TYPE c LENGTH 1.
    DATA lv_to    TYPE c LENGTH 1.
    DATA lv_werks TYPE c LENGTH 4.
    DATA lv_lgort TYPE c LENGTH 4.
    DATA lv_charg TYPE c LENGTH 10.

    CLEAR ev_shkzg.
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( is_mseg-matnr ).
    DATA(lv_bwart) = zabaputil_cl_bus_mock=>plain( is_mseg-bwart ).
    lv_quan = is_mseg-menge.

    LOOP AT cs_mm-t_mara INTO DATA(ls_found).
      IF zabaputil_cl_bus_mock=>plain( ls_found-matnr ) = lv_matnr.
        ls_mara = ls_found.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF ls_mara IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF NOT line_exists( cs_mm-t_marc[ matnr = ls_mara-matnr werks = is_mseg-werks ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Material { lv_matnr } is not maintained in plant { is_mseg-werks }|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF NOT line_exists( cs_mm-t_t001l[ werks = is_mseg-werks lgort = is_mseg-lgort ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Storage location { is_mseg-werks } { is_mseg-lgort } does not exist|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF lv_quan <= 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF is_mseg-meins IS NOT INITIAL AND to_upper( is_mseg-meins ) <> ls_mara-meins.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Unit { is_mseg-meins } is not the base unit { ls_mara-meins } of material { lv_matnr }|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF ls_mara-xchpf = abap_true AND is_mseg-charg IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } requires a batch|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    " where the quantity comes from and goes to: L unrestricted, Q quality, S blocked
    CASE lv_bwart.
      WHEN `321`.
        lv_from = 'Q'.
        lv_to   = 'L'.
      WHEN `322`.
        lv_from = 'L'.
        lv_to   = 'Q'.
      WHEN `343`.
        lv_from = 'S'.
        lv_to   = 'L'.
      WHEN `344`.
        lv_from = 'L'.
        lv_to   = 'S'.
      WHEN `561`.
        lv_to   = 'L'.
      WHEN `101`.
        lv_to   = 'L'.
        IF is_mseg-ebeln IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Movement type 101 needs a purchase order`
                                                             CHANGING  ct_bapiret = ct_bapiret ).
          RETURN.
        ENDIF.
      WHEN `201` OR `261`.
        lv_from = 'L'.
        IF ( lv_bwart = `201` AND is_mseg-kostl IS INITIAL ) OR ( lv_bwart = `261` AND is_mseg-aufnr IS INITIAL ).
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Movement type { lv_bwart } needs { COND string( WHEN lv_bwart = `201` THEN `a cost center` ELSE `an order` ) }|
            CHANGING  ct_bapiret = ct_bapiret ).
          RETURN.
        ENDIF.
      WHEN OTHERS.
        IF lv_bwart = `301` OR lv_bwart = `311`
            OR ( iv_code = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting AND is_mseg-umlgo IS NOT INITIAL ).
          " to another storage location, in this plant or another
          lv_from  = 'L'.
          lv_to    = 'L'.
          lv_werks = COND #( WHEN is_mseg-umwrk IS INITIAL THEN is_mseg-werks ELSE is_mseg-umwrk ).
          lv_lgort = is_mseg-umlgo.
          lv_charg = COND #( WHEN is_mseg-umcha IS INITIAL THEN is_mseg-charg ELSE is_mseg-umcha ).
          IF NOT line_exists( cs_mm-t_t001l[ werks = lv_werks lgort = lv_lgort ] ).
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Receiving storage location { lv_werks } { lv_lgort } does not exist|
              CHANGING  ct_bapiret = ct_bapiret ).
            RETURN.
          ENDIF.
          IF NOT line_exists( cs_mm-t_marc[ matnr = ls_mara-matnr werks = lv_werks ] ).
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Material { lv_matnr } is not maintained in plant { lv_werks }|
              CHANGING  ct_bapiret = ct_bapiret ).
            RETURN.
          ENDIF.
          IF lv_werks = is_mseg-werks AND lv_lgort = is_mseg-lgort AND lv_charg = is_mseg-charg.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Issuing and receiving stock are the same`
                                                               CHANGING  ct_bapiret = ct_bapiret ).
            RETURN.
          ENDIF.
        ELSEIF iv_code = zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue.
          " a movement type of its own, a copy of a goods issue
          lv_from = 'L'.
        ELSEIF iv_code = zabaputil_if_bus_mm_gmvt=>cs_code-other_receipts.
          " any other receipt: 501 without a purchase order, 521 without an order
          lv_to = 'L'.
        ELSE.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Movement type { lv_bwart } is not mocked|
                                                             CHANGING  ct_bapiret = ct_bapiret ).
          RETURN.
        ENDIF.
    ENDCASE.

    ev_shkzg = COND #( WHEN lv_from IS INITIAL THEN 'S' ELSE 'H' ).
    IF lv_from IS NOT INITIAL.
      stock_add( EXPORTING iv_matnr   = ls_mara-matnr
                           iv_werks   = is_mseg-werks
                           iv_lgort   = is_mseg-lgort
                           iv_charg   = is_mseg-charg
                           iv_meins   = ls_mara-meins
                           iv_type    = lv_from
                           iv_quan    = 0 - lv_quan
                 CHANGING  cs_mm      = cs_mm
                           ct_bapiret = ct_bapiret ).
    ENDIF.
    IF lv_to IS NOT INITIAL.
      IF lv_lgort IS INITIAL.
        lv_werks = is_mseg-werks.
        lv_lgort = is_mseg-lgort.
        lv_charg = is_mseg-charg.
      ENDIF.
      stock_add( EXPORTING iv_matnr   = ls_mara-matnr
                           iv_werks   = lv_werks
                           iv_lgort   = lv_lgort
                           iv_charg   = lv_charg
                           iv_meins   = ls_mara-meins
                           iv_type    = lv_to
                           iv_quan    = lv_quan
                 CHANGING  cs_mm      = cs_mm
                           ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD stock_add.

    DATA ls_new   TYPE zabaputil_if_bus_mm_mat=>ty_s_stock_overview.
    DATA lr_stock TYPE REF TO zabaputil_if_bus_mm_mat=>ty_s_stock_overview.
    DATA lv_after TYPE ty_quan.

    CLEAR lr_stock.
    LOOP AT cs_mm-t_stock REFERENCE INTO DATA(lr_stock_hit)
         WHERE werks = iv_werks AND lgort = iv_lgort AND charg = iv_charg AND sobkz IS INITIAL.
      IF zabaputil_cl_bus_mock=>plain( lr_stock_hit->matnr ) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
        lr_stock = lr_stock_hit.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lr_stock IS NOT BOUND.
      ls_new-matnr = iv_matnr.
      ls_new-werks = iv_werks.
      ls_new-lgort = iv_lgort.
      ls_new-charg = iv_charg.
      ls_new-meins = iv_meins.
      INSERT ls_new INTO TABLE cs_mm-t_stock REFERENCE INTO lr_stock.
    ENDIF.

    CASE iv_type.
      WHEN 'Q'.
        lv_after = lr_stock->insme + iv_quan.
      WHEN 'S'.
        lv_after = lr_stock->speme + iv_quan.
      WHEN OTHERS.
        lv_after = lr_stock->labst + iv_quan.
    ENDCASE.
    IF lv_after < 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Deficit of { COND string( WHEN iv_type = 'Q' THEN `quality inspection` WHEN iv_type = 'S' THEN `blocked` ELSE `unrestricted` ) } | &&
                               |stock: { zabaputil_cl_bus_mock=>plain( iv_matnr ) } { iv_werks } { iv_lgort } { iv_charg } has { lv_after - iv_quan } { iv_meins }|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    CASE iv_type.
      WHEN 'Q'.
        lr_stock->insme = lv_after.
      WHEN 'S'.
        lr_stock->speme = lv_after.
      WHEN OTHERS.
        lr_stock->labst = lv_after.
    ENDCASE.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~create.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA lt_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg.
    DATA ls_head TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA lv_date TYPE string.
    FIELD-SYMBOLS <ls_item> TYPE any.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    " the header: dates where they are dates, the text and the reference
    IF is_header IS SUPPLIED.
      lv_date = field_get( is_data = is_header
                           iv_name = 'PSTNG_DATE' ).
      IF strlen( lv_date ) = 8 AND lv_date CO '0123456789' AND lv_date <> '00000000'.
        ls_head-budat = lv_date.
      ENDIF.
      lv_date = field_get( is_data = is_header
                           iv_name = 'DOC_DATE' ).
      IF strlen( lv_date ) = 8 AND lv_date CO '0123456789' AND lv_date <> '00000000'.
        ls_head-bldat = lv_date.
      ENDIF.
      ls_head-bktxt = field_get( is_data = is_header
                                 iv_name = 'HEADER_TXT' ).
      ls_head-xblnr = field_get( is_data = is_header
                                 iv_name = 'REF_DOC_NO' ).
    ENDIF.

    IF iv_code <> zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
        AND iv_code <> zabaputil_if_bus_mm_gmvt=>cs_code-goods_receipt_po
        AND iv_code <> zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting
        AND iv_code <> zabaputil_if_bus_mm_gmvt=>cs_code-other_receipts.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |GM code { iv_code } is not mocked|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT it_item ASSIGNING <ls_item>.
        CLEAR ls_mseg.
        ls_mseg-matnr = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'MATERIAL_LONG' ) ).
        IF ls_mseg-matnr IS INITIAL.
          ls_mseg-matnr = to_upper( field_get( is_data = <ls_item>
                                               iv_name = 'MATERIAL' ) ).
        ENDIF.
        ls_mseg-werks = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'PLANT' ) ).
        ls_mseg-lgort = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'STGE_LOC' ) ).
        ls_mseg-charg = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'BATCH' ) ).
        ls_mseg-bwart = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'MOVE_TYPE' ) ).
        ls_mseg-meins = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'ENTRY_UOM' ) ).
        ls_mseg-kostl = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'COSTCENTER' ) ).
        ls_mseg-aufnr = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'ORDERID' ) ).
        ls_mseg-umwrk = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'MOVE_PLANT' ) ).
        ls_mseg-umlgo = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'MOVE_STLOC' ) ).
        ls_mseg-umcha = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'MOVE_BATCH' ) ).
        ls_mseg-sgtxt = field_get( is_data = <ls_item>
                                   iv_name = 'ITEM_TEXT' ).
        ls_mseg-ebeln = to_upper( field_get( is_data = <ls_item>
                                             iv_name = 'PO_NUMBER' ) ).
        ls_mseg-ebelp = field_get( is_data = <ls_item>
                                   iv_name = 'PO_ITEM' ).
        TRY.
            ls_mseg-menge = field_get( is_data = <ls_item>
                                       iv_name = 'ENTRY_QNT' ).
          CATCH cx_root.
            CLEAR ls_mseg-menge.
        ENDTRY.
        ls_mseg-erfmg = ls_mseg-menge.
        ls_mseg-erfme = ls_mseg-meins.
        INSERT ls_mseg INTO TABLE lt_mseg.
      ENDLOOP.

      DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
      post( EXPORTING it_mseg    = lt_mseg
                      iv_code    = iv_code
                      is_head    = ls_head
            IMPORTING ev_mblnr   = ev_mblnr
                      ev_mjahr   = ev_mjahr
            CHANGING  cs_mm      = ls_mm
                      ct_bapiret = et_bapiret ).
      IF ev_mblnr IS NOT INITIAL.
        zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                       iv_commit = iv_commit ).
        IF iv_code = zabaputil_if_bus_mm_gmvt=>cs_code-goods_receipt_po.
          po_history_add( it_mseg  = lt_mseg
                          iv_mblnr = ev_mblnr
                          iv_mjahr = ev_mjahr ).
        ENDIF.
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~transfer_storage_location.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    ls_mseg-bwart = '311'.
    ls_mseg-matnr = to_upper( iv_matnr ).
    ls_mseg-werks = to_upper( iv_werks ).
    ls_mseg-lgort = to_upper( iv_lgort_from ).
    ls_mseg-charg = to_upper( iv_charg ).
    ls_mseg-menge = iv_menge.
    ls_mseg-meins = to_upper( iv_meins ).
    ls_mseg-umwrk = ls_mseg-werks.
    ls_mseg-umlgo = to_upper( iv_lgort_to ).
    ls_mseg-umcha = ls_mseg-charg.
    post_single( EXPORTING is_mseg    = ls_mseg
                           iv_code    = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting
                           iv_commit  = iv_commit
                 IMPORTING ev_mblnr   = ev_mblnr
                           ev_mjahr   = ev_mjahr
                 CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~transfer_plant.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    ls_mseg-bwart = '301'.
    ls_mseg-matnr = to_upper( iv_matnr ).
    ls_mseg-werks = to_upper( iv_werks_from ).
    ls_mseg-lgort = to_upper( iv_lgort_from ).
    ls_mseg-charg = to_upper( iv_charg ).
    ls_mseg-menge = iv_menge.
    ls_mseg-meins = to_upper( iv_meins ).
    ls_mseg-umwrk = to_upper( iv_werks_to ).
    ls_mseg-umlgo = to_upper( iv_lgort_to ).
    ls_mseg-umcha = ls_mseg-charg.
    post_single( EXPORTING is_mseg    = ls_mseg
                           iv_code    = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting
                           iv_commit  = iv_commit
                 IMPORTING ev_mblnr   = ev_mblnr
                           ev_mjahr   = ev_mjahr
                 CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~transfer_stock_type.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    ls_mseg-bwart = iv_bwart.
    IF ls_mseg-bwart <> '321' AND ls_mseg-bwart <> '322' AND ls_mseg-bwart <> '343' AND ls_mseg-bwart <> '344'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Movement type { iv_bwart } changes no stock type|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ls_mseg-matnr = to_upper( iv_matnr ).
      ls_mseg-werks = to_upper( iv_werks ).
      ls_mseg-lgort = to_upper( iv_lgort ).
      ls_mseg-charg = to_upper( iv_charg ).
      ls_mseg-menge = iv_menge.
      ls_mseg-meins = to_upper( iv_meins ).
      post_single( EXPORTING is_mseg    = ls_mseg
                             iv_code    = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting
                             iv_commit  = iv_commit
                   IMPORTING ev_mblnr   = ev_mblnr
                             ev_mjahr   = ev_mjahr
                   CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~goods_issue_order.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    ls_mseg-bwart = '261'.
    ls_mseg-aufnr = to_upper( iv_aufnr ).
    ls_mseg-matnr = to_upper( iv_matnr ).
    ls_mseg-werks = to_upper( iv_werks ).
    ls_mseg-lgort = to_upper( iv_lgort ).
    ls_mseg-charg = to_upper( iv_charg ).
    ls_mseg-menge = iv_menge.
    ls_mseg-meins = to_upper( iv_meins ).
    post_single( EXPORTING is_mseg    = ls_mseg
                           iv_code    = zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
                           iv_commit  = iv_commit
                 IMPORTING ev_mblnr   = ev_mblnr
                           ev_mjahr   = ev_mjahr
                 CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~goods_issue_reservation.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA lr_resb  TYPE REF TO zabaputil_cl_bus_mock=>ty_s_mm_resb.
    DATA lv_quan  TYPE ty_quan.
    DATA lv_index TYPE i.
    DATA lv_code  LIKE zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_rsnum) = zabaputil_cl_bus_mock=>plain( iv_rsnum ).
    DATA(lv_rspos) = zabaputil_cl_bus_mock=>plain( iv_rspos ).
    CLEAR lr_resb.
    LOOP AT ls_mm-t_resb REFERENCE INTO DATA(lr_resb_hit).
      IF zabaputil_cl_bus_mock=>plain( lr_resb_hit->rsnum ) = lv_rsnum AND zabaputil_cl_bus_mock=>plain( lr_resb_hit->rspos ) = lv_rspos.
        lv_index = sy-tabix.
        lr_resb = lr_resb_hit.
        EXIT.
      ENDIF.
    ENDLOOP.
    lv_quan = iv_menge.

    IF lr_resb IS NOT BOUND.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Reservation { lv_rsnum } { lv_rspos } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lr_resb->kzear = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Reservation { lv_rsnum } { lv_rspos } is withdrawn completely|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_quan > lr_resb->bdmng - lr_resb->enmng.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Reservation { lv_rsnum } { lv_rspos } is open for { lr_resb->bdmng - lr_resb->enmng } { lr_resb->meins } only|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ls_mseg-bwart = lr_resb->bwart.
      ls_mseg-matnr = lr_resb->matnr.
      ls_mseg-werks = lr_resb->werks.
      ls_mseg-lgort = COND #( WHEN iv_lgort IS INITIAL THEN lr_resb->lgort ELSE to_upper( iv_lgort ) ).
      ls_mseg-charg = COND #( WHEN iv_charg IS INITIAL THEN lr_resb->charg ELSE to_upper( iv_charg ) ).
      ls_mseg-menge = lv_quan.
      ls_mseg-meins = COND #( WHEN iv_meins IS INITIAL THEN lr_resb->meins ELSE to_upper( iv_meins ) ).
      ls_mseg-kostl = lr_resb->kostl.
      ls_mseg-aufnr = lr_resb->aufnr.
      ls_mseg-umwrk = lr_resb->umwrk.
      ls_mseg-umlgo = lr_resb->umlgo.
      ls_mseg-rsnum = lr_resb->rsnum.
      ls_mseg-rspos = lr_resb->rspos.
      " a transfer reservation is a transfer posting
      " the code is typed before the call: iv_code is generic, COND # cannot derive a type from it
      lv_code = COND #( WHEN ls_mseg-bwart(1) = '3'
                        THEN zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting
                        ELSE zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue ).
      post( EXPORTING it_mseg    = VALUE #( ( ls_mseg ) )
                      iv_code    = lv_code
            IMPORTING ev_mblnr   = ev_mblnr
                      ev_mjahr   = ev_mjahr
            CHANGING  cs_mm      = ls_mm
                      ct_bapiret = et_bapiret ).
      IF ev_mblnr IS NOT INITIAL.
        " the posting gave the test data anew: the reservation item by its index
        ASSIGN ls_mm-t_resb[ lv_index ] TO FIELD-SYMBOL(<ls_resb>).
        <ls_resb>-enmng = <ls_resb>-enmng + lv_quan.
        IF <ls_resb>-enmng >= <ls_resb>-bdmng.
          <ls_resb>-kzear = abap_true.
        ENDIF.
        zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                       iv_commit = iv_commit ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~goods_receipt_initial.

    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    CLEAR: ev_mblnr, ev_mjahr, ev_is_error, et_bapiret.

    ls_mseg-bwart = '561'.
    ls_mseg-matnr = to_upper( iv_matnr ).
    ls_mseg-werks = to_upper( iv_werks ).
    ls_mseg-lgort = to_upper( iv_lgort ).
    ls_mseg-charg = to_upper( iv_charg ).
    ls_mseg-menge = iv_menge.
    ls_mseg-meins = to_upper( iv_meins ).
    post_single( EXPORTING is_mseg    = ls_mseg
                           iv_code    = zabaputil_if_bus_mm_gmvt=>cs_code-other_receipts
                           iv_commit  = iv_commit
                 IMPORTING ev_mblnr   = ev_mblnr
                           ev_mjahr   = ev_mjahr
                 CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~cancel.

    DATA ls_head  TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA ls_orig  TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA lt_item  TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg.
    DATA lt_rev   TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg.
    DATA ls_eff   TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA ls_rev   TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA lv_code  TYPE c LENGTH 2.
    DATA lv_bwart TYPE n LENGTH 3.

    CLEAR: ev_mblnr_cancel, ev_mjahr_cancel, ev_is_error, et_bapiret.

    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_mblnr) = zabaputil_cl_bus_mock=>plain( iv_mblnr ).
    DATA(lv_mjahr) = zabaputil_cl_bus_mock=>plain( iv_mjahr ).

    LOOP AT ls_mm-t_mkpf INTO DATA(ls_mkpf).
      IF zabaputil_cl_bus_mock=>plain( ls_mkpf-mblnr ) = lv_mblnr AND zabaputil_cl_bus_mock=>plain( ls_mkpf-mjahr ) = lv_mjahr.
        ls_orig = ls_mkpf.
        EXIT.
      ENDIF.
    ENDLOOP.
    LOOP AT ls_mm-t_mseg INTO DATA(ls_mseg) WHERE mblnr = ls_orig-mblnr AND mjahr = ls_orig-mjahr.
      INSERT ls_mseg INTO TABLE lt_item.
    ENDLOOP.

    IF ls_orig IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material document { lv_mblnr } { lv_mjahr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF NOT line_exists( lt_item[ smbln = space ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material document { lv_mblnr } is a reversal itself|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF line_exists( ls_mm-t_mseg[ smbln = ls_orig-mblnr sjahr = ls_orig-mjahr ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material document { lv_mblnr } is cancelled already|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF line_exists( lt_item[ bwart = '601' ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Material document { lv_mblnr } is a goods issue for a delivery - reverse it in shipping|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT lt_item INTO ls_mseg.
        " the movement type of the reversal: the one that follows an odd one, the one before an even one
        ls_rev = ls_mseg.
        IF ls_mseg-bwart CO '0123456789 '.
          lv_bwart = ls_mseg-bwart.
          lv_bwart = COND #( WHEN lv_bwart MOD 2 = 1 THEN lv_bwart + 1 ELSE lv_bwart - 1 ).
          ls_rev-bwart = lv_bwart.
        ENDIF.
        ls_rev-smbln = ls_orig-mblnr.
        ls_rev-sjahr = ls_orig-mjahr.
        ls_rev-smblp = ls_mseg-zeile.
        ls_rev-shkzg = COND #( WHEN ls_mseg-shkzg = 'S' THEN 'H' ELSE 'S' ).
        " what the reversal does to the stock, posted as a movement the mock knows
        ls_eff = ls_mseg.
        IF ls_mseg-umlgo IS NOT INITIAL.
          " back from where the transfer went
          ls_eff-werks = COND #( WHEN ls_mseg-umwrk IS INITIAL THEN ls_mseg-werks ELSE ls_mseg-umwrk ).
          ls_eff-lgort = ls_mseg-umlgo.
          ls_eff-charg = COND #( WHEN ls_mseg-umcha IS INITIAL THEN ls_mseg-charg ELSE ls_mseg-umcha ).
          ls_eff-umwrk = ls_mseg-werks.
          ls_eff-umlgo = ls_mseg-lgort.
          ls_eff-umcha = ls_mseg-charg.
          ls_eff-bwart = '311'.
          lv_code = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting.
        ELSEIF ls_mseg-bwart = '321' OR ls_mseg-bwart = '322' OR ls_mseg-bwart = '343' OR ls_mseg-bwart = '344'.
          ls_eff-bwart = ls_rev-bwart.
          lv_code = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting.
        ELSEIF ls_mseg-shkzg = 'S'.
          " a receipt goes out again
          ls_eff-bwart = ls_rev-bwart.
          lv_code = zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue.
        ELSE.
          " an issue comes back
          ls_eff-bwart = '561'.
          lv_code = zabaputil_if_bus_mm_gmvt=>cs_code-other_receipts.
        ENDIF.
        item_post( EXPORTING is_mseg    = ls_eff
                             iv_code    = lv_code
                   CHANGING  cs_mm      = ls_mm
                             ct_bapiret = et_bapiret ).
        INSERT ls_rev INTO TABLE lt_rev.
      ENDLOOP.

      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        ls_head-budat = iv_budat.
        ls_head-xblnr = ls_orig-xblnr.
        document_add( EXPORTING it_mseg  = lt_rev
                                is_head  = ls_head
                      IMPORTING ev_mblnr = ev_mblnr_cancel
                                ev_mjahr = ev_mjahr_cancel
                      CHANGING  cs_mm    = ls_mm ).
        zabaputil_cl_bus_mock=>mm_set( is_mm     = ls_mm
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Material document { lv_mblnr } cancelled by { ev_mblnr_cancel }|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~read_list.

    CLEAR: et_mkpf, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_mkpf INTO DATA(ls_mkpf).
      IF iv_max_rows > 0 AND lines( et_mkpf ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_mkpf-mblnr
                                             it_range = it_mblnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mkpf-mjahr
                                                 it_range = it_mjahr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mkpf-budat
                                                 it_range = it_budat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mkpf-usnam
                                                 it_range = it_usnam ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mkpf-xblnr
                                                 it_range = it_xblnr ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_mkpf
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_mkpf INTO TABLE et_mkpf.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~read_items_list.

    CLEAR: et_mseg, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_mseg INTO DATA(ls_mseg).
      IF iv_max_rows > 0 AND lines( et_mseg ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-mblnr
                                             it_range = it_mblnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-mjahr
                                                 it_range = it_mjahr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-charg
                                                 it_range = it_charg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-bwart
                                                 it_range = it_bwart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-aufnr
                                                 it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_mseg
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_mseg INTO TABLE et_mseg.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_gmvt~read_consumption.

    DATA lt_issue    TYPE string_table.
    DATA lt_reversal TYPE string_table.
    DATA lv_bwart    TYPE n LENGTH 3.
    DATA lv_menge    TYPE zabaputil_if_bus_mm_gmvt=>ty_s_consumption-menge.
    FIELD-SYMBOLS <ls_row> TYPE any.
    FIELD-SYMBOLS <lv_low> TYPE any.

    CLEAR: et_consumption, ev_is_error, et_bapiret.

    " the movement types of the goods issues and of their reversals, the one that follows
    LOOP AT it_bwart ASSIGNING <ls_row>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT 'LOW' OF STRUCTURE <ls_row> TO <lv_low>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        INSERT condense( |{ <lv_low> }| ) INTO TABLE lt_issue.
      ELSE.
        INSERT condense( |{ <ls_row> }| ) INTO TABLE lt_issue.
      ENDIF.
    ENDLOOP.
    IF lt_issue IS INITIAL.
      lt_issue = VALUE #( ( `201` ) ( `261` ) ( `601` ) ).
    ENDIF.
    LOOP AT lt_issue INTO DATA(lv_issue).
      IF lv_issue CN '0123456789' OR strlen( lv_issue ) <> 3.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Movement type { lv_issue } is not a goods issue|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      lv_bwart = lv_issue.
      lv_bwart = lv_bwart + 1.
      INSERT CONV string( lv_bwart ) INTO TABLE lt_reversal.
    ENDLOOP.
    IF it_matnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No material given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_to < iv_from.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The period { iv_from } to { iv_to } is empty|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_mseg INTO DATA(ls_mseg).
        IF ls_mseg-budat_mkpf < iv_from OR ls_mseg-budat_mkpf > iv_to
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-matnr
                                                   it_range = it_matnr ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_mseg-werks
                                                   it_range = it_werks ) = abap_false.
          CONTINUE.
        ENDIF.
        IF line_exists( lt_issue[ table_line = ls_mseg-bwart ] ).
          lv_menge = ls_mseg-menge.
        ELSEIF line_exists( lt_reversal[ table_line = ls_mseg-bwart ] ).
          lv_menge = 0 - ls_mseg-menge.
        ELSE.
          CONTINUE.
        ENDIF.
        ASSIGN et_consumption[ matnr = ls_mseg-matnr
                               werks = ls_mseg-werks
                               spmon = ls_mseg-budat_mkpf(6)
                               meins = ls_mseg-meins ] TO FIELD-SYMBOL(<ls_consumption>).
        IF sy-subrc <> 0.
          INSERT VALUE #( matnr = ls_mseg-matnr
                          werks = ls_mseg-werks
                          spmon = ls_mseg-budat_mkpf(6)
                          meins = ls_mseg-meins ) INTO TABLE et_consumption ASSIGNING <ls_consumption>.
        ENDIF.
        <ls_consumption>-menge = <ls_consumption>-menge + lv_menge.
      ENDLOOP.
      SORT et_consumption BY matnr werks spmon meins.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.


  METHOD po_history_add.

    DATA ls_ekbe TYPE zabaputil_if_bus_mm_po=>ty_s_ekbe.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    LOOP AT it_mseg INTO DATA(ls_mseg) WHERE ebeln IS NOT INITIAL.
      DATA(lv_zeile) = sy-tabix.
      LOOP AT ls_mm_pur-t_ekpo INTO DATA(ls_ekpo) WHERE ebelp = ls_mseg-ebelp.
        IF zabaputil_cl_bus_mock=>plain( ls_ekpo-ebeln ) <> zabaputil_cl_bus_mock=>plain( ls_mseg-ebeln ).
          CONTINUE.
        ENDIF.
        CLEAR ls_ekbe.
        ls_ekbe-ebeln = ls_ekpo-ebeln.
        ls_ekbe-ebelp = ls_ekpo-ebelp.
        ls_ekbe-vgabe = '1'.
        ls_ekbe-bewtp = 'E'.
        ls_ekbe-bwart = '101'.
        ls_ekbe-shkzg = 'S'.
        ls_ekbe-gjahr = iv_mjahr.
        ls_ekbe-belnr = iv_mblnr.
        ls_ekbe-buzei = lv_zeile.
        ls_ekbe-budat = ls_now-date.
        ls_ekbe-bldat = ls_now-date.
        ls_ekbe-cpudt = ls_now-date.
        ls_ekbe-cputm = ls_now-time.
        ls_ekbe-menge = ls_mseg-menge.
        ls_ekbe-bpmng = ls_mseg-menge.
        ls_ekbe-dmbtr = ls_mseg-menge * ls_ekpo-netpr.
        ls_ekbe-wrbtr = ls_ekbe-dmbtr.
        ls_ekbe-matnr = ls_ekpo-matnr.
        ls_ekbe-werks = ls_ekpo-werks.
        ls_ekbe-charg = ls_mseg-charg.
        ls_ekbe-lfgja = ls_ekbe-gjahr.
        ls_ekbe-lfbnr = ls_ekbe-belnr.
        ls_ekbe-lfpos = ls_ekbe-buzei.
        INSERT ls_ekbe INTO TABLE ls_mm_pur-t_ekbe.
        LOOP AT ls_mm_pur-t_eket ASSIGNING FIELD-SYMBOL(<ls_eket>) WHERE ebeln = ls_ekpo-ebeln AND ebelp = ls_ekpo-ebelp.
          <ls_eket>-wemng = <ls_eket>-wemng + ls_mseg-menge.
          EXIT.
        ENDLOOP.
        EXIT.
      ENDLOOP.
    ENDLOOP.
    zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                       iv_commit = abap_true ).

  ENDMETHOD.

ENDCLASS.
