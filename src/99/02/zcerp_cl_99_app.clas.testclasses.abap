" The common entry under ABAP Unit, through the real framework
" (z2ui5_cl_ui5_test): the app below notes the provider used by business-api
" when its own code runs, in each roundtrip.

CLASS ltd_app DEFINITION FINAL FOR TESTING
  INHERITING FROM zcerp_cl_99_app.

  PUBLIC SECTION.
    "! @parameter source | what the factory of a calling app hands over
    "! @parameter always | begins anew on the sample data also where it got
    "!                     the source - as the scanner app does
    METHODS constructor
      IMPORTING
        source TYPE string
        always TYPE abap_bool OPTIONAL.

    " the provider and the source as app_main( ) saw them
    DATA simulated TYPE abap_bool.
    DATA demo TYPE abap_bool.
    " what the app would start with: a sample value and a default of the user
    DATA start TYPE string.
    DATA lgnum TYPE string.
    " the rows of an input table, the address of another app, the table maintenance
    TYPES:
      BEGIN OF ty_s_line,
        material TYPE string,
        quantity TYPE p LENGTH 8 DECIMALS 3,
      END OF ty_s_line.
    DATA lines    TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.
    DATA url      TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    METHODS begins_anew REDEFINITION.

  PRIVATE SECTION.
    DATA mv_always TYPE abap_bool.

ENDCLASS.


CLASS ltd_app IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    source_kind = source.
    mv_always   = always.

  ENDMETHOD.

  METHOD begins_anew.

    result = xsdbool( mv_always = abap_true OR super->begins_anew( on_its_own ) = abap_true ).

  ENDMETHOD.

  METHOD app_main.

    simulated = xsdbool( zabaputil_cl_bus_factory=>ca_user( ) IS INSTANCE OF zabaputil_cl_bus_ca_user_m ).
    IF client->get( )-event = `DEMO`.
      " the button of an app that offers the sample data
      demo_begin( ).
    ENDIF.
    demo = zcerp_cl_99_app_source=>is_demo( source_kind ).
    start = sample( `EWM_LIFT_STORAGE_TYPE` ).
    lgnum = user_default( `/SCWM/LGN` ).
    sample_rows( EXPORTING key  = `IM_GM_LINES`
                 CHANGING  rows = lines ).
    url = url_start( app   = `zcerp_cl_sd_dlv_app`
                     param = `delivery`
                     value = `80012008` ).
    IF client->check_on_init( ) = abap_true.
      client->view_display( `<mvc:View xmlns:mvc="sap.ui.core.mvc" xmlns="sap.m"><Page title="test"/></mvc:View>` ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_entry DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS teardown.

    METHODS source_set_every_roundtrip FOR TESTING RAISING cx_static_check.
    METHODS called_app_keeps_the_data FOR TESTING RAISING cx_static_check.
    METHODS app_may_begin_anew FOR TESTING RAISING cx_static_check.
    METHODS demo_begins_on_fresh_data FOR TESTING RAISING cx_static_check.
    METHODS start_values FOR TESTING RAISING cx_static_check.

    "! the sample data with a mark the initial state does not have
    METHODS data_marked.

ENDCLASS.


CLASS ltcl_entry IMPLEMENTATION.

  METHOD teardown.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD source_set_every_roundtrip.

    DATA lo_app TYPE REF TO ltd_app.

    DATA(lo_test) = z2ui5_cl_ui5_test=>start( NEW ltd_app( zcerp_cl_99_app_source=>c_demo ) ).
    lo_app ?= lo_test->app( ).
    cl_abap_unit_assert=>assert_true( lo_app->simulated ).
    cl_abap_unit_assert=>assert_true( lo_app->demo ).

    " Check the provider after restoring the draft.
    lo_test->event( `ANY` ).
    lo_app ?= lo_test->app( ).
    cl_abap_unit_assert=>assert_true( lo_app->simulated ).
    cl_abap_unit_assert=>assert_true( lo_app->demo ).

  ENDMETHOD.

  METHOD data_marked.

    zabaputil_cl_bus_mock=>reset( ).
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    ls_ewm-last_guid = 4711.
    zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                    iv_commit = abap_true ).

  ENDMETHOD.

  METHOD called_app_keeps_the_data.

    " what the calling app posted stays: an app opened with a source goes on
    " with the data of the one that opened it
    data_marked( ).

    z2ui5_cl_ui5_test=>start( NEW ltd_app( zcerp_cl_99_app_source=>c_demo ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4711
                                        act = zabaputil_cl_bus_mock=>ewm_get( )-last_guid ).

  ENDMETHOD.

  METHOD app_may_begin_anew.

    " an app that redefines begins_anew( ) - the scanner app - starts on the
    " initial sample data although another app gave it the source
    data_marked( ).

    z2ui5_cl_ui5_test=>start( NEW ltd_app( source = zcerp_cl_99_app_source=>c_demo
                                           always = abap_true ) ).

    cl_abap_unit_assert=>assert_differs( exp = 4711
                                         act = zabaputil_cl_bus_mock=>ewm_get( )-last_guid ).

  ENDMETHOD.

  METHOD demo_begins_on_fresh_data.

    DATA lo_app TYPE REF TO ltd_app.

    data_marked( ).
    DATA(lo_test) = z2ui5_cl_ui5_test=>start( NEW ltd_app( `` ) ).
    lo_app ?= lo_test->app( ).
    cl_abap_unit_assert=>assert_true( lo_app->demo ).
    cl_abap_unit_assert=>assert_differs( exp = 4711
                                        act = zabaputil_cl_bus_mock=>ewm_get( )-last_guid ).

    lo_test->event( `DEMO` ).
    lo_app ?= lo_test->app( ).
    cl_abap_unit_assert=>assert_true( lo_app->demo ).
    cl_abap_unit_assert=>assert_differs( exp = 4711
                                         act = zabaputil_cl_bus_mock=>ewm_get( )-last_guid ).

    " the next roundtrip stays on the sample data
    lo_test->event( `ANY` ).
    lo_app ?= lo_test->app( ).
    cl_abap_unit_assert=>assert_true( lo_app->simulated ).
    cl_abap_unit_assert=>assert_true( lo_app->demo ).

  ENDMETHOD.

  METHOD start_values.

    DATA lo_app TYPE REF TO ltd_app.

    " on the sample data: the value of the mock and the parameter of the test data
    lo_app ?= z2ui5_cl_ui5_test=>start( NEW ltd_app( zcerp_cl_99_app_source=>c_demo ) )->app( ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_bus_mock=>sample_start( `EWM_LIFT_STORAGE_TYPE` )
                                        act = lo_app->start ).
    cl_abap_unit_assert=>assert_not_initial( lo_app->start ).
    cl_abap_unit_assert=>assert_equals( exp = |{ zabaputil_cl_bus_mock=>c_ewm_lgnum }|
                                        act = lo_app->lgnum ).
    " the rows of the mock, field by field into the rows of the app
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_app->lines ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lo_app->lines[ 2 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lo_app->lines[ 2 ]-quantity ).
    " another app opened from it works on the sample data as well
    cl_abap_unit_assert=>assert_equals( exp = `?app_start=zcerp_cl_sd_dlv_app&delivery=80012008&source=demo`
                                        act = lo_app->url ).
    lo_app ?= z2ui5_cl_ui5_test=>start( NEW ltd_app( `live` ) )->app( ).
    cl_abap_unit_assert=>assert_true( lo_app->demo ).
    cl_abap_unit_assert=>assert_true( lo_app->simulated ).

  ENDMETHOD.

ENDCLASS.
