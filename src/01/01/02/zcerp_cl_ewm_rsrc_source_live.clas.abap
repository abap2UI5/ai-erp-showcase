"! <p class="shorttext synchronized" lang="en">Resources - the warehouse of the system</p>
"!
"! Reads the resources of an EWM warehouse through business-api:
"! <ul>
"! <li>the resources with their type, group, user and queue
"! (zabaputil_if_bus_ewm_rsrc=>read_list on /SCWM/RSRC)</li>
"! <li>the warehouse orders of each resource somebody is logged on to
"! (zabaputil_if_bus_ewm_rsrc=>read_assigned_who)</li>
"! <li>what each resource did in the last c_lookback_hours hours
"! (zabaputil_if_bus_ewm_rsrc=>read_activity on the confirmed warehouse
"! tasks): the bin and the time of its last task, the tasks of the last
"! hour as its rate</li>
"! <li>the bins of the storage types the resources were last in, with their
"! coordinates (zabaputil_if_bus_ewm_bin=>read_list on /SCWM/LAGP)</li>
"! </ul>
"! A resource is logged off with zabaputil_if_bus_ewm_rsrc=>logoff,
"! posted at once - not a resource nobody is logged on to.
"!
"! The rows come in the public types of business-api (ty_t_rsrc,
"! ty_t_rsrc_who, ty_t_rsrc_activity, ty_t_lagp). Which resource a confirmed
"! task belongs to is business-api's to say: the one it names, else the one
"! of the user who confirmed it.
CLASS zcerp_cl_ewm_rsrc_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_rsrc_source.

    "! Confirmed tasks are read for that many hours back - about a shift
    CONSTANTS c_lookback_hours TYPE i VALUE 8.
    "! At most that many resources, confirmed tasks and bins are read
    CONSTANTS c_max_resources TYPE i VALUE 1000.
    CONSTANTS c_max_tasks TYPE i VALUE 5000.
    CONSTANTS c_max_bins TYPE i VALUE 2000.

    "! Lays what the resources did on them: the bin of the last task and
    "! the minutes since, the tasks of the last hour as the rate.
    "! @parameter now | the time the minutes are counted to
    CLASS-METHODS activity_set
      IMPORTING
        activity  TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc_activity
        now       TYPE timestampl
      CHANGING
        resources TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource.

  PROTECTED SECTION.

    "! What the resources did since a time
    METHODS activity_read
      IMPORTING
        warehouse TYPE string
        since     TYPE timestampl
      EXPORTING
        activity  TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc_activity
        messages  TYPE string_table.

    "! The warehouse orders assigned to a resource
    METHODS orders_read
      IMPORTING
        warehouse     TYPE string
        resource      TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_rsrc_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_rsrc_source~resources_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: resources, is_error, messages.

    IF warehouse IS INITIAL.
      is_error = abap_true.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_list( EXPORTING iv_lgnum    = warehouse
                                                                iv_max_rows = c_max_resources
                                                      IMPORTING et_data     = DATA(lt_rsrc)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_rsrc INTO DATA(ls_rsrc).
      DATA(ls_resource) = VALUE zcerp_if_ewm_rsrc_source=>ty_s_resource(
          resource = condense( ls_rsrc-rsrc )
          type     = condense( ls_rsrc-rsrc_type )
          group    = condense( ls_rsrc-rsrc_grp )
          queue    = condense( ls_rsrc-queue )
          user     = condense( ls_rsrc-user_name ) ).
      " the orders: only where somebody works with the resource
      IF ls_resource-user IS NOT INITIAL.
        ls_resource-orders = orders_read( warehouse = warehouse
                                          resource  = ls_resource-resource ).
      ENDIF.
      INSERT ls_resource INTO TABLE resources.
    ENDLOOP.
    IF lines( resources ) >= c_max_resources.
      INSERT |There are more than { c_max_resources } resources - the list is incomplete.| INTO TABLE messages.
    ENDIF.

    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    activity_read( EXPORTING warehouse = warehouse
                             since     = zabaputil_cl_util_util_context=>time_subtract_seconds(
                                             time    = lv_now
                                             seconds = c_lookback_hours * 3600 )
                   IMPORTING activity  = DATA(lt_activity)
                             messages  = DATA(lt_message) ).
    INSERT LINES OF lt_message INTO TABLE messages.

    activity_set( EXPORTING activity  = lt_activity
                            now       = lv_now
                  CHANGING  resources = resources ).

  ENDMETHOD.

  METHOD orders_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_assigned_who( EXPORTING iv_lgnum    = warehouse
                                                                        iv_rsrc     = resource
                                                              IMPORTING et_rsrc_who = DATA(lt_who)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      RETURN.
    ENDIF.

    LOOP AT lt_who INTO DATA(ls_who).
      DATA(lv_who) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_who-who ).
      IF lv_who IS NOT INITIAL AND NOT line_exists( result[ table_line = lv_who ] ).
        INSERT lv_who INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD activity_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_since   TYPE timestamp.

    CLEAR: activity, messages.

    lv_since = since.
    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_activity( EXPORTING iv_lgnum    = warehouse
                                                                    iv_since    = lv_since
                                                                    iv_max_rows = c_max_tasks
                                                          IMPORTING et_activity = activity
                                                                    ev_is_error = lv_error
                                                                    et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      INSERT `The confirmed warehouse tasks could not be read - no last bin.` INTO TABLE messages.
      CLEAR activity.
    ENDIF.

  ENDMETHOD.

  METHOD activity_set.

    LOOP AT resources ASSIGNING FIELD-SYMBOL(<ls_resource>).
      LOOP AT activity INTO DATA(ls_activity) WHERE rsrc = <ls_resource>-resource.
        <ls_resource>-tasks_hour = ls_activity-tasks_hour.
        IF ls_activity-lgpla IS INITIAL OR ls_activity-confirmed_at IS INITIAL.
          CONTINUE.
        ENDIF.
        <ls_resource>-last_bin     = condense( ls_activity-lgpla ).
        <ls_resource>-last_type    = condense( ls_activity-lgtyp ).
        <ls_resource>-last_minutes = zabaputil_cl_util_util_context=>time_diff_seconds( time_from = CONV timestampl( ls_activity-confirmed_at )
                                                                                        time_to   = now ) DIV 60.
        IF <ls_resource>-last_minutes < 0.
          <ls_resource>-last_minutes = 0.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_rsrc_source~bins_read.

    DATA lt_lgtyp   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: bins, messages.

    IF warehouse IS INITIAL OR storage_types IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT storage_types INTO DATA(lv_type).
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_type ) INTO TABLE lt_lgtyp.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list( EXPORTING iv_lgnum    = warehouse
                                                               it_lgtyp    = lt_lgtyp
                                                               iv_max_rows = c_max_bins
                                                     IMPORTING et_data     = DATA(lt_lagp)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      INSERT `The storage bins could not be read - the hall plan stays empty.` INTO TABLE messages.
      RETURN.
    ENDIF.

    LOOP AT lt_lagp INTO DATA(ls_lagp).
      " the coordinates of the bin, as the travel distance calculation of
      " EWM keeps them - taken as metres
      DATA(ls_bin) = VALUE zcerp_if_ewm_rsrc_source=>ty_s_bin( bin          = condense( ls_lagp-lgpla )
                                                               storage_type = condense( ls_lagp-lgtyp )
                                                               x            = ls_lagp-x_cord
                                                               y            = ls_lagp-y_cord ).
      ls_bin-has_position = xsdbool( ls_bin-x <> 0 OR ls_bin-y <> 0 ).
      INSERT ls_bin INTO TABLE bins.
    ENDLOOP.

    IF lines( bins ) >= c_max_bins.
      INSERT |More than { c_max_bins } storage bins - the hall plan does not show all.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_rsrc_source~logoff.

    DATA lt_rsrc    TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: is_error, messages.

    " the resource as business-api reads it (ty_t_rsrc, the fields of
    " /SCWM/RSRC it mirrors): the log-off takes these rows
    lt_rsrc = VALUE #( ( sign = `I` option = `EQ` low = resource ) ).
    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_list( EXPORTING iv_lgnum    = warehouse
                                                                it_rsrc     = lt_rsrc
                                                                iv_max_rows = 1
                                                      IMPORTING et_data     = DATA(lt_data)
                                                                ev_is_error = is_error
                                                                et_bapiret  = lt_bapiret ).
    IF is_error = abap_true OR lt_data IS INITIAL.
      is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      INSERT |Resource { resource } does not exist in warehouse { warehouse }.| INTO TABLE messages.
      RETURN.
    ENDIF.
    IF lt_data[ 1 ]-user_name IS INITIAL.
      is_error = abap_true.
      INSERT |Nobody is logged on to resource { resource }.| INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->logoff( EXPORTING iv_lgnum    = warehouse
                                                             it_data     = lt_data
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = is_error
                                                             et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT |Logged off from resource { resource }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
