"! <p class="shorttext synchronized" lang="en">Mobile EWM - what a warehouse has set up</p>
"!
"! The settings of the mobile EWM solution on a system, per warehouse
"! number, in the sample tables of the setup (src/01/03/01).
"! <ul>
"! <li>zcerp_ewm_mob_prf - the verification profile: per process one row per
"! object (ENTRY_KIND OBJECT: VERIFY, CHANGEABLE) or step (ENTRY_KIND STEP:
"! AHEAD) that deviates from the default of the process</li>
"! <li>zcerp_ewm_mob_ppt - the verification profile per warehouse process
"! type: the same rows, for every process whose work has that process type;
"! they win over the rows of the process (z2ui5_if_mob_settings_pt)</li>
"! <li>zcerp_ewm_mob_par - values a process needs, e.g. PROCESS_TYPE for
"! MOVE_HU</li>
"! <li>zcerp_ewm_mob_scn - how scans are read</li>
"! <li>zcerp_ewm_mob_rul and zcerp_ewm_mob_rfl - the label rules and their
"! fields, tried in the order of RULE_NO</li>
"! <li>zcerp_ewm_mob_ath - the authorization check of a process: object,
"! field, value (initial: the process id) and activity (initial: the field
"! alone). The row of the process wins over the row of process <em>*</em>.
"! A process without a row is open to every user - the solution brings no
"! authorization object of its own, the system brings it</li>
"! <li>zcerp_ewm_mob_dev - the profile of a device of the scanner app: the
"! resource it proposes and which features it uses (wake lock, network
"! status, speech, push, native scanner, camera, text recognition). The row of the device
"! wins over the row of device <em>*</em>; without a row the defaults of
"! the framework apply (z2ui5_cl_mob_device)</li>
"! </ul>
"! What the tables hold is turned into the types of the framework by the
"! class methods ..._of - without a database, so the tests use them.
"!
"! The tables are read through business-api (zabaputil_if_bus_ca_table). Its
"! mock starts with the setup of the warehouse of the user (cs_sample): the
"! default verification profiles, GS1 with check digits and one label rule of
"! its own - a bin label that names the product stored there (01-01-01|P-100)
"! -, the warehouse process type of "Move handling unit", "Create warehouse
"! task" and "Faulty handling unit", the clarification bin and the packaging
"! material proposed by "Create pick handling unit". Three device profiles:
"! every device (*) keeps its screen on, shows the network status, looks for
"! new work every cs_sample-push_interval seconds and offers the native
"! scanner, the camera and the text recognition; SCANNER-01 proposes the resource FORK1; VOICE-01
"! proposes HAND1, says every step aloud and takes a spoken quantity. No
"! authorization check, no push channel. This class makes the rows when the
"! mock reads a table first (zabaputil_if_bus_ca_table_smp).
CLASS zcerp_cl_ewm_mob_settings DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_settings.
    INTERFACES z2ui5_if_mob_settings_pt.
    INTERFACES z2ui5_if_mob_settings_dev.
    INTERFACES zabaputil_if_bus_ca_table_smp.

    CONSTANTS:
      "! the tables of the setup
      BEGIN OF cs_table,
        profile      TYPE string VALUE `ZCERP_EWM_MOB_PRF`,
        profile_type TYPE string VALUE `ZCERP_EWM_MOB_PPT`,
        scan         TYPE string VALUE `ZCERP_EWM_MOB_SCN`,
        rule         TYPE string VALUE `ZCERP_EWM_MOB_RUL`,
        field        TYPE string VALUE `ZCERP_EWM_MOB_RFL`,
        parameter    TYPE string VALUE `ZCERP_EWM_MOB_PAR`,
        auth         TYPE string VALUE `ZCERP_EWM_MOB_ATH`,
        device       TYPE string VALUE `ZCERP_EWM_MOB_DEV`,
      END OF cs_table.

    CONSTANTS:
      "! the setup the mock of the tables starts with
      BEGIN OF cs_sample,
        "! the warehouse process type of "Move handling unit", "Create
        "! warehouse task" and "Faulty handling unit"
        process_type      TYPE string VALUE `3040`,
        "! the clarification bin of "Faulty handling unit": a bin of blocked stock
        clarification_bin TYPE string VALUE `BLOCK-01`,
        "! the packaging material proposed by "Create pick handling unit"
        packaging         TYPE string VALUE `PK-TOTE`,
        "! seconds between two looks for new work on the sample devices -
        "! short, so a visitor sees it happen
        push_interval     TYPE i VALUE 15,
        "! the sample devices
        scanner           TYPE string VALUE `SCANNER-01`,
        voice             TYPE string VALUE `VOICE-01`,
      END OF cs_sample.

    " the values of ENTRY_KIND in zcerp_ewm_mob_prf
    CONSTANTS:
      BEGIN OF cs_entry_kind,
        object TYPE string VALUE `OBJECT`,
        step   TYPE string VALUE `STEP`,
      END OF cs_entry_kind.

    TYPES:
      BEGIN OF ty_s_profile_row,
        entry_kind TYPE string,
        entry_name TYPE string,
        verify     TYPE abap_bool,
        changeable TYPE abap_bool,
        ahead      TYPE abap_bool,
      END OF ty_s_profile_row.
    TYPES ty_t_profile_row TYPE STANDARD TABLE OF ty_s_profile_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_auth_row,
        process_id  TYPE string,
        auth_object TYPE string,
        auth_field  TYPE string,
        auth_value  TYPE string,
        auth_actvt  TYPE string,
      END OF ty_s_auth_row.
    TYPES ty_t_auth_row TYPE STANDARD TABLE OF ty_s_auth_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_scan_row,
        gs_separator   TYPE string,
        no_check_digit TYPE abap_bool,
        gs1_no_ident   TYPE abap_bool,
      END OF ty_s_scan_row.

    TYPES:
      BEGIN OF ty_s_rule_row,
        rule_no        TYPE i,
        rule_name      TYPE string,
        rule_method    TYPE string,
        rule_separator TYPE string,
        scan_length    TYPE i,
      END OF ty_s_rule_row.
    TYPES ty_t_rule_row TYPE STANDARD TABLE OF ty_s_rule_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_field_row,
        rule_no        TYPE i,
        field_no       TYPE i,
        field_name     TYPE string,
        field_prefix   TYPE string,
        field_pos      TYPE i,
        field_len      TYPE i,
        field_optional TYPE abap_bool,
      END OF ty_s_field_row.
    TYPES ty_t_field_row TYPE STANDARD TABLE OF ty_s_field_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_device_row,
        device        TYPE string,
        rsrc          TYPE string,
        wake_lock     TYPE abap_bool,
        network       TYPE abap_bool,
        speech_out    TYPE abap_bool,
        speech_in     TYPE abap_bool,
        speech_lang   TYPE string,
        push          TYPE abap_bool,
        push_interval TYPE i,
        push_path     TYPE string,
        native_scan   TYPE abap_bool,
        camera_scan   TYPE abap_bool,
        ocr           TYPE abap_bool,
      END OF ty_s_device_row.
    TYPES ty_t_device_row TYPE STANDARD TABLE OF ty_s_device_row WITH EMPTY KEY.

    "! The profile rows of a process as the framework takes them. A row of
    "! another kind than OBJECT or STEP and a row without a name are left
    "! out; names and kinds count in any case.
    CLASS-METHODS profile_of
      IMPORTING
        it_row        TYPE ty_t_profile_row
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_profile.

    "! The check that applies to a process: its own row, else the row of
    "! process *, with the value defaulted to the process id.
    "! @parameter result | initial auth_object: nothing to check
    CLASS-METHODS auth_of
      IMPORTING
        it_row        TYPE ty_t_auth_row
        iv_process    TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_auth_row.

    "! Whether the user may work with a process - by the check of
    "! zcerp_ewm_mob_ath; abap_true when none is set up.
    METHODS is_allowed
      IMPORTING
        iv_process    TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The processes the user may work with, out of it_process - the table
    "! zcerp_ewm_mob_ath is read once for all of them.
    METHODS allowed
      IMPORTING
        it_process    TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    "! The scan settings of a warehouse: the rules sorted by their number,
    "! each with its fields sorted by theirs. A rule without a field is left
    "! out - it could not deliver anything.
    CLASS-METHODS scan_config_of
      IMPORTING
        is_scan       TYPE ty_s_scan_row
        it_rule       TYPE ty_t_rule_row
        it_field      TYPE ty_t_field_row
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_scan_config.

    "! The profile of a device: the row of the device, else the row of
    "! device *, as the framework takes it - set_up only when there is one.
    "! Names count in any case, a flag counts when it is not initial.
    CLASS-METHODS device_of
      IMPORTING
        it_row        TYPE ty_t_device_row
        iv_device     TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_device.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_t_prf TYPE STANDARD TABLE OF zcerp_ewm_mob_prf WITH EMPTY KEY.
    TYPES ty_t_ppt TYPE STANDARD TABLE OF zcerp_ewm_mob_ppt WITH EMPTY KEY.
    TYPES ty_t_scn TYPE STANDARD TABLE OF zcerp_ewm_mob_scn WITH EMPTY KEY.
    TYPES ty_t_rul TYPE STANDARD TABLE OF zcerp_ewm_mob_rul WITH EMPTY KEY.
    TYPES ty_t_rfl TYPE STANDARD TABLE OF zcerp_ewm_mob_rfl WITH EMPTY KEY.
    TYPES ty_t_par TYPE STANDARD TABLE OF zcerp_ewm_mob_par WITH EMPTY KEY.
    TYPES ty_t_ath TYPE STANDARD TABLE OF zcerp_ewm_mob_ath WITH EMPTY KEY.
    TYPES ty_t_dev TYPE STANDARD TABLE OF zcerp_ewm_mob_dev WITH EMPTY KEY.

    "! Reads a table of the setup - rows of no setup are no error
    METHODS table_read
      IMPORTING
        iv_table  TYPE string
        it_selopt TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
      EXPORTING
        et_data   TYPE STANDARD TABLE.

    "! A range of one value of a field
    CLASS-METHODS eq
      IMPORTING
        iv_name       TYPE string
        iv_value      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_s_filter_multi.

    "! The rows of the parameter table for a process, one per name
    CLASS-METHODS parameter_rows
      IMPORTING
        iv_lgnum      TYPE clike
        iv_process    TYPE string
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE ty_t_par.
ENDCLASS.


