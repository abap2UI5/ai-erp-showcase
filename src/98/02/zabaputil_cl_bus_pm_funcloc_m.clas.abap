"! Mock of zabaputil_if_bus_pm_funcloc - the functional locations of plant 1000
"! in zabaputil_cl_bus_mock=>pm_get( )
CLASS zabaputil_cl_bus_pm_funcloc_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pm_funcloc.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_pm_funcloc_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_pm_funcloc~read.

    CLEAR: es_general, es_specific, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(lv_tplnr) = to_upper( condense( |{ iv_tplnr }| ) ).
    READ TABLE ls_pm-t_iflot INTO DATA(ls_iflot) WITH KEY tplnr = lv_tplnr.

    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Functional location { lv_tplnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_object) = VALUE #( ls_pm-t_object[ kind = 'F' key = ls_iflot-tplnr ] OPTIONAL ).
      es_general = VALUE #( descript   = ls_object-text
                            objecttype = ls_iflot-eqart
                            maintplant = ls_iflot-iwerk
                            planplant  = ls_iflot-iwerk
                            plangroup  = ls_iflot-ingrp
                            catprofile = ls_iflot-rbnr
                            abcindic   = ls_object-abckz
                            start_from = ls_iflot-erdat
                            read_crdat = ls_iflot-erdat
                            read_crnam = ls_iflot-ernam
                            read_chdat = ls_iflot-aedat
                            read_chnam = ls_iflot-aenam ).
      es_specific = VALUE #( strind    = ls_iflot-tplkz
                             category  = ls_iflot-fltyp
                             supfloc   = ls_iflot-tplma
                             eqinstall = ls_iflot-iequi
                             eqsingle  = ls_iflot-einzl
                             posnr     = ls_iflot-posnr ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_funcloc~read_list.

    CLEAR: et_iflot, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pm_get( )-t_iflot INTO DATA(ls_iflot).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_iflot-tplnr it_range = it_tplnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iflot-fltyp it_range = it_fltyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iflot-tplma it_range = it_tplma ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_iflot-iwerk it_range = it_iwerk ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_iflot it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_iflot INTO TABLE et_iflot.
      IF iv_max_rows > 0 AND lines( et_iflot ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
