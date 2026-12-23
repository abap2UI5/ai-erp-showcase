"! <p class="shorttext synchronized" lang="en">Stock monitor - the system</p>
"!
"! Reads through business-api: the stock of the storage location as the
"! stock overview reads it (zcerp_cl_im_stock_source_live - the plant's own
"! stock per batch, without special stock), the valuation of its materials
"! in the plant (zabaputil_if_bus_mm_mat=>read_valuation - VERPR for price
"! control V, STPRS otherwise, per PEINH units), the storage locations of
"! the plant (zabaputil_if_bus_ca_org=>read_storage_locs_list) and the
"! items of the material documents posted from a day on
"! (zabaputil_if_bus_mm_gmvt=>read_items_list by MSEG-BUDAT_MKPF): those of
"! the storage location, and those of a transfer that names it as the
"! receiving one (UMWRK, UMLGO) without an item of its own there.
"!
"! Which movement types change only the stock type (321, 322, 343, 344,
"! 349, 350) is a fixed list here - nothing reads it.
CLASS zcerp_cl_im_mon_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_mon_source.

    "! At most that many items are read per call
    CONSTANTS c_max_items TYPE i VALUE 5000.
    "! The movement types that change only the stock type, comma separated
    CONSTANTS c_stock_type_moves TYPE string VALUE `321,322,343,344,349,350`.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_mon_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_mon_source~locations_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: locations, messages.

    IF condense( plant ) = ``.
      RETURN.
    ENDIF.
    lt_werks = VALUE #( ( sign = `I` option = `EQ` low = to_upper( condense( plant ) ) ) ).
    zabaputil_cl_bus_factory=>ca_org( )->read_storage_locs_list( EXPORTING it_werks    = lt_werks
                                                                 IMPORTING et_t001l    = DATA(lt_t001l)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_t001l INTO DATA(ls_t001l).
      INSERT VALUE #( location = ls_t001l-lgort
                      name     = ls_t001l-lgobe ) INTO TABLE locations.
    ENDLOOP.
    SORT locations BY location.

  ENDMETHOD.

  METHOD zcerp_if_im_mon_source~stock_read.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_matnr   TYPE string.

    CLEAR: stock, messages.

    DATA(lv_plant)    = to_upper( condense( plant ) ).
    DATA(lv_location) = to_upper( condense( location ) ).
    IF lv_plant IS INITIAL OR lv_location IS INITIAL.
      INSERT `Enter a plant and a storage location.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lo_stock) = NEW zcerp_cl_im_stock_source_live( ).
    lo_stock->zcerp_if_im_stock_source~stock_read(
      EXPORTING filter   = VALUE #( plant    = VALUE #( ( sign = `I` option = `EQ` low = lv_plant ) )
                                    location = VALUE #( ( sign = `I` option = `EQ` low = lv_location ) ) )
      IMPORTING stock    = DATA(lt_stock)
                messages = messages ).
    IF messages IS NOT INITIAL OR lt_stock IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_stock INTO DATA(ls_stock) WHERE special IS INITIAL.
      lv_matnr = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_stock-material
                                                                iv_length = 18 ).
      IF NOT line_exists( lt_matnr[ low = lv_matnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_matnr ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>mm_mat( )->read_valuation( EXPORTING it_matnr     = lt_matnr
                                                                   iv_bwkey     = lv_plant
                                                         IMPORTING et_valuation = DATA(lt_valuation)
                                                                   ev_is_error  = lv_error
                                                                   et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      " the stock without its value is still worth showing
      CLEAR lt_valuation.
    ENDIF.

    LOOP AT lt_stock INTO ls_stock WHERE special IS INITIAL.
      lv_matnr = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_stock-material
                                                                iv_length = 18 ).
      DATA(ls_value) = VALUE #( lt_valuation[ matnr = lv_matnr ] OPTIONAL ).
      DATA(lv_price) = CONV zcerp_if_im_mon_source=>ty_amount( COND #( WHEN ls_value-vprsv = `V` THEN ls_value-verpr
                                                                         ELSE ls_value-stprs ) ).
      IF ls_value-peinh > 1.
        lv_price = lv_price / ls_value-peinh.
      ENDIF.
      INSERT VALUE #( material     = ls_stock-material
                      description  = ls_stock-description
                      batch        = ls_stock-batch
                      unrestricted = ls_stock-unrestricted
                      inspection   = ls_stock-inspection
                      blocked      = ls_stock-blocked
                      unit         = ls_stock-unit
                      price        = lv_price
                      currency     = ls_value-waers ) INTO TABLE stock.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_mon_source~movements_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bwart   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_spras   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_item    TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg.
    DATA lv_error   TYPE abap_bool.
    DATA lv_dir     TYPE string.

    CLEAR: movements, messages.

    DATA(lv_plant)    = to_upper( condense( plant ) ).
    DATA(lv_location) = to_upper( condense( location ) ).
    IF lv_plant IS INITIAL OR lv_location IS INITIAL.
      INSERT `Enter a plant and a storage location.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lo_gmvt) = zabaputil_cl_bus_factory=>mm_gmvt( ).
    lt_werks  = VALUE #( ( sign = `I` option = `EQ` low = lv_plant ) ).
    lt_selopt = VALUE #( ( name = `BUDAT_MKPF` t_range = VALUE #( ( sign = `I` option = `GE` low = date_from ) ) ) ).

    " the items of the plant, and those of other plants that send to it
    lo_gmvt->read_items_list( EXPORTING it_werks    = lt_werks
                                        it_selopt   = lt_selopt
                                        iv_max_rows = c_max_items
                              IMPORTING et_mseg     = DATA(lt_mseg)
                                        ev_is_error = lv_error
                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    INSERT VALUE #( name = `UMWRK` t_range = lt_werks ) INTO TABLE lt_selopt.
    lo_gmvt->read_items_list( EXPORTING it_selopt   = lt_selopt
                                        iv_max_rows = c_max_items
                              IMPORTING et_mseg     = DATA(lt_incoming) ).
    LOOP AT lt_incoming INTO DATA(ls_incoming) WHERE werks <> lv_plant.
      INSERT ls_incoming INTO TABLE lt_mseg.
    ENDLOOP.

    LOOP AT lt_mseg INTO DATA(ls_mseg).
      CLEAR lv_dir.
      IF ls_mseg-werks = lv_plant AND ls_mseg-lgort = lv_location.
        IF ls_mseg-umlgo IS INITIAL AND ls_mseg-umwrk IS INITIAL
           AND contains( val = |,{ c_stock_type_moves },|
                         sub = |,{ ls_mseg-bwart },| ).
          lv_dir = zcerp_if_im_mon_source=>cs_direction-stock_type.
        ELSE.
          lv_dir = COND #( WHEN ls_mseg-shkzg = `S` THEN zcerp_if_im_mon_source=>cs_direction-in
                           ELSE zcerp_if_im_mon_source=>cs_direction-out ).
        ENDIF.
      ELSEIF ls_mseg-umlgo = lv_location AND ls_mseg-shkzg = `H`
         AND ( ls_mseg-umwrk = lv_plant OR ( ls_mseg-umwrk IS INITIAL AND ls_mseg-werks = lv_plant ) ).
        " the giving item of a transfer to here - unless the document has an
        " item of its own here, as a system writes it
        IF NOT line_exists( lt_mseg[ mblnr = ls_mseg-mblnr mjahr = ls_mseg-mjahr werks = lv_plant lgort = lv_location shkzg = `S` ] ).
          lv_dir = zcerp_if_im_mon_source=>cs_direction-in.
        ENDIF.
      ENDIF.
      IF lv_dir IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT ls_mseg INTO TABLE lt_item.
      INSERT VALUE #( document      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mseg-mblnr )
                      year          = ls_mseg-mjahr
                      item          = |{ ls_mseg-zeile ALPHA = OUT }|
                      posting_date  = ls_mseg-budat_mkpf
                      entry_date    = ls_mseg-cpudt_mkpf
                      entry_time    = ls_mseg-cputm_mkpf
                      user          = ls_mseg-usnam_mkpf
                      movement_type = ls_mseg-bwart
                      material      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mseg-matnr )
                      batch         = COND #( WHEN ls_mseg-werks = lv_plant AND ls_mseg-lgort = lv_location
                                              THEN ls_mseg-charg
                                              WHEN ls_mseg-umcha IS NOT INITIAL THEN ls_mseg-umcha
                                              ELSE ls_mseg-charg )
                      quantity      = ls_mseg-menge
                      unit          = ls_mseg-meins
                      direction     = lv_dir ) INTO TABLE movements.
      IF NOT line_exists( lt_matnr[ low = ls_mseg-matnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_mseg-matnr ) INTO TABLE lt_matnr.
      ENDIF.
      IF NOT line_exists( lt_bwart[ low = ls_mseg-bwart ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_mseg-bwart ) INTO TABLE lt_bwart.
      ENDIF.
    ENDLOOP.
    IF movements IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).
    lt_spras = VALUE #( ( sign = `I` option = `EQ` low = sy-langu ) ).
    zabaputil_cl_bus_factory=>ca_org( )->read_movement_texts_list( EXPORTING it_spras = lt_spras
                                                                             it_bwart = lt_bwart
                                                                   IMPORTING et_t156t = DATA(lt_t156t) ).
    " the text without special stock and movement indicator names a movement type
    SORT lt_t156t BY bwart sobkz kzbew kzzug kzvbr.

    LOOP AT movements ASSIGNING FIELD-SYMBOL(<ls_movement>).
      DATA(lv_matnr) = VALUE #( lt_item[ sy-tabix ]-matnr OPTIONAL ).
      <ls_movement>-description   = VALUE #( lt_makt[ matnr = lv_matnr ]-maktx OPTIONAL ).
      <ls_movement>-movement_text = VALUE #( lt_t156t[ bwart = <ls_movement>-movement_type ]-btext OPTIONAL ).
    ENDLOOP.

    SORT movements BY posting_date DESCENDING entry_date DESCENDING entry_time DESCENDING document DESCENDING item.

  ENDMETHOD.

ENDCLASS.
