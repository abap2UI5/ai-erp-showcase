" The live source of the classification against the mock of business-api:
" the pumps P-100 and P-109 in class PUMP.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_cls_source.

    METHODS setup.
    METHODS search       FOR TESTING RAISING cx_static_check.
    METHODS classes    FOR TESTING RAISING cx_static_check.
    METHODS class      FOR TESTING RAISING cx_static_check.
    METHODS values     FOR TESTING RAISING cx_static_check.
    METHODS objects    FOR TESTING RAISING cx_static_check.
    METHODS save       FOR TESTING RAISING cx_static_check.
    METHODS save_error FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_cls_source_live( ).

  ENDMETHOD.

  METHOD search.

    mo_source->materials_find( EXPORTING search    = `v-5`
                               IMPORTING materials = DATA(lt_material)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = lt_material[ 1 ]-material ).

  ENDMETHOD.

  METHOD classes.

    mo_source->classes_read( EXPORTING material = `P-100`
                             IMPORTING classes  = DATA(lt_class)
                                       messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_mm_cls_source=>ty_t_class( ( class = `PUMP` text = `Pumps` ) )
                                        act = lt_class ).

  ENDMETHOD.

  METHOD class.

    mo_source->class_read( EXPORTING class    = `PUMP`
                           IMPORTING chars    = DATA(lt_char)
                                     allowed  = DATA(lt_allowed) ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_char ) ).
    DATA(ls_power) = lt_char[ name = `POWER` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_mm_cls_source=>cs_type-num
                                        act = ls_power-data_type ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_power-decimals ).
    cl_abap_unit_assert=>assert_true( ls_power-required ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_allowed[ name = `MATERIAL` value = `SS` ] ) ) ).

  ENDMETHOD.

  METHOD values.

    mo_source->values_read( EXPORTING material = `P-100`
                                      class    = `PUMP`
                            IMPORTING values   = DATA(lt_value)
                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `CI`
                                        act = lt_value[ name = `MATERIAL` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `5,5`
                                        act = lt_value[ name = `POWER` ]-value ).

  ENDMETHOD.

  METHOD objects.

    mo_source->objects_read( EXPORTING class     = `PUMP`
                             IMPORTING materials = DATA(lt_material)
                                       messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_material ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-109`
                                        act = lt_material[ 2 ]-material ).
    cl_abap_unit_assert=>assert_not_initial( lt_material[ 1 ]-text ).

  ENDMETHOD.

  METHOD save.

    mo_source->class_read( EXPORTING class = `PUMP`
                           IMPORTING chars = DATA(lt_char) ).

    mo_source->values_save( EXPORTING material = `P-100`
                                      class    = `PUMP`
                                      chars    = lt_char
                                      values   = VALUE #( ( name = `MATERIAL` value = `SS` )
                                                          ( name = `POWER`  value = `7,5` )
                                                          ( name = `ATEX`      value = `` ) )
                            IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->values_read( EXPORTING material = `P-100`
                                      class    = `PUMP`
                            IMPORTING values   = DATA(lt_value) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_value ) ).
    cl_abap_unit_assert=>assert_equals( exp = `7,5`
                                        act = lt_value[ name = `POWER` ]-value ).

  ENDMETHOD.

  METHOD save_error.

    mo_source->class_read( EXPORTING class = `PUMP`
                           IMPORTING chars = DATA(lt_char) ).

    " the power is required
    mo_source->values_save( EXPORTING material = `P-100`
                                      class    = `PUMP`
                                      chars    = lt_char
                                      values   = VALUE #( ( name = `MATERIAL` value = `SS` ) )
                            IMPORTING messages = DATA(lt_message)
                                      is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
