" What the delivery rework makes of what the user typed and of the messages
" of a posting, under ABAP Unit. The screen itself is run on the test
" backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS quantities     FOR TESTING RAISING cx_static_check.
    METHODS no_quantities  FOR TESTING RAISING cx_static_check.
    METHODS words          FOR TESTING RAISING cx_static_check.
    METHODS severity       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD quantities.

    zcerp_cl_sd_dlv_app=>quantity_parse( EXPORTING text  = ` 12,5 `
                                         IMPORTING value = DATA(lv_value)
                                                   valid = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lv_value ).

    zcerp_cl_sd_dlv_app=>quantity_parse( EXPORTING text  = `12.5`
                                         IMPORTING value = lv_value
                                                   valid = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lv_value ).

    zcerp_cl_sd_dlv_app=>quantity_parse( EXPORTING text  = `1.000,25`
                                         IMPORTING value = lv_value
                                                   valid = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '1000.25'
                                        act = lv_value ).

    zcerp_cl_sd_dlv_app=>quantity_parse( EXPORTING text  = `410`
                                         IMPORTING value = lv_value
                                                   valid = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = 410
                                        act = lv_value ).

  ENDMETHOD.

  METHOD no_quantities.

    LOOP AT VALUE string_table( ( `` ) ( `abc` ) ( `1,2.3.4` ) ( `-4` ) ( `.` ) ) INTO DATA(lv_text).
      zcerp_cl_sd_dlv_app=>quantity_parse( EXPORTING text  = lv_text
                                           IMPORTING valid = DATA(lv_valid) ).
      cl_abap_unit_assert=>assert_false( act = lv_valid
                                         msg = |{ lv_text } is no quantity| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD words.

    cl_abap_unit_assert=>assert_equals( exp = `Goods issue posted`
                                        act = zcerp_cl_sd_dlv_app=>gi_text_of( `C` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Without goods issue`
                                        act = zcerp_cl_sd_dlv_app=>gi_text_of( `A` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Goods issue unknown`
                                        act = zcerp_cl_sd_dlv_app=>gi_text_of( `` ) ).

  ENDMETHOD.

  METHOD severity.

    cl_abap_unit_assert=>assert_equals(
        exp = `Error`
        act = zcerp_cl_sd_dlv_app=>result_type_of( VALUE #( ( type = `Success` ) ( type = `Error` ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Success`
        act = zcerp_cl_sd_dlv_app=>result_type_of( VALUE #( ( type = `Information` ) ( type = `Success` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Information`
                                        act = zcerp_cl_sd_dlv_app=>result_type_of( VALUE #( ) ) ).

  ENDMETHOD.

ENDCLASS.
