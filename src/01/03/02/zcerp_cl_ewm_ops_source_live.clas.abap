"! <p class="shorttext synchronized" lang="en">Operations - the warehouse of the system</p>
"!
"! Reads and posts the operations of an EWM warehouse:
"! <ul>
"! <li>the resources with user, queue, warehouse orders and last
"! confirmed task, and the log-off - as the resource monitor reads and
"! posts them (zcerp_cl_ewm_rsrc_source_live, business-api ewm_rsrc)</li>
"! <li>the users of the system with their names
"! (zabaputil_if_bus_ca_user=>read_list)</li>
"! <li>a warehouse order taken away from its resource, back to its queue
"! (zabaputil_if_bus_ewm_who=>unassign, posted at once)</li>
"! <li>the messages to the devices, kept in the table zcerp_ewm_msg -
"! the scanner app of a device fetches them (messages_fetch, through the
"! inbox of zcerp_cl_ewm_mob_host); a push channel (APC/AMC) of the
"! system can announce them</li>
"! </ul>
"! The table of the messages is reached through zabaputil_if_bus_ca_table: in
"! the mock of business-api it starts empty and keeps the messages per user -
"! so the scanner app of the same user fetches them - until the test data of
"! the mock are reset.
"! Not confirmed on a system.
CLASS zcerp_cl_ewm_ops_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_ops_source.

    "! At most that many users and messages are read
    CONSTANTS c_max_rows TYPE i VALUE 1000.
    "! The longest message a device is sent
    CONSTANTS c_max_length TYPE i VALUE 255.

    "! the table of the messages to the devices
    CONSTANTS c_table TYPE string VALUE `ZCERP_EWM_MSG`.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_ewm_msg WITH EMPTY KEY.

    "! The mock of the table starts empty
    CLASS-METHODS sample_register.

    "! The messages of a warehouse, newest first - of one day, when a day is given
    CLASS-METHODS rows_read
      IMPORTING
        iv_lgnum   TYPE clike
        iv_date    TYPE d OPTIONAL
      EXPORTING
        et_row     TYPE ty_t_row
        ev_error   TYPE abap_bool
        et_message TYPE string_table.

    "! A row of the table as a message
    CLASS-METHODS message_of
      IMPORTING
        is_row        TYPE zcerp_ewm_msg
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ops_source=>ty_s_message.
ENDCLASS.


