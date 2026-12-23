" The setup app under ABAP Unit: the tables it leads to and what the test
" field shows of a scan, with the settings the mock of the setup tables
" starts with for the sample warehouse.

CLASS ltcl_cfg DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.
    METHODS every_settings_table FOR TESTING.
    METHODS label_rule_of_the_sample FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS gs1_label FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS plain_value FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS access_rows FOR TESTING.

ENDCLASS.


CLASS ltcl_cfg IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD every_settings_table.

    DATA(lt_table) = zcerp_cl_ewm_cfg_app=>tables( ).

    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_table ) ).
    LOOP AT VALUE string_table( ( `ZCERP_EWM_MOB_PRF` ) ( `ZCERP_EWM_MOB_PPT` ) ( `ZCERP_EWM_MOB_PAR` )
                                ( `ZCERP_EWM_MOB_SCN` ) ( `ZCERP_EWM_MOB_RUL` ) ( `ZCERP_EWM_MOB_RFL` )
                                ( `ZCERP_EWM_MOB_ATH` ) ( `ZCERP_EWM_MOB_ACC` ) ( `ZCERP_EWM_EXT` ) ( `ZCERP_EWM_CHK_Q` )
                                ( `ZCERP_EWM_MOB_DEV` ) )
         INTO DATA(lv_tabname).
      cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_table[ tabname = lv_tabname ] ) ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD label_rule_of_the_sample.

    DATA lv_format TYPE string.
    DATA lt_row    TYPE zcerp_cl_ewm_cfg_app=>ty_t_token_row.

    DATA(li_settings) = CAST z2ui5_if_mob_settings( NEW zcerp_cl_ewm_mob_settings( ) ).
    DATA(ls_scan) = NEW z2ui5_cl_mob_scan( li_settings->get_scan_config( `W100` ) )->parse( `01-01-01|P-100` ).

    zcerp_cl_ewm_cfg_app=>scan_rows( EXPORTING is_scan   = ls_scan
                                     IMPORTING ev_format = lv_format
                                               et_row    = lt_row ).

    cl_abap_unit_assert=>assert_char_cp( act = lv_format
                                         exp = `*BIN_PRODUCT*` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = lt_row[ 1 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-product
                                        act = lt_row[ 2 ]-kind ).

  ENDMETHOD.

  METHOD gs1_label.

    DATA lv_format TYPE string.
    DATA lt_row    TYPE zcerp_cl_ewm_cfg_app=>ty_t_token_row.

    DATA(ls_scan) = NEW z2ui5_cl_mob_scan( )->parse( `]C10104006381333931` ).

    zcerp_cl_ewm_cfg_app=>scan_rows( EXPORTING is_scan   = ls_scan
                                     IMPORTING ev_format = lv_format
                                               et_row    = lt_row ).

    cl_abap_unit_assert=>assert_equals( exp = `GS1`
                                        act = lv_format ).
    cl_abap_unit_assert=>assert_equals( exp = `01`
                                        act = lt_row[ 1 ]-ai ).

  ENDMETHOD.

  METHOD plain_value.

    DATA lv_format TYPE string.
    DATA lt_row    TYPE zcerp_cl_ewm_cfg_app=>ty_t_token_row.

    " the bin label rule does not fit a value without its separator
    DATA(li_settings) = CAST z2ui5_if_mob_settings( NEW zcerp_cl_ewm_mob_settings( ) ).
    DATA(ls_scan) = NEW z2ui5_cl_mob_scan( li_settings->get_scan_config( `W100` ) )->parse( `800001` ).

    zcerp_cl_ewm_cfg_app=>scan_rows( EXPORTING is_scan   = ls_scan
                                     IMPORTING ev_format = lv_format
                                               et_row    = lt_row ).

    cl_abap_unit_assert=>assert_char_cp( act = lv_format
                                         exp = `Simple value*` ).
    cl_abap_unit_assert=>assert_equals( exp = `800001`
                                        act = lt_row[ 1 ]-value ).

  ENDMETHOD.

  METHOD access_rows.

    DATA(lt_row) = zcerp_cl_ewm_cfg_app=>access_rows( zcerp_cl_ewm_cfg_source_live=>sample_paths( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `RFC (decentralized EWM)`
                                        act = lt_row[ warehouse = `W200` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-state ).

  ENDMETHOD.

ENDCLASS.
