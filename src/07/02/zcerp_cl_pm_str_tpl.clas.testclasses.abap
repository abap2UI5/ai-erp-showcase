" The structure templates under ABAP Unit: the templates of the sample
" rows and the components of one - a component without its parent is left
" out.

CLASS ltcl_tpl DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS templates_of_sample FOR TESTING RAISING cx_static_check.
    METHODS components_ordered  FOR TESTING RAISING cx_static_check.
    METHODS orphan_left_out     FOR TESTING RAISING cx_static_check.
    METHODS rows_of_the_table   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_tpl IMPLEMENTATION.

  METHOD templates_of_sample.

    DATA(lt_template) = zcerp_cl_pm_str_tpl=>templates( zcerp_cl_pm_str_tpl=>sample( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_template ) ).
    DATA(ls_kompr) = lt_template[ template = `COMPR` ].
    cl_abap_unit_assert=>assert_equals( exp = `Screw compressor`
                                        act = ls_kompr-text ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = ls_kompr-components ).
    " sorted by text
    cl_abap_unit_assert=>assert_equals( exp = `CONVEYOR`
                                        act = lt_template[ 1 ]-template ).

  ENDMETHOD.

  METHOD components_ordered.

    DATA(lt_row) = zcerp_cl_pm_str_tpl=>components( rows     = zcerp_cl_pm_str_tpl=>sample( )
                                                    template = `PUMP` ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = lt_row[ 1 ]-pos ).
    cl_abap_unit_assert=>assert_equals( exp = `0040`
                                        act = lt_row[ pos = `0041` ]-parent ).

  ENDMETHOD.

  METHOD orphan_left_out.

    DATA(lt_row) = zcerp_cl_pm_str_tpl=>components(
        rows     = VALUE #( ( template = `X` pos = `0000` text = `Plant` )
                            ( template = `X` pos = `0010` parent = `0000` text = `Part` )
                            ( template = `X` pos = `0020` parent = `0099` text = `Orphan` )
                            ( template = `X` pos = `0030` text = `Without parent` )
                            ( template = `Y` pos = `0010` parent = `0000` text = `Other template` ) )
        template = `X` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_str_tpl=>c_head
                                        act = lt_row[ pos = `0030` ]-parent ).

  ENDMETHOD.

  METHOD rows_of_the_table.

    " the mock of the table answers with the rows of the samples, sorted
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lt_row) = zcerp_cl_pm_str_tpl=>rows( ).
    cl_abap_unit_assert=>assert_equals( exp = lines( zcerp_cl_pm_str_tpl=>sample( ) )
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `COMPR`
                                        act = lt_row[ 1 ]-template ).
    cl_abap_unit_assert=>assert_equals( exp = `Separator cartridge`
                                        act = lt_row[ template = `COMPR` pos = `0051` ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zcerp_cl_pm_str_tpl=>templates( lt_row ) ) ).

  ENDMETHOD.

ENDCLASS.
