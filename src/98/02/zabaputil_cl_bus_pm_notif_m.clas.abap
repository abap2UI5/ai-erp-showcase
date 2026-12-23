"! Mock of zabaputil_if_bus_pm_notif - the maintenance notifications of plant 1000
"! in zabaputil_cl_bus_mock=>pm_get( ). The system status follows the sample:
"! OSNO outstanding, NOPR ORAS in process with an order, NOCO completed.
"! A new notification takes the next number after the sample, its damage and
"! object part texts come from the catalogs of plant maintenance in the
"! catalog codes of zabaputil_cl_bus_mock=>qm_get( ). A task is outstanding
"! (TSOS), completed (TSCO) or successful (TSSC).
CLASS zabaputil_cl_bus_pm_notif_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pm_notif.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The header of a notification of the sample - initial when there is none
    CLASS-METHODS qmel_get
      IMPORTING
        is_pm         TYPE zabaputil_cl_bus_mock=>ty_s_pm
        iv_qmnum      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_pm_notif=>ty_s_qmel.

    "! A field of a structure handed in, by its name - initial when it has none
    CLASS-METHODS field
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The text of a code of a catalog of plant maintenance - initial when there is none
    CLASS-METHODS code_text
      IMPORTING
        iv_catalog    TYPE clike
        iv_group      TYPE clike
        iv_code       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Sets the status of a task of an open notification
    CLASS-METHODS task_set
      IMPORTING
        iv_qmnum   TYPE clike
        iv_key     TYPE clike
        iv_status  TYPE clike
        iv_commit  TYPE abap_bool
      CHANGING
        ct_bapiret TYPE bapirettab.

ENDCLASS.


