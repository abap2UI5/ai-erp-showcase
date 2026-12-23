"! The backend of the process "Forklift check": the questions from the
"! table zcerp_ewm_chk_q, the answers to the table zcerp_ewm_chk_r, the
"! resource through business-api (zabaputil_if_bus_ewm_rsrc=>read and
"! logoff). Both tables are reached through
"! zabaputil_cl_bus_factory=>ca_table; in the mock they start empty, so
"! the questions are those built into the process. Nothing of it has run
"! on an ERP system.
CLASS zcerp_cl_ewm_mob_chk_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_chk_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_logoff,
        lgnum TYPE c LENGTH 4,
        rsrc  TYPE c LENGTH 18,
      END OF ty_s_logoff.
    TYPES ty_t_logoff TYPE STANDARD TABLE OF ty_s_logoff WITH EMPTY KEY.
    TYPES ty_t_question TYPE STANDARD TABLE OF zcerp_ewm_chk_q WITH EMPTY KEY.
    TYPES ty_t_answer TYPE STANDARD TABLE OF zcerp_ewm_chk_r WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF cs_table,
        question TYPE string VALUE `ZCERP_EWM_CHK_Q`,
        answer   TYPE string VALUE `ZCERP_EWM_CHK_R`,
      END OF cs_table.

    "! The mock of both tables starts empty
    CLASS-METHODS sample_register.

    "! A range of one value
    CLASS-METHODS eq
      IMPORTING
        name          TYPE string
        value         TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_s_filter_multi.

    "! The questions of a warehouse and a resource type
    CLASS-METHODS questions_read
      IMPORTING
        iv_warehouse  TYPE clike
        iv_type       TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_question.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_chk_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_chk_backend~read_resource_type.

    DATA ls_rsrc    TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                           iv_rsrc     = to_upper( condense( iv_resource ) )
                                                 IMPORTING es_resource = ls_rsrc
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_rsrc IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Resource { iv_resource } not found in warehouse { iv_warehouse }|.
    ENDIF.
    result = condense( ls_rsrc-rsrc_type ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chk_backend~read_questions.

    DATA(lv_warehouse) = to_upper( condense( iv_warehouse ) ).
    DATA(lt_row) = questions_read( iv_warehouse = lv_warehouse
                                   iv_type      = to_upper( condense( iv_resource_type ) ) ).
    IF lt_row IS INITIAL.
      lt_row = questions_read( iv_warehouse = lv_warehouse
                               iv_type      = `` ).
    ENDIF.
    LOOP AT lt_row INTO DATA(ls_row) WHERE question_text IS NOT INITIAL.
      INSERT CONV string( ls_row-question_text ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chk_backend~save.

    DATA lt_row TYPE ty_t_answer.
    DATA lt_known TYPE ty_t_answer.
    DATA lv_now TYPE p LENGTH 15 DECIMALS 0.

    DATA(lv_warehouse) = CONV zcerp_ewm_chk_r-lgnum( to_upper( condense( iv_warehouse ) ) ).
    DATA(lv_resource) = CONV zcerp_ewm_chk_r-rsrc( to_upper( condense( iv_resource ) ) ).
    DATA(lv_check_id) = CONV zcerp_ewm_chk_r-check_id( iv_check_id ).
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = cs_table-answer
                                                           it_selopt   = VALUE #( ( eq( name  = `LGNUM`
                                                                                        value = lv_warehouse ) )
                                                                                  ( eq( name  = `RSRC`
                                                                                        value = lv_resource ) )
                                                                                  ( eq( name  = `CHECK_ID`
                                                                                        value = lv_check_id ) ) )
                                                           iv_max_rows = 1
                                                 IMPORTING et_data     = lt_known
                                                           ev_is_error = result-is_error
                                                           et_bapiret  = DATA(lt_bapiret) ).
    IF result-is_error = abap_true.
      result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_known IS NOT INITIAL.
      result-is_known = abap_true.
      RETURN.
    ENDIF.

    lv_now = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    LOOP AT it_answer INTO DATA(ls_answer).
      INSERT VALUE #( lgnum         = lv_warehouse
                      rsrc          = lv_resource
                      check_id      = lv_check_id
                      question_no   = ls_answer-question_no
                      checked_at    = lv_now
                      checked_by    = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      rsrc_type     = to_upper( iv_resource_type )
                      question_text = ls_answer-question
                      answer_ok     = ls_answer-is_ok
                      defect        = ls_answer-defect ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = cs_table-answer
                                                             it_data     = lt_row
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = result-is_error
                                                             et_bapiret  = lt_bapiret ).
    IF result-is_error = abap_true.
      result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chk_backend~log_off.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(lt_data) = VALUE ty_t_logoff( ( lgnum = to_upper( condense( iv_warehouse ) )
                                         rsrc  = to_upper( condense( iv_resource ) ) ) ).
    zabaputil_cl_bus_factory=>ewm_rsrc( )->logoff( EXPORTING iv_lgnum    = iv_warehouse
                                                             it_data     = lt_data
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = result-is_error
                                                             et_bapiret  = lt_bapiret ).
    result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD questions_read.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = cs_table-question
                                                           it_selopt   = VALUE #( ( eq( name  = `LGNUM`
                                                                                        value = iv_warehouse ) )
                                                                                  ( eq( name  = `RSRC_TYPE`
                                                                                        value = iv_type ) ) )
                                                 IMPORTING et_data     = result
                                                           ev_is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      CLEAR result.
      RETURN.
    ENDIF.
    SORT result BY lgnum rsrc_type question_no.

  ENDMETHOD.

  METHOD eq.

    result = VALUE #( name    = name
                      t_range = VALUE #( ( sign = `I` option = `EQ` low = value ) ) ).

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-question
                                             it_key   = VALUE #( ( `LGNUM` ) ( `RSRC_TYPE` ) ( `QUESTION_NO` ) )
                                             it_data  = VALUE ty_t_question( ) ).
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-answer
                                             it_key   = VALUE #( ( `LGNUM` ) ( `RSRC` ) ( `CHECK_ID` ) ( `QUESTION_NO` ) )
                                             it_data  = VALUE ty_t_answer( ) ).

  ENDMETHOD.

ENDCLASS.
