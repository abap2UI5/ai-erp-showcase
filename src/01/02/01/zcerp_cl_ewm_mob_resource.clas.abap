"! The EWM resource of the worker - a thin service over business-api's
"! zabaputil_cl_bus_ewm_rsrc and zabaputil_cl_bus_ewm_who: read a
"! resource, find the resource the current user is logged on to, log on
"! (taking the resource over from another user on request), log off, read
"! the warehouse order assigned to a resource and give it back to its
"! queue. Every message of business-api comes back as text for the worker;
"! nothing raises. Every change commits on success and rolls back on an
"! error (iv_commit = abap_true of business-api).
"!
"! The methods are those of z2ui5_if_mob_resource, which is what the app
"! knows; the aliases keep their short names for a caller of this class.
"!
"! The rows come back in the public types of business-api
"! (zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc, ty_t_rsrc_who); a resource
"! that is not found is an initial row. Not confirmed on a system.
CLASS zcerp_cl_ewm_mob_resource DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_resource.

    ALIASES ty_s_resource FOR z2ui5_if_mob_resource~ty_s_resource.
    ALIASES read FOR z2ui5_if_mob_resource~read.
    ALIASES read_assigned_order FOR z2ui5_if_mob_resource~read_assigned_order.
    ALIASES logoff FOR z2ui5_if_mob_resource~logoff.
    ALIASES logon FOR z2ui5_if_mob_resource~logon.
    ALIASES read_by_user FOR z2ui5_if_mob_resource~read_by_user.
    ALIASES give_back FOR z2ui5_if_mob_resource~give_back.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a resource row of business-api as the app shows it
    METHODS resource_from_row
      IMPORTING
        iv_warehouse  TYPE clike
        is_row        TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc
      RETURNING
        VALUE(result) TYPE ty_s_resource.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_resource IMPLEMENTATION.

  METHOD z2ui5_if_mob_resource~read.

    DATA ls_row     TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: es_resource, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                           iv_rsrc     = iv_resource
                                                 IMPORTING es_resource = ls_row
                                                           ev_is_error = ev_is_error
                                                           et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

    IF ls_row IS INITIAL.
      " "not found" comes as an initial row and a message without type E
      ev_is_error = abap_true.
      IF et_message IS INITIAL.
        INSERT |Resource { iv_resource } not found in warehouse { iv_warehouse }| INTO TABLE et_message.
      ENDIF.
      RETURN.
    ENDIF.
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    es_resource = resource_from_row( iv_warehouse = iv_warehouse
                                     is_row       = ls_row ).
    IF es_resource-resource IS INITIAL.
      es_resource-resource = iv_resource.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_resource~logon.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->logon( EXPORTING iv_lgnum    = iv_warehouse
                                                            iv_rsrc     = iv_resource
                                                            iv_force    = iv_force
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_is_error = ev_is_error
                                                            et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_resource~read_by_user.

    DATA ls_row     TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: es_resource, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_by_user( EXPORTING iv_lgnum    = iv_warehouse
                                                         IMPORTING es_resource = ls_row
                                                                   ev_is_error = ev_is_error
                                                                   et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true OR ls_row IS INITIAL.
      ev_is_error = abap_true.
      RETURN.
    ENDIF.

    es_resource = resource_from_row( iv_warehouse = iv_warehouse
                                     is_row       = ls_row ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_resource~give_back.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_who( )->unassign( EXPORTING iv_lgnum    = iv_warehouse
                                                              iv_who      = iv_warehouse_order
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_is_error = ev_is_error
                                                              et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD resource_from_row.

    result = VALUE #( warehouse = iv_warehouse
                      resource  = condense( is_row-rsrc )
                      type      = condense( is_row-rsrc_type )
                      group     = condense( is_row-rsrc_grp )
                      queue     = condense( is_row-queue )
                      user      = condense( is_row-user_name ) ).
    result-logged_on = xsdbool( result-user IS NOT INITIAL ).
    result-is_mine   = xsdbool( result-logged_on = abap_true AND result-user = zabaputil_cl_util_util_context=>context_get_user_tech( ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_resource~read_assigned_order.

    DATA lt_who     TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc_who.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_warehouse_order, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_assigned_who( EXPORTING iv_lgnum    = iv_warehouse
                                                                        iv_rsrc     = iv_resource
                                                              IMPORTING et_rsrc_who = lt_who
                                                                        ev_is_error = ev_is_error
                                                                        et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    LOOP AT lt_who INTO DATA(ls_who).
      ev_warehouse_order = condense( ls_who-who ).
      IF ev_warehouse_order IS NOT INITIAL.
        EXIT.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_resource~logoff.

    DATA ls_row     TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA lt_rows    TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    " the module takes resource rows: the row as read( ) returns it. It
    " carries the fields of ty_s_rsrc only - business-api moves them by name
    zabaputil_cl_bus_factory=>ewm_rsrc( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                           iv_rsrc     = iv_resource
                                                 IMPORTING es_resource = ls_row
                                                           ev_is_error = ev_is_error
                                                           et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true OR ls_row IS INITIAL.
      ev_is_error = abap_true.
      et_message  = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    INSERT ls_row INTO TABLE lt_rows.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->logoff( EXPORTING iv_lgnum    = iv_warehouse
                                                             it_data     = lt_rows
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = ev_is_error
                                                             et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

ENDCLASS.
