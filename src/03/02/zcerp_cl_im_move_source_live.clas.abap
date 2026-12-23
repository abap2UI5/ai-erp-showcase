"! <p class="shorttext synchronized" lang="en">Transfer posting - the system</p>
"!
"! Reads and posts through business-api. The stock is read as in the stock
"! overview (zcerp_cl_im_stock_source_live, that is
"! zabaputil_if_bus_mm_mat=>read_stock_overview) - the plant's own
"! stock, no special stock. Storage locations come from
"! zabaputil_if_bus_ca_org=>read_storage_locs_list, the texts of the
"! movement types from read_movement_texts_list.
"!
"! A posting is one call of zabaputil_if_bus_mm_gmvt with its commit:
"! transfer_storage_location (311), transfer_plant (301),
"! transfer_stock_type (321, 322, 343, 344), goods_issue_order (261) and
"! create with the goods issue code for a cost center (201), and
"! goods_issue_reservation for a reservation, which brings its own movement
"! type.
"!
"! Where the demo configuration sets up another movement type for a kind of posting,
"! the posting goes through create with that movement type - the methods
"! of their own post the standard movement type only. Serial numbers are
"! not posted: business-api has no field for them in its postings yet.
CLASS zcerp_cl_im_move_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_move_source.

  PROTECTED SECTION.

  PRIVATE SECTION.

    " an item of the general posting - the fields of BAPI2017_GM_ITEM_CREATE
    " this class fills; business-api moves them by field name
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
      END OF ty_s_gm_item.
    TYPES ty_t_gm_item TYPE STANDARD TABLE OF ty_s_gm_item WITH EMPTY KEY.

    "! A range in upper case: low and high of each line condensed and in
    "! upper case - a pattern (CP, NP) only in upper case
    METHODS range_upper
      IMPORTING
        val           TYPE zabaputil_cl_util_util_context=>ty_t_range
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.
ENDCLASS.


