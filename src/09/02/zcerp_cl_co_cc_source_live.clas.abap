"! <p class="shorttext synchronized" lang="en">Cost center plan and actual - live source</p>
"!
"! Reads the cost centers, the cost elements and the totals of plan and
"! actual through business-api (zabaputil_if_bus_co_cctr: read_list,
"! read_cost_elements_list, read_totals on COSP and COSS) and posts the plan
"! of primary costs (post_plan, BAPI_COSTACTPLN_POSTPRIMCOST, version 000).
"! Not confirmed on a system.
CLASS zcerp_cl_co_cc_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_co_cc_source.

    "! The version planned and compared with
    CONSTANTS c_version TYPE string VALUE `000`.

    "! The lines of a cost center from its totals: plan (01) and actual (04)
    "! per cost element, every primary cost element of the list, the
    "! secondary ones only with a value - primary first, by number
    CLASS-METHODS lines_of
      IMPORTING
        totals        TYPE zabaputil_if_bus_co_cctr=>ty_t_cosp
        elements      TYPE zabaputil_if_bus_co_cctr=>ty_t_csku
      RETURNING
        VALUE(result) TYPE zcerp_if_co_cc_source=>ty_t_line.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " The header of a plan, named like the fields of BAPIPLNHDR
    TYPES:
      BEGIN OF ty_s_plan_header,
        co_area     TYPE c LENGTH 4,
        fisc_year   TYPE n LENGTH 4,
        period_from TYPE n LENGTH 3,
        period_to   TYPE n LENGTH 3,
        version     TYPE c LENGTH 3,
        doc_hdr_tx  TYPE c LENGTH 50,
      END OF ty_s_plan_header.

    " A row of a plan, named like the fields of BAPIPCPOBJ and BAPIPCPVAL
    TYPES:
      BEGIN OF ty_s_plan_value,
        costcenter    TYPE c LENGTH 10,
        cost_elem     TYPE c LENGTH 10,
        fix_val_per01 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per02 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per03 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per04 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per05 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per06 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per07 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per08 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per09 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per10 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per11 TYPE zcerp_if_co_cc_source=>ty_amount,
        fix_val_per12 TYPE zcerp_if_co_cc_source=>ty_amount,
      END OF ty_s_plan_value.
    TYPES ty_t_plan_value TYPE STANDARD TABLE OF ty_s_plan_value WITH EMPTY KEY.

ENDCLASS.


