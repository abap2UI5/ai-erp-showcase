"! <p class="shorttext synchronized" lang="en">Relocation with requisition - the system</p>
"!
"! Reads and posts through business-api: the material
"! (zabaputil_if_bus_mm_mat=>read_list and read_texts), its stock as the
"! stock overview reads it (zcerp_cl_im_stock_source_live - the plant's own
"! stock), the storage locations of the plants
"! (zabaputil_if_bus_ca_org=>read_storage_locs_list).
"!
"! The relocation is zabaputil_if_bus_mm_gmvt=>transfer_plant (301) when
"! the plants differ, transfer_storage_location (311) otherwise, with its
"! commit. The requisition is zabaputil_if_bus_mm_preq=>create, document
"! type NB, one item for the giving plant and storage location without
"! account assignment - a replenishment of stock - with the requester as
"! the requisitioner (PREQ_NAME) and the cost center as the requirement
"! tracking number (TRACKINGNO), with its commit.
CLASS zcerp_cl_im_reloc_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_reloc_source.

    "! The document type of the requisition
    CONSTANTS c_pr_type TYPE string VALUE `NB`.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the header of the requisition - the fields of BAPIMEREQHEADER this
    " class fills; business-api moves them by field name
    TYPES:
      BEGIN OF ty_s_pr_head,
        pr_type TYPE c LENGTH 4,
      END OF ty_s_pr_head,
      BEGIN OF ty_s_pr_headx,
        pr_type TYPE c LENGTH 1,
      END OF ty_s_pr_headx.

    " an item of the requisition - the fields of BAPIMEREQITEMIMP this class
    " fills, and their X flags
    TYPES:
      BEGIN OF ty_s_pr_item,
        preq_item  TYPE n LENGTH 5,
        material   TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        store_loc  TYPE c LENGTH 4,
        quantity   TYPE p LENGTH 13 DECIMALS 3,
        unit       TYPE c LENGTH 3,
        deliv_date TYPE d,
        preq_name  TYPE c LENGTH 12,
        trackingno TYPE c LENGTH 10,
      END OF ty_s_pr_item,
      BEGIN OF ty_s_pr_itemx,
        preq_item  TYPE n LENGTH 5,
        material   TYPE c LENGTH 1,
        plant      TYPE c LENGTH 1,
        store_loc  TYPE c LENGTH 1,
        quantity   TYPE c LENGTH 1,
        unit       TYPE c LENGTH 1,
        deliv_date TYPE c LENGTH 1,
        preq_name  TYPE c LENGTH 1,
        trackingno TYPE c LENGTH 1,
      END OF ty_s_pr_itemx.
    TYPES ty_t_pr_item TYPE STANDARD TABLE OF ty_s_pr_item WITH EMPTY KEY.
    TYPES ty_t_pr_itemx TYPE STANDARD TABLE OF ty_s_pr_itemx WITH EMPTY KEY.

ENDCLASS.


