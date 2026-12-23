" The form of the characteristics, its check and the rows of the class view.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS chars
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_cls_source=>ty_t_char.
    METHODS allowed
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_cls_source=>ty_t_allowed.

    METHODS fields       FOR TESTING RAISING cx_static_check.
    METHODS check_ok     FOR TESTING RAISING cx_static_check.
    METHODS check_errors FOR TESTING RAISING cx_static_check.
    METHODS values       FOR TESTING RAISING cx_static_check.
    METHODS columns      FOR TESTING RAISING cx_static_check.
    METHODS class_row    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD chars.

    result = VALUE #(
      ( name = `GRADE` text = `Material` data_type = zcerp_if_mm_cls_source=>cs_type-char digits = 10 required = abap_true )
      ( name = `KW` text = `Power` data_type = zcerp_if_mm_cls_source=>cs_type-num digits = 6 decimals = 1 unit = `KW` )
      ( name = `NOTE` text = `Remark` data_type = zcerp_if_mm_cls_source=>cs_type-char digits = 5 )
      ( name = `ATEX` text = `Explosion protection` data_type = zcerp_if_mm_cls_source=>cs_type-char digits = 1 ) ).

  ENDMETHOD.

  METHOD allowed.

    result = VALUE #( ( name = `GRADE` value = `CI` text = `Grey cast iron` )
                      ( name = `GRADE` value = `SS` text = `Stainless steel` )
                      ( name = `ATEX`  value = `Y`  text = `yes` ) ).

  ENDMETHOD.

  METHOD fields.

    DATA(lt_field) = zcerp_cl_mm_cls_app=>fields_of( chars   = chars( )
                                                     allowed = allowed( )
                                                     values  = VALUE #( ( name = `GRADE` value = `SS` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_field ) ).
    DATA(ls_grade) = lt_field[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `SS`
                                        act = ls_grade-value ).
    cl_abap_unit_assert=>assert_true( ls_grade-has_list ).
    " required: no empty entry
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_grade-options ) ).
    cl_abap_unit_assert=>assert_true( lt_field[ 2 ]-has_input ).
    cl_abap_unit_assert=>assert_equals( exp = `Number, 6 digits, 1 of them decimals`
                                        act = lt_field[ 2 ]-hint ).
    " optional with a list: the empty entry first
    cl_abap_unit_assert=>assert_initial( lt_field[ 4 ]-options[ 1 ]-key ).

  ENDMETHOD.

  METHOD check_ok.

    DATA(lt_field) = zcerp_cl_mm_cls_app=>fields_of( chars   = chars( )
                                                     allowed = allowed( )
                                                     values  = VALUE #( ( name = `GRADE` value = `CI` )
                                                                        ( name = `KW`    value = `12345,5` )
                                                                        ( name = `NOTE`  value = `short` ) ) ).

    lt_field = zcerp_cl_mm_cls_app=>fields_checked( lt_field ).

    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_field[ state = `Error` ] ) ) ).

  ENDMETHOD.

  METHOD check_errors.

    DATA(lt_field) = zcerp_cl_mm_cls_app=>fields_of( chars   = chars( )
                                                     allowed = allowed( )
                                                     values  = VALUE #( ( name = `KW`   value = `7,55` )
                                                                        ( name = `NOTE` value = `too long` ) ) ).

    lt_field = zcerp_cl_mm_cls_app=>fields_checked( lt_field ).

    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_field[ name = `GRADE` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `At most 1 decimal places.`
                                        act = lt_field[ name = `KW` ]-state_text ).
    cl_abap_unit_assert=>assert_equals( exp = `At most 5 characters.`
                                        act = lt_field[ name = `NOTE` ]-state_text ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_field[ name = `ATEX` ]-state ).

    lt_field[ name = `KW` ]-value = `abc`.
    lt_field[ name = `GRADE` ]-value = `XX`.
    lt_field = zcerp_cl_mm_cls_app=>fields_checked( lt_field ).
    cl_abap_unit_assert=>assert_equals( exp = `Not a number.`
                                        act = lt_field[ name = `KW` ]-state_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Not an allowed value.`
                                        act = lt_field[ name = `GRADE` ]-state_text ).

  ENDMETHOD.

  METHOD values.

    DATA(lt_value) = zcerp_cl_mm_cls_app=>values_of( VALUE #( ( name = `A` value = ` x ` )
                                                              ( name = `B` value = `` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_mm_cls_source=>ty_t_value( ( name = `A` value = `x` ) )
                                        act = lt_value ).

  ENDMETHOD.

  METHOD columns.

    DATA(lt_column) = zcerp_cl_mm_cls_app=>class_columns_of( chars( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C02`
                                        act = lt_column[ 4 ]-field ).
    cl_abap_unit_assert=>assert_equals( exp = `Power (KW)`
                                        act = lt_column[ 4 ]-title ).

  ENDMETHOD.

  METHOD class_row.

    DATA(ls_row) = zcerp_cl_mm_cls_app=>class_row_of( material = VALUE #( material = `P-1` text = `Pump` )
                                                      chars    = chars( )
                                                      allowed  = allowed( )
                                                      values   = VALUE #( ( name = `GRADE` value = `CI` )
                                                                          ( name = `KW`    value = `5,5` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `Grey cast iron`
                                        act = ls_row-c01 ).
    cl_abap_unit_assert=>assert_equals( exp = `5,5`
                                        act = ls_row-c02 ).
    cl_abap_unit_assert=>assert_initial( ls_row-c03 ).

  ENDMETHOD.

ENDCLASS.
