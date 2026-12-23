" The settings under ABAP Unit: what the rows of the tables become. The
" tables themselves are read on a system only.

CLASS ltcl_settings DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS profile_rows_by_kind FOR TESTING.
    METHODS profile_rows_unusable_left_out FOR TESTING.
    METHODS scan_flags_and_separator FOR TESTING.
    METHODS rules_sorted_with_fields FOR TESTING.
    METHODS rule_without_field_left_out FOR TESTING.
    METHODS auth_row_of_the_process_wins FOR TESTING.
    METHODS auth_row_for_every_process FOR TESTING.
    METHODS auth_nothing_set_up FOR TESTING.
    METHODS device_row_wins FOR TESTING.
    METHODS device_row_for_every_device FOR TESTING.
    METHODS device_nothing_set_up FOR TESTING.
    METHODS sample_devices FOR TESTING.

ENDCLASS.


CLASS ltcl_settings IMPLEMENTATION.

  METHOD profile_rows_by_kind.

    DATA(ls_profile) = zcerp_cl_ewm_mob_settings=>profile_of( VALUE #(
        ( entry_kind = `object` entry_name = ` source_bin` verify = abap_false changeable = abap_true )
        ( entry_kind = `STEP`   entry_name = `PRODUCT`     ahead = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( act = ls_profile-t_object
                                        exp = VALUE z2ui5_if_mob_types=>ty_t_profile_object(
                                                  ( object = `SOURCE_BIN` verify = abap_false changeable = abap_true ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_profile-t_step
                                        exp = VALUE z2ui5_if_mob_types=>ty_t_profile_step(
                                                  ( step = `PRODUCT` ahead = abap_true ) ) ).

  ENDMETHOD.

  METHOD profile_rows_unusable_left_out.

    DATA(ls_profile) = zcerp_cl_ewm_mob_settings=>profile_of( VALUE #(
        ( entry_kind = `FIELD`  entry_name = `PRODUCT` verify = abap_true )
        ( entry_kind = `OBJECT` entry_name = `` verify = abap_true ) ) ).

    cl_abap_unit_assert=>assert_initial( ls_profile ).

  ENDMETHOD.

  METHOD scan_flags_and_separator.

    DATA(ls_config) = zcerp_cl_ewm_mob_settings=>scan_config_of(
                          is_scan  = VALUE #( gs_separator = `~ ` no_check_digit = abap_true gs1_no_ident = `X` )
                          it_rule  = VALUE #( )
                          it_field = VALUE #( ) ).

    cl_abap_unit_assert=>assert_equals( act = ls_config-gs_separator
                                        exp = `~` ).
    cl_abap_unit_assert=>assert_true( ls_config-no_check_digit ).
    cl_abap_unit_assert=>assert_true( ls_config-gs1_without_ident ).
    cl_abap_unit_assert=>assert_initial( ls_config-t_rule ).

  ENDMETHOD.

  METHOD rules_sorted_with_fields.

    DATA(ls_config) = zcerp_cl_ewm_mob_settings=>scan_config_of(
        is_scan  = VALUE #( )
        it_rule  = VALUE #( ( rule_no = 20 rule_name = `Pallet` rule_method = `position` scan_length = 18 )
                            ( rule_no = 10 rule_name = `Bin label` rule_method = `SEPARATOR` rule_separator = `|` ) )
        it_field = VALUE #( ( rule_no = 10 field_no = 2 field_name = `product` )
                            ( rule_no = 10 field_no = 1 field_name = `BIN` )
                            ( rule_no = 20 field_no = 1 field_name = `HU` field_pos = 1 field_len = 18 field_optional = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( act = lines( ls_config-t_rule )
                                        exp = 2 ).
    DATA(ls_first) = ls_config-t_rule[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = ls_first-name
                                        exp = `Bin label` ).
    cl_abap_unit_assert=>assert_equals( act = ls_first-separator
                                        exp = `|` ).
    cl_abap_unit_assert=>assert_equals( act = ls_first-t_field[ 1 ]-name
                                        exp = `BIN` ).
    cl_abap_unit_assert=>assert_equals( act = ls_first-t_field[ 2 ]-name
                                        exp = `PRODUCT` ).
    DATA(ls_second) = ls_config-t_rule[ 2 ].
    cl_abap_unit_assert=>assert_equals( act = ls_second-method
                                        exp = z2ui5_if_mob_types=>c_rule_method-position ).
    cl_abap_unit_assert=>assert_equals( act = ls_second-scan_length
                                        exp = 18 ).
    cl_abap_unit_assert=>assert_equals( act = ls_second-t_field[ 1 ]-len
                                        exp = 18 ).
    cl_abap_unit_assert=>assert_true( ls_second-t_field[ 1 ]-optional ).

  ENDMETHOD.

  METHOD rule_without_field_left_out.

    DATA(ls_config) = zcerp_cl_ewm_mob_settings=>scan_config_of(
        is_scan  = VALUE #( )
        it_rule  = VALUE #( ( rule_no = 1 rule_name = `Empty` rule_method = `PREFIX` ) )
        it_field = VALUE #( ) ).

    cl_abap_unit_assert=>assert_initial( ls_config-t_rule ).

  ENDMETHOD.

  METHOD auth_row_of_the_process_wins.

    DATA(ls_auth) = zcerp_cl_ewm_mob_settings=>auth_of(
        it_row     = VALUE #( ( process_id = `*`       auth_object = `Z_ALL` auth_field = `F` )
                              ( process_id = `move_hu` auth_object = `z_move` auth_field = `z_lgnum` auth_value = ` 0001` auth_actvt = `16` ) )
        iv_process = `MOVE_HU` ).

    cl_abap_unit_assert=>assert_equals( act = ls_auth-auth_object
                                        exp = `Z_MOVE` ).
    cl_abap_unit_assert=>assert_equals( act = ls_auth-auth_field
                                        exp = `Z_LGNUM` ).
    cl_abap_unit_assert=>assert_equals( act = ls_auth-auth_value
                                        exp = `0001` ).
    cl_abap_unit_assert=>assert_equals( act = ls_auth-auth_actvt
                                        exp = `16` ).

  ENDMETHOD.

  METHOD auth_row_for_every_process.

    DATA(ls_auth) = zcerp_cl_ewm_mob_settings=>auth_of(
        it_row     = VALUE #( ( process_id = `*` auth_object = `Z_MOB` auth_field = `Z_PROC` ) )
        iv_process = `repack` ).

    cl_abap_unit_assert=>assert_equals( act = ls_auth-auth_object
                                        exp = `Z_MOB` ).
    " no value set up: the id of the process is checked
    cl_abap_unit_assert=>assert_equals( act = ls_auth-auth_value
                                        exp = `REPACK` ).
    cl_abap_unit_assert=>assert_initial( ls_auth-auth_actvt ).

  ENDMETHOD.

  METHOD auth_nothing_set_up.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_mob_settings=>auth_of(
                                             it_row     = VALUE #( ( process_id = `PI_COUNT` auth_object = `Z_PI` ) )
                                             iv_process = `REPACK` ) ).
    " a row without an object checks nothing
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_mob_settings=>auth_of(
                                             it_row     = VALUE #( ( process_id = `REPACK` auth_field = `F` ) )
                                             iv_process = `REPACK` ) ).

  ENDMETHOD.

  METHOD device_row_wins.

    DATA(ls_device) = zcerp_cl_ewm_mob_settings=>device_of(
                          iv_device = `scanner-01`
                          it_row    = VALUE #( ( device = `*` wake_lock = abap_true push = abap_true )
                                               ( device        = ` scanner-01 `
                                                 rsrc          = ` fork1 `
                                                 speech_out    = `X`
                                                 speech_lang   = ` en-US `
                                                 push_interval = 20
                                                 push_path     = ` /sap/bc/apc/sap/x ` ) ) ).

    cl_abap_unit_assert=>assert_equals( act = ls_device
                                        exp = VALUE z2ui5_if_mob_types=>ty_s_device(
                                                  device        = `SCANNER-01`
                                                  set_up        = abap_true
                                                  resource      = `FORK1`
                                                  speech_out    = abap_true
                                                  speech_lang   = `en-US`
                                                  push_interval = 20
                                                  push_path     = `/sap/bc/apc/sap/x` ) ).

  ENDMETHOD.

  METHOD device_row_for_every_device.

    DATA(ls_device) = zcerp_cl_ewm_mob_settings=>device_of(
                          iv_device = `OTHER`
                          it_row    = VALUE #( ( device = `SCANNER-01` rsrc = `FORK1` )
                                               ( device = `*` camera_scan = abap_true ocr = abap_true ) ) ).

    cl_abap_unit_assert=>assert_true( ls_device-set_up ).
    cl_abap_unit_assert=>assert_true( ls_device-camera_scan ).
    cl_abap_unit_assert=>assert_true( ls_device-ocr ).
    cl_abap_unit_assert=>assert_false( ls_device-wake_lock ).
    cl_abap_unit_assert=>assert_initial( ls_device-resource ).
    cl_abap_unit_assert=>assert_equals( act = ls_device-device
                                        exp = `OTHER` ).

    " a device without a name gets the row of every device
    ls_device = zcerp_cl_ewm_mob_settings=>device_of(
                    iv_device = ``
                    it_row    = VALUE #( ( device = `` rsrc = `FORK1` )
                                         ( device = `*` camera_scan = abap_true ) ) ).
    cl_abap_unit_assert=>assert_initial( ls_device-resource ).
    cl_abap_unit_assert=>assert_true( ls_device-camera_scan ).

  ENDMETHOD.

  METHOD device_nothing_set_up.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_mob_settings=>device_of(
                                             iv_device = `SCANNER-01`
                                             it_row    = VALUE #( ( device = `OTHER` rsrc = `FORK1` ) ) ) ).

  ENDMETHOD.

  METHOD sample_devices.

    " the devices the mock of the setup tables starts with
    zabaputil_cl_bus_mock=>reset( ).
    DATA(li_settings) = CAST z2ui5_if_mob_settings_dev( NEW zcerp_cl_ewm_mob_settings( ) ).

    DATA(ls_voice) = li_settings->get_device( iv_warehouse = `W100`
                                              iv_device    = zcerp_cl_ewm_mob_settings=>cs_sample-voice ).
    cl_abap_unit_assert=>assert_equals( act = ls_voice-resource
                                        exp = `HAND1` ).
    cl_abap_unit_assert=>assert_true( ls_voice-speech_out ).
    cl_abap_unit_assert=>assert_true( ls_voice-speech_in ).
    cl_abap_unit_assert=>assert_true( ls_voice-push ).
    cl_abap_unit_assert=>assert_true( ls_voice-wake_lock ).

    DATA(ls_scanner) = li_settings->get_device( iv_warehouse = `W100`
                                                iv_device    = zcerp_cl_ewm_mob_settings=>cs_sample-scanner ).
    cl_abap_unit_assert=>assert_equals( act = ls_scanner-resource
                                        exp = `FORK1` ).
    cl_abap_unit_assert=>assert_false( ls_scanner-speech_out ).
    " the camera and the text recognition on every device
    cl_abap_unit_assert=>assert_true( ls_scanner-camera_scan ).
    cl_abap_unit_assert=>assert_true( ls_scanner-ocr ).

    " every other device: no resource, silent, but looking for work
    DATA(ls_other) = li_settings->get_device( iv_warehouse = `W100`
                                              iv_device    = `TABLET-07` ).
    cl_abap_unit_assert=>assert_true( ls_other-set_up ).
    cl_abap_unit_assert=>assert_initial( ls_other-resource ).
    cl_abap_unit_assert=>assert_false( ls_other-speech_out ).
    cl_abap_unit_assert=>assert_equals( act = ls_other-push_interval
                                        exp = zcerp_cl_ewm_mob_settings=>cs_sample-push_interval ).
    cl_abap_unit_assert=>assert_initial( ls_other-push_path ).

  ENDMETHOD.

ENDCLASS.
