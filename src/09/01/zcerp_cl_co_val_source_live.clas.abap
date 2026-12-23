"! <p class="shorttext synchronized" lang="en">Goods issue valuation - the valuation of the system</p>
"!
"! Reads through business-api (zabaputil_if_bus_mm_mat):
"! <ul>
"! <li>the valuation of the material in the plant: read_valuation (MBEW of
"! the valuation area = the plant, without split valuation)</li>
"! <li>its text: read_description</li>
"! <li>the plant's own stock per storage location: read_stock_overview
"! (MARD, MCHB) without special stocks</li>
"! <li>the valuation of a sales order stock: read_so_valuation_list (EBEW,
"! special stock E)</li>
"! </ul>
"! Without a system (source=demo, and the unit tests) the same calls are
"! answered by the mock of business-api: the materials of plant 1000. Its
"! mock does not answer read_so_valuation_list yet - the sales order stock
"! is then a message.
CLASS zcerp_cl_co_val_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_co_val_source.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_co_val_source_live IMPLEMENTATION.

  METHOD zcerp_if_co_val_source~material_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: text, valuation, stock, messages.

    DATA(lv_matnr) = to_upper( condense( material ) ).
    DATA(lv_werks) = to_upper( condense( plant ) ).
    IF lv_matnr IS INITIAL OR lv_werks IS INITIAL.
      INSERT `Please enter a material and a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lt_matnr) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_matnr ) ).
    DATA(lo_mat) = zabaputil_cl_bus_factory=>mm_mat( ).

    lo_mat->read_description( EXPORTING iv_matnr    = lv_matnr
                              IMPORTING ev_maktx    = text
                                        ev_is_error = lv_error ).
    IF lv_error = abap_true.
      CLEAR text.
    ENDIF.

    lo_mat->read_valuation( EXPORTING it_matnr     = lt_matnr
                                      iv_bwkey     = lv_werks
                            IMPORTING et_valuation = DATA(lt_valuation)
                                      ev_is_error  = lv_error
                                      et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " no row: the plant does not valuate the material - that is no error
    READ TABLE lt_valuation INTO DATA(ls_valuation) INDEX 1.
    IF sy-subrc = 0.
      valuation = VALUE #( is_valuated    = abap_true
                           price_control  = condense( ls_valuation-vprsv )
                           standard_price = ls_valuation-stprs
                           moving_price   = ls_valuation-verpr
                           price_unit     = COND #( WHEN ls_valuation-peinh > 0 THEN ls_valuation-peinh ELSE 1 )
                           currency       = condense( ls_valuation-waers ) ).
    ENDIF.

    lo_mat->read_stock_overview( EXPORTING it_matnr    = lt_matnr
                                           it_werks    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                           ( sign = `I` option = `EQ` low = lv_werks ) )
                                           iv_special  = abap_false
                                 IMPORTING et_stock    = DATA(lt_stock)
                                           ev_is_error = lv_error
                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " the batches of a storage location added up
    LOOP AT lt_stock INTO DATA(ls_row).
      DATA(lv_location) = condense( ls_row-lgort ).
      READ TABLE stock ASSIGNING FIELD-SYMBOL(<ls_stock>) WITH KEY location = lv_location.
      IF sy-subrc <> 0.
        INSERT VALUE #( location = lv_location
                        unit     = condense( ls_row-meins ) ) INTO TABLE stock ASSIGNING <ls_stock>.
      ENDIF.
      <ls_stock>-unrestricted = <ls_stock>-unrestricted + ls_row-labst.
      <ls_stock>-quality      = <ls_stock>-quality + ls_row-insme.
      <ls_stock>-blocked      = <ls_stock>-blocked + ls_row-speme.
    ENDLOOP.
    SORT stock BY location.

  ENDMETHOD.

  METHOD zcerp_if_co_val_source~so_valuation_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: so_valuation, messages.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( condense( sales_order ) ).
    DATA(lv_posnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( item )
                                                                    iv_length = 6 ).
    zabaputil_cl_bus_factory=>mm_mat( )->read_so_valuation_list(
      EXPORTING it_matnr    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = to_upper( condense( material ) ) ) )
                it_bwkey    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = to_upper( condense( plant ) ) ) )
                it_sobkz    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = `E` ) )
                it_vbeln    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_vbeln ) )
                it_posnr    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_posnr ) )
      IMPORTING et_ebew     = DATA(lt_ebew)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    READ TABLE lt_ebew INTO DATA(ls_ebew) INDEX 1.
    IF sy-subrc = 0.
      so_valuation = VALUE #( is_valuated    = abap_true
                              price_control  = condense( ls_ebew-vprsv )
                              standard_price = ls_ebew-stprs
                              moving_price   = ls_ebew-verpr
                              price_unit     = COND #( WHEN ls_ebew-peinh > 0 THEN ls_ebew-peinh ELSE 1 )
                              stock          = ls_ebew-lbkum
                              stock_value    = ls_ebew-salk3 ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