CLASS zcerp_cl_co_cc_source_live IMPLEMENTATION.

  METHOD zcerp_if_co_cc_source~cost_centers_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: cost_centers, messages.

    zabaputil_cl_bus_factory=>co_cctr( )->read_list(
        EXPORTING it_kokrs    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = area ) )
        IMPORTING et_csks     = DATA(lt_csks)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_csks INTO DATA(ls_csks).
      INSERT VALUE #( cost_center = zabaputil_cl_util_util_context=>conv_alpha_out( ls_csks-kostl )
                      text        = condense( ls_csks-ktext )
                      description = condense( ls_csks-ltext )
                      responsible = condense( ls_csks-verak ) ) INTO TABLE cost_centers.
    ENDLOOP.
    SORT cost_centers BY cost_center.

  ENDMETHOD.

  METHOD zcerp_if_co_cc_source~lines_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: lines, messages.

    IF cost_center IS INITIAL OR year IS INITIAL.
      INSERT `Please enter a cost center and a fiscal year.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lo_cctr) = zabaputil_cl_bus_factory=>co_cctr( ).
    lo_cctr->read_cost_elements_list( EXPORTING iv_kokrs    = area
                                      IMPORTING et_csku     = DATA(lt_csku)
                                                ev_is_error = lv_error
                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    lo_cctr->read_totals(
        EXPORTING iv_kokrs    = area
                  iv_gjahr    = year
                  iv_versn    = c_version
                  it_kostl    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                    ( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( cost_center ) ) )
        IMPORTING et_cosp     = DATA(lt_cosp)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    lines = lines_of( totals   = lt_cosp
                      elements = lt_csku ).

  ENDMETHOD.

  METHOD zcerp_if_co_cc_source~plan_save.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_value   TYPE ty_t_plan_value.
    FIELD-SYMBOLS <lv_value> TYPE any.

    CLEAR: messages, is_error.

    LOOP AT lines INTO DATA(ls_line) WHERE primary = abap_true.
      DATA(ls_value) = VALUE ty_s_plan_value( costcenter = zabaputil_cl_util_util_context=>conv_alpha_in( cost_center )
                                              cost_elem  = zabaputil_cl_util_util_context=>conv_alpha_in( ls_line-cost_element ) ).
      LOOP AT ls_line-plan INTO DATA(lv_amount).
        DATA(lv_period) = sy-tabix.
        IF lv_period > 12.
          EXIT.
        ENDIF.
        ASSIGN COMPONENT |FIX_VAL_PER{ lv_period WIDTH = 2 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE ls_value TO <lv_value>.
        IF sy-subrc = 0.
          <lv_value> = lv_amount.
        ENDIF.
      ENDLOOP.
      INSERT ls_value INTO TABLE lt_value.
    ENDLOOP.
    IF lt_value IS INITIAL.
      INSERT `No plan values to save.` INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>co_cctr( )->post_plan(
        EXPORTING is_header   = VALUE ty_s_plan_header( co_area     = area
                                                        fisc_year   = year
                                                        period_from = 1
                                                        period_to   = 12
                                                        version     = c_version
                                                        doc_hdr_tx  = |Plan cost center { cost_center }| )
                  it_value    = lt_value
                  iv_commit   = abap_true
        IMPORTING ev_is_error = is_error
                  et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD lines_of.

    FIELD-SYMBOLS <lv_amount> TYPE any.
    FIELD-SYMBOLS <lv_sum>    TYPE zcerp_if_co_cc_source=>ty_amount.

    LOOP AT elements INTO DATA(ls_element).
      DATA(ls_line) = VALUE zcerp_if_co_cc_source=>ty_s_line(
          cost_element = zabaputil_cl_util_util_context=>conv_alpha_out( ls_element-kstar )
          text         = condense( ls_element-ktext )
          primary      = xsdbool( ls_element-katyp = '01' OR ls_element-katyp = '1' ) ).
      DO 12 TIMES.
        INSERT CONV zcerp_if_co_cc_source=>ty_amount( 0 ) INTO TABLE ls_line-plan.
        INSERT CONV zcerp_if_co_cc_source=>ty_amount( 0 ) INTO TABLE ls_line-actual.
      ENDDO.
      DATA(lv_value) = abap_false.
      LOOP AT totals INTO DATA(ls_total) WHERE kstar = ls_element-kstar.
        DO 12 TIMES.
          DATA(lv_period) = sy-index.
          ASSIGN COMPONENT |WKG{ lv_period WIDTH = 3 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE ls_total TO <lv_amount>.
          IF sy-subrc <> 0 OR <lv_amount> = 0.
            CONTINUE.
          ENDIF.
          lv_value = abap_true.
          CASE ls_total-wrttp.
            WHEN '01'.
              READ TABLE ls_line-plan ASSIGNING <lv_sum> INDEX lv_period.
            WHEN '04'.
              READ TABLE ls_line-actual ASSIGNING <lv_sum> INDEX lv_period.
            WHEN OTHERS.
              CONTINUE.
          ENDCASE.
          IF sy-subrc = 0.
            <lv_sum> = <lv_sum> + <lv_amount>.
          ENDIF.
        ENDDO.
      ENDLOOP.
      IF ls_line-primary = abap_true OR lv_value = abap_true.
        INSERT ls_line INTO TABLE result.
      ENDIF.
    ENDLOOP.
    SORT result BY primary DESCENDING cost_element.

  ENDMETHOD.

ENDCLASS.
