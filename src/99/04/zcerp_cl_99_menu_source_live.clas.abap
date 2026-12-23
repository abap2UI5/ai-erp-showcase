"! <p class="shorttext synchronized" lang="en">Start page menu - the menus of the system</p>
"!
"! The menus are rows of the table zcerp_99_menu (scope U or R, the user or
"! role, the module or app, hidden, favourite, position); saving one menu
"! deletes its rows and writes the new ones, with a commit; the table is
"! reached through zabaputil_if_bus_ca_table. The roles of a user and the
"! users with their names come from business-api
"! (zabaputil_if_bus_ca_user=>read_roles, read_list).
"!
"! In the mock of business-api every user has the role of the sample
"! warehouse, and the table starts with its menu (sample_entries): it hides
"! no module and puts the warehouse cockpit first. Not confirmed on a system.
CLASS zcerp_cl_99_menu_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_99_menu_source.
    INTERFACES zabaputil_if_bus_ca_table_smp.

    "! the table of the menus
    CONSTANTS c_table TYPE string VALUE `ZCERP_99_MENU`.
    "! The list of users stops at that many
    CONSTANTS c_max_users TYPE i VALUE 1000.

    "! The menu of the sample data, for a role
    CLASS-METHODS sample_entries
      IMPORTING
        role          TYPE clike
      RETURNING
        VALUE(result) TYPE zcerp_if_99_menu_source=>ty_t_entry.

    "! The menu that holds for a user, one entry per item. An entry of the
    "! user himself wins. Without one, the entries of his roles count: an
    "! item is hidden only if every role with an entry hides it, a favourite
    "! if one role marks it, its position the smallest one given.
    CLASS-METHODS merge
      IMPORTING
        entries       TYPE zcerp_if_99_menu_source=>ty_t_entry
        user          TYPE string
        roles         TYPE zcerp_if_99_menu_source=>ty_t_option
      RETURNING
        VALUE(result) TYPE zcerp_if_99_menu_source=>ty_t_entry.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_99_menu WITH EMPTY KEY.

    "! The mock of the table starts with the menu of the role of the
    "! logged-on user (sample_entries)
    METHODS sample_register.
ENDCLASS.


