" The process "Enter measurements" under ABAP Unit, driven by the flow of
" the mobile framework: the measuring points are a test double of
" zcerp_if_pm_meas_source, business-api is never called.

CLASS ltd_source DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_meas_source.

    DATA t_point     TYPE zcerp_if_pm_meas_source=>ty_t_point.
    DATA post_error  TYPE abap_bool.
    " what was asked
    DATA point_reads TYPE i.
    DATA posts       TYPE i.
    DATA posted_point TYPE string.
    DATA posted_value TYPE zcerp_if_pm_meas_source=>ty_value.

ENDCLASS.


CLASS ltd_source IMPLEMENTATION.

  METHOD zcerp_if_pm_meas_source~equipment_read.

    CLEAR: equipment, messages.
    CASE zabaputil_cl_util_util_context=>conv_alpha_out( condense( number ) ).
      WHEN `10000101`.
        equipment = VALUE #( equipment = `10000101` text = `Centrifugal pump P-101` ).
      WHEN `10000107`.
        equipment = VALUE #( equipment = `10000107` text = `Belt conveyor F-301` ).
      WHEN `10000102`.
        equipment = VALUE #( equipment = `10000102` text = `Electric motor M-101` ).
      WHEN OTHERS.
        INSERT |Equipment { number } does not exist| INTO TABLE messages.
    ENDCASE.

  ENDMETHOD.

  METHOD zcerp_if_pm_meas_source~points_read.

    CLEAR: points, messages.
    point_reads = point_reads + 1.
    CASE equipment.
      WHEN `10000101`.
        points = VALUE #( ( t_point[ point = `2` ] ) ( t_point[ point = `9` ] ) ).
      WHEN `10000107`.
        points = VALUE #( ( t_point[ point = `11` ] ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD zcerp_if_pm_meas_source~reading_post.

    CLEAR: document, is_error, messages.
    posts = posts + 1.
    IF post_error = abap_true.
      is_error = abap_true.
      INSERT `Measuring point is locked` INTO TABLE messages.
      RETURN.
    ENDIF.
    posted_point = point.
    posted_value = value.
    document = `4711`.
    LOOP AT t_point ASSIGNING FIELD-SYMBOL(<ls_point>) WHERE point = point.
      <ls_point>-last_value = value.
      <ls_point>-last_date  = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
      <ls_point>-last_by    = zcerp_if_pm_meas_source~user( ).
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_meas_source~user.

    result = `READER`.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_meas DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO ltd_source.
    DATA mo_cut    TYPE REF TO zcerp_cl_pm_mob_meas.
    DATA mo_flow   TYPE REF TO z2ui5_cl_mob_flow.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup RAISING z2ui5_cx_mob_error.
    METHODS teardown.

    METHODS scan
      IMPORTING
        iv_value      TYPE string
        iv_kind       TYPE string DEFAULT z2ui5_if_mob_types=>c_kind-unknown
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS describe_process      FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS reading_posted        FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS one_point_no_choice   FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_equipment     FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_points             FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS counter_below_last    FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS out_of_range_asked    FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS posted_once           FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_error            FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS point_by_text         FOR TESTING RAISING cx_static_check.
    METHODS reading_read_in_picture FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_meas IMPLEMENTATION.

  METHOD teardown.

    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

  METHOD setup.

    mo_source = NEW #( ).
    mo_source->t_point = VALUE #(
        ( point = `2` text = `Bearing temperature` unit = `CEL` unit_text = `°C`
          has_min = abap_true min = 20 has_max = abap_true max = 80 last_value = 61 last_date = '20261124' last_by = `REPORTER` )
        ( point = `9` text = `Operating hours` unit = `H` unit_text = `h` is_counter = abap_true
          last_value = 32758 last_date = '20261103' last_by = `REPORTER` )
        ( point = `11` text = `Belt running distance` unit = `KM` unit_text = `km` is_counter = abap_true
          last_value = 88404 last_date = '20261027' ) ).
    mo_cut = NEW #( mo_source ).
    mo_flow = NEW #( io_exit    = z2ui5_cl_mob_exit=>set_instance( )
                     io_process = mo_cut
                     is_profile = mo_cut->z2ui5_if_mob_process~describe( )-s_default_profile ).
    ms_context = VALUE #( warehouse = `1000`
                          process   = zcerp_cl_pm_mob_meas=>c_id ).
    mo_flow->start( CHANGING cs_context = ms_context ).

  ENDMETHOD.

  METHOD scan.

    result = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                              kind    = iv_kind
                                                              value   = iv_value
                                                              raw     = iv_value ) )
                            CHANGING  cs_context = ms_context ).

  ENDMETHOD.

  METHOD describe_process.

    DATA(ls_info) = mo_cut->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_mob_meas=>c_id
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_process_kind-posting
                                        act = ls_info-kind ).
    cl_abap_unit_assert=>assert_false( ls_info-needs_resource ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_mob_meas=>c_step-equipment
                                        act = mo_flow->current_step( ms_context )-id ).

  ENDMETHOD.

  METHOD reading_read_in_picture.

    scan( `10000101` ).
    scan( `9` ).

    " the text recognition reads the meter with its label: the lines go in
    " one after the other until the step takes one, as the app feeds them
    DATA(lt_entry) = z2ui5_cl_mob_feed=>of_text( |OPERATING HOURS{ cl_abap_char_utilities=>newline }| &&
                                                 | 0033102 { cl_abap_char_utilities=>newline }h| ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_entry ) ).
    DATA(lv_taken) = 0.
    LOOP AT lt_entry INTO DATA(ls_entry).
      IF scan( ls_entry-value )-status = z2ui5_if_mob_types=>c_flow_status-accepted.
        lv_taken = sy-tabix.
        EXIT.
      ENDIF.
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_taken ).
    cl_abap_unit_assert=>assert_equals( exp = `33102`
                                        act = zcerp_cl_pm_mob_meas=>value_of( is_context = ms_context
                                                                              iv_object  = zcerp_cl_pm_mob_meas=>c_object-reading ) ).
    cl_abap_unit_assert=>assert_true( mo_flow->is_complete( ms_context ) ).

  ENDMETHOD.

  METHOD reading_posted.

    DATA(ls_result) = scan( `10000101` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = ls_result-status ).
    " two points: choose one, the instruction lists them
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_mob_meas=>c_step-point
                                        act = ls_result-s_step-id ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*9 Operating hours (32758 h)*`
                                         act = ls_result-s_step-instruction ).

    ls_result = scan( `9` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_mob_meas=>c_step-reading
                                        act = ls_result-s_step-id ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Counter reading Operating hours in h*last 32758 h on 03.11.2026`
                                         act = ls_result-s_step-instruction ).

    ls_result = scan( iv_value = `33102`
                      iv_kind  = z2ui5_if_mob_types=>c_kind-quantity ).
    cl_abap_unit_assert=>assert_true( ls_result-complete ).

    DATA(ls_post) = mo_cut->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `9`
                                        act = mo_source->posted_point ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_meas_source=>ty_value( 33102 )
                                        act = mo_source->posted_value ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Operating hours: 33102 h recorded, measurement document 4711.`
                                         act = ls_post-t_message[ 1 ] ).
    " the points with their readings, and the way on to the next one
    DATA(ls_link) = ls_post-t_display[ lines( ls_post-t_display ) ].
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = ls_link-link_value ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_post-t_display ) ).

  ENDMETHOD.

  METHOD one_point_no_choice.

    DATA(ls_result) = scan( `10000107` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_mob_meas=>c_step-reading
                                        act = ls_result-s_step-id ).
    ls_result = scan( iv_value = `88950`
                      iv_kind  = z2ui5_if_mob_types=>c_kind-quantity ).
    cl_abap_unit_assert=>assert_true( ls_result-complete ).
    mo_cut->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = `11`
                                        act = mo_source->posted_point ).

  ENDMETHOD.

  METHOD unknown_equipment.

    DATA(ls_result) = scan( `4711` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*4711*`
                                         act = ls_result-message ).

  ENDMETHOD.

  METHOD no_points.

    DATA(ls_result) = scan( `10000102` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*no active measuring points*`
                                         act = ls_result-message ).

  ENDMETHOD.

  METHOD counter_below_last.

    scan( `10000101` ).
    scan( `Operating hours` ).
    DATA(ls_result) = scan( iv_value = `32000`
                            iv_kind  = z2ui5_if_mob_types=>c_kind-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Counter reading 32000 is lower than the last one*`
                                         act = ls_result-message ).
    " no number
    ls_result = scan( `much` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_result-status ).

  ENDMETHOD.

  METHOD out_of_range_asked.

    scan( `10000101` ).
    scan( `2` ).
    DATA(ls_result) = scan( iv_value = `86,5` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-question
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `86,5 °C is outside the range 20 to 80 °C*`
                                         act = ls_result-message ).

    " no: refused, measure again
    ls_result = mo_flow->answer( EXPORTING iv_confirmed = abap_false
                                 CHANGING  cs_context   = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_false( mo_flow->is_complete( ms_context ) ).

    " yes: taken as it is
    scan( iv_value = `86,5` ).
    ls_result = mo_flow->answer( EXPORTING iv_confirmed = abap_true
                                 CHANGING  cs_context   = ms_context ).
    cl_abap_unit_assert=>assert_true( ls_result-complete ).
    cl_abap_unit_assert=>assert_equals( exp = `86.5`
                                        act = zcerp_cl_pm_mob_meas=>value_of( is_context = ms_context
                                                                              iv_object  = zcerp_cl_pm_mob_meas=>c_object-reading ) ).
    mo_cut->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_meas_source=>ty_value( '86.5' )
                                        act = mo_source->posted_value ).

  ENDMETHOD.

  METHOD posted_once.

    scan( `10000107` ).
    scan( iv_value = `88950`
          iv_kind  = z2ui5_if_mob_types=>c_kind-quantity ).
    mo_cut->z2ui5_if_mob_process~post( ms_context ).
    " the same context once more, as after a lost answer: not posted again
    DATA(lo_again) = NEW zcerp_cl_pm_mob_meas( mo_source ).
    DATA(ls_post) = lo_again->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_source->posts ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*already recorded*`
                                         act = ls_post-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD post_error.

    mo_source->post_error = abap_true.
    scan( `10000107` ).
    scan( iv_value = `88950`
          iv_kind  = z2ui5_if_mob_types=>c_kind-quantity ).
    DATA(ls_post) = mo_cut->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_true( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Measuring point is locked`
                                        act = ls_post-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD point_by_text.

    DATA(lt_point) = VALUE zcerp_if_pm_meas_source=>ty_t_point( ( point = `1` text = `Vibration bearing drive end` )
                                                                ( point = `2` text = `Bearing temperature` )
                                                                ( point = `9` text = `Operating hours` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `9`
                                        act = zcerp_cl_pm_mob_meas_step=>point_find( it_point = lt_point
                                                                                     iv_value = `000000000009` )-point ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = zcerp_cl_pm_mob_meas_step=>point_find( it_point = lt_point
                                                                                     iv_value = `bearing temperature` )-point ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = zcerp_cl_pm_mob_meas_step=>point_find( it_point = lt_point
                                                                                     iv_value = `vibration` )-point ).
    " in two texts: not unique
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_mob_meas_step=>point_find( it_point = lt_point
                                                                                iv_value = `bearing` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_mob_meas_step=>point_find( it_point = lt_point
                                                                                iv_value = `5` ) ).

  ENDMETHOD.

ENDCLASS.
