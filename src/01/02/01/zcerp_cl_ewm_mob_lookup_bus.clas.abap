"! The lookup that asks EWM - the ONE class of the scan engine that calls
"! business-api. Everything else knows z2ui5_if_mob_lookup only.
"!
"! Bins and handling units are each read with one bundled call for all
"! values (zabaputil_if_bus_ewm_bin=>read_multi,
"! zabaputil_if_bus_ewm_hu=>read_multi); products are converted one by one
"! (zabaputil_if_bus_ewm_stock=>read_product_id); a GTIN is resolved with
"! zabaputil_if_bus_ewm_stock=>read_product_by_gtin, which reads the EANs of
"! the material master - a decentralized EWM without them finds nothing.
"! Every answer, a "does not exist" included, is kept in the instance, so a
"! value is asked once per kind however often a roundtrip classifies it.
"! Create the instance per roundtrip, or call clear_cache( ): the cache is
"! never invalidated.
"!
"! Not confirmed on a system - business-api itself is not.
CLASS zcerp_cl_ewm_mob_lookup_bus DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_lookup.

    "! Forgets every answer and every message: the next identify( ) asks
    "! the backend again.
    METHODS clear_cache.

    "! The messages business-api returned for the lookups since the
    "! instance was created or the cache was cleared - for the caller to
    "! show. "Not found" is the normal answer of a lookup and is among them.
    METHODS get_messages
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_cache,
        warehouse TYPE string,
        kind      TYPE string,
        value     TYPE string,
        found     TYPE abap_bool,
      END OF ty_s_cache.
    TYPES ty_t_cache TYPE SORTED TABLE OF ty_s_cache WITH UNIQUE KEY warehouse kind value.

    TYPES:
      BEGIN OF ty_s_gtin,
        gtin    TYPE string,
        product TYPE string,
        unit    TYPE string,
      END OF ty_s_gtin.
    TYPES ty_t_gtin TYPE SORTED TABLE OF ty_s_gtin WITH UNIQUE KEY gtin.

    DATA mt_cache   TYPE ty_t_cache.
    DATA mt_gtin    TYPE ty_t_gtin.
    DATA mt_message TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    " the product number and unit of a GTIN, asked once per instance;
    " both initial when no product has it
    METHODS read_gtin
      IMPORTING
        iv_gtin       TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_gtin.

    " each of the three: the values of it_value that exist, as handed in
    METHODS read_bins
      IMPORTING
        iv_warehouse  TYPE string
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS read_hus
      IMPORTING
        iv_warehouse  TYPE string
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS read_products
      IMPORTING
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_lookup_bus IMPLEMENTATION.

  METHOD clear_cache.

    CLEAR: mt_cache, mt_gtin, mt_message.

  ENDMETHOD.

  METHOD get_messages.

    result = mt_message.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~identify.

    DATA lt_ask   TYPE string_table.
    DATA lt_found TYPE string_table.

    DATA(lv_warehouse) = CONV string( iv_warehouse ).

    LOOP AT it_kind INTO DATA(lv_kind).

      IF lv_kind <> z2ui5_if_mob_types=>c_kind-bin AND lv_kind <> z2ui5_if_mob_types=>c_kind-hu
          AND lv_kind <> z2ui5_if_mob_types=>c_kind-product.
        CONTINUE.
      ENDIF.

      CLEAR lt_ask.
      LOOP AT it_value INTO DATA(lv_value).
        IF lv_value IS NOT INITIAL
            AND NOT line_exists( mt_cache[ warehouse = lv_warehouse
                                           kind      = lv_kind
                                           value     = lv_value ] )
            AND NOT line_exists( lt_ask[ table_line = lv_value ] ).
          INSERT lv_value INTO TABLE lt_ask.
        ENDIF.
      ENDLOOP.

      IF lt_ask IS NOT INITIAL.
        CASE lv_kind.
          WHEN z2ui5_if_mob_types=>c_kind-bin.
            lt_found = read_bins( iv_warehouse = lv_warehouse
                                  it_value     = lt_ask ).
          WHEN z2ui5_if_mob_types=>c_kind-hu.
            lt_found = read_hus( iv_warehouse = lv_warehouse
                                 it_value     = lt_ask ).
          WHEN OTHERS.
            lt_found = read_products( lt_ask ).
        ENDCASE.
        LOOP AT lt_ask INTO lv_value.
          INSERT VALUE #( warehouse = lv_warehouse
                          kind      = lv_kind
                          value     = lv_value
                          found     = xsdbool( line_exists( lt_found[ table_line = lv_value ] ) ) )
                 INTO TABLE mt_cache.
        ENDLOOP.
      ENDIF.

      LOOP AT it_value INTO lv_value.
        IF line_exists( mt_cache[ warehouse = lv_warehouse
                                  kind      = lv_kind
                                  value     = lv_value
                                  found     = abap_true ] )
            AND NOT line_exists( result[ value = lv_value
                                         kind  = lv_kind ] ).
          INSERT VALUE #( value = lv_value
                          kind  = lv_kind ) INTO TABLE result.
        ENDIF.
      ENDLOOP.

    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin.

    " the number as the processes compare it: numeric without leading
    " zeros (z2ui5_cl_mob_step_verify normalizes the same way); not found or
    " ambiguous is initial - the classifier then keeps the GTIN
    result = read_gtin( condense( CONV string( iv_gtin ) ) )-product.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    " from the same cached answer as resolve_gtin - no second backend call
    result = read_gtin( condense( CONV string( iv_gtin ) ) )-unit.

  ENDMETHOD.

  METHOD read_gtin.

    IF iv_gtin IS INITIAL.
      RETURN.
    ENDIF.

    READ TABLE mt_gtin INTO result WITH TABLE KEY gtin = iv_gtin.
    IF sy-subrc = 0.
      RETURN.
    ENDIF.

    " "not found" and "more than one product" come back as messages and
    " leave the number initial - no exception: an unknown GTIN is a normal
    " answer, as an unknown bin is
    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_by_gtin( EXPORTING iv_gtin    = iv_gtin
                                                                  IMPORTING ev_matnr   = DATA(lv_matnr)
                                                                            ev_unit    = DATA(lv_unit)
                                                                            et_bapiret = DATA(lt_bapiret) ).
    INSERT LINES OF lt_bapiret INTO TABLE mt_message.

    result-gtin = iv_gtin.
    IF lv_matnr IS NOT INITIAL.
      result-product = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( lv_matnr ) ).
      result-unit    = to_upper( condense( lv_unit ) ).
    ENDIF.
    INSERT result INTO TABLE mt_gtin.

  ENDMETHOD.

  METHOD read_bins.

    DATA lt_ask TYPE string_table.

    " a storage bin has 18 places - a longer value is none
    LOOP AT it_value INTO DATA(lv_value).
      IF strlen( lv_value ) <= 18.
        INSERT lv_value INTO TABLE lt_ask.
      ENDIF.
    ENDLOOP.
    IF lt_ask IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_multi( EXPORTING iv_lgnum   = iv_warehouse
                                                                it_lgpla   = lt_ask
                                                      IMPORTING et_bins    = DATA(lt_bins)
                                                                et_bapiret = DATA(lt_bapiret) ).
    INSERT LINES OF lt_bapiret INTO TABLE mt_message.

    " the rows that came back are the bins that exist - also when the
    " call reports an error for the ones that do not
    DATA lt_bin TYPE string_table.
    LOOP AT lt_bins INTO DATA(ls_bin).
      INSERT to_upper( condense( ls_bin-lgpla ) ) INTO TABLE lt_bin.
    ENDLOOP.
    LOOP AT lt_ask INTO lv_value.
      IF line_exists( lt_bin[ table_line = to_upper( condense( lv_value ) ) ] ).
        INSERT lv_value INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD read_hus.

    DATA lt_ask TYPE string_table.

    " a handling unit identification has 20 places
    LOOP AT it_value INTO DATA(lv_value).
      IF strlen( lv_value ) <= 20.
        INSERT lv_value INTO TABLE lt_ask.
      ENDIF.
    ENDLOOP.
    IF lt_ask IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_hu( )->read_multi( EXPORTING iv_lgnum   = iv_warehouse
                                                               it_huident = lt_ask
                                                     IMPORTING et_headers = DATA(lt_headers)
                                                               et_bapiret = DATA(lt_bapiret) ).
    INSERT LINES OF lt_bapiret INTO TABLE mt_message.

    " numeric identifications are stored with leading zeros
    DATA lt_hu TYPE string_table.
    LOOP AT lt_headers INTO DATA(ls_header).
      INSERT to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-huident ) ) INTO TABLE lt_hu.
    ENDLOOP.
    LOOP AT lt_ask INTO lv_value.
      IF line_exists( lt_hu[ table_line = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( lv_value ) ) ] ).
        INSERT lv_value INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD read_products.

    " no bundled read in business-api: one call per value. The product
    " is known to EWM, not necessarily stocked in this warehouse
    LOOP AT it_value INTO DATA(lv_value).
      IF strlen( lv_value ) > 40.
        CONTINUE.
      ENDIF.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr   = lv_value
                                                               IMPORTING ev_matid   = DATA(lv_matid)
                                                                         et_bapiret = DATA(lt_bapiret) ).
      INSERT LINES OF lt_bapiret INTO TABLE mt_message.
      IF lv_matid IS NOT INITIAL.
        INSERT lv_value INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
