" The live source of the structure app against the mock of business-api,
" under ABAP Unit: the head equipment, and a new equipment installed in it
" and in that one again.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_str_source.

    METHODS setup.

    METHODS head_read         FOR TESTING RAISING cx_static_check.
    METHODS created_below     FOR TESTING RAISING cx_static_check.
    METHODS below_unknown     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_str_source_live( ).

  ENDMETHOD.

  METHOD head_read.

    mo_source->equipment_read( EXPORTING number    = `10000105`
                               IMPORTING equipment = DATA(ls_head)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `COMPR`
                                        act = ls_head-type ).
    cl_abap_unit_assert=>assert_equals( exp = `1000-CA-CP`
                                        act = ls_head-funct_loc ).

    mo_source->equipment_read( EXPORTING number    = `4711`
                               IMPORTING equipment = ls_head
                                         messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_head ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD created_below.

    mo_source->equipment_create( EXPORTING new       = VALUE #( text     = `Oil separator K-201`
                                                                type     = `ABSCHEID`
                                                                plant    = `1000`
                                                                superior = `10000105` )
                                 IMPORTING equipment = DATA(lv_separator)
                                           is_error  = DATA(lv_error)
                                           messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_separator ).

    mo_source->equipment_create( EXPORTING new       = VALUE #( text     = `Separator cartridge K-201`
                                                                type     = `FILTER`
                                                                plant    = `1000`
                                                                superior = lv_separator )
                                 IMPORTING equipment = DATA(lv_cartridge)
                                           is_error  = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->equipment_read( EXPORTING number    = lv_cartridge
                               IMPORTING equipment = DATA(ls_cartridge) ).
    cl_abap_unit_assert=>assert_equals( exp = `Separator cartridge K-201`
                                        act = ls_cartridge-text ).
    cl_abap_unit_assert=>assert_equals( exp = `FILTER`
                                        act = ls_cartridge-type ).
    cl_abap_unit_assert=>assert_equals( exp = lv_separator
                                        act = ls_cartridge-superior ).
    " at the place of the compressor
    cl_abap_unit_assert=>assert_equals( exp = `1000-CA-CP`
                                        act = ls_cartridge-funct_loc ).

  ENDMETHOD.

  METHOD below_unknown.

    mo_source->equipment_create( EXPORTING new       = VALUE #( text     = `Motor`
                                                                type     = `MOTOR`
                                                                superior = `4711` )
                                 IMPORTING equipment = DATA(lv_equipment)
                                           is_error  = DATA(lv_error)
                                           messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_equipment ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
