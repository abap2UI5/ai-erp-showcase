"! Splits a raw scan into its elements - the first stage of the scan
"! engine. GS1 labels are read with abap-util's GS1 parser, labels of
"! one's own with its barcode splitters and the rule table handed in. No
"! backend call and no state: what an element IS in the warehouse is the
"! business of z2ui5_cl_mob_scan_classify.
"!
"! A scan is GS1 when it starts with a GS1 symbology identifier (`]C1`
"! GS1-128, `]e0` DataBar, `]d2` DataMatrix, `]Q3` QR, `]J1` DotCode) or in
"! the human-readable form `(01)...(10)...` - the scanner has to send the
"! identifier. Anything else is tried against the rules and otherwise
"! taken as one plain value.
CLASS z2ui5_cl_mob_scan DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! @parameter is_config | the group separator replacement, the check
    "!                        digit switch and the label rules
    METHODS constructor
      IMPORTING
        is_config TYPE z2ui5_if_mob_types=>ty_s_scan_config OPTIONAL.

    "! Splits one scan. Guarantees at least one token, numbered from 1 in
    "! the order of the scan. A GS1 element comes with its application
    "! identifier and a kind where the identifier says what it is: 00 a
    "! handling unit, 01 and 02 a product (the value is the GTIN), 10 a
    "! batch, 21 a serial number, 30 and 37 a quantity, 310n to 316n a
    "! quantity with its decimal point and unit. Every other GS1 element
    "! and a plain value are UNKNOWN.
    "! @parameter iv_raw      | the scan as it arrived, a trailing CR/LF
    "!                          and a symbology identifier included
    "! @raising z2ui5_cx_mob_error | an empty scan, or a GS1 label that cannot
    "!                          be read: unknown application identifier,
    "!                          wrong length, wrong check digit
    METHODS parse
      IMPORTING
        iv_raw        TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_scan
      RAISING
        z2ui5_cx_mob_error.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA ms_config TYPE z2ui5_if_mob_types=>ty_s_scan_config.

    METHODS parse_gs1
      IMPORTING
        iv_scan       TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_token
      RAISING
        z2ui5_cx_mob_error.

    " the tokens of the scan by one rule - empty when the rule does not fit
    METHODS parse_rule
      IMPORTING
        iv_scan       TYPE string
        is_rule       TYPE z2ui5_if_mob_types=>ty_s_scan_rule
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_token
      RAISING
        z2ui5_cx_mob_error.

    METHODS gs1_to_token
      IMPORTING
        is_gs1        TYPE zabaputil_cl_util_util_context=>ty_s_gs1
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_token.

    METHODS is_gs1_ident
      IMPORTING
        iv_ident      TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS z2ui5_cl_mob_scan IMPLEMENTATION.

  METHOD constructor.

    ms_config = is_config.

  ENDMETHOD.

  METHOD parse.

    DATA lv_ident TYPE string.

    result-raw = iv_raw.

    " a scanner in keyboard mode ends the scan with CR/LF
    DATA(lv_scan) = replace( val  = result-raw
                             sub  = zabaputil_cl_util_util_context=>cv_char_util_cr_lf
                             with = ``
                             occ  = 0 ).
    lv_scan = replace( val  = lv_scan
                       sub  = zabaputil_cl_util_util_context=>cv_char_util_newline
                       with = ``
                       occ  = 0 ).
    " blanks around the scan only - blanks inside belong to the value
    lv_scan = condense( val  = lv_scan
                        from = `` ).
    IF lv_scan IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Nothing was scanned`.
    ENDIF.

    IF strlen( lv_scan ) >= 3 AND lv_scan(1) = `]`.
      lv_ident = lv_scan(3).
    ENDIF.

    IF is_gs1_ident( lv_ident ) = abap_true OR lv_scan(1) = `(`.
      " said to be GS1: a label that cannot be read is an error, never a
      " plain value - a wrong check digit must not end as an unknown bin
      result-format  = z2ui5_if_mob_types=>c_format-gs1.
      result-t_token = parse_gs1( lv_scan ).
      RETURN.
    ENDIF.

    IF lv_ident IS NOT INITIAL.
      " the identifier of another symbology (`]C0` Code 128, `]A0` Code 39)
      " is no part of the data
      lv_scan = substring( val = lv_scan
                           off = 3 ).
      IF lv_scan IS INITIAL.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = `Nothing was scanned`.
      ENDIF.
    ENDIF.

    IF ms_config-gs1_without_ident = abap_true.
      TRY.
          result-t_token = parse_gs1( lv_scan ).
          result-format  = z2ui5_if_mob_types=>c_format-gs1.
          RETURN.
        CATCH z2ui5_cx_mob_error.
          " not announced as GS1 and not readable as GS1: something else
          CLEAR result-t_token.
      ENDTRY.
    ENDIF.

    LOOP AT ms_config-t_rule INTO DATA(ls_rule).
      result-t_token = parse_rule( iv_scan = lv_scan
                                   is_rule = ls_rule ).
      IF result-t_token IS NOT INITIAL.
        result-format = z2ui5_if_mob_types=>c_format-custom.
        result-rule   = ls_rule-name.
        RETURN.
      ENDIF.
    ENDLOOP.

    result-format  = z2ui5_if_mob_types=>c_format-plain.
    result-t_token = VALUE #( ( element = 1
                                kind    = z2ui5_if_mob_types=>c_kind-unknown
                                value   = lv_scan
                                raw     = lv_scan ) ).

  ENDMETHOD.

  METHOD is_gs1_ident.

    " ISO/IEC 15424: the modifier says that the data is GS1 - `]C0` is a
    " Code 128 without FNC1, `]d1` a DataMatrix without it
    result = xsdbool( iv_ident = `]C1` OR iv_ident = `]e0` OR iv_ident = `]d2`
                   OR iv_ident = `]Q3` OR iv_ident = `]J1` ).

  ENDMETHOD.

  METHOD parse_gs1.

    DATA lt_gs1 TYPE zabaputil_cl_util_util_context=>ty_t_gs1.

    TRY.
        " the parser drops the symbology identifier, turns the replacement
        " character back into the group separator and checks the check
        " digit of SSCC and GTIN
        lt_gs1 = zabaputil_cl_util_util_context=>barcode_gs1_parse(
                     val         = iv_scan
                     separator   = ms_config-gs_separator
                     check_digit = xsdbool( ms_config-no_check_digit = abap_false ) ).
      CATCH zabaputil_cx_util_util_error INTO DATA(lx_error).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = lx_error->get_text( )
            previous = lx_error.
    ENDTRY.

    LOOP AT lt_gs1 INTO DATA(ls_gs1).
      DATA(ls_token) = gs1_to_token( ls_gs1 ).
      ls_token-element = sy-tabix.
      INSERT ls_token INTO TABLE result.
    ENDLOOP.

    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `GS1: the label holds no data`.
    ENDIF.

  ENDMETHOD.

  METHOD gs1_to_token.

    result-kind  = z2ui5_if_mob_types=>c_kind-unknown.
    result-value = is_gs1-value.
    result-raw   = is_gs1-value.
    result-ai    = is_gs1-ai.

    CASE is_gs1-ai.
      WHEN `00`.
        result-kind = z2ui5_if_mob_types=>c_kind-hu.
      WHEN `01` OR `02`.
        result-kind = z2ui5_if_mob_types=>c_kind-product.
      WHEN `10`.
        result-kind = z2ui5_if_mob_types=>c_kind-batch.
      WHEN `21`.
        result-kind = z2ui5_if_mob_types=>c_kind-serial.
      WHEN `30` OR `37`.
        " a count of pieces: the unit is the step's to know
        result-kind  = z2ui5_if_mob_types=>c_kind-quantity.
        result-value = zabaputil_cl_util_util_context=>barcode_gs1_get_number( is_gs1-value ).
    ENDCASE.

    IF strlen( is_gs1-ai ) <> 4.
      RETURN.
    ENDIF.

    " the metric trade measures: the fourth digit of the identifier is the
    " number of decimal places, which the parser hands over
    CASE is_gs1-ai(3).
      WHEN `310`.
        result-unit = `KG`.
      WHEN `311` OR `312` OR `313`.
        result-unit = `M`.
      WHEN `314`.
        result-unit = `M2`.
      WHEN `315`.
        result-unit = `L`.
      WHEN `316`.
        result-unit = `M3`.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    result-kind  = z2ui5_if_mob_types=>c_kind-quantity.
    result-value = zabaputil_cl_util_util_context=>barcode_gs1_get_number( value    = is_gs1-value
                                                                           decimals = is_gs1-decimals ).

  ENDMETHOD.

  METHOD parse_rule.

    DATA lt_value TYPE zabaputil_cl_util_util_context=>ty_t_barcode_value.

    IF is_rule-scan_length > 0 AND strlen( iv_scan ) <> is_rule-scan_length.
      RETURN.
    ENDIF.

    TRY.
        CASE is_rule-method.
          WHEN z2ui5_if_mob_types=>c_rule_method-prefix.
            lt_value = zabaputil_cl_util_util_context=>barcode_split_prefix( val       = iv_scan
                                                                        t_field   = is_rule-t_field
                                                                        separator = is_rule-separator ).
          WHEN z2ui5_if_mob_types=>c_rule_method-separator.
            lt_value = zabaputil_cl_util_util_context=>barcode_split_separator( val       = iv_scan
                                                                           separator = is_rule-separator
                                                                           t_field   = is_rule-t_field ).
          WHEN z2ui5_if_mob_types=>c_rule_method-position.
            lt_value = zabaputil_cl_util_util_context=>barcode_split_position( val     = iv_scan
                                                                          t_field = is_rule-t_field ).
          WHEN OTHERS.
            " a rule nobody can apply is a setup error and has to be seen
            RAISE EXCEPTION TYPE z2ui5_cx_mob_error
              EXPORTING
                text = |Scan rule { is_rule-name } has the unknown method { is_rule-method }|.
        ENDCASE.
      CATCH zabaputil_cx_util_util_error.
        " the splitter raises for a scan that is not of this format: the
        " rule does not fit, the next one is tried
        RETURN.
    ENDTRY.

    LOOP AT lt_value INTO DATA(ls_value).
      DATA(ls_token) = VALUE z2ui5_if_mob_types=>ty_s_token( element = sy-tabix
                                                                 kind    = z2ui5_if_mob_types=>c_kind-unknown
                                                                 value   = ls_value-value
                                                                 raw     = ls_value-value ).
      DATA(lv_name) = to_upper( ls_value-name ).
      IF lv_name = z2ui5_if_mob_types=>c_kind-bin OR lv_name = z2ui5_if_mob_types=>c_kind-hu
          OR lv_name = z2ui5_if_mob_types=>c_kind-product OR lv_name = z2ui5_if_mob_types=>c_kind-batch
          OR lv_name = z2ui5_if_mob_types=>c_kind-quantity OR lv_name = z2ui5_if_mob_types=>c_kind-serial
          OR lv_name = z2ui5_if_mob_types=>c_kind-account OR lv_name = z2ui5_if_mob_types=>c_kind-document.
        ls_token-kind = lv_name.
      ENDIF.
      INSERT ls_token INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
