"! <p class="shorttext synchronized" lang="en">Inspection lots - statistical process control</p>
"!
"! What the control chart (zcerp_cl_qm_spc_app) and the result entry
"! (zcerp_cl_qm_lot_app) work out from the measured values of a
"! characteristic:
"! <ul>
"! <li>points( ): one point per lot - the mean of its samples, their
"! smallest and largest value, whether one lies outside the tolerance</li>
"! <li>evaluate( ): the control limits of the means (centre line plus and
"! minus three standard deviations, z2ui5_cl_cci_chartjs_cfg=>control_limits)
"! and of the standard deviations of the lots (s chart: B3 and B4 times the
"! mean standard deviation) from the lots with a usage decision - the
"! approved history - or, when they are frozen, the limits given; the
"! points outside them, the run rules of Western Electric on the means
"! (run_rules( )) and the capability of the process (Cp, Cpk) from the
"! single values of those lots</li>
"! <li>summary( ): per characteristic of one lot count, mean, minimum,
"! maximum and the values outside the tolerance</li>
"! </ul>
"! With fewer than two decided lots every lot counts as history.
CLASS zcerp_cl_qm_spc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_value TYPE zcerp_if_qm_lot_source=>ty_value.

    " One lot of a characteristic on the control chart
    TYPES:
      BEGIN OF ty_s_point,
        lot        TYPE string,
        batch      TYPE string,
        created_on TYPE d,
        decided    TYPE abap_bool,
        count      TYPE i,
        mean       TYPE ty_value,
        minimum    TYPE ty_value,
        maximum    TYPE ty_value,
        " a single value lies outside the tolerance
        out_of_tol TYPE abap_bool,
        " the mean lies outside the control limits
        out_of_ctl TYPE abap_bool,
        " the standard deviation of the samples of the lot - 0 for one sample
        stdev      TYPE ty_value,
        " the standard deviation lies outside the limits of the s chart
        out_of_s   TYPE abap_bool,
        " the run rules of Western Electric (2, 3, 4) the mean breaks, as
        " their numbers separated by a comma - rule 1 is out_of_ctl
        rules      TYPE string,
      END OF ty_s_point.
    TYPES ty_t_point TYPE STANDARD TABLE OF ty_s_point WITH EMPTY KEY.

    " What the points say about the process
    TYPES:
      BEGIN OF ty_s_stats,
        center    TYPE ty_value,
        ucl       TYPE ty_value,
        lcl       TYPE ty_value,
        " the standard deviation of the single values of the history
        sigma     TYPE ty_value,
        " the mean of the single values of the history
        mean      TYPE ty_value,
        cp        TYPE ty_value,
        cpk       TYPE ty_value,
        " the lots the limits come from
        history   TYPE i,
        " the means outside the control limits
        out_count TYPE i,
        " the limits of the s chart
        s_center  TYPE ty_value,
        s_ucl     TYPE ty_value,
        s_lcl     TYPE ty_value,
        " the standard deviations outside the limits of the s chart
        s_out_count TYPE i,
        " the means that break a run rule (2, 3 or 4)
        rule_count TYPE i,
        " abap_true: the limits are the frozen ones, not computed
        frozen    TYPE abap_bool,
      END OF ty_s_stats.

    " One characteristic of a lot, added up
    TYPES:
      BEGIN OF ty_s_summary,
        char       TYPE string,
        text       TYPE string,
        unit       TYPE string,
        decimals   TYPE i,
        target     TYPE ty_value,
        lower      TYPE ty_value,
        upper      TYPE ty_value,
        planned    TYPE i,
        count      TYPE i,
        mean       TYPE ty_value,
        minimum    TYPE ty_value,
        maximum    TYPE ty_value,
        rejected   TYPE i,
      END OF ty_s_summary.
    TYPES ty_t_summary TYPE STANDARD TABLE OF ty_s_summary WITH EMPTY KEY.

    "! One point per lot that has values of the master characteristic, the
    "! oldest lot first
    "! @parameter master | the master characteristic (QM-D20)
    CLASS-METHODS points
      IMPORTING
        lots          TYPE zcerp_if_qm_lot_source=>ty_t_lot
        chars         TYPE zcerp_if_qm_lot_source=>ty_t_char
        results       TYPE zcerp_if_qm_lot_source=>ty_t_result
        master        TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_point.

    "! The control limits from the decided lots, the points outside them and
    "! the capability against the tolerance of the characteristic
    "! @parameter char    | the characteristic - its tolerance
    "! @parameter results | the single values of the master characteristic
    "! @parameter frozen  | frozen limits (ucl above lcl): taken instead of
    "!                      computed ones
    CLASS-METHODS evaluate
      IMPORTING
        char          TYPE zcerp_if_qm_lot_source=>ty_s_char
        chars         TYPE zcerp_if_qm_lot_source=>ty_t_char
        results       TYPE zcerp_if_qm_lot_source=>ty_t_result
        frozen        TYPE zcerp_if_qm_lot_source=>ty_s_limits OPTIONAL
      CHANGING
        points        TYPE ty_t_point
      RETURNING
        VALUE(result) TYPE ty_s_stats.

    "! The run rules of Western Electric on the means, oldest first, in zones
    "! of one sigma around the centre line: 2 - two of three in a row beyond
    "! two sigma on the same side; 3 - four of five in a row beyond one sigma
    "! on the same side; 4 - eight in a row on the same side. A point is
    "! marked when it completes a run. Rule 1 (beyond three sigma) is
    "! out_of_ctl.
    "! @parameter sigma | the standard deviation of the means
    "! @parameter result | the points that break a rule
    CLASS-METHODS run_rules
      IMPORTING
        center        TYPE ty_value
        sigma         TYPE ty_value
      CHANGING
        points        TYPE ty_t_point
      RETURNING
        VALUE(result) TYPE i.

    "! The constant c4 of a sample of n values: the mean of the standard
    "! deviations of samples of n is c4 times the sigma of the process
    CLASS-METHODS c4
      IMPORTING
        n             TYPE i
      RETURNING
        VALUE(result) TYPE f.

    "! Per characteristic of one lot: what was measured and what is out
    CLASS-METHODS summary
      IMPORTING
        lot           TYPE string
        chars         TYPE zcerp_if_qm_lot_source=>ty_t_char
        results       TYPE zcerp_if_qm_lot_source=>ty_t_result
      RETURNING
        VALUE(result) TYPE ty_t_summary.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_qm_spc IMPLEMENTATION.

  METHOD points.

    DATA ls_point  TYPE ty_s_point.
    DATA lv_sum    TYPE ty_value.
    DATA lv_square TYPE decfloat34.
    DATA lv_var    TYPE f.

    DATA(lt_lot) = lots.
    SORT lt_lot BY created_on lot.

    LOOP AT lt_lot INTO DATA(ls_lot).
      READ TABLE chars INTO DATA(ls_char) WITH KEY lot = ls_lot-lot master = master.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      CLEAR: ls_point, lv_sum.
      LOOP AT results INTO DATA(ls_result) WHERE lot = ls_lot-lot AND char = ls_char-char.
        IF ls_point-count = 0 OR ls_result-value < ls_point-minimum.
          ls_point-minimum = ls_result-value.
        ENDIF.
        IF ls_point-count = 0 OR ls_result-value > ls_point-maximum.
          ls_point-maximum = ls_result-value.
        ENDIF.
        IF ls_result-value > ls_char-upper OR ls_result-value < ls_char-lower.
          ls_point-out_of_tol = abap_true.
        ENDIF.
        lv_sum = lv_sum + ls_result-value.
        ls_point-count = ls_point-count + 1.
      ENDLOOP.
      IF ls_point-count = 0.
        CONTINUE.
      ENDIF.
      ls_point-lot        = ls_lot-lot.
      ls_point-batch      = ls_lot-batch.
      ls_point-created_on = ls_lot-created_on.
      ls_point-decided    = ls_lot-decided.
      ls_point-mean       = lv_sum / ls_point-count.
      IF ls_point-count > 1.
        CLEAR lv_square.
        LOOP AT results INTO ls_result WHERE lot = ls_lot-lot AND char = ls_char-char.
          lv_square = lv_square + ( ls_result-value - ls_point-mean ) * ( ls_result-value - ls_point-mean ).
        ENDLOOP.
        " sqrt on a float: the transpiled runtime has none for decfloat34
        lv_var = lv_square / ( ls_point-count - 1 ).
        ls_point-stdev = sqrt( lv_var ).
      ENDIF.
      INSERT ls_point INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD evaluate.

    DATA lt_mean   TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_lot    TYPE string_table.
    DATA lv_sum    TYPE decfloat34.
    DATA lv_square TYPE decfloat34.
    DATA lv_count  TYPE i.
    DATA lv_dev    TYPE decfloat34.
    DATA lv_var    TYPE f.
    DATA lv_n_sum  TYPE i.
    DATA lv_c4     TYPE f.
    DATA lv_b      TYPE f.
    DATA ls_point  TYPE ty_s_point.

    LOOP AT points TRANSPORTING NO FIELDS WHERE decided = abap_true.
      lv_count = lv_count + 1.
    ENDLOOP.
    " too little history: every lot counts
    DATA(lv_all) = xsdbool( lv_count < 2 ).
    LOOP AT points INTO ls_point.
      IF ls_point-decided = abap_true OR lv_all = abap_true.
        INSERT ls_point-mean INTO TABLE lt_mean.
        INSERT ls_point-lot INTO TABLE lt_lot.
      ENDIF.
    ENDLOOP.
    lv_count = 0.
    result-history = lines( lt_mean ).

    IF frozen-ucl > frozen-lcl.
      result-frozen   = abap_true.
      result-center   = frozen-center.
      result-ucl      = frozen-ucl.
      result-lcl      = frozen-lcl.
      result-s_center = frozen-s_center.
      result-s_ucl    = frozen-s_ucl.
      result-s_lcl    = frozen-s_lcl.
    ELSE.
      DATA(ls_limits) = z2ui5_cl_cci_chartjs_cfg=>control_limits( lt_mean ).
      result-center = ls_limits-center.
      result-ucl    = ls_limits-ucl.
      result-lcl    = ls_limits-lcl.
      " the s chart: the mean standard deviation of the history, the limits
      " B3 and B4 times it for the usual sample size
      LOOP AT points INTO ls_point WHERE count > 1.
        IF line_exists( lt_lot[ table_line = ls_point-lot ] ).
          lv_sum   = lv_sum + ls_point-stdev.
          lv_count = lv_count + 1.
          lv_n_sum = lv_n_sum + ls_point-count.
        ENDIF.
      ENDLOOP.
      IF lv_count > 0.
        result-s_center = lv_sum / lv_count.
        lv_c4 = c4( CONV i( lv_n_sum / lv_count ) ).
        lv_b = 3 * sqrt( 1 - lv_c4 * lv_c4 ) / lv_c4.
        result-s_ucl = ( 1 + lv_b ) * result-s_center.
        result-s_lcl = nmax( val1 = 0
                             val2 = 1 - lv_b ) * result-s_center.
      ENDIF.
      CLEAR: lv_sum, lv_count.
    ENDIF.
    DATA(lv_sigma_x) = CONV ty_value( ( result-ucl - result-center ) / 3 ).

    LOOP AT points ASSIGNING FIELD-SYMBOL(<ls_point>).
      <ls_point>-out_of_ctl = xsdbool( lv_sigma_x > 0
                                       AND ( <ls_point>-mean > result-ucl OR <ls_point>-mean < result-lcl ) ).
      IF <ls_point>-out_of_ctl = abap_true.
        result-out_count = result-out_count + 1.
      ENDIF.
      <ls_point>-out_of_s = xsdbool( result-s_ucl > 0 AND <ls_point>-count > 1
                                     AND ( <ls_point>-stdev > result-s_ucl OR <ls_point>-stdev < result-s_lcl ) ).
      IF <ls_point>-out_of_s = abap_true.
        result-s_out_count = result-s_out_count + 1.
      ENDIF.
    ENDLOOP.
    result-rule_count = run_rules( EXPORTING center = result-center
                                             sigma  = lv_sigma_x
                                   CHANGING  points = points ).

    " the single values of the history - of the characteristic of the same
    " master in each lot
    LOOP AT results INTO DATA(ls_result).
      IF NOT line_exists( lt_lot[ table_line = ls_result-lot ] ).
        CONTINUE.
      ENDIF.
      READ TABLE chars INTO DATA(ls_char) WITH KEY lot = ls_result-lot char = ls_result-char.
      IF sy-subrc <> 0 OR ls_char-master <> char-master.
        CONTINUE.
      ENDIF.
      lv_sum = lv_sum + ls_result-value.
      lv_count = lv_count + 1.
    ENDLOOP.
    IF lv_count < 2.
      RETURN.
    ENDIF.
    result-mean = lv_sum / lv_count.
    LOOP AT results INTO ls_result.
      IF NOT line_exists( lt_lot[ table_line = ls_result-lot ] ).
        CONTINUE.
      ENDIF.
      READ TABLE chars INTO ls_char WITH KEY lot = ls_result-lot char = ls_result-char.
      IF sy-subrc <> 0 OR ls_char-master <> char-master.
        CONTINUE.
      ENDIF.
      lv_dev = ls_result-value - result-mean.
      lv_square = lv_square + lv_dev * lv_dev.
    ENDLOOP.
    " sqrt on a float: the transpiled runtime has none for decfloat34
    lv_var = lv_square / ( lv_count - 1 ).
    result-sigma = sqrt( lv_var ).
    IF result-sigma > 0 AND char-upper > char-lower.
      result-cp  = ( char-upper - char-lower ) / ( 6 * result-sigma ).
      result-cpk = nmin( val1 = char-upper - result-mean
                         val2 = result-mean - char-lower ) / ( 3 * result-sigma ).
    ENDIF.

  ENDMETHOD.

  METHOD run_rules.

    DATA lv_dev   TYPE ty_value.
    DATA lt_zone  TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA lt_rule  TYPE string_table.
    DATA lv_above TYPE i.
    DATA lv_below TYPE i.
    DATA lv_index TYPE i.
    DATA lv_zone  TYPE i.
    DATA lv_other TYPE i.

    IF sigma <= 0.
      RETURN.
    ENDIF.

    " the distance of every mean from the centre line, in sigma - signed,
    " cut to whole zones: 1, 2, 3 above, -1, -2, -3 below, 0 on the line
    LOOP AT points INTO DATA(ls_point).
      lv_dev = ( ls_point-mean - center ) / sigma.
      INSERT COND i( WHEN lv_dev > 2 THEN 3
                     WHEN lv_dev > 1 THEN 2
                     WHEN lv_dev > 0 THEN 1
                     WHEN lv_dev < -2 THEN -3
                     WHEN lv_dev < -1 THEN -2
                     WHEN lv_dev < 0 THEN -1
                     ELSE 0 ) INTO TABLE lt_zone.
    ENDLOOP.

    LOOP AT points ASSIGNING FIELD-SYMBOL(<ls_point>).
      lv_index = sy-tabix.
      lv_zone  = lt_zone[ lv_index ].
      CLEAR lt_rule.

      " 2: two of three beyond two sigma on the side of this point
      IF lv_index >= 3 AND abs( lv_zone ) >= 3.
        CLEAR: lv_above, lv_below.
        DO 3 TIMES.
          lv_other = lt_zone[ lv_index - sy-index + 1 ].
          IF lv_other >= 3.
            lv_above = lv_above + 1.
          ELSEIF lv_other <= -3.
            lv_below = lv_below + 1.
          ENDIF.
        ENDDO.
        IF ( lv_zone > 0 AND lv_above >= 2 ) OR ( lv_zone < 0 AND lv_below >= 2 ).
          INSERT `2` INTO TABLE lt_rule.
        ENDIF.
      ENDIF.

      " 3: four of five beyond one sigma on the side of this point
      IF lv_index >= 5 AND abs( lv_zone ) >= 2.
        CLEAR: lv_above, lv_below.
        DO 5 TIMES.
          lv_other = lt_zone[ lv_index - sy-index + 1 ].
          IF lv_other >= 2.
            lv_above = lv_above + 1.
          ELSEIF lv_other <= -2.
            lv_below = lv_below + 1.
          ENDIF.
        ENDDO.
        IF ( lv_zone > 0 AND lv_above >= 4 ) OR ( lv_zone < 0 AND lv_below >= 4 ).
          INSERT `3` INTO TABLE lt_rule.
        ENDIF.
      ENDIF.

      " 4: eight in a row on the same side
      IF lv_index >= 8 AND lv_zone <> 0.
        CLEAR: lv_above, lv_below.
        DO 8 TIMES.
          lv_other = lt_zone[ lv_index - sy-index + 1 ].
          IF lv_other > 0.
            lv_above = lv_above + 1.
          ELSEIF lv_other < 0.
            lv_below = lv_below + 1.
          ENDIF.
        ENDDO.
        IF lv_above = 8 OR lv_below = 8.
          INSERT `4` INTO TABLE lt_rule.
        ENDIF.
      ENDIF.

      <ls_point>-rules = concat_lines_of( table = lt_rule
                                          sep   = `, ` ).
      IF lt_rule IS NOT INITIAL.
        result = result + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD c4.

    " exact up to 10, then 4(n-1)/(4n-3) - off by less than 0.0005
    result = SWITCH #( n
                       WHEN 2 THEN '0.7979'
                       WHEN 3 THEN '0.8862'
                       WHEN 4 THEN '0.9213'
                       WHEN 5 THEN '0.9400'
                       WHEN 6 THEN '0.9515'
                       WHEN 7 THEN '0.9594'
                       WHEN 8 THEN '0.9650'
                       WHEN 9 THEN '0.9693'
                       WHEN 10 THEN '0.9727' ).
    IF n > 10.
      result = 4 * ( n - 1 ) / ( 4 * n - 3 ).
    ELSEIF n < 2.
      result = '0.7979'.
    ENDIF.

  ENDMETHOD.

  METHOD summary.

    DATA ls_sum   TYPE ty_s_summary.
    DATA lv_total TYPE ty_value.

    LOOP AT chars INTO DATA(ls_char) WHERE lot = lot.
      CLEAR: ls_sum, lv_total.
      ls_sum-char     = ls_char-char.
      ls_sum-text     = ls_char-text.
      ls_sum-unit     = ls_char-unit.
      ls_sum-decimals = ls_char-decimals.
      ls_sum-target   = ls_char-target.
      ls_sum-lower    = ls_char-lower.
      ls_sum-upper    = ls_char-upper.
      ls_sum-planned  = ls_char-sample_size.
      LOOP AT results INTO DATA(ls_result) WHERE lot = lot AND char = ls_char-char.
        IF ls_sum-count = 0 OR ls_result-value < ls_sum-minimum.
          ls_sum-minimum = ls_result-value.
        ENDIF.
        IF ls_sum-count = 0 OR ls_result-value > ls_sum-maximum.
          ls_sum-maximum = ls_result-value.
        ENDIF.
        IF ls_result-value > ls_char-upper OR ls_result-value < ls_char-lower.
          ls_sum-rejected = ls_sum-rejected + 1.
        ENDIF.
        lv_total = lv_total + ls_result-value.
        ls_sum-count = ls_sum-count + 1.
      ENDLOOP.
      IF ls_sum-count > 0.
        ls_sum-mean = lv_total / ls_sum-count.
      ENDIF.
      INSERT ls_sum INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
