"! Mock of zabaputil_if_bus_pm_equi - the equipments of plant 1000 in
"! zabaputil_cl_bus_mock=>pm_get( ). A new equipment takes the next number after
"! the sample and is installed below the functional location or the superior
"! equipment it is given; a change takes what its X structures flag of the
"! descriptions, the manufacturer data and the serial number. The consumption of
"! a fleet object is not mocked.
CLASS zabaputil_cl_bus_pm_equi_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pm_equi.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A field of a structure handed in, by its name - initial when it has none
    CLASS-METHODS field
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! An equipment of the sample, with its leading zeros - initial when there is none
    CLASS-METHODS equnr_find
      IMPORTING
        is_pm         TYPE zabaputil_cl_bus_mock=>ty_s_pm
        iv_equnr      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_pm_equi=>ty_s_equi-equnr.

ENDCLASS.


CLASS zabaputil_cl_bus_pm_equi_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_pm_equi~create.

    DATA lv_equnr TYPE zabaputil_if_bus_pm_equi=>ty_s_equi-equnr.

    CLEAR: ev_equnr, ev_is_error, et_bapiret.

    DATA(ls_pm)     = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(lv_text)   = field( is_row  = is_general
                             iv_name = `DESCRIPT` ).
    DATA lv_floc  TYPE string.
    DATA lv_supeq TYPE string.
    IF is_install IS SUPPLIED.
      lv_floc  = to_upper( field( is_row  = is_install
                                  iv_name = `FUNCLOC` ) ).
      lv_supeq = field( is_row  = is_install
                        iv_name = `SUPEQUI` ).
    ENDIF.
    DATA(lv_super)  = equnr_find( is_pm    = ls_pm
                                  iv_equnr = lv_supeq ).
    DATA(ls_parent) = VALUE #( ls_pm-t_object[ kind = 'E' key = lv_super ] OPTIONAL ).

    IF iv_equnr IS NOT INITIAL.
      lv_equnr = |{ zabaputil_cl_bus_mock=>plain( iv_equnr ) WIDTH = 18 ALIGN = RIGHT PAD = '0' }|.
    ENDIF.

    IF lv_text IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a description`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_equnr IS NOT INITIAL AND equnr_find( is_pm    = ls_pm
                                                   iv_equnr = lv_equnr ) IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Equipment { zabaputil_cl_bus_mock=>plain( lv_equnr ) } exists already|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_supeq IS NOT INITIAL AND lv_super IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Superior equipment { zabaputil_cl_bus_mock=>plain( lv_supeq ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_floc IS NOT INITIAL AND NOT line_exists( ls_pm-t_iflot[ tplnr = lv_floc ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Functional location { lv_floc } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      IF lv_equnr IS INITIAL.
        ls_pm-last_equnr = ls_pm-last_equnr + 1.
        lv_equnr = |{ ls_pm-last_equnr WIDTH = 18 ALIGN = RIGHT PAD = '0' }|.
      ENDIF.
      DATA(lv_plant) = to_upper( field( is_row  = is_general
                                        iv_name = `MAINTPLANT` ) ).
      IF lv_plant IS INITIAL.
        lv_plant = to_upper( field( is_row  = is_general
                                    iv_name = `PLANPLANT` ) ).
      ENDIF.
      IF lv_plant IS INITIAL.
        lv_plant = '1000'.
      ENDIF.
      DATA(lv_type) = to_upper( field( is_row  = is_general
                                       iv_name = `OBJECTTYPE` ) ).
      INSERT VALUE #( equnr = lv_equnr
                      erdat = iv_date
                      ernam = sy-uname
                      eqtyp = COND #( WHEN field( is_row = is_specific iv_name = `EQUICATGRY` ) IS NOT INITIAL
                                      THEN to_upper( field( is_row  = is_specific
                                                            iv_name = `EQUICATGRY` ) )
                                      ELSE 'M' )
                      eqart = lv_type
                      herst = field( is_row  = is_general
                                     iv_name = `MANFACTURE` )
                      typbz = field( is_row  = is_general
                                     iv_name = `MANMODEL` )
                      serge = field( is_row  = is_general
                                     iv_name = `MANSERNO` )
                      baujj = field( is_row  = is_general
                                     iv_name = `CONSTYEAR` )
                      baumm = field( is_row  = is_general
                                     iv_name = `CONSTMONTH` )
                      objnr = |IE{ lv_equnr }|
                      matnr = to_upper( field( is_row  = is_specific
                                               iv_name = `MATERIAL` ) )
                      sernr = field( is_row  = is_specific
                                     iv_name = `SERIALNO` )
                      werk  = lv_plant
                      ansdt = iv_date ) INTO TABLE ls_pm-t_equi.
      " installed below its superior equipment, at its location - or at the location given
      INSERT VALUE #( kind  = 'E'
                      key   = lv_equnr
                      text  = lv_text
                      tplnr = COND #( WHEN lv_floc IS NOT INITIAL THEN lv_floc ELSE ls_parent-tplnr )
                      hequi = lv_super
                      arbpl = ls_parent-arbpl
                      abckz = field( is_row  = is_general
                                     iv_name = `ABCINDIC` )
                      rbnr  = COND #( WHEN field( is_row = is_general iv_name = `CATPROFILE` ) IS NOT INITIAL
                                      THEN to_upper( field( is_row  = is_general
                                                            iv_name = `CATPROFILE` ) )
                                      ELSE ls_parent-rbnr ) ) INTO TABLE ls_pm-t_object.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
      ev_equnr = lv_equnr.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Equipment { zabaputil_cl_bus_mock=>plain( lv_equnr ) } created|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_equi~read.

    CLEAR: es_general, es_specific, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(lv_equnr) = zabaputil_cl_bus_mock=>plain( iv_equnr ).
    LOOP AT ls_pm-t_equi INTO DATA(ls_equi).
      IF zabaputil_cl_bus_mock=>plain( ls_equi-equnr ) = lv_equnr.
        DATA(lv_found) = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Equipment { lv_equnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_object) = VALUE #( ls_pm-t_object[ kind = 'E' key = ls_equi-equnr ] OPTIONAL ).
      es_general = VALUE #( descript   = ls_object-text
                            objecttype = ls_equi-eqart
                            inventory  = ls_equi-invnr
                            obj_weight = ls_equi-brgew
                            unit_of_wt = ls_equi-gewei
                            acqdate    = ls_equi-ansdt
                            acquisval  = ls_equi-answt
                            currency   = ls_equi-waers
                            manfacture = ls_equi-herst
                            manserno   = ls_equi-serge
                            manmodel   = ls_equi-typbz
                            constyear  = ls_equi-baujj
                            constmonth = ls_equi-baumm
                            start_from = ls_equi-ansdt
                            maintplant = ls_equi-werk
                            planplant  = ls_equi-werk
                            plangroup  = '100'
                            catprofile = ls_object-rbnr
                            abcindic   = ls_object-abckz
                            read_crdat = ls_equi-erdat
                            read_crnam = ls_equi-ernam
                            read_chdat = ls_equi-aedat
                            read_chnam = ls_equi-aenam ).
      es_specific = VALUE #( material      = ls_equi-matnr
                             material_long = ls_equi-matnr
                             serialno      = ls_equi-sernr
                             equicatgry    = ls_equi-eqtyp
                             techid        = ls_equi-typbz
                             read_floc     = ls_object-tplnr
                             read_supeq    = ls_object-hequi ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_equi~change.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(lv_equnr) = equnr_find( is_pm    = ls_pm
                                 iv_equnr = iv_equnr ).

    IF lv_equnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Equipment { zabaputil_cl_bus_mock=>plain( iv_equnr ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " what is not handed in is not changed
      DATA(lv_general)  = xsdbool( is_general IS SUPPLIED AND is_generalx IS SUPPLIED ).
      DATA(lv_specific) = xsdbool( is_specific IS SUPPLIED AND is_specificx IS SUPPLIED ).
      LOOP AT ls_pm-t_equi ASSIGNING FIELD-SYMBOL(<ls_equi>) WHERE equnr = lv_equnr.
        IF lv_general = abap_true AND field( is_row = is_generalx iv_name = `OBJECTTYPE` ) IS NOT INITIAL.
          <ls_equi>-eqart = to_upper( field( is_row  = is_general
                                             iv_name = `OBJECTTYPE` ) ).
        ENDIF.
        IF lv_general = abap_true AND field( is_row = is_generalx iv_name = `MANFACTURE` ) IS NOT INITIAL.
          <ls_equi>-herst = field( is_row  = is_general
                                   iv_name = `MANFACTURE` ).
        ENDIF.
        IF lv_general = abap_true AND field( is_row = is_generalx iv_name = `MANMODEL` ) IS NOT INITIAL.
          <ls_equi>-typbz = field( is_row  = is_general
                                   iv_name = `MANMODEL` ).
        ENDIF.
        IF lv_general = abap_true AND field( is_row = is_generalx iv_name = `MANSERNO` ) IS NOT INITIAL.
          <ls_equi>-serge = field( is_row  = is_general
                                   iv_name = `MANSERNO` ).
        ENDIF.
        IF lv_specific = abap_true AND field( is_row = is_specificx iv_name = `SERIALNO` ) IS NOT INITIAL.
          <ls_equi>-sernr = field( is_row  = is_specific
                                   iv_name = `SERIALNO` ).
        ENDIF.
        IF lv_specific = abap_true AND field( is_row = is_specificx iv_name = `MATERIAL` ) IS NOT INITIAL.
          <ls_equi>-matnr = to_upper( field( is_row  = is_specific
                                             iv_name = `MATERIAL` ) ).
        ENDIF.
        <ls_equi>-aedat = iv_date.
        <ls_equi>-aenam = sy-uname.
      ENDLOOP.
      LOOP AT ls_pm-t_object ASSIGNING FIELD-SYMBOL(<ls_object>) WHERE kind = 'E' AND key = lv_equnr.
        IF lv_general = abap_true AND field( is_row = is_generalx iv_name = `DESCRIPT` ) IS NOT INITIAL.
          <ls_object>-text = field( is_row  = is_general
                                    iv_name = `DESCRIPT` ).
        ENDIF.
        IF lv_general = abap_true AND field( is_row = is_generalx iv_name = `ABCINDIC` ) IS NOT INITIAL.
          <ls_object>-abckz = field( is_row  = is_general
                                     iv_name = `ABCINDIC` ).
        ENDIF.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_equi~update_consumption.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `update_consumption( ) of pm_equi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_equi~read_list.

    CLEAR: et_equi, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pm_get( )-t_equi INTO DATA(ls_equi).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_equi-equnr it_range = it_equnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_equi-eqart it_range = it_eqart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_equi-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_equi-sernr it_range = it_sernr ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_equi it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_equi INTO TABLE et_equi.
      IF iv_max_rows > 0 AND lines( et_equi ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD field.

    result = condense( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val  = is_row
                                                                                comp = to_upper( iv_name ) ) ).

  ENDMETHOD.

  METHOD equnr_find.

    DATA(lv_equnr) = zabaputil_cl_bus_mock=>plain( iv_equnr ).
    IF lv_equnr IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_pm-t_equi INTO DATA(ls_equi).
      IF zabaputil_cl_bus_mock=>plain( ls_equi-equnr ) = lv_equnr.
        result = ls_equi-equnr.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