CLASS zcerp_cl_im_move_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_move_source~stock_read.

    CLEAR: stock, messages.

    IF material IS INITIAL OR plant IS INITIAL.
      INSERT `Enter a material and a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.

    " the same reading as the stock overview: one place that knows the stock tables
    NEW zcerp_cl_im_stock_source_live( )->zcerp_if_im_stock_source~stock_read(
        EXPORTING filter   = VALUE #( material = range_upper( material )
                                      plant    = range_upper( plant )
                                      location = range_upper( location )
                                      batch    = range_upper( batch )
                                      special  = abap_false
                                      zero     = abap_false )
        IMPORTING stock    = DATA(lt_stock)
                  messages = messages ).

    LOOP AT lt_stock INTO DATA(ls_stock) WHERE location IS NOT INITIAL.
      INSERT VALUE #( material     = ls_stock-material
                      description  = ls_stock-description
                      plant        = ls_stock-plant
                      location     = ls_stock-location
                      batch        = ls_stock-batch
                      unrestricted = ls_stock-unrestricted
                      inspection   = ls_stock-inspection
                      blocked      = ls_stock-blocked
                      unit         = ls_stock-unit ) INTO TABLE stock.
    ENDLOOP.

  ENDMETHOD.

  METHOD range_upper.

    result = val.
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_range>).
      IF <ls_range>-option = `CP` OR <ls_range>-option = `NP`.
        <ls_range>-low  = to_upper( <ls_range>-low ).
        <ls_range>-high = to_upper( <ls_range>-high ).
      ELSE.
        <ls_range>-low  = to_upper( condense( <ls_range>-low ) ).
        <ls_range>-high = to_upper( condense( <ls_range>-high ) ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_move_source~locations_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: locations, messages.

    DATA(lv_plant) = to_upper( condense( plant ) ).
    IF lv_plant IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = lv_plant ) INTO TABLE lt_werks.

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
    SORT locations BY location.

  ENDMETHOD.

  METHOD zcerp_if_im_move_source~movements_read.

    DATA lt_spras   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bwart   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: movements, messages.

    DATA(ls_movement) = zcerp_if_im_move_source=>cs_movement.
    DATA(lt_type) = VALUE string_table( ( ls_movement-location )
                                        ( ls_movement-plant )
                                        ( ls_movement-from_inspection )
                                        ( ls_movement-to_inspection )
                                        ( ls_movement-from_blocked )
                                        ( ls_movement-to_blocked )
                                        ( ls_movement-cost_center )
                                        ( ls_movement-order_issue ) ).
    " and the movement types posted in their place
    zcerp_if_im_move_source~movement_sets_read( IMPORTING movement_sets = DATA(lt_set) ).
    LOOP AT lt_set INTO DATA(ls_set).
      IF NOT line_exists( lt_type[ table_line = ls_set-posted_type ] ).
        INSERT ls_set-posted_type INTO TABLE lt_type.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_type INTO DATA(lv_type).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = lv_type ) INTO TABLE lt_bwart.
    ENDLOOP.
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = sy-langu ) INTO TABLE lt_spras.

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
    LOOP AT lt_type INTO lv_type.
      LOOP AT lt_t156t INTO DATA(ls_t156t) WHERE bwart = lv_type.
        INSERT VALUE #( movement_type = lv_type
                        text          = ls_t156t-btext ) INTO TABLE movements.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_move_source~movement_sets_read.

    CLEAR: movement_sets, messages.
    movement_sets = zcerp_cl_im_move_settings=>sets_of( VALUE #( ) ).

  ENDMETHOD.

  METHOD zcerp_if_im_move_source~post.

    " the fields of the posting in the lengths the system stores them in
    DATA lv_matnr   TYPE c LENGTH 40.
    DATA lv_werks   TYPE c LENGTH 4.
    DATA lv_lgort   TYPE c LENGTH 4.
    DATA lv_charg   TYPE c LENGTH 10.
    DATA lv_menge   TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_meins   TYPE c LENGTH 3.
    DATA lv_werks_t TYPE c LENGTH 4.
    DATA lv_lgort_t TYPE c LENGTH 4.
    DATA lv_bwart   TYPE c LENGTH 3.
    DATA lv_aufnr   TYPE c LENGTH 12.
    DATA lv_kostl   TYPE c LENGTH 10.
    DATA lv_mblnr   TYPE string.
    DATA lv_mjahr   TYPE string.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA ls_item    TYPE ty_s_gm_item.

    CLEAR: document, year, is_error, messages.

    lv_matnr   = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( posting-material ) iv_length = 18 ).
    lv_werks   = to_upper( condense( posting-plant ) ).
    lv_lgort   = to_upper( condense( posting-location ) ).
    lv_charg   = to_upper( condense( posting-batch ) ).
    lv_menge   = posting-quantity.
    lv_meins   = posting-unit.
    lv_werks_t = to_upper( condense( posting-to_plant ) ).
    lv_lgort_t = to_upper( condense( posting-to_location ) ).
    lv_bwart   = COND #( WHEN posting-posted_type IS INITIAL THEN posting-movement_type ELSE to_upper( posting-posted_type ) ).

    IF posting-serials IS NOT INITIAL.
      is_error = abap_true.
      INSERT `Serial numbers cannot be posted here yet - business-api has no field for them.` INTO TABLE messages.
      RETURN.
    ENDIF.

    IF posting-movement_type = zcerp_if_im_move_source=>cs_movement-reservation.
      zabaputil_cl_bus_factory=>mm_gmvt( )->goods_issue_reservation(
          EXPORTING iv_rsnum    = zabaputil_cl_util_util_context=>conv_alpha_in( condense( posting-reservation ) )
                    iv_rspos    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( posting-reservation_item )
                                                                                 iv_length = 4 )
                    iv_menge    = lv_menge
                    iv_meins    = lv_meins
                    iv_lgort    = lv_lgort
                    iv_charg    = lv_charg
                    iv_commit   = abap_true
          IMPORTING ev_mblnr    = DATA(lv_mblnr_res)
                    ev_mjahr    = DATA(lv_mjahr_res)
                    ev_is_error = is_error
                    et_bapiret  = lt_bapiret ).
      lv_mblnr = lv_mblnr_res.
      lv_mjahr = lv_mjahr_res.
    ELSEIF lv_bwart <> posting-movement_type.
      " a movement type set up in place of the standard one: the general posting
      ls_item-move_type = lv_bwart.
      ls_item-plant     = lv_werks.
      ls_item-stge_loc  = lv_lgort.
      ls_item-batch     = lv_charg.
      ls_item-entry_qnt = lv_menge.
      ls_item-entry_uom = lv_meins.
      " the row carries MATERIAL only: business-api moves it into
      " MATERIAL_LONG where the structure of the system has that field
      ls_item-material  = lv_matnr.
      CASE posting-movement_type.
        WHEN zcerp_if_im_move_source=>cs_movement-location.
          ls_item-move_plant = lv_werks.
          ls_item-move_stloc = lv_lgort_t.
          ls_item-move_batch = lv_charg.
        WHEN zcerp_if_im_move_source=>cs_movement-plant.
          ls_item-move_plant = lv_werks_t.
          ls_item-move_stloc = lv_lgort_t.
          ls_item-move_batch = lv_charg.
        WHEN zcerp_if_im_move_source=>cs_movement-order_issue.
          ls_item-orderid = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( posting-order_id ) )
                                                                           iv_length = 12 ).
        WHEN zcerp_if_im_move_source=>cs_movement-cost_center.
          ls_item-costcenter = zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( condense( posting-cost_center ) ) ).
      ENDCASE.
      zabaputil_cl_bus_factory=>mm_gmvt( )->create(
          EXPORTING iv_code     = COND #( WHEN posting-movement_type = zcerp_if_im_move_source=>cs_movement-cost_center
                                            OR posting-movement_type = zcerp_if_im_move_source=>cs_movement-order_issue
                                          THEN zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
                                          ELSE zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting )
                    it_item     = VALUE ty_t_gm_item( ( ls_item ) )
                    iv_commit   = abap_true
          IMPORTING ev_mblnr    = lv_mblnr
                    ev_mjahr    = lv_mjahr
                    ev_is_error = is_error
                    et_bapiret  = lt_bapiret ).
    ELSE.
      CASE posting-movement_type.

        WHEN zcerp_if_im_move_source=>cs_movement-location.
          zabaputil_cl_bus_factory=>mm_gmvt( )->transfer_storage_location( EXPORTING iv_matnr      = lv_matnr
                                                                                     iv_werks      = lv_werks
                                                                                     iv_lgort_from = lv_lgort
                                                                                     iv_lgort_to   = lv_lgort_t
                                                                                     iv_menge      = lv_menge
                                                                                     iv_meins      = lv_meins
                                                                                     iv_charg      = lv_charg
                                                                                     iv_commit     = abap_true
                                                                           IMPORTING ev_mblnr      = lv_mblnr
                                                                                     ev_mjahr      = lv_mjahr
                                                                                     ev_is_error   = is_error
                                                                                     et_bapiret    = lt_bapiret ).

        WHEN zcerp_if_im_move_source=>cs_movement-plant.
          zabaputil_cl_bus_factory=>mm_gmvt( )->transfer_plant( EXPORTING iv_matnr      = lv_matnr
                                                                          iv_werks_from = lv_werks
                                                                          iv_lgort_from = lv_lgort
                                                                          iv_werks_to   = lv_werks_t
                                                                          iv_lgort_to   = lv_lgort_t
                                                                          iv_menge      = lv_menge
                                                                          iv_meins      = lv_meins
                                                                          iv_charg      = lv_charg
                                                                          iv_commit     = abap_true
                                                                IMPORTING ev_mblnr      = lv_mblnr
                                                                          ev_mjahr      = lv_mjahr
                                                                          ev_is_error   = is_error
                                                                          et_bapiret    = lt_bapiret ).

        WHEN zcerp_if_im_move_source=>cs_movement-from_inspection
            OR zcerp_if_im_move_source=>cs_movement-to_inspection
            OR zcerp_if_im_move_source=>cs_movement-from_blocked
            OR zcerp_if_im_move_source=>cs_movement-to_blocked.
          zabaputil_cl_bus_factory=>mm_gmvt( )->transfer_stock_type( EXPORTING iv_bwart    = lv_bwart
                                                                               iv_matnr    = lv_matnr
                                                                               iv_werks    = lv_werks
                                                                       iv_lgort    = lv_lgort
                                                                       iv_menge    = lv_menge
                                                                       iv_meins    = lv_meins
                                                                       iv_charg    = lv_charg
                                                                       iv_commit   = abap_true
                                                                     IMPORTING ev_mblnr    = lv_mblnr
                                                                       ev_mjahr    = lv_mjahr
                                                                       ev_is_error = is_error
                                                                       et_bapiret  = lt_bapiret ).

        WHEN zcerp_if_im_move_source=>cs_movement-order_issue.
          lv_aufnr = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( posting-order_id ) )
                                                                    iv_length = 12 ).
          zabaputil_cl_bus_factory=>mm_gmvt( )->goods_issue_order( EXPORTING iv_aufnr    = lv_aufnr
                                                                             iv_matnr    = lv_matnr
                                                                             iv_werks    = lv_werks
                                                                     iv_lgort    = lv_lgort
                                                                     iv_menge    = lv_menge
                                                                     iv_meins    = lv_meins
                                                                     iv_charg    = lv_charg
                                                                     iv_commit   = abap_true
                                                                   IMPORTING ev_mblnr    = lv_mblnr
                                                                     ev_mjahr    = lv_mjahr
                                                                     ev_is_error = is_error
                                                                     et_bapiret  = lt_bapiret ).

        WHEN zcerp_if_im_move_source=>cs_movement-cost_center.
          " business-api has no method of its own for 201: the general posting
          lv_kostl = zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( condense( posting-cost_center ) ) ).
          ls_item-move_type  = lv_bwart.
          ls_item-plant      = lv_werks.
          ls_item-stge_loc   = lv_lgort.
          ls_item-batch      = lv_charg.
          ls_item-entry_qnt  = lv_menge.
          ls_item-entry_uom  = lv_meins.
          ls_item-costcenter = lv_kostl.
          ls_item-material   = lv_matnr.
          zabaputil_cl_bus_factory=>mm_gmvt( )->create(
              EXPORTING iv_code     = zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
                        it_item     = VALUE ty_t_gm_item( ( ls_item ) )
                        iv_commit   = abap_true
                      IMPORTING ev_mblnr    = lv_mblnr
                        ev_mjahr    = lv_mjahr
                        ev_is_error = is_error
                        et_bapiret  = lt_bapiret ).

        WHEN OTHERS.
          is_error = abap_true.
          INSERT |Movement type { posting-movement_type } is not posted here.| INTO TABLE messages.
          RETURN.

      ENDCASE.
    ENDIF.

    IF is_error = abap_true OR lv_mblnr IS INITIAL.
      is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The posting did not result in a material document.` INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    document = lv_mblnr.
    year     = lv_mjahr.

  ENDMETHOD.

ENDCLASS.