CLASS zcerp_cl_ewm_mob_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    DATA lt_row TYPE ty_t_profile_row.

    DATA lt_db  TYPE ty_t_prf.

    table_read( EXPORTING iv_table  = cs_table-profile
                          it_selopt = VALUE #( ( eq( iv_name  = `LGNUM`
                                                     iv_value = to_upper( iv_warehouse ) ) )
                                               ( eq( iv_name  = `PROCESS_ID`
                                                     iv_value = to_upper( iv_process ) ) ) )
                IMPORTING et_data   = lt_db ).
    SORT lt_db BY entry_kind entry_name.
    lt_row = CORRESPONDING #( lt_db ).

    result = profile_of( lt_row ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings_pt~get_profile_by_type.

    DATA lt_row TYPE ty_t_profile_row.

    DATA lt_db  TYPE ty_t_ppt.

    table_read( EXPORTING iv_table  = cs_table-profile_type
                          it_selopt = VALUE #( ( eq( iv_name  = `LGNUM`
                                                     iv_value = to_upper( iv_warehouse ) ) )
                                               ( eq( iv_name  = `PROCTY`
                                                     iv_value = to_upper( iv_process_type ) ) ) )
                IMPORTING et_data   = lt_db ).
    SORT lt_db BY entry_kind entry_name.
    lt_row = CORRESPONDING #( lt_db ).

    result = profile_of( lt_row ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    DATA ls_scan  TYPE ty_s_scan_row.
    DATA lt_rule  TYPE ty_t_rule_row.
    DATA lt_field TYPE ty_t_field_row.

    DATA lt_scn TYPE ty_t_scn.
    DATA lt_rul TYPE ty_t_rul.
    DATA lt_rfl TYPE ty_t_rfl.

    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
                          ( eq( iv_name  = `LGNUM`
                                iv_value = to_upper( iv_warehouse ) ) ) ).
    table_read( EXPORTING iv_table  = cs_table-scan
                          it_selopt = lt_selopt
                IMPORTING et_data   = lt_scn ).
    IF lt_scn IS NOT INITIAL.
      ls_scan = CORRESPONDING #( lt_scn[ 1 ] ).
    ENDIF.
    table_read( EXPORTING iv_table  = cs_table-rule
                          it_selopt = lt_selopt
                IMPORTING et_data   = lt_rul ).
    lt_rule = CORRESPONDING #( lt_rul ).
    table_read( EXPORTING iv_table  = cs_table-field
                          it_selopt = lt_selopt
                IMPORTING et_data   = lt_rfl ).
    lt_field = CORRESPONDING #( lt_rfl ).

    result = scan_config_of( is_scan  = ls_scan
                             it_rule  = lt_rule
                             it_field = lt_field ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    DATA lt_par TYPE ty_t_par.

    table_read( EXPORTING iv_table  = cs_table-parameter
                          it_selopt = VALUE #( ( eq( iv_name  = `LGNUM`
                                                     iv_value = to_upper( iv_warehouse ) ) )
                                               ( eq( iv_name  = `PROCESS_ID`
                                                     iv_value = to_upper( iv_process ) ) )
                                               ( eq( iv_name  = `PARAM_NAME`
                                                     iv_value = to_upper( iv_name ) ) ) )
                IMPORTING et_data   = lt_par ).
    IF lt_par IS NOT INITIAL.
      result = condense( lt_par[ 1 ]-param_value ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings_dev~get_device.

    DATA lt_row TYPE ty_t_device_row.
    DATA lt_dev TYPE ty_t_dev.

    DATA(lv_device) = to_upper( condense( iv_device ) ).
    table_read( EXPORTING iv_table  = cs_table-device
                          it_selopt = VALUE #( ( eq( iv_name  = `LGNUM`
                                                     iv_value = to_upper( iv_warehouse ) ) )
                                               ( name    = `DEVICE`
                                                 t_range = VALUE #( sign = 'I' option = 'EQ'
                                                                    ( low = lv_device )
                                                                    ( low = `*` ) ) ) )
                IMPORTING et_data   = lt_dev ).
    SORT lt_dev BY device.
    lt_row = CORRESPONDING #( lt_dev ).

    result = device_of( it_row    = lt_row
                        iv_device = lv_device ).

  ENDMETHOD.

  METHOD device_of.

    DATA ls_row   TYPE ty_s_device_row.
    DATA lv_found TYPE abap_bool.

    DATA(lv_device) = to_upper( condense( iv_device ) ).

    LOOP AT it_row INTO DATA(ls_candidate).
      DATA(lv_name) = to_upper( condense( ls_candidate-device ) ).
      IF lv_name = lv_device AND lv_device IS NOT INITIAL.
        ls_row   = ls_candidate.
        lv_found = abap_true.
        EXIT.
      ELSEIF lv_name = `*` AND lv_found = abap_false.
        ls_row   = ls_candidate.
        lv_found = abap_true.
      ENDIF.
    ENDLOOP.

    IF lv_found = abap_false.
      RETURN.
    ENDIF.

    result = VALUE #( device        = lv_device
                      set_up        = abap_true
                      resource      = to_upper( condense( ls_row-rsrc ) )
                      wake_lock     = xsdbool( ls_row-wake_lock IS NOT INITIAL )
                      network       = xsdbool( ls_row-network IS NOT INITIAL )
                      speech_out    = xsdbool( ls_row-speech_out IS NOT INITIAL )
                      speech_in     = xsdbool( ls_row-speech_in IS NOT INITIAL )
                      speech_lang   = condense( ls_row-speech_lang )
                      push          = xsdbool( ls_row-push IS NOT INITIAL )
                      push_interval = ls_row-push_interval
                      push_path     = condense( ls_row-push_path )
                      native_scan   = xsdbool( ls_row-native_scan IS NOT INITIAL )
                      camera_scan   = xsdbool( ls_row-camera_scan IS NOT INITIAL )
                      ocr           = xsdbool( ls_row-ocr IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD is_allowed.

    DATA lt_row TYPE ty_t_auth_row.
    DATA lt_ath TYPE ty_t_ath.

    table_read( EXPORTING iv_table = cs_table-auth
                IMPORTING et_data  = lt_ath ).
    SORT lt_ath BY process_id.
    lt_row = CORRESPONDING #( lt_ath ).

    DATA(ls_auth) = auth_of( it_row     = lt_row
                             iv_process = iv_process ).
    IF ls_auth-auth_object IS INITIAL.
      result = abap_true.
      RETURN.
    ENDIF.
    result = zabaputil_cl_util_util_context=>auth_check( object   = ls_auth-auth_object
                                                         field    = ls_auth-auth_field
                                                         value    = ls_auth-auth_value
                                                         activity = ls_auth-auth_actvt ).

  ENDMETHOD.

  METHOD allowed.

    DATA lt_row TYPE ty_t_auth_row.
    DATA lt_ath TYPE ty_t_ath.

    table_read( EXPORTING iv_table = cs_table-auth
                IMPORTING et_data  = lt_ath ).
    SORT lt_ath BY process_id.
    lt_row = CORRESPONDING #( lt_ath ).

    LOOP AT it_process INTO DATA(lv_process).
      DATA(ls_auth) = auth_of( it_row     = lt_row
                               iv_process = lv_process ).
      IF ls_auth-auth_object IS INITIAL
          OR zabaputil_cl_util_util_context=>auth_check( object   = ls_auth-auth_object
                                                         field    = ls_auth-auth_field
                                                         value    = ls_auth-auth_value
                                                         activity = ls_auth-auth_actvt ) = abap_true.
        INSERT lv_process INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD auth_of.

    DATA(lv_process) = to_upper( condense( iv_process ) ).

    LOOP AT it_row INTO DATA(ls_row).
      DATA(lv_row_process) = to_upper( condense( ls_row-process_id ) ).
      IF lv_row_process = lv_process.
        result = ls_row.
        EXIT.
      ELSEIF lv_row_process = `*` AND result IS INITIAL.
        result = ls_row.
      ENDIF.
    ENDLOOP.

    result-process_id  = lv_process.
    result-auth_object = to_upper( condense( result-auth_object ) ).
    result-auth_field  = to_upper( condense( result-auth_field ) ).
    result-auth_actvt  = condense( result-auth_actvt ).
    result-auth_value  = condense( result-auth_value ).
    IF result-auth_value IS INITIAL.
      result-auth_value = lv_process.
    ENDIF.
    IF result-auth_object IS INITIAL.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD profile_of.

    LOOP AT it_row INTO DATA(ls_row).
      DATA(lv_kind) = to_upper( condense( ls_row-entry_kind ) ).
      DATA(lv_name) = to_upper( condense( ls_row-entry_name ) ).
      IF lv_name IS INITIAL.
        CONTINUE.
      ENDIF.
      CASE lv_kind.
        WHEN cs_entry_kind-object.
          INSERT VALUE #( object     = lv_name
                          verify     = xsdbool( ls_row-verify IS NOT INITIAL )
                          changeable = xsdbool( ls_row-changeable IS NOT INITIAL ) ) INTO TABLE result-t_object.
        WHEN cs_entry_kind-step.
          INSERT VALUE #( step  = lv_name
                          ahead = xsdbool( ls_row-ahead IS NOT INITIAL ) ) INTO TABLE result-t_step.
      ENDCASE.
    ENDLOOP.

  ENDMETHOD.

  METHOD scan_config_of.

    DATA lt_rule  TYPE ty_t_rule_row.
    DATA lt_field TYPE ty_t_field_row.

    result = VALUE #( gs_separator      = condense( is_scan-gs_separator )
                      no_check_digit    = xsdbool( is_scan-no_check_digit IS NOT INITIAL )
                      gs1_without_ident = xsdbool( is_scan-gs1_no_ident IS NOT INITIAL ) ).

    lt_rule = it_rule.
    SORT lt_rule BY rule_no.
    lt_field = it_field.
    SORT lt_field BY rule_no field_no.

    LOOP AT lt_rule INTO DATA(ls_rule).
      DATA(ls_scan_rule) = VALUE z2ui5_if_mob_types=>ty_s_scan_rule(
                               name        = condense( ls_rule-rule_name )
                               method      = to_upper( condense( ls_rule-rule_method ) )
                               separator   = condense( ls_rule-rule_separator )
                               scan_length = ls_rule-scan_length ).
      LOOP AT lt_field INTO DATA(ls_field) WHERE rule_no = ls_rule-rule_no.
        INSERT VALUE #( name     = to_upper( condense( ls_field-field_name ) )
                        prefix   = condense( ls_field-field_prefix )
                        pos      = ls_field-field_pos
                        len      = ls_field-field_len
                        optional = xsdbool( ls_field-field_optional IS NOT INITIAL ) ) INTO TABLE ls_scan_rule-t_field.
      ENDLOOP.
      IF ls_scan_rule-t_field IS NOT INITIAL.
        INSERT ls_scan_rule INTO TABLE result-t_rule.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD table_read.

    CLEAR et_data.
    zabaputil_cl_bus_mock=>table_sample_lazy( iv_table  = iv_table
                                              it_key    = SWITCH #( iv_table
                                                WHEN cs_table-profile      THEN VALUE #( ( `LGNUM` ) ( `PROCESS_ID` ) ( `ENTRY_KIND` ) ( `ENTRY_NAME` ) )
                                                WHEN cs_table-profile_type THEN VALUE #( ( `LGNUM` ) ( `PROCTY` ) ( `ENTRY_KIND` ) ( `ENTRY_NAME` ) )
                                                WHEN cs_table-scan         THEN VALUE #( ( `LGNUM` ) )
                                                WHEN cs_table-rule         THEN VALUE #( ( `LGNUM` ) ( `RULE_NO` ) )
                                                WHEN cs_table-field        THEN VALUE #( ( `LGNUM` ) ( `RULE_NO` ) ( `FIELD_NO` ) )
                                                WHEN cs_table-parameter    THEN VALUE #( ( `LGNUM` ) ( `PROCESS_ID` ) ( `PARAM_NAME` ) )
                                                WHEN cs_table-auth         THEN VALUE #( ( `PROCESS_ID` ) )
                                                WHEN cs_table-device       THEN VALUE #( ( `LGNUM` ) ( `DEVICE` ) ) )
                                              io_sample = me ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table  = iv_table
                                                           it_selopt = it_selopt
                                                 IMPORTING et_data   = et_data ).

  ENDMETHOD.

  METHOD eq.

    result = VALUE #( name    = iv_name
                      t_range = VALUE #( ( sign = 'I' option = 'EQ' low = iv_value ) ) ).

  ENDMETHOD.

  METHOD parameter_rows.

    DATA lv_name  TYPE string.
    DATA lv_value TYPE string.

    LOOP AT it_value INTO DATA(lv_pair).
      SPLIT lv_pair AT `=` INTO lv_name lv_value.
      INSERT VALUE #( lgnum       = iv_lgnum
                      process_id  = iv_process
                      param_name  = lv_name
                      param_value = lv_value ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table_smp~rows.

    DATA lr_prf TYPE REF TO ty_t_prf.
    DATA lr_ppt TYPE REF TO ty_t_ppt.
    DATA lr_scn TYPE REF TO ty_t_scn.
    DATA lr_rul TYPE REF TO ty_t_rul.
    DATA lr_rfl TYPE REF TO ty_t_rfl.
    DATA lr_par TYPE REF TO ty_t_par.
    DATA lr_ath TYPE REF TO ty_t_ath.
    DATA lr_dev TYPE REF TO ty_t_dev.

    " the setup of the warehouse of the user
    DATA(lv_lgnum) = to_upper( zcerp_cl_99_app_source=>user_parameter( `/SCWM/LGN` ) ).
    DATA(lv_process_type) = |{ z2ui5_if_mob_settings=>c_parameter-process_type }={ cs_sample-process_type }|.
    DATA(lv_clarification) = |{ zcerp_cl_ewm_mob_err=>c_parameter-clarification_bin }={ cs_sample-clarification_bin }|.

    CASE iv_table.
      WHEN cs_table-profile.
        CREATE DATA lr_prf.
        result = lr_prf.
      WHEN cs_table-profile_type.
        CREATE DATA lr_ppt.
        result = lr_ppt.
      WHEN cs_table-scan.
        CREATE DATA lr_scn.
        result = lr_scn.
      WHEN cs_table-auth.
        CREATE DATA lr_ath.
        result = lr_ath.
      WHEN cs_table-rule.
        CREATE DATA lr_rul.
        lr_rul->* = VALUE #( ( lgnum          = lv_lgnum
                               rule_no        = 1
                               rule_name      = `BIN_PRODUCT`
                               rule_method    = z2ui5_if_mob_types=>c_rule_method-separator
                               rule_separator = `|` ) ).
        result = lr_rul.
      WHEN cs_table-field.
        CREATE DATA lr_rfl.
        lr_rfl->* = VALUE #( lgnum = lv_lgnum rule_no = 1
                             ( field_no = 1 field_name = z2ui5_if_mob_types=>c_kind-bin )
                             ( field_no = 2 field_name = z2ui5_if_mob_types=>c_kind-product ) ).
        result = lr_rfl.
      WHEN cs_table-parameter.
        CREATE DATA lr_par.
        INSERT LINES OF parameter_rows( iv_lgnum   = lv_lgnum
                                        iv_process = z2ui5_cl_mob_ewm_hu_move=>c_id
                                        it_value   = VALUE #( ( lv_process_type ) ) ) INTO TABLE lr_par->*.
        INSERT LINES OF parameter_rows( iv_lgnum   = lv_lgnum
                                        iv_process = zcerp_cl_ewm_mob_wtc=>c_id
                                        it_value   = VALUE #( ( lv_process_type ) ( lv_clarification ) ) ) INTO TABLE lr_par->*.
        INSERT LINES OF parameter_rows( iv_lgnum   = lv_lgnum
                                        iv_process = zcerp_cl_ewm_mob_err=>c_id-fault
                                        it_value   = VALUE #( ( lv_process_type ) ( lv_clarification ) ) ) INTO TABLE lr_par->*.
        INSERT LINES OF parameter_rows( iv_lgnum   = lv_lgnum
                                        iv_process = zcerp_cl_ewm_mob_phu=>c_id
                                        it_value   = VALUE #( ( |{ zcerp_cl_ewm_mob_phu=>c_parameter_packaging }={ cs_sample-packaging }| ) ) )
               INTO TABLE lr_par->*.
        result = lr_par.
      WHEN cs_table-device.
        CREATE DATA lr_dev.
        lr_dev->* = VALUE #( lgnum         = lv_lgnum
                             wake_lock     = abap_true
                             network       = abap_true
                             push          = abap_true
                             push_interval = cs_sample-push_interval
                             native_scan   = abap_true
                             camera_scan   = abap_true
                             ocr           = abap_true
                             ( device = `*` )
                             ( device = cs_sample-scanner
                               rsrc   = `FORK1` )
                             ( device      = cs_sample-voice
                               rsrc        = `HAND1`
                               speech_out  = abap_true
                               speech_in   = abap_true
                               speech_lang = `en-US` ) ).
        result = lr_dev.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
