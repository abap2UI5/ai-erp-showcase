"! Mock of zabaputil_if_bus_ewm_wt
CLASS zabaputil_cl_bus_ewm_wt_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_wt.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A warehouse task of the warehouse, open or confirmed, found with or without the
    "! leading zeros of its number
    "! @parameter result | initial: no such task
    METHODS task_get
      IMPORTING
        is_ewm        TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        iv_lgnum      TYPE clike
        iv_tanum      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.

    "! abap_true when a task matches the ranges of a list read
    METHODS task_match
      IMPORTING
        is_task       TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c
        it_tanum      TYPE ANY TABLE
        it_who        TYPE ANY TABLE
        it_vlpla      TYPE ANY TABLE
        it_nlpla      TYPE ANY TABLE
        it_vlenr      TYPE ANY TABLE
        it_nlenr      TYPE ANY TABLE
        it_procty     TYPE ANY TABLE
        it_selopt     TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Confirms an open warehouse task, or only checks whether it could be confirmed:
    "! the stock moves from the source to the destination, the task is confirmed and a
    "! warehouse order without an open task is completed
    "! @parameter iv_quantity     | the quantity moved, in the alternative unit of the task
    "! @parameter iv_has_quantity | abap_true: iv_quantity is given - else the planned quantity
    "! @parameter iv_simulate     | abap_true: the checks only, nothing changes
    METHODS task_confirm
      IMPORTING
        iv_lgnum        TYPE clike
        iv_tanum        TYPE clike
        iv_nlpla        TYPE clike OPTIONAL
        iv_nlenr        TYPE clike OPTIONAL
        iv_vlenr        TYPE clike OPTIONAL
        iv_charg        TYPE clike OPTIONAL
        iv_quantity     TYPE zabaputil_cl_bus_mock=>ty_ewm_quan OPTIONAL
        iv_has_quantity TYPE abap_bool DEFAULT abap_false
        iv_unit         TYPE clike OPTIONAL
        iv_exccode      TYPE clike OPTIONAL
        iv_squit        TYPE abap_bool DEFAULT abap_true
        iv_zero         TYPE abap_bool DEFAULT abap_false
        iv_simulate     TYPE abap_bool DEFAULT abap_false
        iv_commit       TYPE abap_bool DEFAULT abap_false
      CHANGING
        ct_bapiret      TYPE bapirettab.

    "! Adds one task to the count of a bin
    METHODS bin_count_add
      IMPORTING
        iv_lgpla TYPE clike
        iv_at    TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c-confirmed_at
      CHANGING
        ct_count TYPE zabaputil_if_bus_ewm_wt=>ty_t_bin_count.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_wt_m IMPLEMENTATION.

  METHOD task_get.

    DATA lv_lgnum TYPE c LENGTH 4.

    lv_lgnum = iv_lgnum.
    DATA(lv_tanum) = zabaputil_cl_bus_mock=>plain( iv_tanum ).
    IF lv_tanum IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_ewm-t_task INTO result WHERE lgnum = lv_lgnum.
      IF zabaputil_cl_bus_mock=>plain( result-tanum ) = lv_tanum.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD task_match.

    result = xsdbool( zabaputil_cl_bus_mock=>range_match( iv_value = is_task-tanum
                                                          it_range = it_tanum ) = abap_true
                  AND zabaputil_cl_bus_mock=>range_match( iv_value = is_task-who
                                                          it_range = it_who ) = abap_true
                  AND zabaputil_cl_bus_mock=>range_match( iv_value = is_task-vlpla
                                                          it_range = it_vlpla ) = abap_true
                  AND zabaputil_cl_bus_mock=>range_match( iv_value = is_task-nlpla
                                                          it_range = it_nlpla ) = abap_true
                  AND zabaputil_cl_bus_mock=>range_match( iv_value = is_task-vlenr
                                                          it_range = it_vlenr ) = abap_true
                  AND zabaputil_cl_bus_mock=>range_match( iv_value = is_task-nlenr
                                                          it_range = it_nlenr ) = abap_true
                  AND zabaputil_cl_bus_mock=>range_match( iv_value = is_task-procty
                                                          it_range = it_procty ) = abap_true
                  AND zabaputil_cl_bus_mock=>selopt_match( is_row    = is_task
                                                           it_selopt = it_selopt ) = abap_true ).

  ENDMETHOD.

  METHOD task_confirm.

    DATA ls_quant   TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_lgnum   TYPE c LENGTH 4.
    DATA lv_charg   TYPE c LENGTH 10.
    DATA lv_exccode TYPE zabaputil_if_bus_ewm_cust=>ty_s_texcoie-exccode.
    DATA lv_quan    TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lv_parent  TYPE zabaputil_if_bus_ewm_hu=>ty_guid.
    DATA lv_found   TYPE abap_bool.
    DATA lv_whole   TYPE abap_bool.
    DATA lv_open    TYPE abap_bool.
    DATA lv_count   TYPE i.
    FIELD-SYMBOLS <ls_task>  TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    FIELD-SYMBOLS <ls_who>   TYPE zabaputil_if_bus_ewm_who=>ty_s_who.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum   = iv_lgnum.
    lv_charg   = iv_charg.
    lv_exccode = iv_exccode.
    DATA(ls_task) = task_get( is_ewm   = ls_ewm
                              iv_lgnum = lv_lgnum
                              iv_tanum = iv_tanum ).
    DATA(lv_tanum) = zabaputil_cl_bus_mock=>plain( iv_tanum ).
    IF ls_task IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse task { lv_tanum } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF ls_task-tostat = 'C'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse task { lv_tanum } is already confirmed|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    " what was done differently
    IF iv_nlpla IS NOT INITIAL.
      DATA(ls_bin) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                         iv_lgnum = lv_lgnum
                                                         iv_lgpla = iv_nlpla ).
      IF ls_bin IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_nlpla } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
      ls_task-nltyp = ls_bin-lgtyp.
      ls_task-nlber = ls_bin-lgber.
      ls_task-nlpla = ls_bin-lgpla.
    ENDIF.
    IF iv_nlenr IS NOT INITIAL.
      DATA(ls_hu) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                       iv_lgnum   = lv_lgnum
                                                       iv_huident = iv_nlenr ).
      IF ls_hu IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_nlenr ) } does not exist in warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
      ls_task-nlenr    = ls_hu-huident.
      ls_task-dguid_hu = ls_hu-guid_hu.
    ENDIF.
    IF iv_vlenr IS NOT INITIAL.
      ls_hu = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                 iv_lgnum   = lv_lgnum
                                                 iv_huident = iv_vlenr ).
      IF ls_hu IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_vlenr ) } does not exist in warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
      ls_task-vlenr    = ls_hu-huident.
      ls_task-sguid_hu = ls_hu-guid_hu.
      ls_task-vltyp    = ls_hu-lgtyp.
      ls_task-vlber    = ls_hu-lgber.
      ls_task-vlpla    = ls_hu-lgpla.
    ENDIF.
    IF lv_charg IS NOT INITIAL AND lv_charg <> ls_task-charg.
      LOOP AT ls_ewm-t_batch INTO DATA(ls_batch) WHERE matid = ls_task-matid AND charg = lv_charg.
        ls_task-charg   = ls_batch-charg.
        ls_task-batchid = ls_batch-batchid.
        ls_task-vfdat   = ls_batch-vfdat.
      ENDLOOP.
      IF ls_task-charg <> lv_charg.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Batch { lv_charg } does not exist for the product of the task|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
    ENDIF.

    " the quantity moved
    lv_quan = ls_task-vsola.
    IF iv_has_quantity = abap_true AND ls_task-flghuto = abap_false.
      lv_quan = iv_quantity.
      IF iv_unit IS NOT INITIAL AND iv_unit <> ls_task-altme.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_unit } is not the unit { ls_task-altme } of the task|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
      IF lv_quan < 0 OR ( lv_quan = 0 AND iv_zero = abap_false ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF lv_quan > ls_task-vsola.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Quantity is greater than the quantity of the task`
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF lv_quan < ls_task-vsola AND lv_exccode IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `A quantity difference needs an exception code`
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
    ELSEIF iv_has_quantity = abap_false AND iv_squit = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter the quantity moved`
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.
    IF lv_exccode IS NOT INITIAL AND NOT line_exists( ls_ewm-t_exccode[ lgnum   = lv_lgnum
                                                                        exccode = lv_exccode ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Exception code { lv_exccode } is not allowed|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

    " where the stock goes to, and where it comes from
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( ct_bapiret ) = abap_false.
      IF zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                             iv_lgnum = lv_lgnum
                                             iv_lgpla = ls_task-nlpla ) IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse task { lv_tanum } has no destination bin|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
      IF ls_task-flghuto = abap_true.
        IF zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                              iv_lgnum   = lv_lgnum
                                              iv_huident = ls_task-vlenr ) IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse task { lv_tanum } has no source handling unit|
                                                             CHANGING  ct_bapiret = ct_bapiret ).
        ENDIF.
      ELSEIF lv_quan > 0.
        IF ls_task-vlenr IS NOT INITIAL.
          lv_parent = ls_task-sguid_hu.
        ELSE.
          lv_parent = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                          iv_lgnum = lv_lgnum
                                                          iv_lgpla = ls_task-vlpla )-guid_loc.
        ENDIF.
        LOOP AT ls_ewm-t_quant INTO ls_quant
             WHERE lgnum = lv_lgnum AND guid_parent = lv_parent AND matid = ls_task-matid
               AND charg = ls_task-charg AND cat = ls_task-cat.
          lv_found = abap_true.
          EXIT.
        ENDLOOP.
        IF lv_found = abap_false OR ls_quant-quan < lv_quan.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Not enough stock at the source of warehouse task { lv_tanum }|
                                                             CHANGING  ct_bapiret = ct_bapiret ).
        ENDIF.
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( ct_bapiret ) = abap_true OR iv_simulate = abap_true.
      RETURN.
    ENDIF.

    " the stock moves
    IF ls_task-flghuto = abap_true.
      zabaputil_cl_bus_mock=>ewm_hu_move( EXPORTING iv_lgnum   = lv_lgnum
                                                    iv_huident = ls_task-vlenr
                                                    iv_lgpla   = ls_task-nlpla
                                          CHANGING  cs_ewm     = ls_ewm ).
    ELSEIF lv_quan > 0.
      " nothing moved (a full difference) moves no stock
      IF ls_task-vlenr IS NOT INITIAL AND ls_task-nlenr IS INITIAL AND lv_quan = ls_quant-quan.
        " all a handling unit holds, and no handling unit to pick into: the handling unit moves
        LOOP AT ls_ewm-t_quant TRANSPORTING NO FIELDS WHERE guid_parent = ls_task-sguid_hu.
          lv_count = lv_count + 1.
        ENDLOOP.
        lv_whole = xsdbool( lv_count = 1 ).
      ENDIF.
      IF lv_whole = abap_true.
        zabaputil_cl_bus_mock=>ewm_hu_move( EXPORTING iv_lgnum   = lv_lgnum
                                                      iv_huident = ls_task-vlenr
                                                      iv_lgpla   = ls_task-nlpla
                                            CHANGING  cs_ewm     = ls_ewm ).
      ELSE.
        LOOP AT ls_ewm-t_quant ASSIGNING <ls_quant> WHERE guid_parent = lv_parent AND guid_stock = ls_quant-guid_stock.
          <ls_quant>-quan  = <ls_quant>-quan - lv_quan.
          <ls_quant>-quana = <ls_quant>-quan.
        ENDLOOP.
        DELETE ls_ewm-t_quant WHERE guid_parent = lv_parent AND guid_stock = ls_quant-guid_stock AND quan <= 0.
        IF ls_task-nlenr IS NOT INITIAL.
          " the handling unit picked into is at the destination with the confirmation
          zabaputil_cl_bus_mock=>ewm_hu_move( EXPORTING iv_lgnum   = lv_lgnum
                                                        iv_huident = ls_task-nlenr
                                                        iv_lgpla   = ls_task-nlpla
                                              CHANGING  cs_ewm     = ls_ewm ).
          zabaputil_cl_bus_mock=>ewm_quant_put( EXPORTING is_quant   = ls_quant
                                                          iv_huident = ls_task-nlenr
                                                          iv_quan    = lv_quan
                                                CHANGING  cs_ewm     = ls_ewm ).
        ELSE.
          zabaputil_cl_bus_mock=>ewm_quant_put( EXPORTING is_quant = ls_quant
                                                          iv_lgpla = ls_task-nlpla
                                                          iv_quan  = lv_quan
                                                CHANGING  cs_ewm   = ls_ewm ).
        ENDIF.
      ENDIF.
    ENDIF.

    " the task is confirmed
    ls_task-tostat       = 'C'.
    ls_task-nista        = lv_quan.
    ls_task-nistm        = lv_quan.
    ls_task-ndifa        = ls_task-vsola - lv_quan.
    ls_task-ndifm        = ls_task-ndifa.
    ls_task-confirmed_by = zabaputil_cl_util_util_context=>context_get_user_tech( ).
    ls_task-confirmed_at = zabaputil_cl_bus_mock=>ewm_time( ).
    LOOP AT ls_ewm-t_rsrc INTO DATA(ls_rsrc) WHERE lgnum = lv_lgnum AND user_name = ls_task-confirmed_by.
      ls_task-rsrc = ls_rsrc-rsrc.
    ENDLOOP.
    LOOP AT ls_ewm-t_task ASSIGNING <ls_task> WHERE lgnum = lv_lgnum AND tanum = ls_task-tanum.
      <ls_task> = ls_task.
    ENDLOOP.

    " a warehouse order without an open task is done
    IF ls_task-who IS NOT INITIAL.
      LOOP AT ls_ewm-t_task TRANSPORTING NO FIELDS WHERE lgnum = lv_lgnum AND who = ls_task-who AND tostat <> 'C'.
        lv_open = abap_true.
      ENDLOOP.
      IF lv_open = abap_false.
        LOOP AT ls_ewm-t_who ASSIGNING <ls_who> WHERE lgnum = lv_lgnum AND who = ls_task-who.
          <ls_who>-status = 'C'.
          CLEAR <ls_who>-rsrc.
        ENDLOOP.
      ENDIF.
    ENDIF.

    zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                    iv_commit = iv_commit ).
    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse task { lv_tanum } confirmed|
                                                                 iv_type    = 'S'
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD bin_count_add.

    DATA ls_count TYPE zabaputil_if_bus_ewm_wt=>ty_s_bin_count.
    FIELD-SYMBOLS <ls_count> TYPE zabaputil_if_bus_ewm_wt=>ty_s_bin_count.

    IF iv_lgpla IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE ct_count ASSIGNING <ls_count> WITH KEY lgpla = iv_lgpla.
    IF sy-subrc <> 0.
      ls_count-lgpla = iv_lgpla.
      INSERT ls_count INTO TABLE ct_count ASSIGNING <ls_count>.
    ENDIF.
    <ls_count>-tasks = <ls_count>-tasks + 1.
    IF iv_at > <ls_count>-last_at.
      <ls_count>-last_at = iv_at.
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~create_hu.

    DATA ls_task  TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.
    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_nltyp TYPE c LENGTH 4.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = iv_lgnum.
    lv_nltyp = iv_nltyp.
    DATA(ls_hu) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                     iv_lgnum   = lv_lgnum
                                                     iv_huident = iv_huident ).
    IF ls_hu IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_huident ) } does not exist in warehouse { lv_lgnum }|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_procty IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No warehouse process type given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    DATA(ls_bin) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                       iv_lgnum = lv_lgnum
                                                       iv_lgpla = iv_nlpla ).
    IF iv_nlpla IS INITIAL.
      " the mock has no putaway strategy that would find a bin
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No destination bin given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_bin IS INITIAL OR ( lv_nltyp IS NOT INITIAL AND lv_nltyp <> ls_bin-lgtyp ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_nlpla } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_bin-lgpla = ls_hu-lgpla.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The handling unit is on storage bin { iv_nlpla } already|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      ls_ewm-last_tanum   = ls_ewm-last_tanum + 1.
      ls_task-lgnum       = lv_lgnum.
      ls_task-tanum       = ls_ewm-last_tanum.
      ls_task-tapos       = '0001'.
      ls_task-flghuto     = abap_true.
      ls_task-procty      = iv_procty.
      ls_task-trart       = '3'.
      ls_task-vltyp       = ls_hu-lgtyp.
      ls_task-vlber       = ls_hu-lgber.
      ls_task-vlpla       = ls_hu-lgpla.
      ls_task-vlenr       = ls_hu-huident.
      ls_task-sguid_hu    = ls_hu-guid_hu.
      ls_task-nltyp       = ls_bin-lgtyp.
      ls_task-nlber       = ls_bin-lgber.
      ls_task-nlpla       = ls_bin-lgpla.
      ls_task-created_by  = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_task-created_at  = zabaputil_cl_bus_mock=>ewm_time( ).
      IF iv_squit = abap_true.
        " confirmed at once: the handling unit is on the destination bin
        ls_task-tostat       = 'C'.
        ls_task-confirmed_by = ls_task-created_by.
        ls_task-confirmed_at = ls_task-created_at.
        zabaputil_cl_bus_mock=>ewm_hu_move( EXPORTING iv_lgnum   = lv_lgnum
                                                      iv_huident = ls_hu-huident
                                                      iv_lgpla   = ls_bin-lgpla
                                            CHANGING  cs_ewm     = ls_ewm ).
      ENDIF.
      INSERT ls_task INTO TABLE ls_ewm-t_task.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      ev_tanum = ls_task-tanum.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Warehouse task { zabaputil_cl_bus_mock=>plain( ls_task-tanum ) } created|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~create.

    CLEAR: ev_tanum, et_ltap_vb, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~create_from_request.

    CLEAR: et_ltap_vb, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create_from_request( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~create_product.

    DATA ls_task   TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.
    DATA ls_quant  TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_lgnum  TYPE c LENGTH 4.
    DATA lv_charg  TYPE c LENGTH 10.
    DATA lv_cat    TYPE c LENGTH 2.
    DATA lv_quan   TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lv_parent TYPE zabaputil_if_bus_ewm_hu=>ty_guid.
    DATA ls_hu     TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA ls_from   TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.
    DATA lv_found  TYPE abap_bool.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_before) = ls_ewm.
    lv_lgnum = iv_lgnum.
    lv_charg = to_upper( condense( iv_charg ) ).
    lv_cat   = to_upper( condense( iv_cat ) ).
    lv_quan  = iv_quantity.

    DATA(ls_product) = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = ls_ewm
                                                               iv_matnr = iv_matnr ).
    IF ls_product IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Product { zabaputil_cl_bus_mock=>plain( iv_matnr ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_procty IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No warehouse process type given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF lv_quan <= 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_unit IS NOT INITIAL AND to_upper( condense( iv_unit ) ) <> ls_product-meins AND ls_product IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_unit } is not the base unit { ls_product-meins } of the product|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " where the stock comes from: a handling unit, else loose on the source bin
    IF iv_vlenr IS NOT INITIAL.
      ls_hu = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                 iv_lgnum   = lv_lgnum
                                                 iv_huident = iv_vlenr ).
      IF ls_hu IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_vlenr ) } does not exist in warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      lv_parent = ls_hu-guid_hu.
      ls_from = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                    iv_lgnum = lv_lgnum
                                                    iv_lgpla = ls_hu-lgpla ).
    ELSE.
      ls_from = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                    iv_lgnum = lv_lgnum
                                                    iv_lgpla = iv_vlpla ).
      IF ls_from IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_vlpla } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      lv_parent = ls_from-guid_loc.
    ENDIF.
    DATA(ls_to) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                      iv_lgnum = lv_lgnum
                                                      iv_lgpla = iv_nlpla ).
    IF iv_nlpla IS INITIAL.
      " the mock has no putaway strategy that would find a bin
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No destination bin given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_to IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_nlpla } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_quant INTO ls_quant
           WHERE lgnum = lv_lgnum AND guid_parent = lv_parent AND matid = ls_product-matid.
        IF ( lv_charg IS INITIAL OR ls_quant-charg = lv_charg ) AND ( lv_cat IS INITIAL OR ls_quant-cat = lv_cat ).
          lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_found = abap_false OR ls_quant-quan < lv_quan.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Not enough stock of product { zabaputil_cl_bus_mock=>plain( iv_matnr ) } at the source|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_from-lgpla = ls_to-lgpla AND iv_nlenr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The stock is on storage bin { iv_nlpla } already|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      ls_ewm-last_tanum     = ls_ewm-last_tanum + 1.
      ls_task-lgnum         = lv_lgnum.
      ls_task-tanum         = ls_ewm-last_tanum.
      ls_task-tapos         = '0001'.
      ls_task-procty        = iv_procty.
      ls_task-trart         = '3'.
      ls_task-matid         = ls_quant-matid.
      ls_task-cat           = ls_quant-cat.
      ls_task-owner         = ls_quant-owner.
      ls_task-owner_role    = ls_quant-owner_role.
      ls_task-entitled      = ls_quant-entitled.
      ls_task-entitled_role = ls_quant-entitled_role.
      ls_task-charg         = ls_quant-charg.
      ls_task-batchid       = ls_quant-batchid.
      ls_task-vfdat         = ls_quant-vfdat.
      ls_task-meins         = ls_product-meins.
      ls_task-altme         = ls_product-meins.
      ls_task-vsolm         = lv_quan.
      ls_task-vsola         = lv_quan.
      ls_task-vltyp         = ls_from-lgtyp.
      ls_task-vlber         = ls_from-lgber.
      ls_task-vlpla         = ls_from-lgpla.
      ls_task-vlenr         = ls_hu-huident.
      ls_task-sguid_hu      = ls_hu-guid_hu.
      ls_task-nltyp         = ls_to-lgtyp.
      ls_task-nlber         = ls_to-lgber.
      ls_task-nlpla         = ls_to-lgpla.
      ls_task-created_by    = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_task-created_at    = zabaputil_cl_bus_mock=>ewm_time( ).
      INSERT ls_task INTO TABLE ls_ewm-t_task.
      zabaputil_cl_bus_mock=>ewm_set( ls_ewm ).
      ev_tanum = ls_task-tanum.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Warehouse task { zabaputil_cl_bus_mock=>plain( ls_task-tanum ) } created|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).

      IF iv_squit = abap_true.
        " confirmed at once, as the real call does with SQUIT: the stock moves
        task_confirm( EXPORTING iv_lgnum   = lv_lgnum
                                iv_tanum   = ls_task-tanum
                                iv_nlenr   = iv_nlenr
                                iv_commit  = iv_commit
                      CHANGING  ct_bapiret = et_bapiret ).
        IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_true.
          " nothing of it stays, as after the rollback
          zabaputil_cl_bus_mock=>ewm_set( ls_before ).
          CLEAR ev_tanum.
        ENDIF.
      ELSE.
        zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                        iv_commit = iv_commit ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~change.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read.

    CLEAR: es_task, ev_is_open, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    es_task = task_get( is_ewm   = zabaputil_cl_bus_mock=>ms_ewm
                        iv_lgnum = iv_lgnum
                        iv_tanum = iv_tanum ).
    IF es_task IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Warehouse task { zabaputil_cl_bus_mock=>plain( iv_tanum ) } does not exist in warehouse { iv_lgnum }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ev_is_open = xsdbool( es_task-tostat <> 'C' ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~confirm.

    CLEAR: ev_is_error, et_bapiret.

    task_confirm( EXPORTING iv_lgnum   = iv_lgnum
                            iv_tanum   = iv_tanum
                            iv_commit  = iv_commit
                  CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~confirm_quantity.

    DATA lv_quan TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.

    CLEAR: ev_is_error, et_bapiret.

    lv_quan = iv_quantity.
    " nothing moved is a full difference - with an exception code
    task_confirm( EXPORTING iv_lgnum        = iv_lgnum
                            iv_tanum        = iv_tanum
                            iv_nlenr        = iv_nlenr
                            iv_quantity     = lv_quan
                            iv_has_quantity = abap_true
                            iv_unit         = iv_altme
                            iv_exccode      = iv_exccode
                            iv_zero         = xsdbool( iv_exccode IS NOT INITIAL )
                            iv_commit       = iv_commit
                  CHANGING  ct_bapiret      = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_open_by_bins.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_open_by_bins( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~cancel.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `cancel( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~count_by_bins.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_from, et_to, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum.
      IF iv_confirmed = abap_true.
        IF ls_task-tostat <> 'C' OR ls_task-confirmed_at < iv_since.
          CONTINUE.
        ENDIF.
      ELSEIF ls_task-tostat = 'C'.
        CONTINUE.
      ENDIF.
      bin_count_add( EXPORTING iv_lgpla = ls_task-vlpla
                               iv_at    = ls_task-confirmed_at
                     CHANGING  ct_count = et_from ).
      bin_count_add( EXPORTING iv_lgpla = ls_task-nlpla
                               iv_at    = ls_task-confirmed_at
                     CHANGING  ct_count = et_to ).
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_by_selection.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_by_selection( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_multi.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_multi( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_by_who.

    DATA ls_open  TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_o.
    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    DATA(lv_who) = zabaputil_cl_bus_mock=>plain( iv_who ).
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum AND tostat <> 'C' AND who IS NOT INITIAL.
      IF zabaputil_cl_bus_mock=>plain( ls_task-who ) = lv_who.
        CLEAR ls_open.
        MOVE-CORRESPONDING ls_task TO ls_open.
        INSERT ls_open INTO TABLE et_tasks.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_by_source_hu.

    DATA ls_open  TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_o.
    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    DATA(lv_huident) = zabaputil_cl_bus_mock=>plain( iv_huident ).
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum AND tostat <> 'C' AND vlenr IS NOT INITIAL.
      IF zabaputil_cl_bus_mock=>plain( ls_task-vlenr ) = lv_huident.
        CLEAR ls_open.
        MOVE-CORRESPONDING ls_task TO ls_open.
        INSERT ls_open INTO TABLE et_tasks.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_by_delivery.

    DATA ls_task4dlv TYPE zabaputil_if_bus_ewm_wt=>ty_s_wt4dlv.
    DATA lv_lgnum    TYPE c LENGTH 4.
    DATA lv_doccat   TYPE c LENGTH 3.
    DATA lt_docid    TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_wt=>ty_s_ordim_c-rdocid WITH EMPTY KEY.
    FIELD-SYMBOLS <lv_docno> TYPE any.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    lv_lgnum  = to_upper( condense( iv_lgnum ) ).
    lv_doccat = to_upper( condense( iv_doccat ) ).

    " the rows of the document table: the number itself, or a row with a field DOCNO
    LOOP AT it_docno ASSIGNING FIELD-SYMBOL(<ls_row>).
      UNASSIGN <lv_docno>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT `DOCNO` OF STRUCTURE <ls_row> TO <lv_docno>.
      ELSE.
        ASSIGN <ls_row> TO <lv_docno>.
      ENDIF.
      IF <lv_docno> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      DATA(lv_docno) = zabaputil_cl_bus_mock=>plain( <lv_docno> ).
      LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_dlv_header INTO DATA(ls_dlv) WHERE doccat = lv_doccat.
        IF zabaputil_cl_bus_mock=>plain( ls_dlv-docno ) = lv_docno.
          INSERT ls_dlv-docid INTO TABLE lt_docid.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum AND rdocid IS NOT INITIAL.
      IF line_exists( lt_docid[ table_line = ls_task-rdocid ] ).
        CLEAR ls_task4dlv.
        MOVE-CORRESPONDING ls_task TO ls_task4dlv.
        INSERT ls_task4dlv INTO TABLE et_tasks.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~change_attributes.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change_attributes( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~simulate_confirm.

    CLEAR: ev_ok, ev_severity, ev_ser_err, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `simulate_confirm( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~confirm_with_changes.

    DATA lv_quan TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    IF iv_quantity IS SUPPLIED.
      lv_quan = iv_quantity.
    ENDIF.
    " the mock creates no follow-up task: ev_tanum stays initial
    task_confirm( EXPORTING iv_lgnum        = iv_lgnum
                            iv_tanum        = iv_tanum
                            iv_nlpla        = iv_nlpla
                            iv_nlenr        = iv_nlenr
                            iv_vlenr        = iv_vlenr
                            iv_charg        = iv_charg
                            iv_quantity     = lv_quan
                            iv_has_quantity = xsdbool( iv_quantity IS SUPPLIED )
                            iv_unit         = iv_unit
                            iv_exccode      = iv_exccode
                            iv_squit        = iv_squit
                            iv_commit       = iv_commit
                  CHANGING  ct_bapiret      = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~simulate_with_changes.

    DATA lv_quan TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.

    CLEAR: ev_ok, ev_severity, ev_is_error, et_bapiret.

    IF iv_quantity IS SUPPLIED.
      lv_quan = iv_quantity.
    ENDIF.
    task_confirm( EXPORTING iv_lgnum        = iv_lgnum
                            iv_tanum        = iv_tanum
                            iv_nlpla        = iv_nlpla
                            iv_nlenr        = iv_nlenr
                            iv_vlenr        = iv_vlenr
                            iv_charg        = iv_charg
                            iv_quantity     = lv_quan
                            iv_has_quantity = xsdbool( iv_quantity IS SUPPLIED )
                            iv_unit         = iv_unit
                            iv_exccode      = iv_exccode
                            iv_squit        = iv_squit
                            iv_simulate     = abap_true
                  CHANGING  ct_bapiret      = et_bapiret ).
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_true.
      ev_severity = 'E'.
    ELSE.
      ev_ok = abap_true.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~create_bin_denial.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create_bin_denial( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_by_hu.

    CLEAR: et_tasks, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_by_hu( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_single.

    CLEAR: es_ordim_o, et_ordim_c, et_ordim_os, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_single( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~verify_exception_code.

    CLEAR: ev_valid, es_exccode, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `verify_exception_code( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~determine_storage_control.

    CLEAR: ev_iltyp, ev_ilber, ev_ilpla, ev_iprocty, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `determine_storage_control( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~notify_resource_exec.

    CLEAR: et_ordim_o, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `notify_resource_exec( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_open_list.

    DATA ls_open  TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_o.
    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_data, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum AND tostat <> 'C'.
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF task_match( is_task   = ls_task
                     it_tanum  = it_tanum
                     it_who    = it_who
                     it_vlpla  = it_vlpla
                     it_nlpla  = it_nlpla
                     it_vlenr  = it_vlenr
                     it_nlenr  = it_nlenr
                     it_procty = it_procty
                     it_selopt = it_selopt ) = abap_true.
        CLEAR ls_open.
        MOVE-CORRESPONDING ls_task TO ls_open.
        INSERT ls_open INTO TABLE et_data.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~read_confirmed_list.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_data, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum AND tostat = 'C'.
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF task_match( is_task   = ls_task
                     it_tanum  = it_tanum
                     it_who    = it_who
                     it_vlpla  = it_vlpla
                     it_nlpla  = it_nlpla
                     it_vlenr  = it_vlenr
                     it_nlenr  = it_nlenr
                     it_procty = it_procty
                     it_selopt = it_selopt ) = abap_true.
        INSERT ls_task INTO TABLE et_data.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_wt~check_open_task.

    CLEAR: ev_exists, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `check_open_task( ) of ewm_wt is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
