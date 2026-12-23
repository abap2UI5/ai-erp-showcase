"! <p class="shorttext synchronized" lang="en">Inspection lots - the lots of the system</p>
"!
"! Reads and posts inspection lots through business-api
"! (zabaputil_if_bus_qm_lot):
"! <ul>
"! <li>the list: read_list (QALS) by plant, material, batch and lot, the
"! open ones by the status of the usage decision (STAT35)</li>
"! <li>one lot: read, with its usage decision (read_usage_decision) and the
"! text of its code (zabaputil_if_bus_qm_notif=>read_catalog_codes, catalog
"! 3)</li>
"! <li>the characteristics and single results of many lots in one call
"! (read_results, QAMV and QASE) - what the result entry and the control
"! chart show; a coded characteristic (QAMV-KATAB1) with its selected set,
"! whose codes read_selected_set (QPAC) reads</li>
"! <li>posting: record_results (BAPI_INSPOPER_RECORDRESULTS, a coded
"! characteristic with CODE_GRP1 and CODE1) and
"! set_usage_decision with the quantities - each one call with commit</li>
"! </ul>
"! The frozen control limits of the control chart are kept in the own
"! table zcerp_qm_spc_lim, one row per plant, material and master
"! characteristic.
"!
"! Without a system (source=demo, and the unit tests) the same calls are
"! answered by the mock of business-api: twelve lots of a shaft and two goods
"! receipt lots of plant 1000. The table is read and written through
"! business-api (zabaputil_if_bus_ca_table); its mock starts without frozen
"! limits.
CLASS zcerp_cl_qm_lot_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_qm_lot_source.

    "! The table of the frozen control limits
    CONSTANTS c_table_limits TYPE string VALUE `ZCERP_QM_SPC_LIM`.
    "! The list reads at most that many lots - more: narrow the filter
    CONSTANTS c_max_lots TYPE i VALUE 500.
    "! The catalog type of the usage decision codes
    CONSTANTS c_catalog_ud TYPE string VALUE `3`.

  PROTECTED SECTION.

    "! A lot of the system as the app sees it
    CLASS-METHODS lot_map
      IMPORTING
        qals          TYPE zabaputil_if_bus_qm_lot=>ty_s_qals
      RETURNING
        VALUE(result) TYPE zcerp_if_qm_lot_source=>ty_s_lot.

  PRIVATE SECTION.

    TYPES:
      " a single result as BAPI_INSPOPER_RECORDRESULTS takes it (BAPI2045D4)
      BEGIN OF ty_s_single,
        inspchar  TYPE string,
        res_no    TYPE string,
        res_value TYPE string,
        code_grp1 TYPE string,
        code1     TYPE string,
      END OF ty_s_single,
      " the usage decision as BAPI_INSPLOT_SETUSAGEDECISION takes it (BAPI2045UD)
      BEGIN OF ty_s_ud,
        ud_selected_set TYPE string,
        ud_plant        TYPE string,
        ud_code_group   TYPE string,
        ud_code         TYPE string,
      END OF ty_s_ud,
      " the quantities to post (BAPI2045D_IL2)
      BEGIN OF ty_s_stock,
        unrestricted_use TYPE zcerp_if_qm_lot_source=>ty_quantity,
        scrap            TYPE zcerp_if_qm_lot_source=>ty_quantity,
        blocked          TYPE zcerp_if_qm_lot_source=>ty_quantity,
      END OF ty_s_stock.
    TYPES ty_t_single TYPE STANDARD TABLE OF ty_s_single WITH EMPTY KEY.

    TYPES ty_t_limit_row TYPE STANDARD TABLE OF zcerp_qm_spc_lim WITH EMPTY KEY.

    "! The mock of the table starts without frozen limits
    CLASS-METHODS sample_register.

    "! The ranges of the key of the table
    CLASS-METHODS limits_selopt
      IMPORTING
        plant         TYPE string
        material      TYPE string
        master        TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.

ENDCLASS.


