"! <p class="shorttext synchronized" lang="en">Estimate counter readings - the counters of the system</p>
"!
"! Reads and posts through business-api:
"! <ul>
"! <li>the counters: zabaputil_if_bus_pm_measure=>read_points_list with
"! the counter indicator, the last reading of each (read_last) and the
"! equipment it measures (zabaputil_if_bus_pm_equi=>read, object number
"! IE + equipment)</li>
"! <li>the history: read_documents_list since a date, without cancelled
"! documents and without the estimates (text c_estimate_text)</li>
"! <li>an estimate: zabaputil_if_bus_pm_measure=>create on the key date
"! with the text c_estimate_text</li>
"! </ul>
"! Without a system (source=demo, and the unit tests) the same calls are
"! answered by the mock of business-api.
CLASS zcerp_cl_pm_est_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_est_source.

    "! The text of a measurement document that marks it as an estimate
    CONSTANTS c_estimate_text TYPE string VALUE `Estimated`.
    "! At most that many points and documents are read
    CONSTANTS c_max_rows TYPE i VALUE 1000.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_est_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_est_source~counters_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: counters, messages.

    DATA(lo_measure) = zabaputil_cl_bus_factory=>pm_measure( ).
    lo_measure->read_points_list( EXPORTING it_selopt   = VALUE #( ( name    = `INDCT`
                                                                     t_range = VALUE #( ( sign = `I` option = `EQ` low = `X` ) ) ) )
                                            iv_max_rows = c_max_rows
                                  IMPORTING et_imptt    = DATA(lt_point)
                                            ev_is_error = lv_error
                                            et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DATA(lo_equi) = zabaputil_cl_bus_factory=>pm_equi( ).
    LOOP AT lt_point INTO DATA(ls_point) WHERE indct = abap_true AND inact IS INITIAL AND lvorm IS INITIAL.
      DATA(ls_counter) = VALUE zcerp_if_pm_est_source=>ty_s_counter(
                                   point     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_point-point )
                                   text      = ls_point-pttxt
                                   unit      = ls_point-mrngu
                                   unit_text = zcerp_cl_pm_meas_source_live=>unit_text( CONV #( ls_point-mrngu ) )
                                   decimals  = ls_point-decim ).
      IF ls_point-mpobj(2) = `IE`.
        DATA(lv_equnr) = CONV string( ls_point-mpobj+2 ).
        ls_counter-equipment = zabaputil_cl_util_util_context=>conv_alpha_out( lv_equnr ).
        lo_equi->read( EXPORTING iv_equnr    = lv_equnr
                       IMPORTING es_general  = DATA(ls_general)
                                 ev_is_error = lv_error ).
        IF lv_error = abap_false.
          ls_counter-equipment_text = ls_general-descript.
        ENDIF.
      ENDIF.
      lo_measure->read_last( EXPORTING iv_point    = ls_point-point
                             IMPORTING es_imrg     = DATA(ls_last)
                                       ev_is_error = lv_error ).
      IF lv_error = abap_false AND ls_last IS NOT INITIAL.
        ls_counter-last_date  = ls_last-idate.
        ls_counter-last_value = ls_last-cntrr.
      ENDIF.
      INSERT ls_counter INTO TABLE counters.
    ENDLOOP.
    SORT counters BY equipment point.

  ENDMETHOD.

  METHOD zcerp_if_pm_est_source~readings_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: readings, messages.

    DATA(lv_point) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = point
                                                                    iv_length = 12 ).
    zabaputil_cl_bus_factory=>pm_measure( )->read_documents_list(
      EXPORTING it_point    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_point ) )
                it_idate    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `GE` low = from ) )
                iv_max_rows = c_max_rows
      IMPORTING et_imrg     = DATA(lt_imrg)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_imrg BY idate itime.

    LOOP AT lt_imrg INTO DATA(ls_imrg) WHERE cancl IS INITIAL AND cntrri = abap_true.
      " an estimate is no base for the next one
      IF ls_imrg-mdtxt = c_estimate_text.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( date  = ls_imrg-idate
                      value = ls_imrg-cntrr ) INTO TABLE readings.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_est_source~estimate_post.

    CLEAR: document, is_error, messages.

    DATA(lv_format) = `X`.
    TRY.
        lv_format = zabaputil_cl_util_util_context=>context_get_user_info( )-decimal_format.
      CATCH cx_root.
        lv_format = `X`.
    ENDTRY.

    zabaputil_cl_bus_factory=>pm_measure( )->create(
      EXPORTING iv_point    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = point
                                                                             iv_length = 12 )
                iv_value    = zcerp_cl_pm_meas_source_live=>value_text( value          = value
                                                                        decimal_format = lv_format )
                iv_unit     = unit
                iv_date     = date
                iv_time     = '120000'
                iv_text     = c_estimate_text
                iv_reader   = to_upper( zabaputil_cl_util_util_context=>context_get_user_tech( ) )
                iv_commit   = abap_true
      IMPORTING ev_mdocm    = DATA(lv_mdocm)
                ev_is_error = is_error
                et_bapiret  = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      document = zabaputil_cl_util_util_context=>conv_alpha_out( lv_mdocm ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
