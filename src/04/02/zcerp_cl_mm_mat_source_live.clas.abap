"! <p class="shorttext synchronized" lang="en">Material master - live source</p>
"!
"! Reads and changes through business-api: the materials
"! (zabaputil_if_bus_mm_mat=>read_list, read_texts), one material (read,
"! read_texts, read_units, read_plant_list, read_valuation per plant), its
"! bill of material (zabaputil_if_bus_mm_bom=>read, usage 1), the purchasing
"! documents (zabaputil_if_bus_mm_po=>read_items_list, read_list, the names
"! of the vendors with zabaputil_if_bus_ca_partner=>read_vendors_list); the
"! weights (change_weight), the MRP controller (change_mrp_controller) and
"! the deletion flag (set_deletion_flag).
"! Not confirmed on a system.
CLASS zcerp_cl_mm_mat_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_mat_source.

    "! At most that many materials and documents are read
    CONSTANTS c_max_rows TYPE i VALUE 2000.

    "! The materials of the list whose number or text contains the search,
    "! case ignored - all when it is initial; by number
    CLASS-METHODS materials_of
      IMPORTING
        mara          TYPE zabaputil_if_bus_mm_mat=>ty_t_mara
        makt          TYPE zabaputil_if_bus_mm_mat=>ty_t_makt
        search        TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_mat_source=>ty_t_material.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_mat_source_live IMPLEMENTATION.

  METHOD materials_of.

    DATA(lv_search) = to_upper( condense( search ) ).
    LOOP AT mara INTO DATA(ls_mara).
      DATA(lv_text) = condense( VALUE #( makt[ matnr = ls_mara-matnr ]-maktx OPTIONAL ) ).
      IF lv_search IS NOT INITIAL
         AND find( val = to_upper( ls_mara-matnr ) sub = lv_search ) < 0
         AND find( val = to_upper( lv_text ) sub = lv_search ) < 0.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( material = condense( ls_mara-matnr )
                      text     = lv_text
                      type     = condense( ls_mara-mtart )
                      unit     = condense( ls_mara-meins ) ) INTO TABLE result.
    ENDLOOP.
    SORT result BY material.

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~materials_find.

    CLEAR: materials, messages.

    DATA(lo_mat) = zabaputil_cl_bus_factory=>mm_mat( ).
    lo_mat->read_list( EXPORTING iv_max_rows = c_max_rows
                       IMPORTING et_mara     = DATA(lt_mara)
                                 ev_is_error = DATA(lv_error)
                                 et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_false AND lt_mara IS NOT INITIAL.
      DATA(lt_matnr) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ).
      LOOP AT lt_mara INTO DATA(ls_mara).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_mara-matnr ) INTO TABLE lt_matnr.
      ENDLOOP.
      lo_mat->read_texts( EXPORTING it_matnr    = lt_matnr
                          IMPORTING et_makt     = DATA(lt_makt)
                                    ev_is_error = lv_error
                                    et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    materials = materials_of( mara   = lt_mara
                              makt   = lt_makt
                              search = search ).

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~material_read.

    CLEAR: basic, texts, units, plants, valuations, messages.

    DATA(lv_matnr) = to_upper( condense( material ) ).
    DATA(lt_matnr) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_matnr ) ).
    DATA(lo_mat) = zabaputil_cl_bus_factory=>mm_mat( ).

    lo_mat->read( EXPORTING iv_matnr    = lv_matnr
                  IMPORTING es_mara     = DATA(ls_mara)
                            ev_is_error = DATA(lv_error)
                            et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    lo_mat->read_texts( EXPORTING it_matnr    = lt_matnr
                        IMPORTING et_makt     = DATA(lt_makt)
                                  ev_is_error = lv_error
                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false.
      lo_mat->read_units( EXPORTING it_matnr    = lt_matnr
                          IMPORTING et_marm     = DATA(lt_marm)
                                    ev_is_error = lv_error
                                    et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_false.
      lo_mat->read_plant_list( EXPORTING it_matnr    = lt_matnr
                                         iv_max_rows = c_max_rows
                               IMPORTING et_marc     = DATA(lt_marc)
                                         ev_is_error = lv_error
                                         et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    basic = VALUE #( material    = condense( ls_mara-matnr )
                     text        = condense( VALUE #( lt_makt[ 1 ]-maktx OPTIONAL ) )
                     type        = condense( ls_mara-mtart )
                     group       = condense( ls_mara-matkl )
                     industry    = condense( ls_mara-mbrsh )
                     unit        = condense( ls_mara-meins )
                     gross       = ls_mara-brgew
                     net         = ls_mara-ntgew
                     weight_unit = condense( ls_mara-gewei )
                     size        = condense( ls_mara-groes )
                     spec        = condense( ls_mara-wrkst )
                     batch       = xsdbool( ls_mara-xchpf IS NOT INITIAL )
                     created_on  = ls_mara-ersda
                     created_by  = condense( ls_mara-ernam )
                     changed_on  = ls_mara-laeda
                     changed_by  = condense( ls_mara-aenam )
                     deleted     = xsdbool( ls_mara-lvorm IS NOT INITIAL ) ).

    LOOP AT lt_makt INTO DATA(ls_makt).
      INSERT VALUE #( language = condense( ls_makt-spras )
                      text     = condense( ls_makt-maktx ) ) INTO TABLE texts.
    ENDLOOP.

    " the base unit first, then the others
    INSERT VALUE #( unit        = basic-unit
                    numerator   = 1
                    denominator = 1
                    gross       = ls_mara-brgew
                    weight_unit = basic-weight_unit ) INTO TABLE units.
    LOOP AT lt_marm INTO DATA(ls_marm) WHERE meinh <> ls_mara-meins.
      INSERT VALUE #( unit        = condense( ls_marm-meinh )
                      numerator   = ls_marm-umrez
                      denominator = ls_marm-umren
                      ean         = condense( ls_marm-ean11 )
                      gross       = ls_marm-brgew
                      weight_unit = condense( ls_marm-gewei )
                      dimensions  = COND #( WHEN ls_marm-laeng IS NOT INITIAL
                                            THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                        val         = ls_marm-laeng
                                                        sep_decimal = ',' ) } x {
                                                    zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                        val         = ls_marm-breit
                                                        sep_decimal = ',' ) } x {
                                                    zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                        val         = ls_marm-hoehe
                                                        sep_decimal = ',' ) } { condense( ls_marm-meabm ) }| ) )
             INTO TABLE units.
    ENDLOOP.

    LOOP AT lt_marc INTO DATA(ls_marc).
      INSERT VALUE #( plant          = condense( ls_marc-werks )
                      mrp_type       = condense( ls_marc-dismm )
                      mrp_controller = condense( ls_marc-dispo )
                      procurement    = condense( ls_marc-beskz )
                      lead_time      = ls_marc-plifz
                      safety_stock   = ls_marc-eisbe
                      reorder_point  = ls_marc-minbe
                      purch_group    = condense( ls_marc-ekgrp )
                      deleted        = xsdbool( ls_marc-lvorm IS NOT INITIAL ) ) INTO TABLE plants.

      " the valuation area is the plant
      lo_mat->read_valuation( EXPORTING it_matnr     = lt_matnr
                                        iv_bwkey     = ls_marc-werks
                              IMPORTING et_valuation = DATA(lt_valuation)
                                        ev_is_error  = lv_error ).
      IF lv_error = abap_true.
        CONTINUE.
      ENDIF.
      LOOP AT lt_valuation INTO DATA(ls_valuation).
        INSERT VALUE #( area           = condense( ls_valuation-bwkey )
                        price_control  = condense( ls_valuation-vprsv )
                        standard_price = ls_valuation-stprs
                        moving_price   = ls_valuation-verpr
                        price_unit     = ls_valuation-peinh
                        currency       = condense( ls_valuation-waers ) ) INTO TABLE valuations.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~bom_read.

    CLEAR: bom, components, messages.

    zabaputil_cl_bus_factory=>mm_bom( )->read( EXPORTING iv_matnr    = to_upper( condense( material ) )
                                                         iv_werks    = plant
                                                         iv_stlan    = `1`
                                                         iv_datuv    = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                                                                           zabaputil_cl_util_util_context=>time_get_timestampl( ) )
                                               IMPORTING et_stko     = DATA(lt_stko)
                                                         et_stpo     = DATA(lt_stpo)
                                                         ev_is_error = DATA(lv_error)
                                                         et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true OR lt_stko IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DATA(ls_stko) = lt_stko[ 1 ].
    " the BAPI gives dates and quantities in the external format
    bom = VALUE #( number     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stko-bom_no )
                   plant      = plant
                   base_qty   = zabaputil_cl_util_util_context=>conv_string_to_number( ls_stko-base_quan )
                   base_unit  = condense( ls_stko-base_unit )
                   valid_from = zabaputil_cl_util_util_context=>conv_string_to_date( val    = ls_stko-valid_from
                                                                                     format = `DD.MM.YYYY` )
                   text       = condense( ls_stko-bom_text ) ).

    DATA(lt_matnr) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ).
    LOOP AT lt_stpo INTO DATA(ls_stpo) WHERE component IS NOT INITIAL.
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_stpo-component ) INTO TABLE lt_matnr.
    ENDLOOP.
    IF lt_matnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                       IMPORTING et_makt  = DATA(lt_makt) ).
    ENDIF.

    LOOP AT lt_stpo INTO ls_stpo.
      INSERT VALUE #( item      = condense( ls_stpo-item_no )
                      component = condense( ls_stpo-component )
                      text      = COND #( WHEN ls_stpo-item_text1 IS NOT INITIAL THEN condense( ls_stpo-item_text1 )
                                          ELSE condense( VALUE #( lt_makt[ matnr = ls_stpo-component ]-maktx OPTIONAL ) ) )
                      quantity  = zabaputil_cl_util_util_context=>conv_string_to_number( ls_stpo-comp_qty )
                      unit      = condense( ls_stpo-comp_unit ) ) INTO TABLE components.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~documents_read.

    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: documents, messages.

    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    lo_po->read_items_list( EXPORTING it_matnr    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                        ( sign = `I` option = `EQ` low = to_upper( condense( material ) ) ) )
                                      iv_max_rows = c_max_rows
                            IMPORTING et_ekpo     = DATA(lt_ekpo)
                                      ev_is_error = DATA(lv_error)
                                      et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_ekpo WHERE loekz IS NOT INITIAL.
    IF lt_ekpo IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_ekpo INTO DATA(ls_ekpo).
      IF NOT line_exists( lt_ebeln[ low = ls_ekpo-ebeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekpo-ebeln ) INTO TABLE lt_ebeln.
      ENDIF.
    ENDLOOP.
    lo_po->read_list( EXPORTING it_ebeln    = lt_ebeln
                                iv_max_rows = c_max_rows
                      IMPORTING et_ekko     = DATA(lt_ekko)
                                ev_is_error = lv_error
                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false.
      LOOP AT lt_ekko INTO DATA(ls_ekko).
        IF NOT line_exists( lt_lifnr[ low = ls_ekko-lifnr ] ).
          INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-lifnr ) INTO TABLE lt_lifnr.
        ENDIF.
      ENDLOOP.
      zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                  IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                            ev_is_error = lv_error
                                                                            et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_ekpo INTO ls_ekpo.
      ls_ekko = VALUE #( lt_ekko[ ebeln = ls_ekpo-ebeln ] OPTIONAL ).
      IF ls_ekko IS INITIAL OR ls_ekko-loekz IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekpo-ebeln )
                      item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekpo-ebelp )
                      category    = condense( ls_ekko-bstyp )
                      order_date  = ls_ekko-bedat
                      vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr )
                      vendor_name = condense( VALUE #( lt_lfa1[ lifnr = ls_ekko-lifnr ]-name1 OPTIONAL ) )
                      quantity    = COND #( WHEN ls_ekko-bstyp = 'L' THEN ls_ekpo-ktmng ELSE ls_ekpo-menge )
                      unit        = condense( ls_ekpo-meins )
                      value       = COND #( WHEN ls_ekko-bstyp = 'L' AND ls_ekpo-peinh > 0
                                            THEN ls_ekpo-ktmng * ls_ekpo-netpr / ls_ekpo-peinh
                                            ELSE ls_ekpo-netwr )
                      currency    = condense( ls_ekko-waers )
                      plant       = condense( ls_ekpo-werks )
                      delivered   = xsdbool( ls_ekpo-elikz IS NOT INITIAL ) ) INTO TABLE documents.
    ENDLOOP.
    SORT documents BY order_date DESCENDING order DESCENDING item.

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~weight_change.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>mm_mat( )->change_weight( EXPORTING iv_matnr    = to_upper( condense( material ) )
                                                                  iv_brgew    = gross
                                                                  iv_ntgew    = net
                                                                  iv_gewei    = to_upper( condense( weight_unit ) )
                                                                  iv_commit   = abap_true
                                                        IMPORTING ev_is_error = is_error
                                                                  et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~mrp_controller_change.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>mm_mat( )->change_mrp_controller( EXPORTING iv_matnr    = to_upper( condense( material ) )
                                                                          iv_werks    = plant
                                                                          iv_dispo    = to_upper( condense( controller ) )
                                                                          iv_commit   = abap_true
                                                                IMPORTING ev_is_error = is_error
                                                                          et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_mat_source~deletion_flag_set.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>mm_mat( )->set_deletion_flag( EXPORTING iv_matnr    = to_upper( condense( material ) )
                                                                      iv_werks    = plant
                                                                      iv_flag     = flag
                                                                      iv_commit   = abap_true
                                                            IMPORTING ev_is_error = is_error
                                                                      et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

ENDCLASS.
