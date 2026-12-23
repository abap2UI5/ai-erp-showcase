"! <p class="shorttext synchronized" lang="en">Goods movement - the system</p>
"!
"! Reads and posts through business-api: the texts of the movement types
"! (zabaputil_if_bus_ca_org=>read_movement_texts_list), the storage
"! locations of the plants (read_storage_locs_list), unit and batch
"! management of the materials (zabaputil_if_bus_mm_mat=>read_list) and
"! their short texts (read_texts) - one call for all materials.
"!
"! The posting is one call of zabaputil_if_bus_mm_gmvt=>create with its
"! commit: GM code 03 for a goods issue, 04 for a transfer posting or a
"! change of the stock type, 05 for a receipt without a purchase order.
CLASS zcerp_cl_im_gm_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_gm_source.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the header of the posting - the fields of BAPI2017_GM_HEAD_01 this
    " class fills; business-api moves them by field name
    TYPES:
      BEGIN OF ty_s_gm_head,
        pstng_date TYPE d,
        doc_date   TYPE d,
        header_txt TYPE c LENGTH 25,
        ref_doc_no TYPE c LENGTH 16,
      END OF ty_s_gm_head.

    " an item of the posting - the fields of BAPI2017_GM_ITEM_CREATE this
    " class fills
    TYPES:
      BEGIN OF ty_s_gm_item,
        material   TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        stge_loc   TYPE c LENGTH 4,
        batch      TYPE c LENGTH 10,
        move_type  TYPE c LENGTH 3,
        entry_qnt  TYPE p LENGTH 13 DECIMALS 3,
        entry_uom  TYPE c LENGTH 3,
        costcenter TYPE c LENGTH 10,
        orderid    TYPE c LENGTH 12,
        move_plant TYPE c LENGTH 4,
        move_stloc TYPE c LENGTH 4,
        move_batch TYPE c LENGTH 10,
        item_text  TYPE c LENGTH 50,
      END OF ty_s_gm_item.
    TYPES ty_t_gm_item TYPE STANDARD TABLE OF ty_s_gm_item WITH EMPTY KEY.

ENDCLASS.


