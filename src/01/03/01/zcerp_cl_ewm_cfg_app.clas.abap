"! <p class="shorttext synchronized" lang="en">Mobile EWM - setup</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_cfg_app</em> (with
"! <em>&source=demo</em> for the settings of the sample warehouse)
"!
"! The sample warehouse illustrates the following settings:
"! verification profile, values of the processes (the warehouse
"! process type of "Move handling unit"), scan settings and label rules,
"! the authorization check per process, the verification profile per
"! warehouse process type and the access path per warehouse number. A test
"! field reads a scan as the scanner app of a warehouse reads it, with the
"! settings of that warehouse; the access paths are listed with a
"! connection test each. The screen is German, the code is English.
"!
"! The settings come from the tables (zcerp_cl_ewm_mob_settings, read
"! through business-api - with source=demo its mock, which starts with the
"! setup of the sample warehouse and has nothing to maintain). The
"! access paths come from a zcerp_if_ewm_cfg_source
"! (zcerp_cl_ewm_cfg_source_live: the table zcerp_ewm_mob_acc, tested through
"! business-api and technical-api; with source=demo the paths of the sample
"! data, zcerp_cl_99_app_source set in every roundtrip).
CLASS zcerp_cl_ewm_cfg_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_table,
        tabname     TYPE string,
        title       TYPE string,
        description TYPE string,
      END OF ty_s_table,
      BEGIN OF ty_s_access_row,
        warehouse   TYPE string,
        kind        TYPE string,
        destination TYPE string,
        text        TYPE string,
        " what the last connection test found
        result      TYPE string,
        " None, Success or Error
        state       TYPE string,
      END OF ty_s_access_row,
      BEGIN OF ty_s_token_row,
        element TYPE string,
        kind    TYPE string,
        value   TYPE string,
        unit    TYPE string,
        ai      TYPE string,
      END OF ty_s_token_row.
    TYPES ty_t_table TYPE STANDARD TABLE OF ty_s_table WITH EMPTY KEY.
    TYPES ty_t_token_row TYPE STANDARD TABLE OF ty_s_token_row WITH EMPTY KEY.
    TYPES ty_t_access_row TYPE STANDARD TABLE OF ty_s_access_row WITH EMPTY KEY.

    DATA t_table      TYPE ty_t_table.

    " the test field
    DATA warehouse    TYPE string.
    DATA scan         TYPE string.
    DATA scan_format  TYPE string.
    DATA t_token      TYPE ty_t_token_row.

    " the access paths and their connection test
    DATA t_access     TYPE ty_t_access_row.

    "! The settings tables of the mobile solution, in the order of the
    "! screen
    CLASS-METHODS tables
      RETURNING
        VALUE(result) TYPE ty_t_table.

    "! A scan as the test field shows it: the format line and one row per
    "! element
    "! @parameter is_scan  | what z2ui5_cl_mob_scan->parse made of it
    "! @parameter ev_format | GS1, the name of the label rule, or plain
    "! @parameter et_row    | one row per element
    "! The access paths as the list shows them: the kind in words, the
    "! test not run yet
    CLASS-METHODS access_rows
      IMPORTING
        paths         TYPE zcerp_if_ewm_cfg_source=>ty_t_access
      RETURNING
        VALUE(result) TYPE ty_t_access_row.

    CLASS-METHODS scan_rows
      IMPORTING
        is_scan   TYPE z2ui5_if_mob_types=>ty_s_scan
      EXPORTING
        ev_format TYPE string
        et_row    TYPE ty_t_token_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample warehouse - anything else: the tables
    DATA source      TYPE REF TO zcerp_if_ewm_cfg_source.

    METHODS view_display.
    METHODS on_event.
    METHODS settings
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_settings.
    METHODS scan_test.
    METHODS access_load.
    METHODS access_test
      IMPORTING
        warehouse TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_cfg_app IMPLEMENTATION.

  METHOD app_main.

    " the settings tables guard themselves: the table maintenance checks
    " the user's authorization before it shows or changes a row
    me->client = client.
    IF client->check_on_init( ).
      source       = NEW zcerp_cl_ewm_cfg_source_live( ).
      t_table      = tables( ).
      warehouse    = to_upper( client->get_start_param( `lgnum` ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      strip->set( `Test scans with the sample warehouse settings.` ).
      access_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      access_load( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD tables.

    result = VALUE #(
        ( tabname     = `ZCERP_EWM_MOB_PRF`
          title       = `Verification profile`
          description = `Per warehouse number and process: which objects must be scanned (OBJECT), which steps may be scanned in advance (STEP)` )
        ( tabname     = `ZCERP_EWM_MOB_PPT`
          title       = `Profile per warehouse process type`
          description = `Per warehouse number and warehouse process type, the same rows: applies to any work of this process type, whichever process fetches it, and takes precedence over the profile of the process` )
        ( tabname     = `ZCERP_EWM_MOB_PAR`
          title       = `Values of the processes`
          description = `Per warehouse number and process, e.g. PROCESS_TYPE for MOVE_HU: the warehouse process type of "Move HU"` )
        ( tabname     = `ZCERP_EWM_MOB_SCN`
          title       = `Scan settings`
          description = `Per warehouse number: substitute character for the group separator, check digit, GS1 without symbology identifier` )
        ( tabname     = `ZCERP_EWM_MOB_RUL`
          title       = `Label rules`
          description = `Per warehouse number: own labels, in the order of the number - method PREFIX, SEPARATOR or POSITION` )
        ( tabname     = `ZCERP_EWM_MOB_RFL`
          title       = `Fields of the label rules`
          description = `The fields of a rule; the name is the kind: BIN, HU, PRODUCT, BATCH, SERIAL, QUANTITY` )
        ( tabname     = `ZCERP_EWM_MOB_DEV`
          title       = `Profile of a device`
          description = `Per warehouse number and device name (* for every device): proposed resource, wake lock, network status, speech, push, native scanner, camera - without an entry the defaults of the scanner app` )
        ( tabname     = `ZCERP_EWM_MOB_ATH`
          title       = `Authorization per process`
          description = `Authorization object, field, value and activity per process (* for all) - without an entry everyone may` )
        ( tabname     = `ZCERP_EWM_CHK_Q`
          title       = `Questions of the forklift check`
          description = `Per warehouse number and resource type (empty for all types) the questions in their order - without an entry the built-in ones` )
        ( tabname     = `ZCERP_EWM_MOB_ACC`
          title       = `Access path per warehouse number`
          description = `LOCAL: EWM in the own system; RFC with destination: decentralized EWM - connection test below` )
        ( tabname     = `ZCERP_EWM_EXT`
          title       = `Logistics provider per user`
          description = `External warehouse: which user works for which logistics provider - shipping point, partner, text` ) ).

  ENDMETHOD.

  METHOD scan_rows.

    CLEAR: ev_format, et_row.

    ev_format = COND #( WHEN is_scan-rule IS NOT INITIAL
                        THEN |Label rule { is_scan-rule }|
                        WHEN is_scan-format = z2ui5_if_mob_types=>c_format-gs1
                        THEN `GS1`
                        ELSE `Simple value - the scanner app asks the warehouse what it is` ).

    LOOP AT is_scan-t_token INTO DATA(ls_token).
      INSERT VALUE #( element = |{ ls_token-element }|
                      kind    = ls_token-kind
                      value   = ls_token-value
                      unit    = ls_token-unit
                      ai      = ls_token-ai ) INTO TABLE et_row.
    ENDLOOP.

  ENDMETHOD.

  METHOD settings.

    result = NEW zcerp_cl_ewm_mob_settings( ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `TEST`.
        " the bound data travels back by itself
        scan_test( ).
      WHEN `ACC_TEST`.
        access_test( client->get_event_arg( ) ).
      WHEN `ACC_TEST_ALL`.
        LOOP AT t_access INTO DATA(ls_access).
          access_test( ls_access-warehouse ).
        ENDLOOP.
    ENDCASE.

  ENDMETHOD.

  METHOD scan_test.

    CLEAR: scan_format, t_token.
    warehouse = to_upper( condense( warehouse ) ).
    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter the warehouse number`
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        DATA(ls_scan) = NEW z2ui5_cl_mob_scan( settings( )->get_scan_config( warehouse ) )->parse( scan ).
        scan_rows( EXPORTING is_scan   = ls_scan
                   IMPORTING ev_format = scan_format
                             et_row    = t_token ).
        strip->set( |Read as: { scan_format }| ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD access_rows.

    LOOP AT paths INTO DATA(ls_path).
      INSERT VALUE #( warehouse   = ls_path-warehouse
                      kind        = SWITCH #( ls_path-kind
                                              WHEN zcerp_if_ewm_cfg_source=>cs_kind-rfc   THEN `RFC (decentralized EWM)`
                                              WHEN zcerp_if_ewm_cfg_source=>cs_kind-local THEN `LOCAL (own system)`
                                              ELSE ls_path-kind )
                      destination = ls_path-destination
                      text        = ls_path-text
                      result      = `not checked`
                      state       = `None` ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD access_load.

    TRY.
        source->access_read( IMPORTING paths    = DATA(lt_path)
                                       messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    t_access = access_rows( lt_path ).
    IF lt_message IS NOT INITIAL AND strip->mv_visible = abap_false.
      strip->set_texts( lt_message ).
    ENDIF.

  ENDMETHOD.

  METHOD access_test.

    TRY.
        source->access_read( IMPORTING paths = DATA(lt_path) ).
        DATA(ls_path) = VALUE #( lt_path[ warehouse = warehouse ] OPTIONAL ).
        IF ls_path IS INITIAL.
          RETURN.
        ENDIF.
        source->access_test( EXPORTING access = ls_path
                             IMPORTING is_ok  = DATA(lv_ok)
                                       text   = DATA(lv_text) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_ok   = abap_false.
        lv_text = lx_error->get_text( ).
    ENDTRY.

    ASSIGN t_access[ warehouse = warehouse ] TO FIELD-SYMBOL(<ls_access>).
    IF sy-subrc = 0.
      <ls_access>-result = lv_text.
      <ls_access>-state  = COND #( WHEN lv_ok = abap_true THEN `Success` ELSE `Error` ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(page) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_CFG_APP`
        title = `Setup` ).

    strip->set_output( client = client
                       view   = box ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_table )
        )->a( n = `headerText` v = `Settings`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `16rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Table`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Content`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{TITLE}`
                        )->a( n = `text`  v = `{TABNAME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DESCRIPTION}` ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_access )
        )->a( n = `noDataText` v = `No access path set up - every warehouse is read in the own system`
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = `Access path per warehouse number`
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Check all`
                    )->a( n = `icon`  v = `sap-icon://connected`
                    )->a( n = `press` v = client->_event( `ACC_TEST_ALL` )
            )->end(
        )->end(

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Warehouse number`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `13rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Access`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `9rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Destination`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Connection test`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `8rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Inspect`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{WAREHOUSE}`
                        )->a( n = `text`  v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KIND}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DESTINATION}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{RESULT}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Button`
                        )->a( n = `text`  v = `Test`
                        )->a( n = `icon`  v = `sap-icon://connected`
                        )->a( n = `press` v = client->_event( val = `ACC_TEST`
                                                              arg = `${WAREHOUSE}` ) ).

    box->tag( `Title`
        )->a( n = `text`  v = `Test field for scans`
        )->a( n = `class` v = `sapUiMediumMarginTop sapUiSmallMarginBottom` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`    v = `warehouse`
                )->a( n = `value` v = client->_bind( warehouse )
                )->a( n = `width` v = `8rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Scan`
                )->a( n = `labelFor` v = `scan`
            )->tag( `Input`
                )->a( n = `id`     v = `scan`
                )->a( n = `value`  v = client->_bind( scan )
                )->a( n = `width`  v = `24rem`
                )->a( n = `submit` v = client->_event( `TEST` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://bar-code`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `TEST` ) ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_token )
        )->a( n = `headerText` v = client->_bind( scan_format )
        )->a( n = `noDataText` v = `No scan read yet`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Element`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `9rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Kind`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Value`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `6rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `AI`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ELEMENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KIND}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AI}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
