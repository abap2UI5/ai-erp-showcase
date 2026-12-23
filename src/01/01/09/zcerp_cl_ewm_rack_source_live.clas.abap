"! <p class="shorttext synchronized" lang="en">3D high-bay rack - the system</p>
"!
"! Reads the trays of a rack of an EWM warehouse through business-api:
"! <ul>
"! <li>the bins of the storage type (zabaputil_if_bus_ewm_bin=>read_list) -
"! those with an aisle, a stack and a level are the trays; their capacity
"! and what EWM keeps on them as they fill up (weight, volume, handling
"! units) and their blocks are fields of /SCWM/LAGP</li>
"! <li>the stock on them as the stock monitor reads it, with weight and
"! volume (zabaputil_if_bus_ewm_stock=>read_physical) - the whole
"! warehouse, the quants of the storage type kept</li>
"! <li>the description of the storage type
"! (zabaputil_if_bus_ewm_cust=>read_storage_type_text)</li>
"! </ul>
"! The rows come in the public types of business-api (ty_t_lagp,
"! ty_t_stock_mon). With source=demo the factory returns the mocks: the
"! high-bay rack 0010 of the sample warehouse W100.
CLASS zcerp_cl_ewm_rack_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_rack_source.

    "! A bin of the system as a tray - initial when it has no aisle, stack
    "! or level and so is no tray of a rack
    CLASS-METHODS tray_of_bin
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_rack_source=>ty_s_tray.

    "! A row of the stock monitor as the content of a tray
    CLASS-METHODS content_of_quant
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_rack_source=>ty_s_content.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_rack_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_rack_source~rack_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bin_key TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    CLEAR: title, trays, contents, messages.

    DATA(lv_type) = to_upper( condense( storage_type ) ).
    IF warehouse IS INITIAL OR lv_type IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list(
      EXPORTING iv_lgnum    = warehouse
                it_lgtyp    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = lv_type ) )
      IMPORTING et_data     = DATA(lt_bin)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_bin INTO DATA(ls_bin).
      DATA(ls_tray) = tray_of_bin( ls_bin ).
      IF ls_tray IS NOT INITIAL.
        INSERT ls_tray INTO TABLE trays.
        INSERT ls_tray-bin INTO TABLE lt_bin_key.
      ENDIF.
    ENDLOOP.
    IF trays IS INITIAL.
      INSERT |Storage type { lv_type } has no bins with rack row, compartment and level.| INTO TABLE messages.
      RETURN.
    ENDIF.
    SORT trays BY aisle stack level bin.

    zabaputil_cl_bus_factory=>ewm_cust( )->read_storage_type_text( EXPORTING iv_lgnum    = warehouse
                                                                             iv_lgtyp    = lv_type
                                                                   IMPORTING es_text     = DATA(ls_text)
                                                                             ev_is_error = lv_error ).
    IF lv_error = abap_false.
      title = condense( ls_text-ltypt ).
    ENDIF.

    " the stock monitor reads by warehouse or by product - the quants of
    " the rack are kept
    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical( EXPORTING iv_lgnum    = warehouse
                                                           IMPORTING et_stock    = DATA(lt_stock)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_stock INTO DATA(ls_stock).
      DATA(ls_content) = content_of_quant( ls_stock ).
      IF line_exists( lt_bin_key[ table_line = ls_content-bin ] ).
        INSERT ls_content INTO TABLE contents.
      ENDIF.
    ENDLOOP.
    SORT contents BY bin handling_unit product batch.

  ENDMETHOD.

  METHOD tray_of_bin.

    IF row-aisle IS INITIAL OR row-stack IS INITIAL OR row-lvl_v IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( bin           = condense( row-lgpla )
                      storage_type  = condense( row-lgtyp )
                      aisle         = condense( row-aisle )
                      stack         = condense( row-stack )
                      level         = condense( row-lvl_v )
                      max_weight    = row-max_weight
                      weight        = row-weight
                      weight_unit   = condense( row-unit_w )
                      max_volume    = row-max_volume
                      volume        = row-volum
                      volume_unit   = condense( row-unit_v )
                      max_units     = row-maxle
                      units         = row-anzle
                      putaway_block = xsdbool( row-skzue IS NOT INITIAL )
                      removal_block = xsdbool( row-skzua IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD content_of_quant.

    result = VALUE #( bin           = condense( row-lgpla )
                      handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( row-huident )
                      product       = zabaputil_cl_util_util_context=>conv_alpha_out( row-matnr )
                      description   = condense( row-maktx )
                      batch         = condense( row-charg )
                      stock_type    = condense( row-cat )
                      quantity      = row-quan
                      unit          = condense( row-meins )
                      weight        = row-weight
                      weight_unit   = condense( row-unit_w )
                      volume        = row-volum
                      volume_unit   = condense( row-unit_v ) ).

  ENDMETHOD.

ENDCLASS.
