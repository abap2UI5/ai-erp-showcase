"! <p class="shorttext synchronized" lang="en">Packing desk - the deliveries of the system</p>
"!
"! Reads the delivery through the delivery rework
"! (zcerp_cl_sd_dlv_source_live: header, items, goods issue status), its
"! handling units by their packing object - 01, the delivery
"! (zabaputil_if_bus_sd_hu=>read_list) - and what they hold
"! (read_items_list): a quantity of an item or another handling unit. The
"! packaging materials to choose from are the materials of type VERP
"! (zabaputil_if_bus_mm_mat=>read_list).
"!
"! A handling unit is created in the delivery and a quantity of a delivery
"! item packed into it or taken out of it through
"! zabaputil_cl_bus_sd_dlv (create_hu, pack_item, unpack_item - the
"! packing of the delivery itself, so the delivery knows its handling
"! units). A handling unit is packed into another one, taken out of it or
"! deleted through zabaputil_cl_bus_sd_hu (pack_hu, unpack_hu, delete).
"! Every posting is one call that commits itself.
CLASS zcerp_cl_sd_pack_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_pack_source.

    "! The packaging materials offered: at most that many
    CONSTANTS c_max_packagings TYPE i VALUE 200.
    "! The material type of a packaging material
    CONSTANTS c_packaging_type TYPE string VALUE `VERP`.

    "! The handling units of a delivery and what they hold, from the header
    "! and item rows of handling units (zabaputil_if_bus_sd_hu=>ty_t_vekp,
    "! ty_t_vepo) - read by component name, so any table with these
    "! components will do
    "! @parameter vekp | rows with VENUM, EXIDV, VHILM, UEVEL
    "! @parameter vepo | rows with VENUM, VELIN, POSNR, MATNR, CHARG, VEMNG, VEMEH, UNVEL
    CLASS-METHODS hus_map
      IMPORTING
        vekp     TYPE STANDARD TABLE
        vepo     TYPE STANDARD TABLE
      EXPORTING
        hus      TYPE zcerp_if_sd_pack_source=>ty_t_hu
        contents TYPE zcerp_if_sd_pack_source=>ty_t_content.

  PROTECTED SECTION.

    "! The messages of a posting, typed by their severity - a success when
    "! there is none and nothing went wrong
    CLASS-METHODS messages_of
      IMPORTING
        bapiret       TYPE STANDARD TABLE
        is_error      TYPE abap_bool
        success       TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_pack_source=>ty_t_message.

    "! The short texts of the packaging materials of the handling units
    METHODS descriptions_set
      CHANGING
        hus TYPE zcerp_if_sd_pack_source=>ty_t_hu.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_pack_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_pack_source~delivery_read.

    DATA lt_vpobj  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_objkey TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_venum  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error  TYPE abap_bool.

    CLEAR: header, items, hus, contents, messages.

    " header, items and the goods issue status as the delivery rework reads them
    NEW zcerp_cl_sd_dlv_source_live( )->zcerp_if_sd_dlv_source~delivery_read(
          EXPORTING delivery = delivery
          IMPORTING header   = DATA(ls_delivery)
                    items    = DATA(lt_item)
                    messages = messages ).
    IF messages IS NOT INITIAL OR ls_delivery IS INITIAL.
      RETURN.
    ENDIF.

    header = VALUE #( delivery       = ls_delivery-delivery
                      shipping_point = ls_delivery-shipping_point
                      ship_to        = ls_delivery-ship_to
                      ship_to_name   = ls_delivery-ship_to_name
                      gi_posted      = xsdbool( ls_delivery-gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-done ) ).
    LOOP AT lt_item INTO DATA(ls_item) WHERE quantity > 0.
      INSERT VALUE #( item        = ls_item-item
                      material    = ls_item-material
                      description = ls_item-description
                      batch       = ls_item-batch
                      quantity    = ls_item-quantity
                      unit        = ls_item-unit
                      plant       = ls_item-plant
                      location    = ls_item-location ) INTO TABLE items.
    ENDLOOP.

    " the handling units packed for the delivery (packing object 01) and
    " what they hold
    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = header-delivery iv_length = 10 ).
    lt_vpobj  = VALUE #( ( sign = `I` option = `EQ` low = `01` ) ).
    lt_objkey = VALUE #( ( sign = `I` option = `EQ` low = lv_vbeln ) ).
    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_vpobj    = lt_vpobj
                                                             it_vpobjkey = lt_objkey
                                                   IMPORTING et_vekp     = DATA(lt_vekp)
                                                             ev_is_error = lv_error
                                                             et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_vekp IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_vekp ASSIGNING FIELD-SYMBOL(<ls_vekp>).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = <ls_vekp>-venum ) INTO TABLE lt_venum.
    ENDLOOP.
    zabaputil_cl_bus_factory=>sd_hu( )->read_items_list( EXPORTING it_venum    = lt_venum
                                                         IMPORTING et_vepo     = DATA(lt_vepo)
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    hus_map( EXPORTING vekp     = lt_vekp
                       vepo     = lt_vepo
             IMPORTING hus      = hus
                       contents = contents ).
    descriptions_set( CHANGING hus = hus ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~packagings_read.

    DATA lt_mtart TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: packagings, messages.

    lt_mtart = VALUE #( ( sign = `I` option = `EQ` low = c_packaging_type ) ).
    zabaputil_cl_bus_factory=>mm_mat( )->read_list( EXPORTING it_mtart    = lt_mtart
                                                              iv_max_rows = c_max_packagings
                                                    IMPORTING et_mara     = DATA(lt_mara)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_mara INTO DATA(ls_mara).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = ls_mara-matnr ) INTO TABLE lt_matnr.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).

    LOOP AT lt_mara INTO ls_mara.
      DATA(ls_packaging) = VALUE zcerp_if_sd_pack_source=>ty_s_packaging(
          material = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mara-matnr ) ).
      LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = ls_mara-matnr.
        ls_packaging-description = ls_makt-maktx.
        EXIT.
      ENDLOOP.
      INSERT ls_packaging INTO TABLE packagings.
    ENDLOOP.
    SORT packagings BY material.

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~hu_create.

    DATA lv_error TYPE abap_bool.

    CLEAR handling_unit.
    zabaputil_cl_bus_factory=>sd_dlv( )->create_hu(
      EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                iv_vhilm    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = packaging iv_length = 18 ) )
                iv_commit   = abap_true
      IMPORTING ev_exidv    = DATA(lv_exidv)
                ev_is_error = lv_error
                et_bapiret  = DATA(lt_bapiret) ).
    error = lv_error.
    IF lv_error = abap_false.
      handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( lv_exidv ).
    ENDIF.
    messages = messages_of( bapiret  = lt_bapiret
                            is_error = lv_error
                            success  = |Handling unit { handling_unit } for delivery { delivery } created.| ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~material_pack.

    DATA lv_error TYPE abap_bool.

    zabaputil_cl_bus_factory=>sd_dlv( )->pack_item(
      EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                iv_posnr    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = item iv_length = 6 ) )
                iv_exidv    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = handling_unit iv_length = 20 ) )
                iv_tmeng    = CONV #( quantity )
                iv_commit   = abap_true
      IMPORTING ev_is_error = lv_error
                et_bapiret  = DATA(lt_bapiret) ).
    error    = lv_error.
    messages = messages_of( bapiret  = lt_bapiret
                            is_error = lv_error
                            success  = |Item { item } packed into handling unit { handling_unit }.| ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~material_unpack.

    DATA lv_error TYPE abap_bool.

    zabaputil_cl_bus_factory=>sd_dlv( )->unpack_item(
      EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                iv_posnr    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = item iv_length = 6 ) )
                iv_exidv    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = handling_unit iv_length = 20 ) )
                iv_tmeng    = CONV #( quantity )
                iv_commit   = abap_true
      IMPORTING ev_is_error = lv_error
                et_bapiret  = DATA(lt_bapiret) ).
    error    = lv_error.
    messages = messages_of( bapiret  = lt_bapiret
                            is_error = lv_error
                            success  = |Item { item } taken out of handling unit { handling_unit }.| ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~hu_pack.

    DATA lv_error TYPE abap_bool.

    zabaputil_cl_bus_factory=>sd_hu( )->pack_hu( EXPORTING iv_exidv     = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = handling_unit iv_length = 20 ) )
                                                           iv_exidv_sub = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = sub_hu iv_length = 20 ) )
                                                           iv_commit    = abap_true
                                                 IMPORTING ev_is_error  = lv_error
                                                           et_bapiret   = DATA(lt_bapiret) ).
    error    = lv_error.
    messages = messages_of( bapiret  = lt_bapiret
                            is_error = lv_error
                            success  = |Handling unit { sub_hu } packed into { handling_unit }.| ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~hu_unpack.

    DATA lv_error TYPE abap_bool.

    zabaputil_cl_bus_factory=>sd_hu( )->unpack_hu( EXPORTING iv_exidv     = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = handling_unit iv_length = 20 ) )
                                                             iv_exidv_sub = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = sub_hu iv_length = 20 ) )
                                                             iv_commit    = abap_true
                                                   IMPORTING ev_is_error  = lv_error
                                                             et_bapiret   = DATA(lt_bapiret) ).
    error    = lv_error.
    messages = messages_of( bapiret  = lt_bapiret
                            is_error = lv_error
                            success  = |Handling unit { sub_hu } taken out of { handling_unit }.| ).

  ENDMETHOD.

  METHOD zcerp_if_sd_pack_source~hu_delete.

    DATA lv_error TYPE abap_bool.

    zabaputil_cl_bus_factory=>sd_hu( )->delete( EXPORTING iv_exidv    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = handling_unit iv_length = 20 ) )
                                                          iv_commit   = abap_true
                                                IMPORTING ev_is_error = lv_error
                                                          et_bapiret  = DATA(lt_bapiret) ).
    error    = lv_error.
    messages = messages_of( bapiret  = lt_bapiret
                            is_error = lv_error
                            success  = |Handling unit { handling_unit } deleted.| ).

  ENDMETHOD.

  METHOD hus_map.

    TYPES:
      BEGIN OF ty_s_number,
        venum TYPE string,
        exidv TYPE string,
      END OF ty_s_number.
    DATA lt_number TYPE HASHED TABLE OF ty_s_number WITH UNIQUE KEY venum.

    CLEAR: hus, contents.

    " the internal number of every handling unit and the one the user reads
    LOOP AT vekp ASSIGNING FIELD-SYMBOL(<ls_vekp>).
      INSERT VALUE #( venum = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vekp> comp = `VENUM` )
                      exidv = zabaputil_cl_util_util_context=>conv_alpha_out( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vekp> comp = `EXIDV` ) ) )
             INTO TABLE lt_number.
    ENDLOOP.

    LOOP AT vekp ASSIGNING <ls_vekp>.
      DATA(ls_hu) = VALUE zcerp_if_sd_pack_source=>ty_s_hu(
          handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vekp> comp = `EXIDV` ) )
          packaging     = zabaputil_cl_util_util_context=>conv_alpha_out( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vekp> comp = `VHILM` ) ) ).
      " the handling unit it lies in - an internal number of zeros is none
      DATA(lv_upper) = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vekp> comp = `UEVEL` ).
      IF lv_upper CN `0 `.
        ASSIGN lt_number[ venum = lv_upper ] TO FIELD-SYMBOL(<ls_upper>).
        IF sy-subrc = 0.
          ls_hu-parent = <ls_upper>-exidv.
        ENDIF.
      ENDIF.
      INSERT ls_hu INTO TABLE hus.
    ENDLOOP.

    LOOP AT vepo ASSIGNING FIELD-SYMBOL(<ls_vepo>).
      ASSIGN lt_number[ venum = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `VENUM` ) ] TO FIELD-SYMBOL(<ls_number>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(ls_content) = VALUE zcerp_if_sd_pack_source=>ty_s_content( handling_unit = <ls_number>-exidv ).

      CASE zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `VELIN` ).
        WHEN `1`.
          ls_content-kind     = zcerp_if_sd_pack_source=>cs_kind-material.
          ls_content-item     = zabaputil_cl_util_util_context=>conv_alpha_out( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `POSNR` ) ).
          ls_content-material = zabaputil_cl_util_util_context=>conv_alpha_out( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `MATNR` ) ).
          ls_content-batch    = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `CHARG` ).
          ls_content-unit     = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `VEMEH` ).
          ASSIGN COMPONENT `VEMNG` OF STRUCTURE <ls_vepo> TO FIELD-SYMBOL(<lv_quantity>).
          IF sy-subrc = 0.
            ls_content-quantity = <lv_quantity>.
          ENDIF.
        WHEN `3`.
          ASSIGN lt_number[ venum = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val = <ls_vepo> comp = `UNVEL` ) ] TO FIELD-SYMBOL(<ls_lower>).
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          ls_content-kind     = zcerp_if_sd_pack_source=>cs_kind-hu.
          ls_content-sub_hu   = <ls_lower>-exidv.
          ls_content-quantity = 1.
          " the lower one lies in this one, whatever its header says
          LOOP AT hus ASSIGNING FIELD-SYMBOL(<ls_hu>) WHERE handling_unit = <ls_lower>-exidv AND parent IS INITIAL.
            <ls_hu>-parent = <ls_number>-exidv.
          ENDLOOP.
        WHEN OTHERS.
          " packaging materials and other kinds of rows are not shown
          CONTINUE.
      ENDCASE.
      INSERT ls_content INTO TABLE contents.
    ENDLOOP.

    SORT hus BY handling_unit.

  ENDMETHOD.

  METHOD descriptions_set.

    DATA lt_matnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    LOOP AT hus INTO DATA(ls_hu) WHERE packaging IS NOT INITIAL.
      DATA(lv_matnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = ls_hu-packaging iv_length = 18 ).
      IF NOT line_exists( lt_matnr[ low = lv_matnr ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = lv_matnr ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).
    LOOP AT hus ASSIGNING FIELD-SYMBOL(<ls_hu>).
      LOOP AT lt_makt INTO DATA(ls_makt).
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_makt-matnr ) = <ls_hu>-packaging.
          <ls_hu>-description = ls_makt-maktx.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD messages_of.

    result = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( bapiret ) ).
    IF is_error = abap_false AND NOT line_exists( result[ type = `Success` ] ).
      INSERT VALUE #( type = `Success`
                      text = success ) INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
