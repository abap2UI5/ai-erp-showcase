"! Mock of zabaputil_if_bus_co_cctr - the cost centers of controlling area 1000 in
"! zabaputil_cl_bus_mock=>co_get( ): master data, cost elements, plan and actual of 2026,
"! the prices of the activity types and the plan of primary costs.
CLASS zabaputil_cl_bus_co_cctr_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_co_cctr.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      "! The header of a plan, as the BAPI takes it
      BEGIN OF ty_s_plan_header,
        co_area     TYPE c LENGTH 4,
        fisc_year   TYPE n LENGTH 4,
        period_from TYPE n LENGTH 3,
        period_to   TYPE n LENGTH 3,
        version     TYPE c LENGTH 3,
        doc_hdr_tx  TYPE c LENGTH 50,
      END OF ty_s_plan_header.

    TYPES:
      "! A row of a plan: the cost center, the cost element and the value per period
      BEGIN OF ty_s_plan_value,
        costcenter    TYPE c LENGTH 10,
        cost_elem     TYPE c LENGTH 10,
        fix_val_per01 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per02 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per03 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per04 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per05 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per06 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per07 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per08 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per09 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per10 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per11 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
        fix_val_per12 TYPE zabaputil_if_bus_co_cctr=>ty_amount,
      END OF ty_s_plan_value.

    "! The cost center of an object number KS + controlling area + cost center
    METHODS kostl_of
      IMPORTING
        iv_objnr      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_co_cctr_m IMPLEMENTATION.

  METHOD kostl_of.

    IF strlen( iv_objnr ) > 6 AND iv_objnr(2) = 'KS'.
      result = substring( val = iv_objnr
                          off = 6 ).
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_cctr~read_list.

    CLEAR: et_csks, ev_is_error, et_bapiret.

    DATA(lv_date) = COND d( WHEN iv_date IS INITIAL THEN zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                            ELSE iv_date ).
    LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_csks INTO DATA(ls_csks).
      IF ls_csks-datab > lv_date OR ls_csks-datbi < lv_date
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_csks-kokrs it_range = it_kokrs ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_csks-kostl it_range = it_kostl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_csks-bukrs it_range = it_bukrs ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_csks it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_csks INTO TABLE et_csks.
      IF iv_max_rows > 0 AND lines( et_csks ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_cctr~read_cost_elements_list.

    CLEAR: et_csku, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_csku INTO DATA(ls_csku).
      IF zabaputil_cl_bus_mock=>plain( ls_csku-kokrs ) <> zabaputil_cl_bus_mock=>plain( iv_kokrs )
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_csku-kstar it_range = it_kstar ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_csku INTO TABLE et_csku.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_cctr~read_totals.

    CLEAR: et_cosp, ev_is_error, et_bapiret.

    IF it_kostl IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give at least one cost center`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(lv_prefix) = |KS{ zabaputil_cl_bus_mock=>plain( iv_kokrs ) }|.
      DATA(lv_versn) = COND string( WHEN iv_versn IS INITIAL THEN `000` ELSE to_upper( condense( |{ iv_versn }| ) ) ).
      LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_cosp INTO DATA(ls_cosp).
        IF strlen( ls_cosp-objnr ) < 6 OR ls_cosp-objnr(6) <> lv_prefix
            OR zabaputil_cl_bus_mock=>plain( ls_cosp-gjahr ) <> zabaputil_cl_bus_mock=>plain( iv_gjahr )
            OR ( ls_cosp-wrttp <> '04' AND ls_cosp-versn <> lv_versn )
            OR zabaputil_cl_bus_mock=>range_match( iv_value = kostl_of( ls_cosp-objnr ) it_range = it_kostl ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_cosp-wrttp it_range = it_wrttp ) = abap_false.
          CONTINUE.
        ENDIF.
        INSERT ls_cosp INTO TABLE et_cosp.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_cctr~read_activity_prices.

    CLEAR: et_price, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_price INTO DATA(ls_price).
      IF zabaputil_cl_bus_mock=>plain( ls_price-co_area ) <> zabaputil_cl_bus_mock=>plain( iv_kokrs )
          OR zabaputil_cl_bus_mock=>plain( ls_price-fisc_year ) <> zabaputil_cl_bus_mock=>plain( iv_gjahr )
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_price-costcenter it_range = it_kostl ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_price INTO TABLE et_price.
    ENDLOOP.
    IF et_price IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |No activity prices planned in { iv_kokrs } for { iv_gjahr }|
                  iv_type    = 'W'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_cctr~post_plan.

    DATA ls_header TYPE ty_s_plan_header.
    DATA ls_value  TYPE ty_s_plan_value.
    DATA lt_value  TYPE STANDARD TABLE OF ty_s_plan_value WITH EMPTY KEY.
    FIELD-SYMBOLS <ls_row>    TYPE any.
    FIELD-SYMBOLS <ls_cosp>   TYPE zabaputil_if_bus_co_cctr=>ty_s_cosp.
    FIELD-SYMBOLS <lv_amount> TYPE any.
    FIELD-SYMBOLS <lv_value>  TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    MOVE-CORRESPONDING is_header TO ls_header.
    LOOP AT it_value ASSIGNING <ls_row>.
      CLEAR ls_value.
      MOVE-CORRESPONDING <ls_row> TO ls_value.
      INSERT ls_value INTO TABLE lt_value.
    ENDLOOP.
    IF ls_header-co_area IS INITIAL.
      ls_header-co_area = zabaputil_cl_bus_mock=>c_co_kokrs.
    ENDIF.
    IF ls_header-version IS INITIAL.
      ls_header-version = '000'.
    ENDIF.
    IF ls_header-period_from IS INITIAL.
      ls_header-period_from = 1.
    ENDIF.
    IF ls_header-period_to IS INITIAL.
      ls_header-period_to = 12.
    ENDIF.

    DATA(ls_co) = zabaputil_cl_bus_mock=>co_get( ).

    IF ls_header-fisc_year IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give the fiscal year of the plan`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_header-period_from < 1 OR ls_header-period_to > 12 OR ls_header-period_from > ls_header-period_to.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Periods { ls_header-period_from } to { ls_header-period_to } are not valid|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF lt_value IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No values to plan`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    LOOP AT lt_value ASSIGNING FIELD-SYMBOL(<ls_value>).
      DATA(lv_line) = sy-tabix.
      " the keys as they are stored - typed with or without leading zeros
      DATA(lv_kostl) = zabaputil_cl_bus_mock=>plain( <ls_value>-costcenter ).
      DATA(lv_kstar) = zabaputil_cl_bus_mock=>plain( <ls_value>-cost_elem ).
      CLEAR: <ls_value>-costcenter, <ls_value>-cost_elem.
      LOOP AT ls_co-t_csks INTO DATA(ls_csks) WHERE kokrs = ls_header-co_area.
        IF zabaputil_cl_bus_mock=>plain( ls_csks-kostl ) = lv_kostl.
          <ls_value>-costcenter = ls_csks-kostl.
        ENDIF.
      ENDLOOP.
      IF <ls_value>-costcenter IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: cost center { lv_kostl } does not exist|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      LOOP AT ls_co-t_csku INTO DATA(ls_csku) WHERE kokrs = ls_header-co_area.
        IF zabaputil_cl_bus_mock=>plain( ls_csku-kstar ) = lv_kstar.
          IF ls_csku-katyp = '01'.
            <ls_value>-cost_elem = ls_csku-kstar.
          ELSE.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Line { lv_line }: cost element { lv_kstar } is no primary cost element|
              CHANGING  ct_bapiret = et_bapiret ).
            <ls_value>-cost_elem = `-`.
          ENDIF.
        ENDIF.
      ENDLOOP.
      IF <ls_value>-cost_elem IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: cost element { lv_kstar } does not exist|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false AND iv_testrun = abap_false.
      LOOP AT lt_value INTO ls_value.
        DATA(lv_objnr) = |KS{ ls_header-co_area }{ ls_value-costcenter }|.
        DO 12 TIMES.
          DATA(lv_period) = sy-index.
          IF lv_period < ls_header-period_from OR lv_period > ls_header-period_to.
            CONTINUE.
          ENDIF.
          ASSIGN COMPONENT |FIX_VAL_PER{ lv_period WIDTH = 2 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE ls_value TO <lv_value>.
          " the period is replaced: what was planned before is taken off
          READ TABLE ls_co-t_cosp ASSIGNING <ls_cosp> WITH KEY objnr = lv_objnr
                                                              gjahr = ls_header-fisc_year
                                                              wrttp = '01'
                                                              versn = ls_header-version
                                                              kstar = ls_value-cost_elem.
          IF sy-subrc = 0.
            ASSIGN COMPONENT |WKG{ lv_period WIDTH = 3 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE <ls_cosp> TO <lv_amount>.
            <lv_amount> = 0.
          ENDIF.
          zabaputil_cl_bus_mock=>co_total_add( EXPORTING iv_objnr  = lv_objnr
                                                         iv_gjahr  = ls_header-fisc_year
                                                         iv_wrttp  = '01'
                                                         iv_versn  = ls_header-version
                                                         iv_kstar  = ls_value-cost_elem
                                                         iv_period = lv_period
                                                         iv_amount = <lv_value>
                                               CHANGING  cs_co     = ls_co ).
        ENDDO.
      ENDLOOP.
      zabaputil_cl_bus_mock=>co_set( is_co     = ls_co
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Plan of { lines( lt_value ) } rows posted in version { ls_header-version }|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
