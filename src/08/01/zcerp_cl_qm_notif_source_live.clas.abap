"! <p class="shorttext synchronized" lang="en">Quality notifications - the notifications of the system</p>
"!
"! Reads and posts quality notifications through business-api
"! (zabaputil_if_bus_qm_notif):
"! <ul>
"! <li>the list: read_list (QMEL) by notification type and material - at
"! most c_max_notifs notifications -, then their system statuses
"! (read_status_list, JEST) and their defects (read_items_list, QMFE) in one
"! call each</li>
"! <li>the catalogs of defect types and locations: read_catalog_codes</li>
"! <li>posting: create, add_defects, put_in_process and close - each one
"! call with commit</li>
"! </ul>
"! Without a system (source=demo, and the unit tests) the same calls are
"! answered by the mock of business-api: twelve notifications of plant 1000
"! in every status.
CLASS zcerp_cl_qm_notif_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_qm_notif_source.

    "! The list reads at most that many notifications
    CONSTANTS c_max_notifs TYPE i VALUE 100.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " the header as BAPI_QUALNOT_CREATE takes it (BAPI2078_NOTHDRI)
      BEGIN OF ty_s_header,
        short_text      TYPE string,
        priority        TYPE string,
        material        TYPE string,
        material_plant  TYPE string,
        batch           TYPE string,
        insp_lot        TYPE string,
        quant_complaint TYPE zcerp_if_qm_notif_source=>ty_quantity,
        qty_unit        TYPE string,
      END OF ty_s_header,
      " a defect as BAPI_QUALNOT_CREATE / _ADD_DATA take it (BAPI2078_NOTITEMI)
      BEGIN OF ty_s_item,
        descript  TYPE string,
        d_codegrp TYPE string,
        d_code    TYPE string,
        dl_codegrp TYPE string,
        dl_code   TYPE string,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " the system statuses of a notification in JEST: NOPR and NOCO
    CONSTANTS:
      BEGIN OF c_stat,
        progress  TYPE string VALUE `I0070`,
        completed TYPE string VALUE `I0072`,
      END OF c_stat.

    "! The status of a notification for the app: completed before in process before open
    "! - a notification has several active system statuses (JEST)
    CLASS-METHODS status_of
      IMPORTING
        iv_qmnum      TYPE clike
        it_status     TYPE zabaputil_if_bus_qm_notif=>ty_t_jest
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS items_of
      IMPORTING
        defects       TYPE zcerp_if_qm_notif_source=>ty_t_defect
      RETURNING
        VALUE(result) TYPE ty_t_item.

ENDCLASS.


