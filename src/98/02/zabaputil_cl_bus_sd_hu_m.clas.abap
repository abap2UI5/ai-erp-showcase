"! Mock of zabaputil_if_bus_sd_hu
CLASS zabaputil_cl_bus_sd_hu_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_sd_hu.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A handling unit, by its external number
    "! @parameter result | initial: no such handling unit - the message is in ct_bapiret
    METHODS hu_find
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        iv_exidv      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp.

    "! Checks that a handling unit may still be changed: the goods issue of its delivery
    "! is not posted
    METHODS changeable_check
      IMPORTING
        is_sd      TYPE zabaputil_cl_bus_mock=>ty_s_sd
        is_vekp    TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp
      CHANGING
        ct_bapiret TYPE bapirettab.

ENDCLASS.


CLASS zabaputil_cl_bus_sd_hu_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_sd_hu~create.

    CLEAR: ev_exidv, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create( ) of sd_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~read.

    CLEAR: es_header, et_item, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read( ) of sd_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~pack_material.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `pack_material( ) of sd_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~pack_hu.

    DATA ls_vepo  TYPE zabaputil_if_bus_sd_hu=>ty_s_vepo.
    DATA lv_venum TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp-venum.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_upper) = hu_find( EXPORTING is_sd      = ls_sd
                                        iv_exidv   = iv_exidv
                              CHANGING  ct_bapiret = et_bapiret ).
    DATA(ls_lower) = hu_find( EXPORTING is_sd      = ls_sd
                                        iv_exidv   = iv_exidv_sub
                              CHANGING  ct_bapiret = et_bapiret ).
    changeable_check( EXPORTING is_sd      = ls_sd
                                is_vekp    = ls_upper
                      CHANGING  ct_bapiret = et_bapiret ).
    IF ls_upper IS NOT INITIAL AND ls_lower IS NOT INITIAL.
      IF ls_lower-uevel CN '0 '.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_lower-exidv ) } lies in another handling unit already|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        " not into itself, nor into one that lies in it
        lv_venum = ls_upper-venum.
        WHILE lv_venum CN '0 '.
          IF lv_venum = ls_lower-venum.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_lower-exidv ) } cannot be packed into itself|
              CHANGING  ct_bapiret = et_bapiret ).
            EXIT.
          ENDIF.
          READ TABLE ls_sd-t_vekp INTO DATA(ls_next) WITH KEY venum = lv_venum.
          lv_venum = ls_next-uevel.
        ENDWHILE.
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vekp ASSIGNING FIELD-SYMBOL(<ls_vekp>) WHERE venum = ls_lower-venum.
        <ls_vekp>-uevel = ls_upper-venum.
      ENDLOOP.
      LOOP AT ls_sd-t_vepo INTO DATA(ls_last) WHERE venum = ls_upper-venum.
        IF ls_last-vepos > ls_vepo-vepos.
          ls_vepo-vepos = ls_last-vepos.
        ENDIF.
      ENDLOOP.
      ls_vepo-venum = ls_upper-venum.
      ls_vepo-vepos = ls_vepo-vepos + 1.
      ls_vepo-velin = '3'.
      ls_vepo-unvel = ls_lower-venum.
      ls_vepo-vemng = 1.
      INSERT ls_vepo INTO TABLE ls_sd-t_vepo.
      zabaputil_cl_bus_mock=>sd_hu_weigh( EXPORTING iv_venum = ls_upper-venum
                                          CHANGING  cs_sd    = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~unpack_material.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `unpack_material( ) of sd_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~unpack_hu.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_upper) = hu_find( EXPORTING is_sd      = ls_sd
                                        iv_exidv   = iv_exidv
                              CHANGING  ct_bapiret = et_bapiret ).
    DATA(ls_lower) = hu_find( EXPORTING is_sd      = ls_sd
                                        iv_exidv   = iv_exidv_sub
                              CHANGING  ct_bapiret = et_bapiret ).
    changeable_check( EXPORTING is_sd      = ls_sd
                                is_vekp    = ls_upper
                      CHANGING  ct_bapiret = et_bapiret ).
    IF ls_upper IS NOT INITIAL AND ls_lower IS NOT INITIAL
        AND NOT line_exists( ls_sd-t_vepo[ venum = ls_upper-venum
                                           velin = '3'
                                           unvel = ls_lower-venum ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_lower-exidv ) } does not lie in { zabaputil_cl_bus_mock=>plain( ls_upper-exidv ) }|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DELETE ls_sd-t_vepo WHERE venum = ls_upper-venum AND velin = '3' AND unvel = ls_lower-venum.
      LOOP AT ls_sd-t_vekp ASSIGNING FIELD-SYMBOL(<ls_vekp>) WHERE venum = ls_lower-venum.
        CLEAR <ls_vekp>-uevel.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_hu_weigh( EXPORTING iv_venum = ls_upper-venum
                                          CHANGING  cs_sd    = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~delete.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_vekp) = hu_find( EXPORTING is_sd      = ls_sd
                                       iv_exidv   = iv_exidv
                             CHANGING  ct_bapiret = et_bapiret ).
    changeable_check( EXPORTING is_sd      = ls_sd
                                is_vekp    = ls_vekp
                      CHANGING  ct_bapiret = et_bapiret ).
    IF ls_vekp IS NOT INITIAL AND line_exists( ls_sd-t_vepo[ venum = ls_vekp-venum ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_vekp-exidv ) } is not empty - unpack it first|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DELETE ls_sd-t_vekp WHERE venum = ls_vekp-venum.
      " out of the one it lies in
      DELETE ls_sd-t_vepo WHERE velin = '3' AND unvel = ls_vekp-venum.
      IF ls_vekp-uevel CN '0 '.
        zabaputil_cl_bus_mock=>sd_hu_weigh( EXPORTING iv_venum = ls_vekp-uevel
                                            CHANGING  cs_sd    = ls_sd ).
      ENDIF.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~read_list.

    CLEAR: et_vekp, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vekp INTO DATA(ls_vekp).
      IF iv_max_rows > 0 AND lines( et_vekp ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-venum
                                             it_range = it_venum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-exidv
                                                 it_range = it_exidv ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-vhilm
                                                 it_range = it_vhilm ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-vpobj
                                                 it_range = it_vpobj ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-vpobjkey
                                                 it_range = it_vpobjkey ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vekp-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vekp
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vekp INTO TABLE et_vekp.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_hu~read_items_list.

    CLEAR: et_vepo, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vepo INTO DATA(ls_vepo).
      IF iv_max_rows > 0 AND lines( et_vepo ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vepo-venum
                                             it_range = it_venum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vepo-vbeln
                                                 it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vepo-posnr
                                                 it_range = it_posnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vepo-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vepo-charg
                                                 it_range = it_charg ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vepo
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vepo INTO TABLE et_vepo.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD hu_find.

    result = zabaputil_cl_bus_mock=>sd_hu_get( is_sd    = is_sd
                                               iv_exidv = iv_exidv ).
    IF result IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_exidv ) } does not exist|
        CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD changeable_check.

    IF is_vekp IS INITIAL OR is_vekp-vpobj <> '01'.
      RETURN.
    ENDIF.
    DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = is_sd
                                                       iv_vbeln = is_vekp-vpobjkey ).
    IF ls_likp-wbstk = 'C'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( is_vekp-exidv ) }: the goods issue of delivery { zabaputil_cl_bus_mock=>plain( ls_likp-vbeln ) } is posted - reverse it first|
        CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
