"! <p class="shorttext synchronized" lang="en">Record measurements - the measuring points of the system</p>
"!
"! Reads and posts through business-api:
"! <ul>
"! <li>the equipment: zabaputil_if_bus_pm_equi=>read</li>
"! <li>its measuring points: zabaputil_if_bus_pm_measure=>read_points_list
"! by the object number IE + equipment, each with its last reading
"! (read_last)</li>
"! <li>a reading: zabaputil_if_bus_pm_measure=>create, the value written
"! with the decimal character of the user, as the function module wants
"! it</li>
"! </ul>
"! Without a system (source=demo, and the unit tests) the same calls are
"! answered by the mock of business-api.
CLASS zcerp_cl_pm_meas_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_meas_source.

    "! The reading as the function module takes it: with the decimal
    "! character of the user, no thousands separator
    "! @parameter decimal_format | USR01-DCPFM: X 1,234.5 - else 1.234,5
    CLASS-METHODS value_text
      IMPORTING
        !value          TYPE zcerp_if_pm_meas_source=>ty_value
        decimal_format  TYPE string
      RETURNING
        VALUE(result)   TYPE string.

    "! A unit as the worker reads it: the internal unit of the sample
    "! data (CEL, MMS ...) as its symbol, any other unit as it is
    CLASS-METHODS unit_text
      IMPORTING
        !unit         TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_meas_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_meas_source~equipment_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: equipment, messages.

    DATA(lv_number) = to_upper( condense( number ) ).
    IF lv_number IS INITIAL.
      INSERT `Please scan or enter an equipment.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_equnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_number
                                                                    iv_length = 18 ).
    zabaputil_cl_bus_factory=>pm_equi( )->read( EXPORTING iv_equnr    = lv_equnr
                                                IMPORTING es_general  = DATA(ls_general)
                                                          ev_is_error = lv_error
                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    equipment = VALUE #( equipment = zabaputil_cl_util_util_context=>conv_alpha_out( lv_equnr )
                         text      = ls_general-descript ).

  ENDMETHOD.

  METHOD zcerp_if_pm_meas_source~points_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: points, messages.

    DATA(lv_equnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( equipment ) )
                                                                    iv_length = 18 ).
    DATA(lo_measure) = zabaputil_cl_bus_factory=>pm_measure( ).
    lo_measure->read_points_list( EXPORTING it_mpobj    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = |IE{ lv_equnr }| ) )
                                  IMPORTING et_imptt    = DATA(lt_point)
                                            ev_is_error = lv_error
                                            et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_point BY psort point.

    LOOP AT lt_point INTO DATA(ls_point) WHERE inact IS INITIAL AND lvorm IS INITIAL.
      DATA(ls_out) = VALUE zcerp_if_pm_meas_source=>ty_s_point( point      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_point-point )
                                                                text       = ls_point-pttxt
                                                                unit       = ls_point-mrngu
                                                                unit_text  = unit_text( CONV #( ls_point-mrngu ) )
                                                                decimals   = ls_point-decim
                                                                is_counter = ls_point-indct
                                                                has_min    = ls_point-mrmini
                                                                has_max    = ls_point-mrmaxi ).
      ls_out-min = ls_point-mrmin.
      ls_out-max = ls_point-mrmax.
      lo_measure->read_last( EXPORTING iv_point    = ls_point-point
                             IMPORTING es_imrg     = DATA(ls_last)
                                       ev_is_error = lv_error ).
      IF lv_error = abap_false AND ls_last IS NOT INITIAL.
        ls_out-last_date  = ls_last-idate.
        ls_out-last_by    = ls_last-readr.
        ls_out-last_value = COND #( WHEN ls_point-indct = abap_true THEN ls_last-cntrr ELSE ls_last-recdv ).
      ENDIF.
      INSERT ls_out INTO TABLE points.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_meas_source~reading_post.

    CLEAR: document, is_error, messages.

    " the decimal character of the user master - the sample data take both
    DATA(lv_format) = `X`.
    TRY.
        lv_format = zabaputil_cl_util_util_context=>context_get_user_info( )-decimal_format.
      CATCH cx_root.
        lv_format = `X`.
    ENDTRY.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
    zabaputil_cl_bus_factory=>pm_measure( )->create(
      EXPORTING iv_point    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = point
                                                                             iv_length = 12 )
                iv_value    = value_text( value          = value
                                          decimal_format = lv_format )
                iv_unit     = unit
                iv_date     = ls_now-date
                iv_time     = ls_now-time
                iv_reader   = zcerp_if_pm_meas_source~user( )
                iv_commit   = abap_true
      IMPORTING ev_mdocm    = DATA(lv_mdocm)
                ev_is_error = is_error
                et_bapiret  = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      document = zabaputil_cl_util_util_context=>conv_alpha_out( lv_mdocm ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_pm_meas_source~user.

    result = to_upper( zabaputil_cl_util_util_context=>context_get_user_tech( ) ).

  ENDMETHOD.

  METHOD unit_text.

    result = SWITCH #( to_upper( condense( unit ) )
                       WHEN `CEL` THEN `°C`
                       WHEN `MMS` THEN `mm/s`
                       WHEN `BAR` THEN `bar`
                       WHEN `H`   THEN `h`
                       WHEN `KM`  THEN `km`
                       ELSE condense( unit ) ).

  ENDMETHOD.

  METHOD value_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = value
                                                                          sep_decimal = COND #( WHEN decimal_format = `X` THEN `.` ELSE `,` ) ).

  ENDMETHOD.

ENDCLASS.
