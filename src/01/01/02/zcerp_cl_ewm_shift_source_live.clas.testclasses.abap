" The live source of the shift plan against the mock of business-api: the
" resources of the sample warehouse W100 and the plan made up for them,
" which the mock of the table starts with.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.
    METHODS resources_of_w100  FOR TESTING RAISING cx_static_check.
    METHODS users_of_the_system FOR TESTING RAISING cx_static_check.
    METHODS sample_week        FOR TESTING RAISING cx_static_check.
    METHODS saved_in_the_mock  FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse       FOR TESTING RAISING cx_static_check.

    DATA mo_source TYPE REF TO zcerp_if_ewm_shift_source.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_shift_source_live( ).

  ENDMETHOD.

  METHOD resources_of_w100.

    mo_source->resources_read( EXPORTING warehouse = `w100`
                               IMPORTING resources = DATA(lt_resource)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( xsdbool( lines( lt_resource ) > 5 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `USER99`
                                        act = lt_resource[ resource = `FORK2` ]-user ).

  ENDMETHOD.

  METHOD users_of_the_system.

    mo_source->users_read( IMPORTING users    = DATA(lt_user)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " every user, also those logged on to no resource
    cl_abap_unit_assert=>assert_equals( exp = `User 10`
                                        act = lt_user[ user = `WORKER06` ]-name ).
    cl_abap_unit_assert=>assert_equals( exp = `User 99`
                                        act = lt_user[ user = `USER99` ]-name ).

  ENDMETHOD.

  METHOD sample_week.

    " the current week, Monday to Sunday
    DATA(lv_monday) = zcerp_cl_ewm_shift_source_live=>monday_of( zabaputil_cl_util_util_context=>time_get_user_now( )-date ).
    mo_source->shifts_read( EXPORTING warehouse = `W100`
                                      from      = lv_monday
                                      to        = CONV d( lv_monday + 6 )
                            IMPORTING shifts    = DATA(lt_shift)
                                      messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_shift ).
    " Sunday is free
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_shift[ day = CONV d( lv_monday + 6 ) ] ) ) ).
    " the plan made up has the conflict on Wednesday it promises
    DATA(lt_plan) = VALUE zcerp_cl_ewm_shift_app=>ty_t_plan( FOR s IN lt_shift INDEX INTO i
                                                             ( key = |E{ i }| day = s-day shift = s-shift
                                                               resource = s-resource user = s-user ) ).
    DATA(lt_conflict) = zcerp_cl_ewm_shift_app=>conflicts_of( lt_plan ).
    cl_abap_unit_assert=>assert_not_initial( lt_conflict ).
    DATA(lv_wednesday) = abap_false.
    LOOP AT lt_conflict INTO DATA(ls_conflict).
      DATA(lv_day) = lt_plan[ key = ls_conflict-key ]-day.
      " Wednesday and the day around it - never Saturday after the week
      cl_abap_unit_assert=>assert_true( xsdbool( lv_day >= CONV d( lv_monday + 1 ) AND lv_day <= CONV d( lv_monday + 3 ) ) ).
      IF lv_day = CONV d( lv_monday + 2 ).
        lv_wednesday = abap_true.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_true( lv_wednesday ).

  ENDMETHOD.

  METHOD saved_in_the_mock.

    mo_source->shifts_save( EXPORTING warehouse = `W100`
                                      from      = '20261130'
                                      to        = '20261206'
                                      shifts    = VALUE #( ( day = '20261201' shift = `F` resource = `FS01` user = `WORKER01` ) )
                            IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->shifts_read( EXPORTING warehouse = `W100`
                                      from      = '20261130'
                                      to        = '20261206'
                            IMPORTING shifts    = DATA(lt_shift) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_shift ) ).

    " a week far off has no plan made up
    mo_source->shifts_read( EXPORTING warehouse = `W100`
                                      from      = '20200106'
                                      to        = '20200112'
                            IMPORTING shifts    = lt_shift ).
    cl_abap_unit_assert=>assert_initial( lt_shift ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->resources_read( EXPORTING warehouse = ``
                               IMPORTING messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