CLASS zcerp_cl_ewm_ops_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_ops_source~resources_read.

    CLEAR: resources, is_error, messages.

    IF warehouse IS INITIAL.
      is_error = abap_true.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    CAST zcerp_if_ewm_rsrc_source( NEW zcerp_cl_ewm_rsrc_source_live( ) )->resources_read(
        EXPORTING warehouse = to_upper( warehouse )
        IMPORTING resources = resources
                  is_error  = is_error
                  messages  = messages ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_ops_source~users_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: users, messages.

    zabaputil_cl_bus_factory=>ca_user( )->read_list( EXPORTING iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_user)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_user INTO DATA(ls_user).
      INSERT VALUE #( user = condense( ls_user-user_name )
                      name = condense( ls_user-fullname ) ) INTO TABLE users.
    ENDLOOP.
    SORT users BY user.

  ENDMETHOD.

  METHOD zcerp_if_ewm_ops_source~logoff.

    CLEAR: is_error, messages.

    CAST zcerp_if_ewm_rsrc_source( NEW zcerp_cl_ewm_rsrc_source_live( ) )->logoff(
        EXPORTING warehouse = to_upper( warehouse )
                  resource  = to_upper( resource )
        IMPORTING is_error  = is_error
                  messages  = messages ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_ops_source~order_unassign.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: is_error, messages.

    IF order IS INITIAL.
      is_error = abap_true.
      INSERT `Please enter a warehouse order.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_who( )->unassign( EXPORTING iv_lgnum    = to_upper( warehouse )
                                                              iv_who      = order
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_is_error = is_error
                                                              et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      INSERT |Warehouse order { order } withdrawn - it is back in its queue.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_ops_source~message_send.

    DATA ls_row TYPE zcerp_ewm_msg.

    CLEAR: is_error, messages.

    DATA(lv_text) = condense( text ).
    IF warehouse IS INITIAL OR lv_text IS INITIAL.
      is_error = abap_true.
      INSERT `Please enter a warehouse number and the text of the message.` INTO TABLE messages.
      RETURN.
    ENDIF.
    IF strlen( lv_text ) > c_max_length.
      is_error = abap_true.
      INSERT |The message is too long - at most { c_max_length } characters.| INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
    DATA(ls_message) = VALUE zcerp_if_ewm_ops_source=>ty_s_message(
        id         = zabaputil_cl_util_util_context=>uuid_get_c32( )
        resource   = to_upper( condense( resource ) )
        text       = lv_text
        created_by = zabaputil_cl_util_util_context=>context_get_user_tech( )
        created_on = ls_now-date
        created_at = ls_now-time ).
    DATA(lv_to) = COND string( WHEN ls_message-resource IS INITIAL
                               THEN `all devices`
                               ELSE |resource { ls_message-resource }| ).

    ls_row = VALUE #( lgnum        = to_upper( warehouse )
                      msg_id       = ls_message-id
                      rsrc         = ls_message-resource
                      msg_text     = ls_message-text
                      created_by   = ls_message-created_by
                      created_date = ls_message-created_on
                      created_time = ls_message-created_at ).
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = c_table
                                                             it_data     = VALUE ty_t_row( ( ls_row ) )
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = is_error ).
    IF is_error = abap_true.
      INSERT `The message could not be stored.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT |Message to { lv_to } stored.| INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_ewm_ops_source~messages_read.

    CLEAR: result, messages.

    rows_read( EXPORTING iv_lgnum   = to_upper( warehouse )
               IMPORTING et_row     = DATA(lt_row)
                         et_message = messages ).
    LOOP AT lt_row INTO DATA(ls_row).
      INSERT message_of( ls_row ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_ops_source~messages_fetch.

    DATA lt_read TYPE ty_t_row.

    CLEAR: result, messages.

    DATA(lv_lgnum) = to_upper( condense( warehouse ) ).
    DATA(lv_rsrc) = to_upper( condense( resource ) ).
    IF lv_lgnum IS INITIAL OR lv_rsrc IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).

    rows_read( EXPORTING iv_lgnum   = lv_lgnum
                         iv_date    = ls_now-date
               IMPORTING et_row     = DATA(lt_day)
                         ev_error   = DATA(lv_error)
                         et_message = messages ).
    IF lv_error = abap_true.
      RETURN.
    ENDIF.

    " fetched now: what nobody had fetched is read from now on
    LOOP AT lt_day INTO DATA(ls_row) WHERE rsrc = lv_rsrc OR rsrc IS INITIAL.
      IF ls_row-read_date IS INITIAL.
        ls_row-read_date = ls_now-date.
        ls_row-read_time = ls_now-time.
        INSERT ls_row INTO TABLE lt_read.
      ENDIF.
      INSERT message_of( ls_row ) INTO TABLE result.
    ENDLOOP.
    IF lt_read IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_table( )->modify( iv_table  = c_table
                                                     it_data   = lt_read
                                                     iv_commit = abap_true ).
    ENDIF.

  ENDMETHOD.

  METHOD rows_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_row, ev_error, et_message.

    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
                                ( name    = `LGNUM`
                                  t_range = VALUE #( ( sign = `I` option = `EQ` low = iv_lgnum ) ) ) ).
    IF iv_date IS NOT INITIAL.
      INSERT VALUE #( name    = `CREATED_DATE`
                      t_range = VALUE #( ( sign = `I` option = `EQ` low = iv_date ) ) ) INTO TABLE lt_selopt.
    ENDIF.
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                           it_selopt   = lt_selopt
                                                 IMPORTING et_data     = et_row
                                                           ev_is_error = ev_error
                                                           et_bapiret  = lt_bapiret ).
    IF ev_error = abap_true.
      CLEAR et_row.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " newest first; of two in the same second the one stored later
    DATA(lt_read) = et_row.
    CLEAR et_row.
    LOOP AT lt_read INTO DATA(ls_read).
      INSERT ls_read INTO et_row INDEX 1.
    ENDLOOP.
    SORT et_row STABLE BY created_date DESCENDING created_time DESCENDING.
    IF lines( et_row ) > c_max_rows.
      DELETE et_row FROM c_max_rows + 1.
    ENDIF.

  ENDMETHOD.

  METHOD message_of.

    result = VALUE #( id         = is_row-msg_id
                      resource   = condense( is_row-rsrc )
                      text       = is_row-msg_text
                      created_by = condense( is_row-created_by )
                      created_on = is_row-created_date
                      created_at = is_row-created_time
                      read_on    = is_row-read_date
                      read_at    = is_row-read_time ).

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `LGNUM` ) ( `MSG_ID` ) )
                                             it_data  = VALUE ty_t_row( ) ).

  ENDMETHOD.

ENDCLASS.
