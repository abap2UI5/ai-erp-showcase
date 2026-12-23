"! <p class="shorttext synchronized" lang="en">Stock overview - the stock of the system</p>
"!
"! Reads the stock through business-api: storage location, batch and special
"! stock as one list (zabaputil_if_bus_mm_mat=>read_stock_overview) and
"! the short texts of the materials found (read_texts). A material or a
"! plant has to be given - without one the whole stock would be read.
"!
"! EWM: the warehouse of a storage location comes from the mapping of plant
"! and storage location (zabaputil_if_bus_ewm_cust=>read_storage_location_map),
"! the quants of a material from the physical stock of that warehouse
"! (zabaputil_if_bus_ewm_stock=>read_physical_by_product). business-api
"! reaches EWM dynamically: in a system without EWM no row names a warehouse.
CLASS zcerp_cl_im_stock_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_stock_source.

    "! The texts are read for that many materials at most
    CONSTANTS c_max_texts TYPE i VALUE 1000.

  PROTECTED SECTION.

    "! The EWM warehouse of every row whose plant and storage location are
    "! mapped to one - nothing where the system has no EWM
    METHODS warehouses_set
      CHANGING
        stock TYPE zcerp_if_im_stock_source=>ty_t_stock.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_stock_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_stock_source~stock_read.

    " the ranges of the filter go to business-api as they are - its range
    " parameters take any table of that shape
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_found   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_seen    TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: stock, messages.

    " a material number as typed and with leading zeros to 18 places, as
    " it is stored
    lt_matnr = filter-material.
    INSERT LINES OF zabaputil_cl_util_util_context=>range_alpha_in( val    = filter-material
                                                                    length = 18 ) INTO TABLE lt_matnr.
    SORT lt_matnr BY sign option low high.
    DELETE ADJACENT DUPLICATES FROM lt_matnr COMPARING sign option low high.

    IF lt_matnr IS INITIAL AND filter-plant IS INITIAL.
      INSERT `Enter a material or a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_stock_overview( EXPORTING it_matnr    = lt_matnr
                                                                        it_werks    = filter-plant
                                                                        it_lgort    = filter-location
                                                                        it_charg    = filter-batch
                                                                        iv_special  = filter-special
                                                                        iv_zero     = filter-zero
                                                              IMPORTING et_stock    = DATA(lt_stock)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_stock INTO DATA(ls_stock).
      INSERT VALUE #( material     = ls_stock-matnr
                      plant        = ls_stock-werks
                      location     = ls_stock-lgort
                      batch        = ls_stock-charg
                      special      = ls_stock-sobkz
                      sales_order  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-vbeln )
                      sales_item   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-posnr )
                      wbs_element  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-pspnr )
                      vendor       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-lifnr )
                      customer     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-kunnr )
                      unrestricted = ls_stock-labst
                      inspection   = ls_stock-insme
                      blocked      = ls_stock-speme
                      unit         = ls_stock-meins ) INTO TABLE stock.

      DATA(lv_matnr) = CONV string( ls_stock-matnr ).
      INSERT lv_matnr INTO TABLE lt_seen.
      IF sy-subrc = 0.
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_stock-matnr ) INTO TABLE lt_found.
      ENDIF.
    ENDLOOP.

    " the short texts of the materials found - left out for a list too long
    " to name every material in one statement
    IF lt_found IS NOT INITIAL AND lines( lt_found ) <= c_max_texts.
      zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_found
                                                       IMPORTING et_makt  = DATA(lt_makt) ).
      LOOP AT stock ASSIGNING FIELD-SYMBOL(<ls_row>).
        LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = <ls_row>-material.
          <ls_row>-description = ls_makt-maktx.
          EXIT.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    warehouses_set( CHANGING stock = stock ).

    LOOP AT stock ASSIGNING <ls_row>.
      <ls_row>-material = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_row>-material ).
    ENDLOOP.

  ENDMETHOD.

  METHOD warehouses_set.

    TYPES:
      BEGIN OF ty_s_map,
        plant     TYPE string,
        location  TYPE string,
        warehouse TYPE string,
      END OF ty_s_map.
    DATA lt_map   TYPE HASHED TABLE OF ty_s_map WITH UNIQUE KEY plant location.
    DATA lv_error TYPE abap_bool.

    IF stock IS INITIAL.
      RETURN.
    ENDIF.

    " the whole mapping: a handful of rows, and none without EWM
    zabaputil_cl_bus_factory=>ewm_cust( )->read_storage_location_map( IMPORTING et_mapping  = DATA(lt_mapping)
                                                                                ev_is_error = lv_error ).
    IF lv_error = abap_true.
      RETURN.
    ENDIF.

    LOOP AT lt_mapping INTO DATA(ls_mapping).
      INSERT VALUE #( plant     = condense( ls_mapping-plant )
                      location  = condense( ls_mapping-stge_loc )
                      warehouse = condense( ls_mapping-lgnum ) ) INTO TABLE lt_map.
    ENDLOOP.

    LOOP AT stock ASSIGNING FIELD-SYMBOL(<ls_row>) WHERE location IS NOT INITIAL.
      ASSIGN lt_map[ plant    = <ls_row>-plant
                     location = <ls_row>-location ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0.
        <ls_row>-warehouse = <ls_map>-warehouse.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_stock_source~ewm_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: quants, messages.

    IF warehouse IS INITIAL OR material IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_by_product( EXPORTING iv_lgnum    = warehouse
                                                                                iv_matnr    = material
                                                                                iv_charg    = batch
                                                                      IMPORTING et_stock    = DATA(lt_stock)
                                                                                ev_is_error = lv_error
                                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the rows of the stock monitor (zabaputil_if_bus_ewm_stock=>ty_t_stock_mon)
    LOOP AT lt_stock INTO DATA(ls_stock).
      DATA(ls_quant) = VALUE zcerp_if_im_stock_source=>ty_s_ewm(
          warehouse     = warehouse
          storage_type  = condense( ls_stock-lgtyp )
          bin           = condense( ls_stock-lgpla )
          handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-huident )
          batch         = condense( ls_stock-charg )
          stock_type    = condense( ls_stock-cat )
          quantity      = ls_stock-quan
          unit          = condense( ls_stock-meins ) ).
      INSERT ls_quant INTO TABLE quants.
    ENDLOOP.

    SORT quants BY storage_type bin handling_unit batch.

  ENDMETHOD.

ENDCLASS.
