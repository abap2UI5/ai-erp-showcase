"! Says what the elements of a scan are - the second stage of the scan
"! engine. An element that GS1 or a label rule already identified is taken
"! as it is; only the others are asked in the warehouse, all of them in
"! one call and only for the kinds the current step accepts.
CLASS z2ui5_cl_mob_scan_classify DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! @parameter io_lookup | asks the warehouse - the lookup of the application, or
    "!                        a test double
    METHODS constructor
      IMPORTING
        io_lookup TYPE REF TO z2ui5_if_mob_lookup.

    "! Turns the elements of a scan into token candidates. Guarantees:
    "! <ul>
    "! <li>every candidate keeps the element number of its element; the
    "! candidates of one element are alternatives</li>
    "! <li>an identified element is never looked up. A product that came
    "! as a GTIN gets the product number as value when the lookup resolves
    "! it and PRODUCT is accepted, otherwise it keeps the GTIN - its
    "! application identifier tells the step which of the two it holds</li>
    "! <li>a GS1 element without a meaning here (a date, an order number)
    "! is left out</li>
    "! <li>a plain value becomes one candidate per kind the warehouse
    "! knows it as; one nobody knows becomes a QUANTITY when it is a number
    "! and quantities are accepted, a BATCH, SERIAL, ACCOUNT or DOCUMENT
    "! where those are accepted, a kind of the process itself (a storage
    "! location, a work center) where the step asks for one, and UNKNOWN
    "! otherwise</li>
    "! <li>the lookup is called at most once for existence, with the
    "! accepted kinds among BIN, HU and PRODUCT only, and not at all when
    "! nothing is left to ask - a second time only with iv_name_others,
    "! for the values that are still UNKNOWN</li>
    "! </ul>
    "! @parameter iv_warehouse | the warehouse number
    "! @parameter is_scan      | the result of z2ui5_cl_mob_scan->parse
    "! @parameter it_kind      | the kinds the flow accepts now
    "!                           (z2ui5_cl_mob_flow->expected_kinds). Empty: BIN,
    "!                           HU and PRODUCT are looked up, nothing is guessed
    "! @parameter iv_name_others | abap_true: a value that stays UNKNOWN
    "!                           is asked for once more - for the kinds
    "!                           among BIN, HU and PRODUCT that are not
    "!                           accepted - and comes back as what it is.
    "!                           No step takes it, but the refusal can say
    "!                           "B-02 is a bin". A second call of the
    "!                           lookup, made only for a scan nobody knows
    "! @raising z2ui5_cx_mob_error  | the warehouse could not be asked
    METHODS classify
      IMPORTING
        iv_warehouse   TYPE clike
        is_scan        TYPE z2ui5_if_mob_types=>ty_s_scan
        it_kind        TYPE z2ui5_if_mob_types=>ty_t_kind OPTIONAL
        iv_name_others TYPE abap_bool OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_token
      RAISING
        z2ui5_cx_mob_error.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_lookup TYPE REF TO z2ui5_if_mob_lookup.

    " the kinds the warehouse is asked for: BIN, HU, PRODUCT as far as
    " they are accepted
    METHODS kinds_to_ask
      IMPORTING
        it_kind       TYPE z2ui5_if_mob_types=>ty_t_kind
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_kind.

    " the UNKNOWN tokens of ct_token as the kinds not asked for yet name
    " them
    METHODS name_others
      IMPORTING
        iv_warehouse TYPE clike
        it_asked     TYPE z2ui5_if_mob_types=>ty_t_kind
      CHANGING
        ct_token     TYPE z2ui5_if_mob_types=>ty_t_token
      RAISING
        z2ui5_cx_mob_error.

    " the candidates of a value the warehouse does not know
    METHODS guess
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        it_kind       TYPE z2ui5_if_mob_types=>ty_t_kind
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_token.

    METHODS is_number
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    " whether the kind is one of z2ui5_if_mob_types=>c_kind
    METHODS is_known_kind
      IMPORTING
        iv_kind       TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS z2ui5_cl_mob_scan_classify IMPLEMENTATION.

  METHOD constructor.

    mo_lookup = io_lookup.

  ENDMETHOD.

  METHOD classify.

    DATA lt_value TYPE string_table.
    DATA lt_hit   TYPE z2ui5_if_mob_lookup=>ty_t_hit.

    " one bundled call for everything nobody identified
    LOOP AT is_scan-t_token INTO DATA(ls_token)
         WHERE kind = z2ui5_if_mob_types=>c_kind-unknown AND ai IS INITIAL.
      IF NOT line_exists( lt_value[ table_line = ls_token-value ] ).
        INSERT ls_token-value INTO TABLE lt_value.
      ENDIF.
    ENDLOOP.
    DATA(lt_ask) = kinds_to_ask( it_kind ).
    IF lt_value IS NOT INITIAL AND lt_ask IS NOT INITIAL.
      lt_hit = mo_lookup->identify( iv_warehouse = iv_warehouse
                                    it_value     = lt_value
                                    it_kind      = lt_ask ).
    ENDIF.

    LOOP AT is_scan-t_token INTO ls_token.

      IF ls_token-kind <> z2ui5_if_mob_types=>c_kind-unknown.
        IF ls_token-kind = z2ui5_if_mob_types=>c_kind-product AND ls_token-ai IS NOT INITIAL
            AND line_exists( lt_ask[ table_line = z2ui5_if_mob_types=>c_kind-product ] ).
          DATA(lv_product) = mo_lookup->resolve_gtin( ls_token-value ).
          IF lv_product IS NOT INITIAL.
            IF ls_token-unit IS INITIAL.
              ls_token-unit = mo_lookup->resolve_gtin_unit( ls_token-value ).
            ENDIF.
            ls_token-value = lv_product.
          ENDIF.
        ENDIF.
        INSERT ls_token INTO TABLE result.
        CONTINUE.
      ENDIF.

      IF ls_token-ai IS NOT INITIAL.
        CONTINUE.
      ENDIF.

      DATA(lv_found) = abap_false.
      LOOP AT lt_hit INTO DATA(ls_hit) WHERE value = ls_token-value.
        DATA(ls_candidate) = ls_token.
        ls_candidate-kind = ls_hit-kind.
        INSERT ls_candidate INTO TABLE result.
        lv_found = abap_true.
      ENDLOOP.
      IF lv_found = abap_true.
        CONTINUE.
      ENDIF.

      DATA(lt_guess) = guess( is_token = ls_token
                              it_kind  = it_kind ).
      IF lt_guess IS INITIAL.
        INSERT ls_token INTO TABLE result.
      ELSE.
        INSERT LINES OF lt_guess INTO TABLE result.
      ENDIF.

    ENDLOOP.

    IF iv_name_others = abap_true AND it_kind IS NOT INITIAL.
      name_others( EXPORTING iv_warehouse = iv_warehouse
                             it_asked     = lt_ask
                   CHANGING  ct_token     = result ).
    ENDIF.

  ENDMETHOD.

  METHOD name_others.

    DATA lt_value TYPE string_table.

    DATA(lt_other) = VALUE z2ui5_if_mob_types=>ty_t_kind( ).
    LOOP AT kinds_to_ask( VALUE #( ) ) INTO DATA(lv_kind).
      IF NOT line_exists( it_asked[ table_line = lv_kind ] ).
        INSERT lv_kind INTO TABLE lt_other.
      ENDIF.
    ENDLOOP.
    LOOP AT ct_token INTO DATA(ls_token)
         WHERE kind = z2ui5_if_mob_types=>c_kind-unknown AND ai IS INITIAL.
      IF NOT line_exists( lt_value[ table_line = ls_token-value ] ).
        INSERT ls_token-value INTO TABLE lt_value.
      ENDIF.
    ENDLOOP.
    IF lt_other IS INITIAL OR lt_value IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_hit) = mo_lookup->identify( iv_warehouse = iv_warehouse
                                        it_value     = lt_value
                                        it_kind      = lt_other ).
    IF lt_hit IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_token) = ct_token.
    CLEAR ct_token.
    LOOP AT lt_token INTO ls_token.
      IF ls_token-kind <> z2ui5_if_mob_types=>c_kind-unknown OR ls_token-ai IS NOT INITIAL
          OR NOT line_exists( lt_hit[ value = ls_token-value ] ).
        INSERT ls_token INTO TABLE ct_token.
        CONTINUE.
      ENDIF.
      LOOP AT lt_hit INTO DATA(ls_hit) WHERE value = ls_token-value.
        DATA(ls_named) = ls_token.
        ls_named-kind = ls_hit-kind.
        INSERT ls_named INTO TABLE ct_token.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD kinds_to_ask.

    DATA(lt_lookup) = VALUE z2ui5_if_mob_types=>ty_t_kind( ( z2ui5_if_mob_types=>c_kind-bin )
                                                              ( z2ui5_if_mob_types=>c_kind-hu )
                                                              ( z2ui5_if_mob_types=>c_kind-product ) ).
    IF it_kind IS INITIAL.
      result = lt_lookup.
      RETURN.
    ENDIF.

    LOOP AT lt_lookup INTO DATA(lv_kind).
      IF line_exists( it_kind[ table_line = lv_kind ] ).
        INSERT lv_kind INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD guess.

    " kinds no lookup can confirm without knowing the product: taken on
    " trust where the step asks for them - the step verifies the value
    DATA(ls_token) = is_token.

    IF line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-quantity ] )
        AND is_number( is_token-value ) = abap_true.
      ls_token-kind  = z2ui5_if_mob_types=>c_kind-quantity.
      ls_token-value = replace( val  = is_token-value
                                sub  = `,`
                                with = `.` ).
      INSERT ls_token INTO TABLE result.
      RETURN.
    ENDIF.

    ls_token = is_token.
    IF line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-batch ] ).
      ls_token-kind = z2ui5_if_mob_types=>c_kind-batch.
      INSERT ls_token INTO TABLE result.
    ENDIF.
    IF line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-serial ] ).
      ls_token-kind = z2ui5_if_mob_types=>c_kind-serial.
      INSERT ls_token INTO TABLE result.
    ENDIF.
    IF line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-account ] ).
      ls_token-kind = z2ui5_if_mob_types=>c_kind-account.
      INSERT ls_token INTO TABLE result.
    ENDIF.
    IF line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-document ] ).
      ls_token-kind = z2ui5_if_mob_types=>c_kind-document.
      INSERT ls_token INTO TABLE result.
    ENDIF.

    " a kind of the process itself - a storage location, a work center: the
    " framework knows nothing about it, so the step that asks for it checks
    LOOP AT it_kind INTO DATA(lv_kind).
      IF lv_kind IS INITIAL OR is_known_kind( lv_kind ) = abap_true.
        CONTINUE.
      ENDIF.
      ls_token-kind = lv_kind.
      INSERT ls_token INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD is_known_kind.

    result = xsdbool( iv_kind = z2ui5_if_mob_types=>c_kind-bin
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-hu
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-product
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-batch
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-quantity
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-serial
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-account
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-document
                   OR iv_kind = z2ui5_if_mob_types=>c_kind-unknown ).

  ENDMETHOD.

  METHOD is_number.

    " digits with at most one decimal point or comma that has a digit on
    " both sides: 12, 12.5, 12,5
    IF iv_value IS INITIAL OR iv_value CN `0123456789.,`.
      RETURN.
    ENDIF.
    IF count( val = iv_value
              sub = `.` ) + count( val = iv_value
                                   sub = `,` ) > 1.
      RETURN.
    ENDIF.
    DATA(lv_last) = strlen( iv_value ) - 1.
    IF iv_value(1) CA `.,` OR iv_value+lv_last(1) CA `.,`.
      RETURN.
    ENDIF.
    result = abap_true.

  ENDMETHOD.

ENDCLASS.
