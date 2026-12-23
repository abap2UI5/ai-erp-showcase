"! <p class="shorttext synchronized" lang="en">Report a malfunction - the notifications of the system</p>
"!
"! Reads and posts maintenance notifications through business-api:
"! <ul>
"! <li>the equipment: zabaputil_if_bus_pm_equi=>read</li>
"! <li>the damages and object parts: zabaputil_if_bus_qm_notif=>
"! read_catalog_codes of the catalogs C and B, code groups c_damage_group
"! and c_part_group</li>
"! <li>a new notification of type c_notif_type with one item for damage and
"! object part: zabaputil_if_bus_pm_notif=>create</li>
"! <li>the open notifications: read_list without completion date, read
"! for object, item and tasks; the tasks completed and successful:
"! complete_task, set_task_success; the notification completed: close</li>
"! </ul>
"! The code groups are those of the sample; on a system they follow the
"! catalog profile of the equipment, which business-api does not read yet.
"! Without a system (source=demo, and the unit tests) the
"! same calls are answered by the mock of business-api.
CLASS zcerp_cl_pm_notif_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_notif_source.

    "! The type of the notifications created: a malfunction report
    CONSTANTS c_notif_type TYPE string VALUE `M2`.
    "! The code group of the damages (catalog C)
    CONSTANTS c_damage_group TYPE string VALUE `PM-DMG`.
    "! The code group of the object parts (catalog B)
    CONSTANTS c_part_group TYPE string VALUE `PM-PART`.
    "! At most that many notifications are read
    CONSTANTS c_max_rows TYPE i VALUE 200.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the header as BAPI_ALM_NOTIF_CREATE takes it
    TYPES:
      BEGIN OF ty_s_header,
        short_text TYPE c LENGTH 40,
        equipment  TYPE c LENGTH 18,
        priority   TYPE c LENGTH 1,
        breakdown  TYPE c LENGTH 1,
        reportedby TYPE c LENGTH 12,
      END OF ty_s_header.

    " an item as BAPI_ALM_NOTIF_CREATE takes it
    TYPES:
      BEGIN OF ty_s_item,
        item_key     TYPE n LENGTH 4,
        item_sort_no TYPE n LENGTH 4,
        descript     TYPE c LENGTH 40,
        d_codegrp    TYPE c LENGTH 8,
        d_code       TYPE c LENGTH 4,
        dl_codegrp   TYPE c LENGTH 8,
        dl_code      TYPE c LENGTH 4,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    METHODS codes_of
      IMPORTING
        catalog       TYPE string
        group         TYPE string
      EXPORTING
        codes         TYPE zcerp_if_pm_notif_source=>ty_t_code
        messages      TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_pm_notif_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_notif_source~equipment_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: equipment, messages.

    DATA(lv_number) = to_upper( condense( number ) ).
    IF lv_number IS INITIAL.
      INSERT `Please scan or enter an equipment.` INTO TABLE messages.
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
                         funct_loc = ls_specific-read_floc ).

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~codes_read.

    CLEAR: damages, parts, messages.

    codes_of( EXPORTING catalog  = `C`
                        group    = c_damage_group
              IMPORTING codes    = damages
                        messages = DATA(lt_message) ).
    INSERT LINES OF lt_message INTO TABLE messages.
    codes_of( EXPORTING catalog  = `B`
                        group    = c_part_group
              IMPORTING codes    = parts
                        messages = lt_message ).
    INSERT LINES OF lt_message INTO TABLE messages.

  ENDMETHOD.

  METHOD codes_of.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: codes, messages.
    zabaputil_cl_bus_factory=>qm_notif( )->read_catalog_codes( EXPORTING iv_catalog_type = catalog
                                                                         iv_catalog      = group
                                                               IMPORTING et_qaica        = DATA(lt_qaica)
                                                                         ev_is_error     = lv_error
                                                                         et_bapiret      = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_qaica INTO DATA(ls_qaica).
      INSERT VALUE #( code = ls_qaica-code
                      text = ls_qaica-kurztextcd ) INTO TABLE codes.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~notif_create.

    DATA lt_item TYPE ty_t_item.

    CLEAR: notif, is_error, messages.

    IF new-equipment IS INITIAL.
      is_error = abap_true.
      INSERT `Please scan the equipment first.` INTO TABLE messages.
      RETURN.
    ENDIF.
    IF condense( new-text ) = ``.
      is_error = abap_true.
      INSERT `Please enter a short text.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(ls_header) = VALUE ty_s_header( short_text = new-text
                                         equipment  = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( new-equipment )
                                                                                                     iv_length = 18 )
                                         priority   = new-priority
                                         breakdown  = new-breakdown
                                         reportedby = zcerp_if_pm_notif_source~user( ) ).
    IF new-damage IS NOT INITIAL OR new-part IS NOT INITIAL.
      lt_item = VALUE #( ( item_key     = 1
                           item_sort_no = 1
                           descript     = new-text
                           d_codegrp    = COND #( WHEN new-damage IS NOT INITIAL THEN c_damage_group )
                           d_code       = new-damage
                           dl_codegrp   = COND #( WHEN new-part IS NOT INITIAL THEN c_part_group )
                           dl_code      = new-part ) ).
    ENDIF.

    zabaputil_cl_bus_factory=>pm_notif( )->create( EXPORTING iv_qmart    = c_notif_type
                                                             is_header   = ls_header
                                                             it_item     = lt_item
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_qmnum    = DATA(lv_qmnum)
                                                             ev_is_error = is_error
                                                             et_bapiret  = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      notif = zabaputil_cl_util_util_context=>conv_alpha_out( lv_qmnum ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~notifs_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: notifs, messages.

    " open: no completion date
    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
                                ( name    = `QMDAB`
                                  t_range = VALUE #( ( sign = `I` option = `EQ` low = `00000000` ) ) ) ).
    IF reporter IS NOT INITIAL.
      INSERT VALUE #( name    = `QMNAM`
                      t_range = VALUE #( ( sign = `I` option = `EQ` low = to_upper( reporter ) ) ) ) INTO TABLE lt_selopt.
    ENDIF.
    DATA(lo_notif) = zabaputil_cl_bus_factory=>pm_notif( ).
    lo_notif->read_list( EXPORTING it_selopt   = lt_selopt
                                   iv_max_rows = c_max_rows
                         IMPORTING et_qmel     = DATA(lt_qmel)
                                   ev_is_error = lv_error
                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_qmel INTO DATA(ls_qmel).
      zcerp_if_pm_notif_source~notif_read( EXPORTING notif  = CONV #( ls_qmel-qmnum )
                                           IMPORTING header = DATA(ls_notif) ).
      IF ls_notif IS NOT INITIAL.
        INSERT ls_notif INTO TABLE notifs.
      ENDIF.
    ENDLOOP.
    SORT notifs BY date DESCENDING notif DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~notif_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, tasks, messages.

    DATA(lv_qmnum) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                    iv_length = 12 ).
    zabaputil_cl_bus_factory=>pm_notif( )->read( EXPORTING iv_qmnum    = lv_qmnum
                                                 IMPORTING es_header   = DATA(ls_header)
                                                           et_item     = DATA(lt_item)
                                                           et_task     = DATA(lt_task)
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF ls_header-sys_status CS `NOCO`.
      INSERT |Notification { zabaputil_cl_util_util_context=>conv_alpha_out( lv_qmnum ) } is completed.| INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(ls_item) = VALUE #( lt_item[ 1 ] OPTIONAL ).
    header = VALUE #( notif     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-notif_no )
                      text      = ls_header-short_text
                      equipment = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-equipment )
                      date      = ls_header-notif_date
                      priority  = ls_header-priority
                      damage    = ls_item-txt_probcd
                      part      = ls_item-txt_objptcd
                      reporter  = ls_header-reportedby
                      order     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-orderid )
                      breakdown = ls_header-breakdown ).
    IF ls_header-equipment IS NOT INITIAL.
      zabaputil_cl_bus_factory=>pm_equi( )->read( EXPORTING iv_equnr   = ls_header-equipment
                                                  IMPORTING es_general = DATA(ls_general) ).
      header-equipment_text = ls_general-descript.
    ENDIF.

    LOOP AT lt_task INTO DATA(ls_task) WHERE delete_flag IS INITIAL.
      INSERT VALUE #( key     = ls_task-task_key
                      text    = ls_task-task_text
                      kind    = ls_task-txt_taskcd
                      planned = ls_task-plnd_start_date
                      status  = COND #( WHEN ls_task-status CS zcerp_if_pm_notif_source=>c_task_status-successful
                                        THEN zcerp_if_pm_notif_source=>c_task_status-successful
                                        WHEN ls_task-status CS zcerp_if_pm_notif_source=>c_task_status-completed
                                        THEN zcerp_if_pm_notif_source=>c_task_status-completed
                                        ELSE zcerp_if_pm_notif_source=>c_task_status-outstanding )
                      done_by = ls_task-carried_out_by
                      done_on = ls_task-carried_out_date ) INTO TABLE tasks.
    ENDLOOP.
    header-tasks = lines( tasks ).
    LOOP AT tasks TRANSPORTING NO FIELDS WHERE status = zcerp_if_pm_notif_source=>c_task_status-outstanding.
      header-tasks_open = header-tasks_open + 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~task_set.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: is_error, messages.

    DATA(lv_qmnum) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                    iv_length = 12 ).
    DATA(lo_notif) = zabaputil_cl_bus_factory=>pm_notif( ).
    CASE status.
      WHEN zcerp_if_pm_notif_source=>c_task_status-completed.
        lo_notif->complete_task( EXPORTING iv_qmnum    = lv_qmnum
                                           iv_task_key = task
                                           iv_commit   = abap_true
                                 IMPORTING ev_is_error = is_error
                                           et_bapiret  = lt_bapiret ).
      WHEN zcerp_if_pm_notif_source=>c_task_status-successful.
        lo_notif->set_task_success( EXPORTING iv_qmnum    = lv_qmnum
                                              iv_task_key = task
                                              iv_commit   = abap_true
                                    IMPORTING ev_is_error = is_error
                                              et_bapiret  = lt_bapiret ).
      WHEN OTHERS.
        is_error = abap_true.
        INSERT |Unknown status { status }.| INTO TABLE messages.
        RETURN.
    ENDCASE.
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~notif_close.

    CLEAR: is_error, messages.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
    zabaputil_cl_bus_factory=>pm_notif( )->close( EXPORTING iv_qmnum    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                                                                         iv_length = 12 )
                                                            iv_date     = ls_now-date
                                                            iv_time     = ls_now-time
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_is_error = is_error
                                                            et_bapiret  = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD zcerp_if_pm_notif_source~user.

    result = to_upper( zabaputil_cl_util_util_context=>context_get_user_tech( ) ).

  ENDMETHOD.

ENDCLASS.
