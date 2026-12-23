"! LE-WM for the process "Create transfer requirement", reached through
"! business-api only: zabaputil_if_bus_mm_mat=>read for the base unit,
"! zabaputil_if_bus_wm_tr=>create (L_TR_CREATE) for the requirement,
"! zabaputil_if_bus_wm_to=>create_from_requirement (L_TO_CREATE_TR) for its
"! transfer order. Not confirmed on a system - business-api itself is not.
CLASS zcerp_cl_wm_mob_tr_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_tr_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_wm_mob_tr_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_tr_backend~read_unit.

    zabaputil_cl_bus_factory=>mm_mat( )->read( EXPORTING iv_matnr    = to_upper( condense( iv_material ) )
                                               IMPORTING es_mara     = DATA(ls_mara)
                                                         ev_is_error = DATA(lv_is_error) ).
    IF lv_is_error = abap_false.
      result = condense( ls_mara-meins ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_tr_backend~create.

    CLEAR: ev_requirement, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_tr( )->create( EXPORTING iv_lgnum    = iv_warehouse
                                                          iv_bwlvs    = iv_movement_type
                                                          iv_matnr    = to_upper( condense( iv_material ) )
                                                          iv_werks    = iv_plant
                                                          iv_lgort    = iv_storage_location
                                                          iv_menge    = iv_quantity
                                                          iv_meins    = iv_unit
                                                          iv_nltyp    = iv_dest_type
                                                          iv_nlpla    = iv_dest_bin
                                                          iv_commit   = abap_true
                                                IMPORTING ev_tbnum    = ev_requirement
                                                          ev_is_error = ev_is_error
                                                          et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_requirement.
    ELSE.
      ev_requirement = zabaputil_cl_util_util_context=>conv_alpha_out( ev_requirement ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_tr_backend~create_order.

    CLEAR: ev_order, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_to( )->create_from_requirement(
      EXPORTING iv_lgnum    = iv_warehouse
                iv_tbnum    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_requirement
                                                                             iv_length = 10 )
                iv_commit   = abap_true
      IMPORTING ev_tanum    = ev_order
                ev_is_error = ev_is_error
                et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_order.
    ELSE.
      ev_order = zabaputil_cl_util_util_context=>conv_alpha_out( ev_order ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