CLASS zcerp_cl_99_menu_source_live IMPLEMENTATION.

  METHOD zcerp_if_99_menu_source~user_get.

    result = to_upper( zabaputil_cl_util_util_context=>context_get_user_tech( ) ).

  ENDMETHOD.

  METHOD zcerp_if_99_menu_source~users_read.

    CLEAR: users, messages.

    zabaputil_cl_bus_factory=>ca_user( )->read_list( EXPORTING iv_max_rows = c_max_users
                                                     IMPORTING et_data     = DATA(lt_user)
                                                               ev_is_error = DATA(lv_error)
                                                               et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_user INTO DATA(ls_user).
      INSERT VALUE #( key  = condense( ls_user-user_name )
                      text = condense( ls_user-fullname ) ) INTO TABLE users.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_99_menu_source~roles_read.

    CLEAR: roles, messages.

    zabaputil_cl_bus_factory=>ca_user( )->read_roles( EXPORTING iv_bname    = to_upper( condense( user ) )
                                                      IMPORTING et_role     = DATA(lt_role)
                                                                ev_is_error = DATA(lv_error)
                                                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      INSERT |Roles of { user } not readable: { concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret )
                                                                 sep   = ` ` ) }| INTO TABLE messages.
      RETURN.
    ENDIF.
    LOOP AT lt_role INTO DATA(ls_role).
      INSERT VALUE #( key  = condense( ls_role-agr_name )
                      text = condense( ls_role-agr_text ) ) INTO TABLE roles.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_99_menu_source~entries_read.

    DATA lt_row TYPE ty_t_row.

    CLEAR: entries, messages.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error)
                                                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_row BY scope scope_id sort_no item_key.

    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( scope    = ls_row-scope
                      scope_id = condense( ls_row-scope_id )
                      item     = condense( ls_row-item_key )
                      hidden   = xsdbool( ls_row-hidden IS NOT INITIAL )
                      favorite = xsdbool( ls_row-favorite IS NOT INITIAL )
                      position = CONV i( ls_row-sort_no ) ) INTO TABLE entries.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_99_menu_source~entries_save.

    DATA lt_row TYPE ty_t_row.
    DATA lt_old TYPE ty_t_row.

    CLEAR: messages, error.

    DATA(lv_scope) = to_upper( condense( scope ) ).
    DATA(lv_id) = to_upper( condense( scope_id ) ).
    IF lv_id IS INITIAL OR ( lv_scope <> zcerp_if_99_menu_source=>cs_scope-user
                             AND lv_scope <> zcerp_if_99_menu_source=>cs_scope-role ).
      error = abap_true.
      INSERT `Please select a user or a role.` INTO TABLE messages.
      RETURN.
    ENDIF.

    LOOP AT entries INTO DATA(ls_entry).
      INSERT VALUE #( scope    = lv_scope
                      scope_id = lv_id
                      item_key = ls_entry-item
                      hidden   = COND #( WHEN ls_entry-hidden = abap_true THEN `X` )
                      favorite = COND #( WHEN ls_entry-favorite = abap_true THEN `X` )
                      sort_no  = ls_entry-position ) INTO TABLE lt_row.
    ENDLOOP.

    " the rows of the menu so far go, the new ones come
    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table    = c_table
                              it_selopt   = VALUE #( ( name    = `SCOPE`
                                                       t_range = VALUE #( ( sign = `I` option = `EQ` low = lv_scope ) ) )
                                                     ( name    = `SCOPE_ID`
                                                       t_range = VALUE #( ( sign = `I` option = `EQ` low = lv_id ) ) ) )
                    IMPORTING et_data     = lt_old
                              ev_is_error = error ).
    IF error = abap_false AND lt_old IS NOT INITIAL.
      li_table->delete( EXPORTING iv_table    = c_table
                                  it_data     = lt_old
                                  iv_commit   = xsdbool( lt_row IS INITIAL )
                        IMPORTING ev_is_error = error ).
    ENDIF.
    IF error = abap_false AND lt_row IS NOT INITIAL.
      li_table->modify( EXPORTING iv_table    = c_table
                                  it_data     = lt_row
                                  iv_commit   = abap_true
                        IMPORTING ev_is_error = error ).
    ENDIF.
    IF error = abap_true.
      INSERT `The menu could not be saved.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT |Menu saved ({ lines( entries ) } entries).| INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_99_menu_source~menu_of_user.

    CLEAR: entries, messages.

    DATA(li_me) = CAST zcerp_if_99_menu_source( me ).
    li_me->entries_read( IMPORTING entries  = DATA(lt_all)
                                   messages = messages ).
    li_me->roles_read( EXPORTING user     = user
                       IMPORTING roles    = DATA(lt_role)
                                 messages = DATA(lt_message) ).
    INSERT LINES OF lt_message INTO TABLE messages.
    entries = merge( entries = lt_all
                     user    = to_upper( user )
                     roles   = lt_role ).

  ENDMETHOD.

  METHOD merge.

    DATA lt_item TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT entries INTO DATA(ls_entry)
         WHERE ( scope = zcerp_if_99_menu_source=>cs_scope-user AND scope_id = user )
            OR scope = zcerp_if_99_menu_source=>cs_scope-role.
      IF ls_entry-scope = zcerp_if_99_menu_source=>cs_scope-role AND NOT line_exists( roles[ key = ls_entry-scope_id ] ).
        CONTINUE.
      ENDIF.
      INSERT ls_entry-item INTO TABLE lt_item.
    ENDLOOP.

    LOOP AT lt_item INTO DATA(lv_item).
      READ TABLE entries INTO DATA(ls_own) WITH KEY scope    = zcerp_if_99_menu_source=>cs_scope-user
                                                    scope_id = user
                                                    item     = lv_item.
      IF sy-subrc = 0.
        INSERT ls_own INTO TABLE result.
        CONTINUE.
      ENDIF.
      DATA(ls_merged) = VALUE zcerp_if_99_menu_source=>ty_s_entry( scope    = zcerp_if_99_menu_source=>cs_scope-user
                                                                  scope_id = user
                                                                  item     = lv_item
                                                                  hidden   = abap_true ).
      LOOP AT entries INTO ls_entry WHERE scope = zcerp_if_99_menu_source=>cs_scope-role AND item = lv_item.
        IF NOT line_exists( roles[ key = ls_entry-scope_id ] ).
          CONTINUE.
        ENDIF.
        IF ls_entry-hidden = abap_false.
          ls_merged-hidden = abap_false.
        ENDIF.
        IF ls_entry-favorite = abap_true.
          ls_merged-favorite = abap_true.
        ENDIF.
        IF ls_entry-position > 0 AND ( ls_merged-position = 0 OR ls_entry-position < ls_merged-position ).
          ls_merged-position = ls_entry-position.
        ENDIF.
      ENDLOOP.
      INSERT ls_merged INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample_entries.

    result = VALUE #( scope    = zcerp_if_99_menu_source=>cs_scope-role
                      scope_id = role
                      ( item = `ZCERP_CL_EWM_WHM_APP` favorite = abap_true position = 1 )
                      ( item = `ZCERP_CL_EWM_QUEUE_APP` favorite = abap_true position = 2 ) ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table_smp~rows.

    DATA lr_rows TYPE REF TO ty_t_row.

    " the menu of the role every user of the mock has
    me->zcerp_if_99_menu_source~roles_read( EXPORTING user  = me->zcerp_if_99_menu_source~user_get( )
                                            IMPORTING roles = DATA(lt_role) ).
    CREATE DATA lr_rows.
    LOOP AT lt_role INTO DATA(ls_role).
      LOOP AT sample_entries( ls_role-key ) INTO DATA(ls_entry).
        INSERT VALUE #( scope    = ls_entry-scope
                        scope_id = ls_entry-scope_id
                        item_key = ls_entry-item
                        hidden   = COND #( WHEN ls_entry-hidden = abap_true THEN `X` )
                        favorite = COND #( WHEN ls_entry-favorite = abap_true THEN `X` )
                        sort_no  = ls_entry-position ) INTO TABLE lr_rows->*.
      ENDLOOP.
    ENDLOOP.
    result = lr_rows.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_lazy( iv_table  = c_table
                                              it_key    = VALUE #( ( `SCOPE` ) ( `SCOPE_ID` ) ( `ITEM_KEY` ) )
                                              io_sample = me ).

  ENDMETHOD.

ENDCLASS.
