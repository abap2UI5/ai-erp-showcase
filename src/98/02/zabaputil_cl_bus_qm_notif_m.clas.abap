"! Mock of zabaputil_if_bus_qm_notif
CLASS zabaputil_cl_bus_qm_notif_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_qm_notif.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The value of a component of a structure as text - empty when it has none
    CLASS-METHODS field_get
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The defects of rows with fields named like those of BAPI2078_NOTITEMI, with the
    "! texts of their codes - an error message per code that is not in the catalog
    CLASS-METHODS items_build
      IMPORTING
        is_qm      TYPE zabaputil_cl_bus_mock=>ty_s_qm
        iv_qmnum   TYPE clike
        it_item    TYPE STANDARD TABLE
      EXPORTING
        et_item    TYPE zabaputil_if_bus_qm_notif=>ty_t_notiteme
      CHANGING
        ct_bapiret TYPE bapirettab.

    "! Moves a notification from one system status to the next
    CLASS-METHODS status_change
      IMPORTING
        iv_qmnum    TYPE clike
        it_from     TYPE string_table
        iv_to       TYPE clike
        iv_commit   TYPE abap_bool
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDCLASS.


CLASS zabaputil_cl_bus_qm_notif_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_qm_notif~create.

    DATA ls_qmel   TYPE zabaputil_if_bus_qm_notif=>ty_s_qmel.
    DATA lv_number TYPE n LENGTH 12.

    CLEAR: ev_qmnum, ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    ls_qmel-qmart = to_upper( condense( |{ iv_qmart }| ) ).
    ls_qmel-qmtxt = field_get( is_row  = is_header
                               iv_name = `SHORT_TEXT` ).
    ls_qmel-priok = field_get( is_row  = is_header
                               iv_name = `PRIORITY` ).
    ls_qmel-matnr = to_upper( field_get( is_row  = is_header
                                         iv_name = `MATERIAL` ) ).
    ls_qmel-mawerk = to_upper( field_get( is_row  = is_header
                                          iv_name = `MATERIAL_PLANT` ) ).
    ls_qmel-charg = to_upper( field_get( is_row  = is_header
                                         iv_name = `BATCH` ) ).
    ls_qmel-prueflos = zabaputil_cl_bus_mock=>plain( field_get( is_row  = is_header
                                                                iv_name = `INSP_LOT` ) ).
    ls_qmel-mgein = to_upper( field_get( is_row  = is_header
                                         iv_name = `QTY_UNIT` ) ).
    TRY.
        ls_qmel-rkmng = translate( val  = field_get( is_row  = is_header
                                                     iv_name = `QUANT_COMPLAINT` )
                                   from = `,`
                                   to   = `.` ).
      CATCH cx_root.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The complaint quantity is not a number`
                                                           CHANGING  ct_bapiret = et_bapiret ).
    ENDTRY.

    IF ls_qmel-qmart <> 'Q1' AND ls_qmel-qmart <> 'Q2' AND ls_qmel-qmart <> 'Q3'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification type { ls_qmel-qmart } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_qmel-qmtxt IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give a short text`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT ls_qm-t_qmel INTO DATA(ls_last).
      IF ls_last-qmnum > lv_number.
        lv_number = ls_last-qmnum.
      ENDIF.
    ENDLOOP.
    lv_number = lv_number + 1.
    ls_qmel-qmnum = lv_number.

    IF it_item IS SUPPLIED.
      items_build( EXPORTING is_qm      = ls_qm
                             iv_qmnum   = ls_qmel-qmnum
                             it_item    = it_item
                   IMPORTING et_item    = DATA(lt_item)
                   CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF et_bapiret IS INITIAL.
      DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
      ls_qmel-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_qmel-qmnam = ls_qmel-ernam.
      ls_qmel-erdat = ls_now-date.
      ls_qmel-qmdat = ls_now-date.
      ls_qmel-mzeit = ls_now-time.
      ls_qmel-objnr = |QM{ ls_qmel-qmnum }|.
      IF ls_qmel-mawerk IS INITIAL.
        ls_qmel-mawerk = '1000'.
      ENDIF.
      INSERT ls_qmel INTO TABLE ls_qm-t_qmel.
      INSERT VALUE #( qmnum = ls_qmel-qmnum
                      stat  = 'OSNO' ) INTO TABLE ls_qm-t_status.
      INSERT LINES OF lt_item INTO TABLE ls_qm-t_item.
      zabaputil_cl_bus_mock=>qm_set( is_qm     = ls_qm
                                     iv_commit = iv_commit ).
      ev_qmnum = ls_qmel-qmnum.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( ls_qmel-qmnum ) } saved|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~read.

    CLEAR: es_header, et_item, et_task, ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    DATA(lv_qmnum) = CONV zabaputil_if_bus_qm_notif=>ty_s_qmel-qmnum( zabaputil_cl_bus_mock=>plain( iv_qmnum ) ).
    lv_qmnum = |{ lv_qmnum WIDTH = 12 ALIGN = RIGHT PAD = '0' }|.
    READ TABLE ls_qm-t_qmel INTO DATA(ls_qmel) WITH KEY qmnum = lv_qmnum.
    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      es_header = VALUE #( notif_no        = ls_qmel-qmnum
                           notif_type      = ls_qmel-qmart
                           short_text      = ls_qmel-qmtxt
                           priority        = ls_qmel-priok
                           created_by      = ls_qmel-ernam
                           created_on      = ls_qmel-erdat
                           changed_by      = ls_qmel-aenam
                           changed_on      = ls_qmel-aedat
                           notif_date      = ls_qmel-qmdat
                           notiftime       = ls_qmel-mzeit
                           reportedby      = ls_qmel-qmnam
                           desstdate       = ls_qmel-strmn
                           desenddate      = ls_qmel-ltrmn
                           material        = ls_qmel-matnr
                           material_long   = ls_qmel-matnr
                           material_plant  = ls_qmel-mawerk
                           batch           = ls_qmel-charg
                           vend_no         = ls_qmel-lifnum
                           insp_lot        = ls_qmel-prueflos
                           quant_complaint = ls_qmel-rkmng
                           qty_unit        = ls_qmel-mgein
                           code_group      = ls_qmel-qmgrp
                           coding          = ls_qmel-qmcod
                           sys_status      = VALUE #( ls_qm-t_status[ qmnum = ls_qmel-qmnum ]-stat OPTIONAL )
                           object_no       = ls_qmel-objnr ).
      " no WHERE on notif_no: the transpiler reads it as NOT
      LOOP AT ls_qm-t_item INTO DATA(ls_item).
        IF ls_item-notif_no = ls_qmel-qmnum.
          INSERT ls_item INTO TABLE et_item.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~add_defects.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    DATA(lv_qmnum) = CONV zabaputil_if_bus_qm_notif=>ty_s_qmel-qmnum( zabaputil_cl_bus_mock=>plain( iv_qmnum ) ).
    lv_qmnum = |{ lv_qmnum WIDTH = 12 ALIGN = RIGHT PAD = '0' }|.
    DATA(lv_stat) = VALUE #( ls_qm-t_status[ qmnum = lv_qmnum ]-stat OPTIONAL ).

    IF NOT line_exists( ls_qm-t_qmel[ qmnum = lv_qmnum ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_stat = 'NOCO'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } is completed|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give a defect`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      items_build( EXPORTING is_qm      = ls_qm
                             iv_qmnum   = lv_qmnum
                             it_item    = it_item
                   IMPORTING et_item    = DATA(lt_item)
                   CHANGING  ct_bapiret = et_bapiret ).
      IF et_bapiret IS INITIAL.
        INSERT LINES OF lt_item INTO TABLE ls_qm-t_item.
        zabaputil_cl_bus_mock=>qm_set( is_qm     = ls_qm
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ lines( lt_item ) } defects added to notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) }|
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~read_catalog_codes.

    CLEAR: et_qaica, et_qierr, ev_is_error, et_bapiret.

    DATA(lv_type)    = to_upper( condense( |{ iv_catalog_type }| ) ).
    DATA(lv_catalog) = to_upper( condense( |{ iv_catalog }| ) ).
    LOOP AT zabaputil_cl_bus_mock=>qm_get( )-t_qaica INTO DATA(ls_qaica) WHERE katalogart = lv_type.
      IF lv_catalog IS INITIAL OR lv_catalog = `*` OR ls_qaica-codegruppe = lv_catalog.
        INSERT ls_qaica INTO TABLE et_qaica.
      ENDIF.
    ENDLOOP.

    IF et_qaica IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Catalog { lv_type } { lv_catalog } has no codes|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~read_list.

    CLEAR: et_qmel, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>qm_get( )-t_qmel INTO DATA(ls_qmel).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-qmnum it_range = it_qmnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-qmart it_range = it_qmart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-erdat it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_qmel it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_qmel INTO TABLE et_qmel.
      IF iv_max_rows > 0 AND lines( et_qmel ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~put_in_process.

    status_change( EXPORTING iv_qmnum    = iv_qmnum
                             it_from     = VALUE #( ( `OSNO` ) )
                             iv_to       = 'NOPR'
                             iv_commit   = iv_commit
                   IMPORTING ev_is_error = ev_is_error
                             et_bapiret  = et_bapiret ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~close.

    status_change( EXPORTING iv_qmnum    = iv_qmnum
                             it_from     = VALUE #( ( `OSNO` ) ( `NOPR` ) )
                             iv_to       = 'NOCO'
                             iv_commit   = iv_commit
                   IMPORTING ev_is_error = ev_is_error
                             et_bapiret  = et_bapiret ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~read_status_list.

    DATA lv_number TYPE n LENGTH 12.

    CLEAR: et_status, ev_is_error, et_bapiret.

    IF it_qmnum IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give a range of notification numbers`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " the mock keeps one system status per notification, by its short text; JEST knows
      " it by its number (I0068, I0070, I0072) and TJ02T has the texts
      DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
      LOOP AT ls_qm-t_status INTO DATA(ls_status).
        lv_number = ls_status-qmnum.
        IF zabaputil_cl_bus_mock=>range_match( iv_value = lv_number
                                               it_range = it_qmnum ) = abap_false.
          CONTINUE.
        ENDIF.
        INSERT VALUE #( qmnum = ls_status-qmnum
                        objnr = VALUE #( ls_qm-t_qmel[ qmnum = ls_status-qmnum ]-objnr OPTIONAL )
                        stat  = SWITCH #( ls_status-stat
                                          WHEN 'OSNO' THEN 'I0068'
                                          WHEN 'NOPR' THEN 'I0070'
                                          WHEN 'NOCO' THEN 'I0072' )
                        txt04 = ls_status-stat
                        txt30 = SWITCH #( ls_status-stat
                                          WHEN 'OSNO' THEN 'Outstanding notification'
                                          WHEN 'NOPR' THEN 'Notification in process'
                                          WHEN 'NOCO' THEN 'Notification completed' ) ) INTO TABLE et_status.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_notif~read_items_list.

    DATA lv_number TYPE n LENGTH 12.

    CLEAR: et_item, ev_is_error, et_bapiret.

    IF it_qmnum IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give a range of notification numbers`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT zabaputil_cl_bus_mock=>qm_get( )-t_item INTO DATA(ls_item).
        lv_number = ls_item-notif_no.
        IF ls_item-delete_flag IS NOT INITIAL
            OR zabaputil_cl_bus_mock=>range_match( iv_value = lv_number
                                                   it_range = it_qmnum ) = abap_false.
          CONTINUE.
        ENDIF.
        INSERT ls_item INTO TABLE et_item.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD status_change.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    DATA(lv_qmnum) = CONV zabaputil_if_bus_qm_notif=>ty_s_qmel-qmnum( zabaputil_cl_bus_mock=>plain( iv_qmnum ) ).
    lv_qmnum = |{ lv_qmnum WIDTH = 12 ALIGN = RIGHT PAD = '0' }|.
    DATA(lv_stat) = CONV string( VALUE #( ls_qm-t_status[ qmnum = lv_qmnum ]-stat OPTIONAL ) ).

    IF NOT line_exists( ls_qm-t_qmel[ qmnum = lv_qmnum ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF NOT line_exists( it_from[ table_line = lv_stat ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } has status { lv_stat }: { iv_to } is not allowed|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
      LOOP AT ls_qm-t_status ASSIGNING FIELD-SYMBOL(<ls_status>) WHERE qmnum = lv_qmnum.
        <ls_status>-stat = iv_to.
      ENDLOOP.
      LOOP AT ls_qm-t_qmel ASSIGNING FIELD-SYMBOL(<ls_qmel>) WHERE qmnum = lv_qmnum.
        <ls_qmel>-aenam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_qmel>-aedat = ls_now-date.
        IF iv_to = 'NOCO'.
          <ls_qmel>-qmdab = ls_now-date.
          <ls_qmel>-qmzab = ls_now-time.
        ENDIF.
      ENDLOOP.
      zabaputil_cl_bus_mock=>qm_set( is_qm     = ls_qm
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } has status { iv_to }|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD field_get.

    FIELD-SYMBOLS <lv_value> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_row TO <lv_value>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_value> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD items_build.

    DATA lv_key TYPE n LENGTH 4.
    FIELD-SYMBOLS <ls_row> TYPE any.

    CLEAR et_item.
    LOOP AT is_qm-t_item INTO DATA(ls_old).
      IF ls_old-notif_no = iv_qmnum AND ls_old-item_key > lv_key.
        lv_key = ls_old-item_key.
      ENDIF.
    ENDLOOP.

    LOOP AT it_item ASSIGNING <ls_row>.
      DATA(lv_code)  = to_upper( field_get( is_row  = <ls_row>
                                            iv_name = `D_CODE` ) ).
      DATA(lv_place) = to_upper( field_get( is_row  = <ls_row>
                                            iv_name = `DL_CODE` ) ).
      READ TABLE is_qm-t_qaica INTO DATA(ls_code) WITH KEY katalogart = '9' code = lv_code.
      IF sy-subrc <> 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Defect type { lv_code } is not in the catalog|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        CONTINUE.
      ENDIF.
      IF lv_place IS NOT INITIAL.
        READ TABLE is_qm-t_qaica INTO DATA(ls_place) WITH KEY katalogart = 'E' code = lv_place.
        IF sy-subrc <> 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Defect location { lv_place } is not in the catalog|
                                                             CHANGING  ct_bapiret = ct_bapiret ).
          CONTINUE.
        ENDIF.
      ELSE.
        CLEAR ls_place.
      ENDIF.
      lv_key = lv_key + 1.
      DATA(lv_text) = field_get( is_row  = <ls_row>
                                 iv_name = `DESCRIPT` ).
      INSERT VALUE #( notif_no     = iv_qmnum
                      item_key     = lv_key
                      item_sort_no = lv_key
                      descript     = COND #( WHEN lv_text IS NOT INITIAL THEN lv_text ELSE ls_code-kurztextcd )
                      d_cat_typ    = '9'
                      d_codegrp    = ls_code-codegruppe
                      d_code       = ls_code-code
                      dl_cat_typ   = COND #( WHEN ls_place IS NOT INITIAL THEN 'E' )
                      dl_codegrp   = ls_place-codegruppe
                      dl_code      = ls_place-code
                      stxt_grpcd   = ls_code-kurztextgr
                      txt_probcd   = ls_code-kurztextcd
                      txt_grpcd    = ls_place-kurztextgr
                      txt_objptcd  = ls_place-kurztextcd
                      created_by   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      created_date = zabaputil_cl_util_util_context=>time_get_utc_now( )-date ) INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
