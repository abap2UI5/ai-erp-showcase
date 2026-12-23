"! Mock of zabaputil_if_bus_ewm_hu
CLASS zabaputil_cl_bus_ewm_hu_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_hu.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The header of a handling unit, by its identification or by its GUID. No handling
    "! unit: a message, and the result is initial.
    "! @parameter iv_guid_hu | the GUID - used when iv_huident is initial
    METHODS hu_find
      IMPORTING
        is_ewm        TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        iv_lgnum      TYPE clike
        iv_huident    TYPE clike OPTIONAL
        iv_guid_hu    TYPE zabaputil_if_bus_ewm_hu=>ty_guid OPTIONAL
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.

    "! Checks a work center, when one is given: it has to be one of the warehouse
    METHODS workstation_check
      IMPORTING
        is_ewm         TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        iv_lgnum       TYPE clike
        iv_workstation TYPE clike
      CHANGING
        ct_bapiret     TYPE bapirettab.

    "! The user holding the lock of a handling unit
    "! @parameter result | initial: not locked
    METHODS lock_holder
      IMPORTING
        is_ewm        TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        is_hu         TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_hu_m IMPLEMENTATION.

  METHOD hu_find.

    DATA lv_lgnum TYPE c LENGTH 4.

    lv_lgnum = iv_lgnum.
    IF iv_huident IS NOT INITIAL.
      result = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = is_ewm
                                                  iv_lgnum   = lv_lgnum
                                                  iv_huident = iv_huident ).
      IF result IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_huident ) } does not exist in warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
    ELSEIF iv_guid_hu IS NOT INITIAL.
      LOOP AT is_ewm-t_hu INTO result WHERE lgnum = lv_lgnum AND guid_hu = iv_guid_hu.
        RETURN.
      ENDLOOP.
      CLEAR result.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Handling unit does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ELSE.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No handling unit given`
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD workstation_check.

    DATA lv_lgnum       TYPE c LENGTH 4.
    DATA lv_workstation TYPE zabaputil_if_bus_ewm_cust=>ty_s_tworkst-workstation.

    IF iv_workstation IS INITIAL.
      RETURN.
    ENDIF.
    lv_lgnum       = iv_lgnum.
    lv_workstation = iv_workstation.
    IF NOT line_exists( is_ewm-t_workst[ lgnum       = lv_lgnum
                                         workstation = lv_workstation ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Work center { lv_workstation } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD lock_holder.

    LOOP AT is_ewm-t_hu_lock INTO DATA(ls_lock) WHERE lgnum = is_hu-lgnum AND huident = is_hu-huident.
      result = condense( ls_lock-user_name ).
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~create.

    DATA ls_hu      TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA ls_bin     TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.
    DATA lv_lgnum   TYPE c LENGTH 4.
    DATA lv_huident TYPE string.
    FIELD-SYMBOLS <lv_hutyp> TYPE any.

    CLEAR: ev_huident, es_header, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = iv_lgnum.
    DATA(ls_pmat) = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = ls_ewm
                                                            iv_matnr = iv_pmat ).
    IF ls_pmat IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Packaging material { iv_pmat } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_lgpla IS NOT INITIAL.
      ls_bin = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                   iv_lgnum = lv_lgnum
                                                   iv_lgpla = iv_lgpla ).
      IF ls_bin IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_lgpla } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.
    lv_huident = zabaputil_cl_bus_mock=>plain( iv_huident ).
    IF lv_huident IS NOT INITIAL
        AND zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                               iv_lgnum   = lv_lgnum
                                               iv_huident = lv_huident ) IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Handling unit { lv_huident } already exists|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      IF lv_huident IS INITIAL.
        " the number range of the packaging material
        ls_ewm-last_huident = ls_ewm-last_huident + 1.
        lv_huident = ls_ewm-last_huident.
      ENDIF.
      ls_hu-guid_hu    = zabaputil_cl_bus_mock=>ewm_guid_next( CHANGING cs_ewm = ls_ewm ).
      ls_hu-huident    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_huident
                                                                        iv_length = 20 ).
      ls_hu-lgnum      = lv_lgnum.
      ls_hu-lgtyp      = ls_bin-lgtyp.
      ls_hu-lgber      = ls_bin-lgber.
      ls_hu-lgpla      = ls_bin-lgpla.
      ls_hu-top        = abap_true.
      ls_hu-bottom     = abap_true.
      ls_hu-pmat_guid  = ls_pmat-matid.
      ls_hu-unit_gw    = 'KG'.
      ls_hu-unit_tw    = 'KG'.
      IF is_hu_create IS SUPPLIED.
        ASSIGN COMPONENT 'HUTYP' OF STRUCTURE is_hu_create TO <lv_hutyp>.
        IF sy-subrc = 0.
          ls_hu-hutyp = <lv_hutyp>.
        ENDIF.
      ENDIF.
      ls_hu-created_by = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_hu-created_at = zabaputil_cl_bus_mock=>ewm_time( ).
      INSERT ls_hu INTO TABLE ls_ewm-t_hu.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      ev_huident = ls_hu-huident.
      es_header  = ls_hu.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Handling unit { lv_huident } created|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read.

    CLEAR: es_header, ev_is_error, et_bapiret.

    es_header = hu_find( EXPORTING is_ewm     = zabaputil_cl_bus_mock=>ewm_get( )
                                   iv_lgnum   = iv_lgnum
                                   iv_huident = iv_huident
                         CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_by_bin.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_lgpla TYPE c LENGTH 18.

    CLEAR: et_headers, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    lv_lgpla = iv_lgpla.
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_hu INTO DATA(ls_hu) WHERE lgnum = lv_lgnum AND lgpla = lv_lgpla.
      INSERT ls_hu INTO TABLE et_headers.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_multi.

    CLEAR: et_headers, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    LOOP AT it_huident INTO DATA(lv_huident).
      DATA(ls_hu) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                       iv_lgnum   = iv_lgnum
                                                       iv_huident = lv_huident ).
      IF ls_hu IS NOT INITIAL AND NOT line_exists( et_headers[ guid_hu = ls_hu-guid_hu ] ).
        INSERT ls_hu INTO TABLE et_headers.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~select.

    CLEAR: et_headers, et_items, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `select( ) of ewm_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~repack_stock.

    DATA ls_quant TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_quan  TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lv_unit  TYPE c LENGTH 3.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_quan = iv_quan.
    lv_unit = iv_unit.
    DATA(ls_source) = hu_find( EXPORTING is_ewm     = ls_ewm
                                         iv_lgnum   = iv_lgnum
                                         iv_huident = iv_source_hu
                               CHANGING  ct_bapiret = et_bapiret ).
    DATA(ls_dest) = hu_find( EXPORTING is_ewm     = ls_ewm
                                       iv_lgnum   = iv_lgnum
                                       iv_huident = iv_dest_hu
                             CHANGING  ct_bapiret = et_bapiret ).
    workstation_check( EXPORTING is_ewm         = ls_ewm
                                 iv_lgnum       = iv_lgnum
                                 iv_workstation = iv_workstation
                       CHANGING  ct_bapiret     = et_bapiret ).

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      IF ls_source-guid_hu = ls_dest-guid_hu.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Source and destination handling unit are the same`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_dest-copst = abap_true.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_dest-huident ) } is already completed|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF lv_quan <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      LOOP AT ls_ewm-t_quant INTO ls_quant WHERE guid_parent = ls_source-guid_hu AND guid_stock = iv_guid_stock.
        EXIT.
      ENDLOOP.
      IF sy-subrc <> 0.
        CLEAR ls_quant.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Stock item not found in handling unit { zabaputil_cl_bus_mock=>plain( ls_source-huident ) }|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_quant-meins <> lv_unit.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { lv_unit } is not the unit { ls_quant-meins } of the stock|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_quan > ls_quant-quan.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Quantity is greater than the stock of the handling unit`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_quant ASSIGNING <ls_quant> WHERE guid_parent = ls_source-guid_hu AND guid_stock = iv_guid_stock.
        <ls_quant>-quan  = <ls_quant>-quan - lv_quan.
        <ls_quant>-quana = <ls_quant>-quan.
      ENDLOOP.
      DELETE ls_ewm-t_quant WHERE guid_parent = ls_source-guid_hu AND guid_stock = iv_guid_stock AND quan <= 0.
      zabaputil_cl_bus_mock=>ewm_quant_put( EXPORTING is_quant   = ls_quant
                                                      iv_huident = ls_dest-huident
                                                      iv_quan    = lv_quan
                                            CHANGING  cs_ewm     = ls_ewm ).
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~pack_hu.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `pack_hu( ) of ewm_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~change_header.

    DATA lv_huident TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr-huident.
    DATA lv_guid_hu TYPE zabaputil_if_bus_ewm_hu=>ty_guid.
    DATA lo_struct  TYPE REF TO cl_abap_structdescr.
    FIELD-SYMBOLS <ls_hu>   TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    FIELD-SYMBOLS <lv_from> TYPE any.
    FIELD-SYMBOLS <lv_to>   TYPE any.

    CLEAR: es_header, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    ASSIGN COMPONENT 'HUIDENT' OF STRUCTURE is_header TO <lv_from>.
    IF sy-subrc = 0.
      lv_huident = <lv_from>.
    ENDIF.
    ASSIGN COMPONENT 'GUID_HU' OF STRUCTURE is_header TO <lv_from>.
    IF sy-subrc = 0.
      lv_guid_hu = <lv_from>.
    ENDIF.
    DATA(ls_hu) = hu_find( EXPORTING is_ewm     = ls_ewm
                                     iv_lgnum   = iv_lgnum
                                     iv_huident = lv_huident
                                     iv_guid_hu = lv_guid_hu
                           CHANGING  ct_bapiret = et_bapiret ).
    workstation_check( EXPORTING is_ewm         = ls_ewm
                                 iv_lgnum       = iv_lgnum
                                 iv_workstation = iv_workstation
                       CHANGING  ct_bapiret     = et_bapiret ).

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_hu ASSIGNING <ls_hu> WHERE guid_hu = ls_hu-guid_hu.
        lo_struct ?= cl_abap_typedescr=>describe_by_data( <ls_hu> ).
        LOOP AT lo_struct->components INTO DATA(ls_component).
          " what identifies the handling unit and where it is does not change with its header
          IF ls_component-name = 'GUID_HU' OR ls_component-name = 'HUIDENT' OR ls_component-name = 'LGNUM'
              OR ls_component-name = 'LGTYP' OR ls_component-name = 'LGBER' OR ls_component-name = 'LGPLA'
              OR ls_component-name = 'CREATED_BY' OR ls_component-name = 'CREATED_AT'.
            CONTINUE.
          ENDIF.
          ASSIGN COMPONENT ls_component-name OF STRUCTURE is_header TO <lv_from>.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_hu> TO <lv_to>.
          <lv_to> = <lv_from>.
        ENDLOOP.
        <ls_hu>-changed_by = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_hu>-changed_at = zabaputil_cl_bus_mock=>ewm_time( ).
        es_header = <ls_hu>.
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~complete.

    FIELD-SYMBOLS <ls_hu> TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_hu) = hu_find( EXPORTING is_ewm     = ls_ewm
                                     iv_lgnum   = iv_lgnum
                                     iv_huident = iv_huident
                           CHANGING  ct_bapiret = et_bapiret ).
    workstation_check( EXPORTING is_ewm         = ls_ewm
                                 iv_lgnum       = iv_lgnum
                                 iv_workstation = iv_workstation
                       CHANGING  ct_bapiret     = et_bapiret ).
    IF ls_hu-copst = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_hu-huident ) } is already completed|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_hu ASSIGNING <ls_hu> WHERE guid_hu = ls_hu-guid_hu.
        <ls_hu>-copst      = abap_true.
        <ls_hu>-changed_by = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_hu>-changed_at = zabaputil_cl_bus_mock=>ewm_time( ).
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~print_label.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_hu) = hu_find( EXPORTING is_ewm     = ls_ewm
                                     iv_lgnum   = iv_lgnum
                                     iv_huident = iv_huident
                           CHANGING  ct_bapiret = et_bapiret ).
    IF iv_workstation IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No work center given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    workstation_check( EXPORTING is_ewm         = ls_ewm
                                 iv_lgnum       = iv_lgnum
                                 iv_workstation = iv_workstation
                       CHANGING  ct_bapiret     = et_bapiret ).

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " nothing is printed and nothing changes: the message is all there is
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Label of handling unit { zabaputil_cl_bus_mock=>plain( ls_hu-huident ) } printed|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_items.

    DATA ls_item TYPE zabaputil_if_bus_ewm_hu=>ty_s_huitm.
    DATA ls_tree TYPE zabaputil_if_bus_ewm_hu=>ty_s_hutree.

    CLEAR: es_header, et_headers, et_items, et_tree, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    es_header = hu_find( EXPORTING is_ewm     = ls_ewm
                                   iv_lgnum   = iv_lgnum
                                   iv_huident = iv_huident
                                   iv_guid_hu = iv_guid_hu
                         CHANGING  ct_bapiret = et_bapiret ).
    IF es_header IS NOT INITIAL.
      " the handling units of the mock are not nested: the hierarchy is the one node
      INSERT es_header INTO TABLE et_headers.
      ls_tree-guid = es_header-guid_hu.
      INSERT ls_tree INTO TABLE et_tree.
      LOOP AT ls_ewm-t_quant INTO DATA(ls_quant) WHERE guid_parent = es_header-guid_hu.
        CLEAR ls_item.
        MOVE-CORRESPONDING ls_quant TO ls_item.
        INSERT ls_item INTO TABLE et_items.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~lock.

    DATA ls_lock TYPE zabaputil_cl_bus_mock=>ty_s_ewm_hu_lock.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_hu) = hu_find( EXPORTING is_ewm     = ls_ewm
                                     iv_lgnum   = iv_lgnum
                                     iv_huident = iv_huident
                           CHANGING  ct_bapiret = et_bapiret ).
    IF NOT ( iv_scope = '1' OR iv_scope = '2' OR iv_scope = '3' ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Lock scope { iv_scope } is not valid|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DATA(lv_user) = condense( zabaputil_cl_util_util_context=>context_get_user_tech( ) ).
      DATA(lv_holder) = lock_holder( is_ewm = ls_ewm
                                     is_hu  = ls_hu ).
      IF lv_holder IS INITIAL.
        " a lock is no database change: it lives in the memory of the session only
        ls_lock-lgnum     = ls_hu-lgnum.
        ls_lock-huident   = ls_hu-huident.
        ls_lock-user_name = lv_user.
        INSERT ls_lock INTO TABLE ls_ewm-t_hu_lock.
        zabaputil_cl_bus_mock=>ewm_set( is_ewm = ls_ewm ).
      ELSEIF lv_holder <> lv_user.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_hu-huident ) } is locked by user { lv_holder }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~unlock.

    CLEAR: ev_is_error, et_bapiret.

    " as the lock module: releasing a lock that is not held is no error
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_hu) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                     iv_lgnum   = iv_lgnum
                                                     iv_huident = iv_huident ).
    IF ls_hu IS NOT INITIAL.
      DATA(lv_user) = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      DELETE ls_ewm-t_hu_lock WHERE lgnum = ls_hu-lgnum AND huident = ls_hu-huident AND user_name = lv_user.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm = ls_ewm ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~refresh_buffer.

    CLEAR: ev_is_error, et_bapiret.

    " the mock has no buffer besides the warehouse itself: nothing to reset
    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_hu INTO DATA(ls_hu).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>plain( ls_hu-lgnum ) <> zabaputil_cl_bus_mock=>plain( iv_lgnum )
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_hu-huident
                                                 it_range = it_huident ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_hu-lgtyp
                                                 it_range = it_lgtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_hu-lgpla
                                                 it_range = it_lgpla ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_hu
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_hu INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_idents_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_idents_list( ) of ewm_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_refs_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_hu_ref INTO DATA(ls_ref).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ref-docid
                                             it_range = it_docid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ref-guid_hu
                                                 it_range = it_guid_hu ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ref
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ref INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~select_stock_items.

    CLEAR: et_huitm, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `select_stock_items( ) of ewm_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~pack_stock.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `pack_stock( ) of ewm_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~read_stock_item.

    CLEAR: es_item, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_stock_item( ) of ewm_hu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_hu~load.

    DATA ls_ref    TYPE zabaputil_if_bus_ewm_hu=>ty_s_huref.
    DATA ls_tu     TYPE zabaputil_if_bus_ewm_tu=>ty_s_tu.
    DATA ls_tu_dlv TYPE zabaputil_if_bus_ewm_tu=>ty_s_bo_tu_dlv.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_hu) = hu_find( EXPORTING is_ewm     = ls_ewm
                                     iv_lgnum   = iv_lgnum
                                     iv_huident = iv_huident
                           CHANGING  ct_bapiret = et_bapiret ).
    DATA(lv_hu) = zabaputil_cl_bus_mock=>plain( iv_huident ).

    " the transportation unit, by its activity and - when given - its number
    DATA(lv_act) = zabaputil_cl_bus_mock=>plain( iv_tu_sr_act_num ).
    DATA(lv_num) = zabaputil_cl_bus_mock=>plain( iv_tu_num ).
    LOOP AT ls_ewm-t_tu INTO DATA(ls_any).
      IF zabaputil_cl_bus_mock=>plain( ls_any-tu_sr_act_num ) = lv_act
          AND ( lv_num IS INITIAL OR zabaputil_cl_bus_mock=>plain( ls_any-tu_num ) = lv_num ).
        ls_tu = ls_any.
      ENDIF.
    ENDLOOP.
    IF ls_tu IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transportation unit with activity { lv_act } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF ls_hu IS NOT INITIAL AND ls_tu IS NOT INITIAL.
      " the delivery the handling unit is packed for has to travel on the unit
      LOOP AT ls_ewm-t_hu_ref INTO DATA(ls_hu_ref) WHERE guid_hu = ls_hu-guid_hu.
        IF line_exists( ls_ewm-t_tu_dlv[ tu_sr_act_num = ls_tu-tu_sr_act_num
                                         docid         = ls_hu_ref-docid ] ).
          ls_ref = ls_hu_ref.
        ENDIF.
      ENDLOOP.
      IF ls_tu-status <> zabaputil_if_bus_ewm_tu=>cs_status-loading.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |The loading of transportation unit { zabaputil_cl_bus_mock=>plain( ls_tu-tu_num ) } is not started|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_ref IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { lv_hu } does not belong to a delivery of transportation unit { zabaputil_cl_bus_mock=>plain( ls_tu-tu_num ) }|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF line_exists( ls_ewm-t_tu_dlv[ tu_sr_act_num = ls_tu-tu_sr_act_num
                                           huident       = ls_hu-huident ] ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Handling unit { lv_hu } is loaded already|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      READ TABLE ls_ewm-t_tu_dlv INTO ls_tu_dlv WITH KEY tu_sr_act_num = ls_tu-tu_sr_act_num
                                                         docid         = ls_ref-docid.
      ls_tu_dlv-huident = ls_hu-huident.
      INSERT ls_tu_dlv INTO TABLE ls_ewm-t_tu_dlv.

      " the loading status of the delivery: partly, or completed with its last handling unit
      DATA(lv_hus)    = 0.
      DATA(lv_loaded) = 0.
      LOOP AT ls_ewm-t_hu_ref INTO ls_hu_ref WHERE docid = ls_ref-docid.
        lv_hus = lv_hus + 1.
        LOOP AT ls_ewm-t_hu INTO DATA(ls_other) WHERE guid_hu = ls_hu_ref-guid_hu.
          IF line_exists( ls_ewm-t_tu_dlv[ tu_sr_act_num = ls_tu-tu_sr_act_num
                                           huident       = ls_other-huident ] ).
            lv_loaded = lv_loaded + 1.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
      LOOP AT ls_ewm-t_dlv_status ASSIGNING FIELD-SYMBOL(<ls_status>)
           WHERE docid = ls_ref-docid AND status_type = zabaputil_if_bus_ewm_dlv=>cs_status_type-loading.
        <ls_status>-status_value = COND #( WHEN lv_loaded >= lv_hus
                                           THEN zabaputil_if_bus_ewm_dlv=>cs_status_value-completed
                                           ELSE zabaputil_if_bus_ewm_dlv=>cs_status_value-partly ).
      ENDLOOP.

      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Handling unit { lv_hu } loaded|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