CLASS zabaputil_cl_bus_pm_notif_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_pm_notif~create.

    FIELD-SYMBOLS <ls_item> TYPE any.

    CLEAR: ev_qmnum, ev_is_error, et_bapiret.

    DATA(ls_pm)    = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_now)   = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(lv_text)  = field( is_row  = is_header
                            iv_name = `SHORT_TEXT` ).
    DATA(lv_equnr) = zabaputil_cl_bus_mock=>plain( field( is_row  = is_header
                                                          iv_name = `EQUIPMENT` ) ).
    DATA(lv_tplnr) = to_upper( field( is_row  = is_header
                                      iv_name = `FUNCT_LOC` ) ).

    " the object: an equipment of the sample, or a functional location
    DATA ls_object TYPE zabaputil_cl_bus_mock=>ty_s_pm_object.
    IF lv_equnr IS NOT INITIAL.
      LOOP AT ls_pm-t_object INTO DATA(ls_candidate) WHERE kind = 'E'.
        IF zabaputil_cl_bus_mock=>plain( ls_candidate-key ) = lv_equnr.
          ls_object = ls_candidate.
          EXIT.
        ENDIF.
      ENDLOOP.
    ELSEIF lv_tplnr IS NOT INITIAL.
      ls_object = VALUE #( ls_pm-t_object[ kind = 'F' key = lv_tplnr ] OPTIONAL ).
    ENDIF.

    IF iv_qmart IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a notification type`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_text IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a short text`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_equnr IS INITIAL AND lv_tplnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter an equipment or a functional location`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_object IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ COND #( WHEN lv_equnr IS NOT INITIAL
                                                                                           THEN |Equipment { lv_equnr }|
                                                                                           ELSE |Functional location { lv_tplnr }| ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ls_pm-last_qmnum = ls_pm-last_qmnum + 1.
      DATA(lv_qmnum) = CONV zabaputil_if_bus_pm_notif=>ty_s_qmel-qmnum( |{ ls_pm-last_qmnum WIDTH = 12 ALIGN = RIGHT PAD = '0' }| ).
      DATA(lv_reporter) = to_upper( field( is_row  = is_header
                                           iv_name = `REPORTEDBY` ) ).
      IF lv_reporter IS INITIAL.
        lv_reporter = sy-uname.
      ENDIF.
      DATA(lv_priority) = field( is_row  = is_header
                                 iv_name = `PRIORITY` ).
      INSERT VALUE #( qmnum     = lv_qmnum
                      qmart     = to_upper( iv_qmart )
                      qmtxt     = lv_text
                      artpr     = 'PM'
                      priok     = lv_priority
                      ernam     = sy-uname
                      erdat     = ls_now-date
                      qmdat     = ls_now-date
                      mzeit     = ls_now-time
                      qmnam     = lv_reporter
                      strmn     = ls_now-date
                      ltrmn     = CONV d( ls_now-date + 7 )
                      objnr     = |QM{ lv_qmnum }|
                      mawerk    = '1000'
                      rbnr      = ls_object-rbnr
                      arbplwerk = '1000' ) INTO TABLE ls_pm-t_qmel.
      INSERT VALUE #( qmnum = lv_qmnum
                      equnr = COND #( WHEN ls_object-kind = 'E' THEN ls_object-key )
                      tplnr = COND #( WHEN ls_object-kind = 'E' THEN ls_object-tplnr ELSE ls_object-key )
                      msaus = field( is_row  = is_header
                                     iv_name = `BREAKDOWN` ) ) INTO TABLE ls_pm-t_qmih.
      LOOP AT it_item ASSIGNING <ls_item>.
        DATA(lv_index) = sy-tabix.
        DATA(ls_item) = VALUE zabaputil_if_bus_pm_notif=>ty_s_notiteme(
                                  notif_no     = lv_qmnum
                                  item_key     = lv_index
                                  item_sort_no = lv_index
                                  descript     = field( is_row  = <ls_item>
                                                        iv_name = `DESCRIPT` )
                                  d_cat_typ    = 'C'
                                  d_codegrp    = to_upper( field( is_row  = <ls_item>
                                                                  iv_name = `D_CODEGRP` ) )
                                  d_code       = field( is_row  = <ls_item>
                                                        iv_name = `D_CODE` )
                                  dl_cat_typ   = 'B'
                                  dl_codegrp   = to_upper( field( is_row  = <ls_item>
                                                                  iv_name = `DL_CODEGRP` ) )
                                  dl_code      = field( is_row  = <ls_item>
                                                        iv_name = `DL_CODE` )
                                  created_by   = sy-uname
                                  created_date = ls_now-date ).
        IF ls_item-descript IS INITIAL.
          ls_item-descript = lv_text.
        ENDIF.
        ls_item-stxt_grpcd  = COND #( WHEN ls_item-d_codegrp IS NOT INITIAL THEN 'Damage codes' ).
        ls_item-txt_probcd  = code_text( iv_catalog = 'C'
                                         iv_group   = ls_item-d_codegrp
                                         iv_code    = ls_item-d_code ).
        ls_item-txt_grpcd   = COND #( WHEN ls_item-dl_codegrp IS NOT INITIAL THEN 'Object parts' ).
        ls_item-txt_objptcd = code_text( iv_catalog = 'B'
                                         iv_group   = ls_item-dl_codegrp
                                         iv_code    = ls_item-dl_code ).
        INSERT ls_item INTO TABLE ls_pm-t_item.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
      ev_qmnum = lv_qmnum.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { ls_pm-last_qmnum } saved|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_notif~read.

    CLEAR: es_header, et_item, et_task, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_qmel) = qmel_get( is_pm    = ls_pm
                              iv_qmnum = iv_qmnum ).

    IF ls_qmel IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { zabaputil_cl_bus_mock=>plain( iv_qmnum ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_qmih) = VALUE #( ls_pm-t_qmih[ qmnum = ls_qmel-qmnum ] OPTIONAL ).
      es_header = VALUE #( notif_no    = ls_qmel-qmnum
                           notif_type  = ls_qmel-qmart
                           short_text  = ls_qmel-qmtxt
                           priotype    = ls_qmel-artpr
                           priority    = ls_qmel-priok
                           equipment   = ls_qmih-equnr
                           funct_loc   = ls_qmih-tplnr
                           orderid     = ls_qmel-aufnr
                           created_by  = ls_qmel-ernam
                           created_on  = ls_qmel-erdat
                           changed_by  = ls_qmel-aenam
                           changed_on  = ls_qmel-aedat
                           notif_date  = ls_qmel-qmdat
                           notiftime   = ls_qmel-mzeit
                           reportedby  = ls_qmel-qmnam
                           desstdate   = ls_qmel-strmn
                           desenddate  = ls_qmel-ltrmn
                           breakdown   = ls_qmih-msaus
                           downtime    = ls_qmih-auszt
                           unit        = 'H'
                           catprofile  = ls_qmel-rbnr
                           planplant   = '1000'
                           plangroup   = '100'
                           maintplant  = '1000'
                           compdate    = ls_qmel-qmdab
                           sys_status  = COND #( WHEN ls_qmel-qmdab IS NOT INITIAL THEN 'NOCO'
                                                 WHEN ls_qmel-aufnr IS NOT INITIAL THEN 'NOPR ORAS'
                                                 ELSE 'OSNO' )
                           object_no   = ls_qmel-objnr
                           comp_code   = '1000'
                           co_area     = '1000' ).
      " no WHERE on NOTIF_NO: the transpiler reads a field that begins with NOT as a negation
      LOOP AT ls_pm-t_item INTO DATA(ls_item).
        IF ls_item-notif_no = ls_qmel-qmnum.
          INSERT ls_item INTO TABLE et_item.
        ENDIF.
      ENDLOOP.
      LOOP AT ls_pm-t_task INTO DATA(ls_task).
        IF ls_task-notif_no = ls_qmel-qmnum.
          INSERT ls_task INTO TABLE et_task.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_notif~change.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_qmel) = qmel_get( is_pm    = ls_pm
                              iv_qmnum = iv_qmnum ).
    DATA(lv_qmnum) = zabaputil_cl_bus_mock=>plain( iv_qmnum ).

    IF ls_qmel IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_qmel-qmdab IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } is completed and cannot be changed|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " what the X structure flags: short text, priority, reporter, dates, breakdown
      LOOP AT ls_pm-t_qmel ASSIGNING FIELD-SYMBOL(<ls_qmel>) WHERE qmnum = ls_qmel-qmnum.
        IF field( is_row = is_headerx iv_name = `SHORT_TEXT` ) IS NOT INITIAL.
          <ls_qmel>-qmtxt = field( is_row  = is_header
                                   iv_name = `SHORT_TEXT` ).
        ENDIF.
        IF field( is_row = is_headerx iv_name = `PRIORITY` ) IS NOT INITIAL.
          <ls_qmel>-priok = field( is_row  = is_header
                                   iv_name = `PRIORITY` ).
        ENDIF.
        IF field( is_row = is_headerx iv_name = `REPORTEDBY` ) IS NOT INITIAL.
          <ls_qmel>-qmnam = to_upper( field( is_row  = is_header
                                             iv_name = `REPORTEDBY` ) ).
        ENDIF.
        IF field( is_row = is_headerx iv_name = `DESSTDATE` ) IS NOT INITIAL.
          <ls_qmel>-strmn = field( is_row  = is_header
                                   iv_name = `DESSTDATE` ).
        ENDIF.
        IF field( is_row = is_headerx iv_name = `DESENDDATE` ) IS NOT INITIAL.
          <ls_qmel>-ltrmn = field( is_row  = is_header
                                   iv_name = `DESENDDATE` ).
        ENDIF.
        <ls_qmel>-aenam = sy-uname.
        <ls_qmel>-aedat = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      ENDLOOP.
      IF field( is_row = is_headerx iv_name = `BREAKDOWN` ) IS NOT INITIAL.
        LOOP AT ls_pm-t_qmih ASSIGNING FIELD-SYMBOL(<ls_qmih>) WHERE qmnum = ls_qmel-qmnum.
          <ls_qmih>-msaus = field( is_row  = is_header
                                   iv_name = `BREAKDOWN` ).
        ENDLOOP.
      ENDIF.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_notif~complete_task.

    CLEAR: ev_is_error, et_bapiret.

    task_set( EXPORTING iv_qmnum   = iv_qmnum
                        iv_key     = iv_task_key
                        iv_status  = 'TSCO'
                        iv_commit  = iv_commit
              CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_notif~close.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_qmel) = qmel_get( is_pm    = ls_pm
                              iv_qmnum = iv_qmnum ).
    DATA(lv_qmnum) = zabaputil_cl_bus_mock=>plain( iv_qmnum ).

    IF ls_qmel IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_qmel-qmdab IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } is already completed|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_pm-t_qmel ASSIGNING FIELD-SYMBOL(<ls_qmel>) WHERE qmnum = ls_qmel-qmnum.
        <ls_qmel>-qmdab = iv_date.
        <ls_qmel>-qmzab = iv_time.
        <ls_qmel>-aedat = iv_date.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_notif~set_task_success.

    CLEAR: ev_is_error, et_bapiret.

    task_set( EXPORTING iv_qmnum   = iv_qmnum
                        iv_key     = iv_task_key
                        iv_status  = 'TSSC'
                        iv_commit  = iv_commit
              CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_notif~read_list.

    CLEAR: et_qmel, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pm_get( )-t_qmel INTO DATA(ls_qmel).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-qmnum it_range = it_qmnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-qmart it_range = it_qmart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-erdat it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qmel-qmdat it_range = it_qmdat ) = abap_false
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

  METHOD qmel_get.

    DATA(lv_qmnum) = zabaputil_cl_bus_mock=>plain( iv_qmnum ).
    LOOP AT is_pm-t_qmel INTO DATA(ls_qmel).
      IF zabaputil_cl_bus_mock=>plain( ls_qmel-qmnum ) = lv_qmnum.
        result = ls_qmel.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD field.

    result = condense( zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val  = is_row
                                                                                comp = to_upper( iv_name ) ) ).

  ENDMETHOD.

  METHOD code_text.

    IF iv_group IS INITIAL OR iv_code IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_qaica) = zabaputil_cl_bus_mock=>qm_get( )-t_qaica.
    LOOP AT lt_qaica INTO DATA(ls_qaica) WHERE katalogart = iv_catalog.
      IF ls_qaica-codegruppe = to_upper( iv_group ) AND ls_qaica-code = iv_code.
        result = ls_qaica-kurztextcd.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD task_set.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_qmel) = qmel_get( is_pm    = ls_pm
                              iv_qmnum = iv_qmnum ).
    DATA(lv_qmnum) = zabaputil_cl_bus_mock=>plain( iv_qmnum ).
    DATA(lv_key) = |{ condense( |{ iv_key }| ) WIDTH = 4 ALIGN = RIGHT PAD = '0' }|.

    IF ls_qmel IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF ls_qmel-qmdab IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } is completed|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    " no WHERE on NOTIF_NO: the transpiler reads a field that begins with NOT as a negation
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    LOOP AT ls_pm-t_task ASSIGNING FIELD-SYMBOL(<ls_task>).
      IF <ls_task>-notif_no <> ls_qmel-qmnum OR <ls_task>-task_key <> lv_key.
        CONTINUE.
      ENDIF.
      IF <ls_task>-status = iv_status.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Task { lv_key } of notification { lv_qmnum } has the status { iv_status } already|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
      IF iv_status = 'TSSC' AND <ls_task>-status <> 'TSCO'.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Task { lv_key } of notification { lv_qmnum } is not completed yet|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
      <ls_task>-status           = iv_status.
      <ls_task>-changed_by       = sy-uname.
      <ls_task>-changed_date     = ls_now-date.
      IF iv_status = 'TSCO'.
        <ls_task>-carried_out_by   = sy-uname.
        <ls_task>-carried_out_date = ls_now-date.
        <ls_task>-carried_out_time = ls_now-time.
      ENDIF.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
      RETURN.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } has no task { lv_key }|
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

ENDCLASS.