CLASS zcerp_cl_qm_lot_source_live IMPLEMENTATION.

  METHOD zcerp_if_qm_lot_source~lots_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lv_error   TYPE abap_bool.

    CLEAR: lots, messages.

    IF filter-plant IS INITIAL AND filter-material IS INITIAL AND filter-lot IS INITIAL AND filter-batch IS INITIAL.
      INSERT `Please enter a plant, a material, a batch or an inspection lot.` INTO TABLE messages.
      RETURN.
    ENDIF.

    IF filter-open_only = abap_true.
      INSERT VALUE #( name    = `STAT35`
                      t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
    ENDIF.

    zabaputil_cl_bus_factory=>qm_lot( )->read_list( EXPORTING it_prueflos = zabaputil_cl_util_util_context=>range_alpha_in( val    = filter-lot
                                                                                                                             length = 12 )
                                                              it_werk     = filter-plant
                                                              it_matnr    = filter-material
                                                              it_charg    = filter-batch
                                                              it_selopt   = lt_selopt
                                                              iv_max_rows = c_max_lots
                                                    IMPORTING et_qals     = DATA(lt_qals)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_qals INTO DATA(ls_qals).
      INSERT lot_map( ls_qals ) INTO TABLE lots.
    ENDLOOP.
    SORT lots BY created_on DESCENDING lot DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~lot_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, messages.

    DATA(lv_lot) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lot
                                                                 iv_length = 12 ).
    DATA(lo_lot) = zabaputil_cl_bus_factory=>qm_lot( ).
    lo_lot->read( EXPORTING iv_prueflos = lv_lot
                  IMPORTING es_qals     = DATA(ls_qals)
                            ev_is_error = lv_error
                            et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    header = lot_map( ls_qals ).

    IF header-decided = abap_true.
      lo_lot->read_usage_decision( EXPORTING iv_prueflos = lv_lot
                                   IMPORTING es_qave     = DATA(ls_qave)
                                             ev_is_error = lv_error
                                             et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      header-ud_code      = condense( ls_qave-vcode ).
      header-ud_valuation = condense( ls_qave-vbewertung ).
      header-ud_by        = condense( ls_qave-vname ).
      header-ud_on        = ls_qave-vdatum.
      zcerp_if_qm_lot_source~codes_read( IMPORTING codes = DATA(lt_code) ).
      header-ud_text = VALUE #( lt_code[ group = condense( ls_qave-vcodegrp ) code = header-ud_code ]-text OPTIONAL ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~results_read.

    DATA lt_lot     TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: chars, results, messages.

    LOOP AT lots INTO DATA(lv_lot).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_lot
                                                                              iv_length = 12 ) ) INTO TABLE lt_lot.
    ENDLOOP.
    IF lt_lot IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>qm_lot( )->read_results( EXPORTING it_prueflos = lt_lot
                                                       IMPORTING et_qamv     = DATA(lt_qamv)
                                                                 et_qase     = DATA(lt_qase)
                                                                 ev_is_error = lv_error
                                                                 et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_qamv INTO DATA(ls_qamv).
      INSERT VALUE #( lot         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_qamv-prueflos )
                      operation   = |{ ls_qamv-vorglfnr }|
                      char        = |{ ls_qamv-merknr }|
                      master      = condense( ls_qamv-verwmerkm )
                      text        = condense( ls_qamv-kurztext )
                      unit        = condense( ls_qamv-masseinhsw )
                      decimals    = ls_qamv-stellen
                      target      = ls_qamv-sollwert
                      upper       = ls_qamv-toleranzob
                      lower       = ls_qamv-toleranzun
                      sample_size = ls_qamv-sollstpumf
                      coded        = xsdbool( ls_qamv-katab1 IS NOT INITIAL )
                      selected_set = condense( ls_qamv-auswmenge1 )
                      set_plant    = condense( ls_qamv-auswmgwrk1 )
                      catalog_type = condense( ls_qamv-katalgart1 ) ) INTO TABLE chars.
    ENDLOOP.
    LOOP AT lt_qase INTO DATA(ls_qase).
      INSERT VALUE #( lot       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_qase-prueflos )
                      operation = |{ ls_qase-vorglfnr }|
                      char      = |{ ls_qase-merknr }|
                      sample    = ls_qase-detailerg
                      value     = ls_qase-messwert
                      valuation = condense( ls_qase-mbewertg )
                      inspector = condense( ls_qase-pruefer )
                      date      = ls_qase-pruefdatuv
                      code_group = condense( ls_qase-gruppe1 )
                      code       = condense( ls_qase-code1 ) ) INTO TABLE results.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~results_record.

    DATA lt_single  TYPE ty_t_single.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    LOOP AT results INTO DATA(ls_result).
      IF ls_result-code IS NOT INITIAL.
        " a coded characteristic: the code of its selected set
        INSERT VALUE #( inspchar  = ls_result-char
                        res_no    = |{ ls_result-sample }|
                        code_grp1 = ls_result-code_group
                        code1     = ls_result-code ) INTO TABLE lt_single.
      ELSE.
        INSERT VALUE #( inspchar  = ls_result-char
                        res_no    = |{ ls_result-sample }|
                        res_value = zabaputil_cl_util_util_context=>conv_number_to_string( ls_result-value ) ) INTO TABLE lt_single.
      ENDIF.
    ENDLOOP.
    IF lt_single IS INITIAL.
      INSERT `No measurements recorded.` INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>qm_lot( )->record_results( EXPORTING iv_prueflos = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lot
                                                                                                                                 iv_length = 12 )
                                                                   iv_vorglfnr = operation
                                                                   it_single   = lt_single
                                                                   iv_commit   = abap_true
                                                         IMPORTING ev_is_error = is_error
                                                                   et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT |{ lines( lt_single ) } measurements recorded for inspection lot { lot }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~set_codes_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_done    TYPE string_table.

    CLEAR: codes, messages.

    LOOP AT chars INTO DATA(ls_char) WHERE coded = abap_true.
      DATA(lv_key) = |{ ls_char-set_plant }/{ ls_char-selected_set }/{ ls_char-catalog_type }|.
      IF line_exists( lt_done[ table_line = lv_key ] ).
        CONTINUE.
      ENDIF.
      INSERT lv_key INTO TABLE lt_done.
      zabaputil_cl_bus_factory=>qm_lot( )->read_selected_set( EXPORTING iv_werks      = ls_char-set_plant
                                                                        iv_auswahlmge = ls_char-selected_set
                                                                        iv_katalogart = COND string( WHEN ls_char-catalog_type IS INITIAL
                                                                                                     THEN `1` ELSE ls_char-catalog_type )
                                                              IMPORTING et_qpac       = DATA(lt_qpac)
                                                                        ev_is_error   = lv_error
                                                                        et_bapiret    = lt_bapiret ).
      IF lv_error = abap_true.
        INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
        CONTINUE.
      ENDIF.
      LOOP AT lt_qpac INTO DATA(ls_qpac).
        INSERT VALUE #( selected_set = ls_char-selected_set
                        set_plant    = ls_char-set_plant
                        group        = condense( ls_qpac-codegruppe )
                        code         = condense( ls_qpac-code )
                        text         = condense( ls_qpac-kurztext )
                        valuation    = condense( ls_qpac-bewertung ) ) INTO TABLE codes.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~codes_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: codes, messages.

    zabaputil_cl_bus_factory=>qm_notif( )->read_catalog_codes( EXPORTING iv_catalog_type = c_catalog_ud
                                                                         iv_catalog      = `*`
                                                               IMPORTING et_qaica        = DATA(lt_qaica)
                                                                         ev_is_error     = lv_error
                                                                         et_bapiret      = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_qaica INTO DATA(ls_qaica).
      INSERT VALUE #( group     = condense( ls_qaica-codegruppe )
                      code      = condense( ls_qaica-code )
                      text      = condense( ls_qaica-kurztextcd )
                      valuation = condense( ls_qaica-bewertung ) ) INTO TABLE codes.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~decide.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    IF decision-code IS INITIAL.
      INSERT `Please select a code for the usage decision.` INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>qm_lot( )->set_usage_decision(
      EXPORTING iv_prueflos = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lot
                                                                           iv_length = 12 )
                is_ud       = VALUE ty_s_ud( ud_selected_set = decision-group
                                             ud_code_group   = decision-group
                                             ud_code         = decision-code )
                is_stock    = VALUE ty_s_stock( unrestricted_use = decision-free
                                                scrap            = decision-scrap
                                                blocked          = decision-blocked )
                iv_commit   = abap_true
      IMPORTING ev_is_error = is_error
                et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT |Usage decision { decision-code } posted for inspection lot { lot }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD lot_map.

    result = VALUE #( lot         = zabaputil_cl_util_util_context=>conv_alpha_out( qals-prueflos )
                      plant       = condense( qals-werk )
                      origin      = condense( qals-herkunft )
                      material    = condense( qals-matnr )
                      description = condense( qals-ktextmat )
                      batch       = condense( qals-charg )
                      reference   = COND #( WHEN qals-aufnr IS NOT INITIAL
                                            THEN zabaputil_cl_util_util_context=>conv_alpha_out( qals-aufnr )
                                            WHEN qals-ebeln IS NOT INITIAL
                                            THEN |{ zabaputil_cl_util_util_context=>conv_alpha_out( qals-ebeln ) }/{ zabaputil_cl_util_util_context=>conv_alpha_out( qals-ebelp ) }| )
                      vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( qals-lifnr )
                      quantity    = qals-losmenge
                      unit        = condense( qals-mengeneinh )
                      sample_size = qals-gesstichpr
                      created_on  = qals-enstehdat
                      end_date    = qals-paendterm
                      decided     = xsdbool( qals-stat35 IS NOT INITIAL )
                      free        = qals-lmenge01
                      scrap       = qals-lmenge02
                      blocked     = qals-lmenge04 ).

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~limits_read.

    CLEAR: limits, messages.

    DATA(lv_werks)  = to_upper( condense( plant ) ).
    DATA(lv_matnr)  = to_upper( condense( material ) ).
    DATA(lv_master) = to_upper( condense( master ) ).

    DATA lt_row TYPE ty_t_limit_row.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table_limits
                                                           it_selopt   = limits_selopt( plant    = lv_werks
                                                                                        material = lv_matnr
                                                                                        master   = lv_master )
                                                           iv_max_rows = 1
                                                 IMPORTING et_data     = lt_row ).
    IF lt_row IS NOT INITIAL.
      DATA(ls_row) = lt_row[ 1 ].
      limits = VALUE #( plant     = lv_werks
                        material  = lv_matnr
                        master    = lv_master
                        center    = ls_row-x_center
                        ucl       = ls_row-x_ucl
                        lcl       = ls_row-x_lcl
                        s_center  = ls_row-s_center
                        s_ucl     = ls_row-s_ucl
                        s_lcl     = ls_row-s_lcl
                        frozen_on = ls_row-frozen_on
                        frozen_by = condense( ls_row-frozen_by ) ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~limits_save.

    DATA ls_row TYPE zcerp_qm_spc_lim.

    CLEAR: messages, is_error.

    DATA(ls_limits) = limits.
    ls_limits-plant     = to_upper( condense( ls_limits-plant ) ).
    ls_limits-material  = to_upper( condense( ls_limits-material ) ).
    ls_limits-master    = to_upper( condense( ls_limits-master ) ).
    ls_limits-frozen_on = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    ls_limits-frozen_by = zabaputil_cl_util_util_context=>context_get_user_tech( ).
    IF ls_limits-material IS INITIAL OR ls_limits-master IS INITIAL OR ls_limits-ucl <= ls_limits-lcl.
      is_error = abap_true.
      INSERT `Without material, characteristic and control limits there is nothing to freeze.` INTO TABLE messages.
      RETURN.
    ENDIF.

    ls_row = VALUE #( werks     = ls_limits-plant
                      matnr     = ls_limits-material
                      mstr_char = ls_limits-master
                      x_center  = ls_limits-center
                      x_ucl     = ls_limits-ucl
                      x_lcl     = ls_limits-lcl
                      s_center  = ls_limits-s_center
                      s_ucl     = ls_limits-s_ucl
                      s_lcl     = ls_limits-s_lcl
                      frozen_on = ls_limits-frozen_on
                      frozen_by = ls_limits-frozen_by ).
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = c_table_limits
                                                             it_data     = VALUE ty_t_limit_row( ( ls_row ) )
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = is_error ).
    IF is_error = abap_true.
      INSERT `The control limits could not be saved.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT |Control limits for { ls_limits-material } frozen.| INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_qm_lot_source~limits_delete.

    CLEAR: messages, is_error.

    DATA(lv_werks)  = to_upper( condense( plant ) ).
    DATA(lv_matnr)  = to_upper( condense( material ) ).
    DATA(lv_master) = to_upper( condense( master ) ).

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->delete(
      EXPORTING iv_table  = c_table_limits
                it_data   = VALUE ty_t_limit_row( ( werks = lv_werks matnr = lv_matnr mstr_char = lv_master ) )
                iv_commit = abap_true ).
    INSERT |Control limits for { lv_matnr } released - they are calculated from the lots again.| INTO TABLE messages.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table_limits
                                             it_key   = VALUE #( ( `WERKS` ) ( `MATNR` ) ( `MSTR_CHAR` ) )
                                             it_data  = VALUE ty_t_limit_row( ) ).

  ENDMETHOD.

  METHOD limits_selopt.

    result = VALUE #( ( name    = `WERKS`
                        t_range = VALUE #( ( sign = 'I' option = 'EQ' low = plant ) ) )
                      ( name    = `MATNR`
                        t_range = VALUE #( ( sign = 'I' option = 'EQ' low = material ) ) )
                      ( name    = `MSTR_CHAR`
                        t_range = VALUE #( ( sign = 'I' option = 'EQ' low = master ) ) ) ).

  ENDMETHOD.

ENDCLASS.