CLASS zcerp_cl_qm_notif_source_live IMPLEMENTATION.

  METHOD zcerp_if_qm_notif_source~notifs_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: notifs, defects, messages.

    DATA(lt_type) = filter-type.
    IF lt_type IS INITIAL.
      lt_type = VALUE #( ( sign = `I` option = `BT` low = `Q1` high = `Q3` ) ).
    ENDIF.

    DATA(lo_notif) = zabaputil_cl_bus_factory=>qm_notif( ).
    lo_notif->read_list( EXPORTING it_qmart    = lt_type
                                   it_matnr    = filter-material
                                   iv_max_rows = c_max_notifs
                         IMPORTING et_qmel     = DATA(lt_qmel)
                                   ev_is_error = lv_error
                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    IF lt_qmel IS INITIAL.
      RETURN.
    ENDIF.

    " the statuses and the defects of all of them in one call each
    DATA(lt_qmnum) = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                       FOR ls_key IN lt_qmel ( sign = `I` option = `EQ` low = ls_key-qmnum ) ).
    lo_notif->read_status_list( EXPORTING it_qmnum    = lt_qmnum
                                IMPORTING et_status   = DATA(lt_status)
                                          ev_is_error = lv_error
                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false.
      lo_notif->read_items_list( EXPORTING it_qmnum    = lt_qmnum
                                 IMPORTING et_item     = DATA(lt_item)
                                           ev_is_error = lv_error
                                           et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_qmel INTO DATA(ls_qmel).
      DATA(lv_notif) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_qmel-qmnum ).
      INSERT VALUE #( notif      = lv_notif
                      type       = condense( ls_qmel-qmart )
                      text       = condense( ls_qmel-qmtxt )
                      priority   = condense( ls_qmel-priok )
                      material   = condense( ls_qmel-matnr )
                      batch      = condense( ls_qmel-charg )
                      lot        = COND #( WHEN ls_qmel-prueflos IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_qmel-prueflos ) )
                      vendor     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_qmel-lifnum )
                      quantity   = ls_qmel-rkmng
                      unit       = condense( ls_qmel-mgein )
                      created_on = ls_qmel-erdat
                      created_by = condense( ls_qmel-ernam )
                      due_date   = ls_qmel-ltrmn
                      status     = status_of( iv_qmnum  = ls_qmel-qmnum
                                              it_status = lt_status ) ) INTO TABLE notifs.
    ENDLOOP.

    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( notif          = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-notif_no )
                      item           = |{ ls_item-item_key }|
                      code_group     = condense( ls_item-d_codegrp )
                      code           = condense( ls_item-d_code )
                      code_text      = condense( ls_item-txt_probcd )
                      location_group = condense( ls_item-dl_codegrp )
                      location       = condense( ls_item-dl_code )
                      location_text  = condense( ls_item-txt_objptcd )
                      text           = condense( ls_item-descript ) ) INTO TABLE defects.
    ENDLOOP.
    SORT notifs BY created_on DESCENDING notif DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_qm_notif_source~codes_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: codes, messages.

    zabaputil_cl_bus_factory=>qm_notif( )->read_catalog_codes( EXPORTING iv_catalog_type = catalog
                                                                         iv_catalog      = `*`
                                                               IMPORTING et_qaica        = DATA(lt_qaica)
                                                                         ev_is_error     = lv_error
                                                                         et_bapiret      = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_qaica INTO DATA(ls_qaica).
      INSERT VALUE #( group = condense( ls_qaica-codegruppe )
                      code  = condense( ls_qaica-code )
                      text  = condense( ls_qaica-kurztextcd ) ) INTO TABLE codes.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_qm_notif_source~create.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: notif, messages, is_error.

    zabaputil_cl_bus_factory=>qm_notif( )->create(
      EXPORTING iv_qmart    = header-type
                is_header   = VALUE ty_s_header( short_text      = header-text
                                                 priority        = header-priority
                                                 material        = to_upper( header-material )
                                                 batch           = to_upper( header-batch )
                                                 insp_lot        = COND #( WHEN header-lot IS NOT INITIAL
                                                                           THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = header-lot
                                                                                                                               iv_length = 12 ) )
                                                 quant_complaint = header-quantity
                                                 qty_unit        = to_upper( header-unit ) )
                it_item     = items_of( defects )
                iv_commit   = abap_true
      IMPORTING ev_qmnum    = DATA(lv_qmnum)
                ev_is_error = is_error
                et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      notif = zabaputil_cl_util_util_context=>conv_alpha_out( lv_qmnum ).
      IF messages IS INITIAL.
        INSERT |Notification { notif } created.| INTO TABLE messages.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_qm_notif_source~defects_add.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>qm_notif( )->add_defects( EXPORTING iv_qmnum    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                                                                                iv_length = 12 )
                                                                  it_item     = items_of( defects )
                                                                  iv_commit   = abap_true
                                                        IMPORTING ev_is_error = is_error
                                                                  et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT |Defects added to notification { notif }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_qm_notif_source~status_set.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    DATA(lv_qmnum) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = notif
                                                                   iv_length = 12 ).
    CASE status.
      WHEN zcerp_if_qm_notif_source=>c_status-progress.
        zabaputil_cl_bus_factory=>qm_notif( )->put_in_process( EXPORTING iv_qmnum    = lv_qmnum
                                                                         iv_commit   = abap_true
                                                               IMPORTING ev_is_error = is_error
                                                                         et_bapiret  = lt_bapiret ).
      WHEN zcerp_if_qm_notif_source=>c_status-completed.
        zabaputil_cl_bus_factory=>qm_notif( )->close( EXPORTING iv_qmnum    = lv_qmnum
                                                                iv_commit   = abap_true
                                                      IMPORTING ev_is_error = is_error
                                                                et_bapiret  = lt_bapiret ).
      WHEN OTHERS.
        is_error = abap_true.
        INSERT |Notification { notif } cannot be set back to open.| INTO TABLE messages.
        RETURN.
    ENDCASE.
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT SWITCH string( status
                            WHEN zcerp_if_qm_notif_source=>c_status-progress THEN |Notification { notif } in process.|
                            ELSE |Notification { notif } completed.| ) INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD status_of.

    result = zcerp_if_qm_notif_source=>c_status-open.
    LOOP AT it_status INTO DATA(ls_status).
      IF ls_status-qmnum <> iv_qmnum.
        CONTINUE.
      ENDIF.
      " by the number of the status - its short text depends on the language
      CASE ls_status-stat.
        WHEN c_stat-completed.
          result = zcerp_if_qm_notif_source=>c_status-completed.
          RETURN.
        WHEN c_stat-progress.
          result = zcerp_if_qm_notif_source=>c_status-progress.
      ENDCASE.
    ENDLOOP.

  ENDMETHOD.

  METHOD items_of.

    LOOP AT defects INTO DATA(ls_defect).
      INSERT VALUE #( descript   = ls_defect-text
                      d_codegrp  = ls_defect-code_group
                      d_code     = ls_defect-code
                      dl_codegrp = ls_defect-location_group
                      dl_code    = ls_defect-location ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
