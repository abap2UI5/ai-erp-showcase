"! <p class="shorttext synchronized" lang="en">Structure of technical objects - the equipments of the system</p>
"!
"! Reads and creates equipments through business-api: zabaputil_if_bus_pm_equi
"! =>read, and =>create with the installation in the superior equipment
"! (is_install, as BAPI_EQUI_CREATE takes it in DATA_INSTALL). Without a
"! system (source=demo, and the unit tests) the same calls are answered by
"! the mock of business-api.
CLASS zcerp_cl_pm_str_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_str_source.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " where a new equipment is installed, as BAPI_ITOB_EQ_INSTALL names it
    TYPES:
      BEGIN OF ty_s_install,
        supequi TYPE c LENGTH 18,
      END OF ty_s_install.

ENDCLASS.


CLASS zcerp_cl_pm_str_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_str_source~equipment_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: equipment, messages.

    DATA(lv_number) = to_upper( condense( number ) ).
    IF lv_number IS INITIAL.
      INSERT `Please enter an equipment.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_equnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_number
                                                                    iv_length = 18 ).
    zabaputil_cl_bus_factory=>pm_equi( )->read( EXPORTING iv_equnr    = lv_equnr
                                                IMPORTING es_general  = DATA(ls_general)
                                                          es_specific = DATA(ls_specific)
                                                          ev_is_error = lv_error
                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    equipment = VALUE #( equipment = zabaputil_cl_util_util_context=>conv_alpha_out( lv_equnr )
                         text      = ls_general-descript
                         type      = ls_general-objecttype
                         plant     = ls_general-maintplant
                         funct_loc = ls_specific-read_floc
                         superior  = zabaputil_cl_util_util_context=>conv_alpha_out( CONV string( ls_specific-read_supeq ) ) ).

  ENDMETHOD.

  METHOD zcerp_if_pm_str_source~equipment_create.

    CLEAR: equipment, is_error, messages.

    zabaputil_cl_bus_factory=>pm_equi( )->create(
      EXPORTING is_general  = VALUE zabaputil_if_bus_pm_equi=>ty_s_itob( descript   = new-text
                                                                         objecttype = new-type
                                                                         maintplant = new-plant
                                                                         planplant  = new-plant )
                is_specific = VALUE zabaputil_if_bus_pm_equi=>ty_s_itob_eq_only( equicatgry = 'M' )
                is_install  = VALUE ty_s_install( supequi = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = new-superior
                                                                                                          iv_length = 18 ) )
                iv_date     = zabaputil_cl_util_util_context=>time_get_user_now( )-date
                iv_commit   = abap_true
      IMPORTING ev_equnr    = DATA(lv_equnr)
                ev_is_error = is_error
                et_bapiret  = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      equipment = zabaputil_cl_util_util_context=>conv_alpha_out( lv_equnr ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
