"! <p class="shorttext synchronized" lang="en">Reprint labels - business-api</p>
"!
"! Reads the handling units through business-api
"! (zabaputil_if_bus_ewm_hu=>read_by_bin for those on a bin, read_items for
"! the header and the items of each), the products of the items and the
"! packaging materials in one call (zabaputil_if_bus_ewm_stock=>read_products), the bins with
"! zabaputil_if_bus_ewm_bin=>read_list, and prints the label of a handling
"! unit with zabaputil_if_bus_ewm_hu=>print_label on the printer of a work
"! center. Not confirmed on a system.
CLASS zcerp_cl_ewm_lbl_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_lbl_source.

    "! At most that many bins are read
    CONSTANTS c_max_rows TYPE i VALUE 500.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_lbl_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_lbl_source~hus_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_ident   TYPE string_table.
    DATA lt_matid   TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_stock=>ty_matid WITH EMPTY KEY.
    DATA lt_all     TYPE zabaputil_if_bus_ewm_hu=>ty_t_huitm.
    " the packaging material of each handling unit, by its position in result
    DATA lt_pmat    TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_stock=>ty_matid WITH EMPTY KEY.

    CLEAR: result, items, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lo_hu) = zabaputil_cl_bus_factory=>ewm_hu( ).

    lt_ident = hus.
    IF lt_ident IS INITIAL AND bin IS NOT INITIAL.
      lo_hu->read_by_bin( EXPORTING iv_lgnum    = to_upper( warehouse )
                                    iv_lgpla    = to_upper( bin )
                          IMPORTING et_headers  = DATA(lt_header)
                                    ev_is_error = lv_error
                                    et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      LOOP AT lt_header INTO DATA(ls_on_bin).
        INSERT CONV string( ls_on_bin-huident ) INTO TABLE lt_ident.
      ENDLOOP.
      IF lt_ident IS INITIAL.
        INSERT |There is no handling unit on storage bin { to_upper( bin ) }.| INTO TABLE messages.
        RETURN.
      ENDIF.
    ENDIF.

    LOOP AT lt_ident INTO DATA(lv_ident).
      lo_hu->read_items( EXPORTING iv_lgnum    = to_upper( warehouse )
                                   iv_huident  = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = condense( lv_ident ) iv_length = 20 )
                         IMPORTING es_header   = DATA(ls_header)
                                   et_items    = DATA(lt_huitm)
                                   ev_is_error = lv_error
                                   et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true OR ls_header IS INITIAL.
        INSERT |Handling unit { condense( lv_ident ) } not found.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      DATA(lv_hu) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-huident ).
      INSERT VALUE #( hu           = lv_hu
                      bin          = condense( ls_header-lgpla )
                      storage_type = condense( ls_header-lgtyp )
                      packaging    = condense( COND #( WHEN ls_header-pmtyp IS NOT INITIAL THEN ls_header-pmtyp ELSE ls_header-hutyp ) )
                      weight       = COND #( WHEN ls_header-g_weight > 0
                                             THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_header-g_weight ) } { condense( ls_header-unit_gw ) }| ) )
             INTO TABLE result.
      INSERT ls_header-pmat_guid INTO TABLE lt_pmat.
      IF ls_header-pmat_guid IS NOT INITIAL AND NOT line_exists( lt_matid[ table_line = ls_header-pmat_guid ] ).
        INSERT ls_header-pmat_guid INTO TABLE lt_matid.
      ENDIF.
      LOOP AT lt_huitm INTO DATA(ls_huitm) WHERE matid IS NOT INITIAL.
        INSERT ls_huitm INTO TABLE lt_all.
        " the handling unit an item is on, by its position in lt_all
        INSERT VALUE #( hu       = lv_hu
                        batch    = condense( ls_huitm-charg )
                        quantity = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_huitm-quan )
                        unit     = condense( ls_huitm-meins ) ) INTO TABLE items.
        IF NOT line_exists( lt_matid[ table_line = ls_huitm-matid ] ).
          INSERT ls_huitm-matid INTO TABLE lt_matid.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    " number and text of the products and packaging materials, in one call
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_product) ).
      LOOP AT items ASSIGNING FIELD-SYMBOL(<ls_item>).
        DATA(lv_matid) = lt_all[ sy-tabix ]-matid.
        DATA(ls_product) = VALUE #( lt_product[ matid = lv_matid ] OPTIONAL ).
        <ls_item>-product     = condense( ls_product-matnr ).
        <ls_item>-description = condense( ls_product-maktx ).
      ENDLOOP.
      LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_hu>).
        DATA(lv_pmat) = lt_pmat[ sy-tabix ].
        IF lv_pmat IS NOT INITIAL AND line_exists( lt_product[ matid = lv_pmat ] ).
          <ls_hu>-packaging = condense( lt_product[ matid = lv_pmat ]-matnr ).
        ENDIF.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lbl_source~bins_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_lgtyp   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lgpla   TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: result, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    LOOP AT storage_type INTO DATA(ls_lgtyp).
      ls_lgtyp-low  = to_upper( ls_lgtyp-low ).
      ls_lgtyp-high = to_upper( ls_lgtyp-high ).
      INSERT ls_lgtyp INTO TABLE lt_lgtyp.
    ENDLOOP.
    " a value of the bin with * or + is a pattern
    LOOP AT pattern INTO DATA(ls_lgpla).
      ls_lgpla-low  = to_upper( ls_lgpla-low ).
      ls_lgpla-high = to_upper( ls_lgpla-high ).
      IF ls_lgpla-option = `EQ` AND ls_lgpla-low CA `*+`.
        ls_lgpla-option = `CP`.
      ENDIF.
      INSERT ls_lgpla INTO TABLE lt_lgpla.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list( EXPORTING iv_lgnum    = to_upper( warehouse )
                                                               it_lgpla    = lt_lgpla
                                                               it_lgtyp    = lt_lgtyp
                                                               iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_lagp)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_lagp INTO DATA(ls_lagp).
      INSERT VALUE #( bin          = condense( ls_lagp-lgpla )
                      storage_type = condense( ls_lagp-lgtyp )
                      section      = condense( ls_lagp-lgber )
                      aisle        = condense( ls_lagp-aisle ) ) INTO TABLE result.
    ENDLOOP.
    SORT result BY storage_type bin.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lbl_source~hu_print.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>ewm_hu( )->print_label(
        EXPORTING iv_lgnum       = to_upper( warehouse )
                  iv_huident     = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = condense( hu ) iv_length = 20 )
                  iv_workstation = to_upper( workstation )
                  iv_commit      = abap_true
        IMPORTING ev_is_error    = is_error
                  et_bapiret     = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

ENDCLASS.