CLASS zcerp_cl_im_gm_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_gm_source~movements_read.

    DATA lt_spras   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bwart   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: movements, messages.

    IF movement_types IS INITIAL.
      RETURN.
    ENDIF.
    lt_bwart = VALUE #( FOR lv_type IN movement_types ( sign = `I` option = `EQ` low = lv_type ) ).
    lt_spras = VALUE #( ( sign = `I` option = `EQ` low = sy-langu ) ).

    zabaputil_cl_bus_factory=>ca_org( )->read_movement_texts_list( EXPORTING it_spras    = lt_spras
                                                                             it_bwart    = lt_bwart
                                                                   IMPORTING et_t156t    = DATA(lt_t156t)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " a movement type has a text per special stock and movement indicator -
    " the one without either names it
    SORT lt_t156t BY bwart sobkz kzbew kzzug kzvbr.
    LOOP AT movement_types INTO DATA(lv_movement).
      LOOP AT lt_t156t INTO DATA(ls_t156t) WHERE bwart = lv_movement.
        INSERT VALUE #( movement_type = lv_movement
                        text          = ls_t156t-btext ) INTO TABLE movements.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_gm_source~materials_read.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: result, messages.

    LOOP AT materials INTO DATA(lv_material).
      lv_material = to_upper( condense( lv_material ) ).
      IF lv_material IS NOT INITIAL.
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_material ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.
    " as typed and with leading zeros, as a number is stored
    INSERT LINES OF zabaputil_cl_util_util_context=>range_alpha_in( val    = lt_matnr
                                                                    length = 18 ) INTO TABLE lt_matnr.
    SORT lt_matnr BY sign option low high.
    DELETE ADJACENT DUPLICATES FROM lt_matnr COMPARING sign option low high.

    DATA(lo_mat) = zabaputil_cl_bus_factory=>mm_mat( ).
    lo_mat->read_list( EXPORTING it_matnr    = lt_matnr
                       IMPORTING et_mara     = DATA(lt_mara)
                                 ev_is_error = lv_error
                                 et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_mat->read_texts( EXPORTING it_matnr = lt_matnr
                        IMPORTING et_makt  = DATA(lt_makt) ).

    LOOP AT lt_mara INTO DATA(ls_mara).
      INSERT VALUE #( material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mara-matnr )
                      description = VALUE #( lt_makt[ matnr = ls_mara-matnr ]-maktx OPTIONAL )
                      unit        = ls_mara-meins
                      batches     = xsdbool( ls_mara-xchpf IS NOT INITIAL ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_gm_source~locations_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: locations, messages.

    LOOP AT plants INTO DATA(lv_plant).
      lv_plant = to_upper( condense( lv_plant ) ).
      IF lv_plant IS NOT INITIAL AND NOT line_exists( lt_werks[ low = lv_plant ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_plant ) INTO TABLE lt_werks.
      ENDIF.
    ENDLOOP.
    IF lt_werks IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ca_org( )->read_storage_locs_list( EXPORTING it_werks    = lt_werks
                                                                 IMPORTING et_t001l    = DATA(lt_t001l)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_t001l INTO DATA(ls_t001l).
      INSERT VALUE #( plant    = ls_t001l-werks
                      location = ls_t001l-lgort
                      name     = ls_t001l-lgobe ) INTO TABLE locations.
    ENDLOOP.
    SORT locations BY plant location.

  ENDMETHOD.

  METHOD zcerp_if_im_gm_source~post.

    DATA ls_head    TYPE ty_s_gm_head.
    DATA lt_gm_item TYPE ty_t_gm_item.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_code    TYPE c LENGTH 2.

    CLEAR: document, year, is_error, messages.

    lv_code = SWITCH #( header-kind
                        WHEN zcerp_if_im_gm_source=>cs_kind-issue    THEN zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
                        WHEN zcerp_if_im_gm_source=>cs_kind-receipt  THEN zabaputil_if_bus_mm_gmvt=>cs_code-other_receipts
                        ELSE zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting ).

    ls_head-pstng_date = header-posting_date.
    ls_head-doc_date   = header-document_date.
    ls_head-header_txt = header-text.
    ls_head-ref_doc_no = header-reference.

    LOOP AT items INTO DATA(ls_item).
      " the row carries MATERIAL only: business-api moves it into
      " MATERIAL_LONG where the structure of the system has that field
      INSERT VALUE #( material   = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( ls_item-material ) )
                                                                                  iv_length = 18 )
                      plant      = to_upper( condense( ls_item-plant ) )
                      stge_loc   = to_upper( condense( ls_item-location ) )
                      batch      = to_upper( condense( ls_item-batch ) )
                      move_type  = header-movement_type
                      entry_qnt  = ls_item-quantity
                      entry_uom  = to_upper( condense( ls_item-unit ) )
                      costcenter = COND #( WHEN ls_item-cost_center IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( condense( ls_item-cost_center ) ) ) )
                      orderid    = COND #( WHEN ls_item-order_id IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( ls_item-order_id ) )
                                                                                               iv_length = 12 ) )
                      move_plant = COND #( WHEN header-kind = zcerp_if_im_gm_source=>cs_kind-transfer
                                           THEN COND #( WHEN ls_item-to_plant IS INITIAL
                                                        THEN to_upper( condense( ls_item-plant ) )
                                                        ELSE to_upper( condense( ls_item-to_plant ) ) ) )
                      move_stloc = to_upper( condense( ls_item-to_location ) )
                      move_batch = COND #( WHEN header-kind = zcerp_if_im_gm_source=>cs_kind-transfer
                                           THEN to_upper( condense( ls_item-batch ) ) )
                      item_text  = ls_item-text ) INTO TABLE lt_gm_item.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_gmvt( )->create( EXPORTING iv_code     = lv_code
                                                            is_header   = ls_head
                                                            it_item     = lt_gm_item
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_mblnr    = document
                                                            ev_mjahr    = year
                                                            ev_is_error = is_error
                                                            et_bapiret  = lt_bapiret ).

    IF is_error = abap_true OR document IS INITIAL.
      is_error = abap_true.
      CLEAR: document, year.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The posting did not result in a material document.` INTO TABLE messages.
      ENDIF.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