CLASS zcerp_cl_im_reloc_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_reloc_source~material_read.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: result, messages.

    DATA(lv_material) = to_upper( condense( material ) ).
    IF lv_material IS INITIAL.
      RETURN.
    ENDIF.
    lt_matnr = VALUE #( ( sign = `I` option = `EQ` low = lv_material ) ).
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
    IF lt_mara IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_mara) = lt_mara[ 1 ].
    lo_mat->read_texts( EXPORTING it_matnr = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = ls_mara-matnr ) )
                        IMPORTING et_makt  = DATA(lt_makt) ).

    result = VALUE #( material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mara-matnr )
                      description = VALUE #( lt_makt[ 1 ]-maktx OPTIONAL )
                      unit        = ls_mara-meins
                      batches     = xsdbool( ls_mara-xchpf IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD zcerp_if_im_reloc_source~stock_read.

    CLEAR: stock, messages.

    DATA(lv_material) = to_upper( condense( material ) ).
    DATA(lv_plant)    = to_upper( condense( plant ) ).
    IF lv_material IS INITIAL OR lv_plant IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lo_stock) = NEW zcerp_cl_im_stock_source_live( ).
    lo_stock->zcerp_if_im_stock_source~stock_read(
      EXPORTING filter   = VALUE #( material = VALUE #( ( sign = `I` option = `EQ` low = lv_material ) )
                                    plant    = VALUE #( ( sign = `I` option = `EQ` low = lv_plant ) ) )
      IMPORTING stock    = DATA(lt_stock)
                messages = messages ).

    LOOP AT lt_stock INTO DATA(ls_stock) WHERE special IS INITIAL AND unrestricted > 0.
      INSERT VALUE #( plant        = ls_stock-plant
                      location     = ls_stock-location
                      batch        = ls_stock-batch
                      unrestricted = ls_stock-unrestricted
                      unit         = ls_stock-unit ) INTO TABLE stock.
    ENDLOOP.
    SORT stock BY location batch.

  ENDMETHOD.

  METHOD zcerp_if_im_reloc_source~locations_read.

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

  METHOD zcerp_if_im_reloc_source~post.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: document, year, requisition, is_error, messages, warnings.

    DATA(lv_matnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( request-material ) )
                                                                    iv_length = 18 ).
    DATA(lv_from_plant) = to_upper( condense( request-from_plant ) ).
    DATA(lv_from_loc)   = to_upper( condense( request-from_location ) ).
    DATA(lv_to_plant)   = to_upper( condense( request-to_plant ) ).
    DATA(lv_to_loc)     = to_upper( condense( request-to_location ) ).
    DATA(lv_unit)       = to_upper( condense( request-unit ) ).
    DATA(lv_batch)      = to_upper( condense( request-batch ) ).

    DATA(lo_gmvt) = zabaputil_cl_bus_factory=>mm_gmvt( ).
    IF lv_to_plant IS INITIAL OR lv_to_plant = lv_from_plant.
      lo_gmvt->transfer_storage_location( EXPORTING iv_matnr      = lv_matnr
                                                    iv_werks      = lv_from_plant
                                                    iv_lgort_from = lv_from_loc
                                                    iv_lgort_to   = lv_to_loc
                                                    iv_menge      = request-quantity
                                                    iv_meins      = lv_unit
                                                    iv_charg      = lv_batch
                                                    iv_commit     = abap_true
                                          IMPORTING ev_mblnr      = document
                                                    ev_mjahr      = year
                                                    ev_is_error   = is_error
                                                    et_bapiret    = lt_bapiret ).
    ELSE.
      lo_gmvt->transfer_plant( EXPORTING iv_matnr      = lv_matnr
                                         iv_werks_from = lv_from_plant
                                         iv_lgort_from = lv_from_loc
                                         iv_werks_to   = lv_to_plant
                                         iv_lgort_to   = lv_to_loc
                                         iv_menge      = request-quantity
                                         iv_meins      = lv_unit
                                         iv_charg      = lv_batch
                                         iv_commit     = abap_true
                               IMPORTING ev_mblnr      = document
                                         ev_mjahr      = year
                                         ev_is_error   = is_error
                                         et_bapiret    = lt_bapiret ).
    ENDIF.
    IF is_error = abap_true OR document IS INITIAL.
      is_error = abap_true.
      CLEAR: document, year.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The stock transfer did not result in a material document.` INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.
    document = zabaputil_cl_util_util_context=>conv_alpha_out( document ).

    IF request-replenish = abap_false.
      RETURN.
    ENDIF.

    " the replenishment of the giving storage location
    DATA(lt_item) = VALUE ty_t_pr_item( ( preq_item  = 10
                                          material   = lv_matnr
                                          plant      = lv_from_plant
                                          store_loc  = lv_from_loc
                                          quantity   = request-quantity
                                          unit       = lv_unit
                                          deliv_date = request-delivery_date
                                          preq_name  = request-requester
                                          trackingno = request-cost_center ) ).
    DATA(lt_itemx) = VALUE ty_t_pr_itemx( ( preq_item  = 10
                                            material   = abap_true
                                            plant      = abap_true
                                            store_loc  = abap_true
                                            quantity   = abap_true
                                            unit       = abap_true
                                            deliv_date = xsdbool( request-delivery_date IS NOT INITIAL )
                                            preq_name  = abap_true
                                            trackingno = abap_true ) ).
    zabaputil_cl_bus_factory=>mm_preq( )->create( EXPORTING is_header   = VALUE ty_s_pr_head( pr_type = c_pr_type )
                                                            is_headerx  = VALUE ty_s_pr_headx( pr_type = abap_true )
                                                            it_item     = lt_item
                                                            it_itemx    = lt_itemx
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_banfn    = requisition
                                                            ev_is_error = lv_error
                                                            et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR requisition IS INITIAL.
      CLEAR requisition.
      warnings = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF warnings IS INITIAL.
        INSERT `The purchase requisition was not created.` INTO TABLE warnings.
      ENDIF.
      RETURN.
    ENDIF.
    requisition = zabaputil_cl_util_util_context=>conv_alpha_out( requisition ).

  ENDMETHOD.

ENDCLASS.
