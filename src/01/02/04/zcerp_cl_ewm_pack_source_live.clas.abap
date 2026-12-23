"! <p class="shorttext synchronized" lang="en">Packing station - EWM through business-api</p>
"!
"! Reads and posts the packing station in EWM, only through business-api:
"! the work center (zabaputil_if_bus_ewm_cust=>read_workstation), a handling
"! unit and its stock (zabaputil_if_bus_ewm_hu=>read_items), the handling
"! units of a delivery (zabaputil_if_bus_ewm_dlv=>query_by_docno and
"! zabaputil_if_bus_ewm_hu=>read_refs_list). A package is created with
"! zabaputil_if_bus_ewm_hu=>create on the bin of the work center, stock is
"! moved into it with repack_stock, and closing writes the weight
"! (change_header), completes the handling unit (complete) and prints its
"! label (print_label). Every posting is one call with its commit.
"!
"! The rows of EWM come in the public types of business-api
"! (zabaputil_if_bus_ewm_hu=>ty_s_huhdr, ty_t_huitm ...). The packaging materials a work center offers come from
"! zabaputil_if_bus_ewm_cust=>read_workstation_packaging: its mock knows those of the packing station of the sample
"! warehouse; the standard implementation does not read them yet - there the list stays empty and the packer types
"! the material.
"!
"! With the start parameter source=demo of the app the factory of
"! business-api returns its mocks (zcerp_cl_99_app_source): this class then
"! reads and posts in the sample warehouse, and is tested that way.
CLASS zcerp_cl_ewm_pack_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_pack_source.

    "! The document category of an outbound delivery in EWM
    CONSTANTS c_doccat_outbound TYPE string VALUE `PDO`.

    "! A GUID as the interface carries it: its hex digits - and back
    CLASS-METHODS guid_text
      IMPORTING
        val           TYPE zabaputil_if_bus_ewm_hu=>ty_guid
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS guid_of
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_hu=>ty_guid.

  PROTECTED SECTION.

    " number and text of the products read so far
    DATA mt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.

    "! The stock items of one handling unit - by its number or by its GUID
    METHODS hu_items
      IMPORTING
        station  TYPE zcerp_if_ewm_pack_source=>ty_s_station
        huident  TYPE string OPTIONAL
        guid_hu  TYPE zabaputil_if_bus_ewm_hu=>ty_guid OPTIONAL
      EXPORTING
        found    TYPE abap_bool
        hu       TYPE string
        items    TYPE zcerp_if_ewm_pack_source=>ty_t_item
        messages TYPE string_table.

    "! The handling units that belong to a delivery
    METHODS delivery_hus
      IMPORTING
        delivery TYPE string
      EXPORTING
        found    TYPE abap_bool
        guids    TYPE STANDARD TABLE
        messages TYPE string_table.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_pack_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_pack_source~lookup.

    result = NEW zcerp_cl_ewm_mob_lookup_bus( ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_pack_source~station_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: station, packagings, messages.

    DATA(lv_warehouse)   = to_upper( condense( warehouse ) ).
    DATA(lv_workstation) = to_upper( condense( workstation ) ).
    IF lv_warehouse IS INITIAL OR lv_workstation IS INITIAL.
      INSERT `Enter the warehouse number and the work center.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_cust( )->read_workstation( EXPORTING iv_lgnum       = lv_warehouse
                                                                       iv_workstation = lv_workstation
                                                             IMPORTING es_workstation = DATA(ls_workstation)
                                                                       ev_is_error    = lv_error
                                                                       et_bapiret     = lt_bapiret ).
    IF lv_error = abap_true OR ls_workstation IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Work center { lv_workstation } does not exist in warehouse { lv_warehouse }.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    station = VALUE #( warehouse   = lv_warehouse
                       workstation = lv_workstation
                       bin         = ls_workstation-lgpla ).
    IF station-bin IS INITIAL.
      INSERT |Work center { lv_workstation } has no storage bin - that is where the packages are created.| INTO TABLE messages.
      CLEAR station.
      RETURN.
    ENDIF.

    " a work center whose packaging materials cannot be read still packs:
    " the packer types the material
    zabaputil_cl_bus_factory=>ewm_cust( )->read_workstation_packaging( EXPORTING iv_lgnum       = lv_warehouse
                                                                                 iv_workstation = lv_workstation
                                                                       IMPORTING et_packaging   = DATA(lt_packaging)
                                                                                 ev_is_error    = lv_error ).
    IF lv_error = abap_false.
      packagings = VALUE #( FOR ls_packaging IN lt_packaging
                            ( material    = condense( ls_packaging-matnr )
                              description = condense( ls_packaging-maktx ) ) ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_pack_source~work_read.

    DATA lt_guid    TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_hu=>ty_guid WITH EMPTY KEY.
    DATA lv_found   TYPE abap_bool.
    DATA lt_message TYPE string_table.

    CLEAR: kind, reference, items, messages.

    DATA(lv_value) = condense( value ).
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.

    " a handling unit first: totes and pick HUs come to the station
    hu_items( EXPORTING station  = station
                        huident  = lv_value
              IMPORTING found    = lv_found
                        hu       = reference
                        items    = items
                        messages = lt_message ).
    IF lv_found = abap_true.
      kind = zcerp_if_ewm_pack_source=>c_work-hu.
      messages = lt_message.
      RETURN.
    ENDIF.

    delivery_hus( EXPORTING delivery = lv_value
                  IMPORTING found    = lv_found
                            guids    = lt_guid
                            messages = messages ).
    IF lv_found = abap_false.
      IF messages IS INITIAL.
        INSERT |"{ lv_value }" is neither a handling unit nor an outbound delivery.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    kind      = zcerp_if_ewm_pack_source=>c_work-delivery.
    reference = zabaputil_cl_util_util_context=>conv_alpha_out( lv_value ).
    LOOP AT lt_guid INTO DATA(lv_guid).
      hu_items( EXPORTING station  = station
                          guid_hu  = lv_guid
                IMPORTING items    = DATA(lt_item)
                          messages = lt_message ).
      INSERT LINES OF lt_item INTO TABLE items.
      INSERT LINES OF lt_message INTO TABLE messages.
    ENDLOOP.

  ENDMETHOD.

  METHOD hu_items.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_matid   TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_stock=>ty_matid WITH EMPTY KEY.

    CLEAR: found, hu, items, messages.

    zabaputil_cl_bus_factory=>ewm_hu( )->read_items( EXPORTING iv_lgnum    = station-warehouse
                                                               iv_huident  = huident
                                                               iv_guid_hu  = guid_hu
                                                     IMPORTING es_header   = DATA(ls_header)
                                                               et_items    = DATA(lt_huitm)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    " a handling unit that does not exist comes back as an initial header
    IF lv_error = abap_true OR ls_header IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    found = abap_true.
    hu = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-huident ).

    " number and text of the products not read yet, in one call
    LOOP AT lt_huitm INTO DATA(ls_huitm_id) WHERE matid IS NOT INITIAL.
      IF NOT line_exists( mt_product[ matid = ls_huitm_id-matid ] ).
        INSERT ls_huitm_id-matid INTO TABLE lt_matid.
      ENDIF.
    ENDLOOP.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_product) ).
      LOOP AT lt_product INTO DATA(ls_read).
        INSERT ls_read INTO TABLE mt_product.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_huitm INTO DATA(ls_huitm).
      " an item without a product is a nested handling unit, not stock
      IF ls_huitm-matid IS INITIAL.
        CONTINUE.
      ENDIF.
      " a product not found stays without number and text
      DATA(ls_product) = VALUE zabaputil_if_bus_ewm_stock=>ty_s_product( mt_product[ matid = ls_huitm-matid ] OPTIONAL ).

      DATA(ls_item) = VALUE zcerp_if_ewm_pack_source=>ty_s_item(
          source_hu   = hu
          product     = condense( ls_product-matnr )
          description = condense( ls_product-maktx )
          stock_id    = guid_text( ls_huitm-guid_stock )
          batch       = condense( ls_huitm-charg )
          quantity    = ls_huitm-quan
          unit        = condense( ls_huitm-meins ) ).
      IF ls_item-quantity > 0.
        INSERT ls_item INTO TABLE items.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD delivery_hus.

    DATA lt_docid   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: found, guids, messages.

    IF delivery CN `0123456789`.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_dlv( )->query_by_docno( EXPORTING iv_doccat   = c_doccat_outbound
                                                                    it_docno    = VALUE #( ( delivery ) )
                                                          IMPORTING et_headers  = DATA(lt_headers)
                                                                    ev_is_error = lv_error
                                                                    et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR lt_headers IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_headers INTO DATA(ls_header).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = guid_text( ls_header-docid ) ) INTO TABLE lt_docid.
    ENDLOOP.
    IF lt_docid IS INITIAL.
      RETURN.
    ENDIF.
    found = abap_true.

    zabaputil_cl_bus_factory=>ewm_hu( )->read_refs_list( EXPORTING it_docid   = lt_docid
                                                                   iv_max_rows = 500
                                                         IMPORTING et_data     = DATA(lt_refs)
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_refs INTO DATA(ls_ref).
      READ TABLE guids WITH KEY table_line = ls_ref-guid_hu TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        INSERT ls_ref-guid_hu INTO TABLE guids.
      ENDIF.
    ENDLOOP.
    IF guids IS INITIAL.
      INSERT |Delivery { delivery } has no handling unit.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_pack_source~package_create.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: handling_unit, messages.

    IF packaging IS INITIAL.
      INSERT `Choose a packaging material.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_hu( )->create( EXPORTING iv_lgnum    = station-warehouse
                                                           iv_pmat     = to_upper( condense( packaging ) )
                                                           iv_lgpla    = station-bin
                                                           iv_commit   = abap_true
                                                 IMPORTING ev_huident  = DATA(lv_huident)
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The package was not created.` INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.
    handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( lv_huident ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_pack_source~item_pack.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR messages.

    zabaputil_cl_bus_factory=>ewm_hu( )->repack_stock( EXPORTING iv_lgnum       = station-warehouse
                                                                 iv_source_hu   = item-source_hu
                                                                 iv_dest_hu     = package
                                                                 iv_guid_stock  = guid_of( item-stock_id )
                                                                 iv_quan        = quantity
                                                                 iv_unit        = item-unit
                                                                 iv_workstation = station-workstation
                                                                 iv_commit      = abap_true
                                                       IMPORTING ev_is_error    = lv_error
                                                                 et_bapiret     = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |{ item-product } was not packed.| INTO TABLE messages.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_pack_source~package_close.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: warnings, messages.

    " the header as business-api returns it, with the weight written in -
    " change_header lays these fields over the header the packing class has
    zabaputil_cl_bus_factory=>ewm_hu( )->read_items( EXPORTING iv_lgnum    = station-warehouse
                                                               iv_huident  = handling_unit
                                                     IMPORTING es_header   = DATA(ls_header)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_header IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    ls_header-g_weight = weight.
    ls_header-unit_gw  = to_upper( weight_unit ).

    zabaputil_cl_bus_factory=>ewm_hu( )->change_header( EXPORTING iv_lgnum       = station-warehouse
                                                                  is_header      = ls_header
                                                                  iv_workstation = station-workstation
                                                                  iv_commit      = abap_true
                                                        IMPORTING ev_is_error    = lv_error
                                                                  et_bapiret     = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_hu( )->complete( EXPORTING iv_lgnum       = station-warehouse
                                                             iv_huident     = handling_unit
                                                             iv_workstation = station-workstation
                                                             iv_commit      = abap_true
                                                   IMPORTING ev_is_error    = lv_error
                                                             et_bapiret     = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the package is closed - a label that fails is a warning, not an error
    zabaputil_cl_bus_factory=>ewm_hu( )->print_label( EXPORTING iv_lgnum       = station-warehouse
                                                                iv_huident     = handling_unit
                                                                iv_workstation = station-workstation
                                                                iv_commit      = abap_true
                                                      IMPORTING ev_is_error    = lv_error
                                                                et_bapiret     = lt_bapiret ).
    IF lv_error = abap_true.
      warnings = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      INSERT `The label was not printed.` INTO warnings INDEX 1.
    ENDIF.

  ENDMETHOD.

  METHOD guid_text.

    result = |{ val }|.

  ENDMETHOD.

  METHOD guid_of.

    DATA(lv_text) = to_upper( condense( CONV string( val ) ) ).
    IF lv_text IS INITIAL OR lv_text CN `0123456789ABCDEF` OR strlen( lv_text ) <> 32.
      RETURN.
    ENDIF.
    result = lv_text.

  ENDMETHOD.

ENDCLASS.
