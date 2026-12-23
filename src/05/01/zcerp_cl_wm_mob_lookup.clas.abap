"! The lookup that asks LE-WM - the one class of the scan engine of cloud-wm
"! that calls business-api. A bin is a storage bin of the warehouse in any
"! storage type (zabaputil_if_bus_wm_stock=>read_bins_list, one call for all
"! values), a handling unit is a storage unit (zabaputil_if_bus_wm_su=>read,
"! one call per value - LE-WM has no bundled read), a product is a material
"! of inventory management (zabaputil_if_bus_mm_mat=>read_plant_list, one
"! call for all values). A GTIN is not resolved: LE-WM scans the material
"! number. Every answer is kept in the instance, so a value is asked once
"! per kind; the host creates the instance per roundtrip.
"!
"! Not confirmed on a system - business-api itself is not.
CLASS zcerp_cl_wm_mob_lookup DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_lookup.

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

    DATA mt_cache TYPE ty_t_cache.

    " each of the three: the values of it_value that exist, as handed in
    METHODS read_bins
      IMPORTING
        iv_warehouse  TYPE string
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS read_units
      IMPORTING
        iv_warehouse  TYPE string
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS read_materials
      IMPORTING
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_wm_mob_lookup IMPLEMENTATION.

  METHOD z2ui5_if_mob_lookup~identify.

    DATA lt_ask   TYPE string_table.
    DATA lt_found TYPE string_table.

    DATA(lv_warehouse) = to_upper( condense( CONV string( iv_warehouse ) ) ).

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
            lt_found = read_units( iv_warehouse = lv_warehouse
                                   it_value     = lt_ask ).
          WHEN OTHERS.
            lt_found = read_materials( lt_ask ).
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

    " LE-WM scans the material number
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    CLEAR result.

  ENDMETHOD.

  METHOD read_bins.

    DATA lt_lgpla TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bin   TYPE string_table.

    " a storage bin has 10 places - a longer value is none
    LOOP AT it_value INTO DATA(lv_value).
      IF strlen( lv_value ) <= 10.
        INSERT VALUE #( sign = 'I' option = 'EQ' low = to_upper( condense( lv_value ) ) ) INTO TABLE lt_lgpla.
      ENDIF.
    ENDLOOP.
    IF lt_lgpla IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>wm_stock( )->read_bins_list(
      EXPORTING it_lgnum = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = iv_warehouse ) )
                it_lgpla = lt_lgpla
      IMPORTING et_lagp  = DATA(lt_lagp) ).
    LOOP AT lt_lagp INTO DATA(ls_lagp).
      INSERT to_upper( condense( ls_lagp-lgpla ) ) INTO TABLE lt_bin.
    ENDLOOP.
    LOOP AT it_value INTO lv_value.
      IF line_exists( lt_bin[ table_line = to_upper( condense( lv_value ) ) ] ).
        INSERT lv_value INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD read_units.

    " a storage unit number is numeric, at most 20 digits
    LOOP AT it_value INTO DATA(lv_value).
      DATA(lv_lenum) = condense( lv_value ).
      IF strlen( lv_lenum ) > 20 OR lv_lenum CN `0123456789`.
        CONTINUE.
      ENDIF.
      zabaputil_cl_bus_factory=>wm_su( )->read( EXPORTING iv_lenum = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_lenum
                                                                                                                 iv_length = 20 )
                                                IMPORTING es_lein  = DATA(ls_lein) ).
      IF ls_lein IS NOT INITIAL AND to_upper( condense( ls_lein-lgnum ) ) = iv_warehouse.
        INSERT lv_value INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD read_materials.

    DATA lt_matnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_known TYPE string_table.

    LOOP AT it_value INTO DATA(lv_value).
      IF strlen( lv_value ) <= 40.
        INSERT VALUE #( sign = 'I' option = 'EQ' low = to_upper( condense( lv_value ) ) ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_plant_list( EXPORTING it_matnr = lt_matnr
                                                          IMPORTING et_marc  = DATA(lt_marc) ).
    LOOP AT lt_marc INTO DATA(ls_marc).
      INSERT to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_marc-matnr ) ) INTO TABLE lt_known.
    ENDLOOP.
    LOOP AT it_value INTO lv_value.
      IF line_exists( lt_known[ table_line = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( condense( lv_value ) ) ) ] ).
        INSERT lv_value INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
