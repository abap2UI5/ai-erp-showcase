" What the structure app makes of a template, under ABAP Unit: the rows
" with the descriptions of the new equipments, which rows are created and
" the tree of the organisation chart. The screen itself is run on the test
" backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows
      RETURNING
        VALUE(result) TYPE zcerp_cl_pm_str_app=>ty_t_row.

    METHODS rows_of_template FOR TESTING RAISING cx_static_check.
    METHODS tags_of_texts    FOR TESTING RAISING cx_static_check.
    METHODS parts_left_out   FOR TESTING RAISING cx_static_check.
    METHODS nodes_of_tree    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows.

    result = zcerp_cl_pm_str_app=>rows_map( components = zcerp_cl_pm_str_tpl=>components( rows     = zcerp_cl_pm_str_tpl=>sample( )
                                                                                         template = `COMPR` )
                                            head_text  = `Screw compressor K-201` ).

  ENDMETHOD.

  METHOD rows_of_template.

    DATA(lt_row) = rows( ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_row ) ).
    DATA(ls_motor) = lt_row[ pos = `0010` ].
    cl_abap_unit_assert=>assert_equals( exp = `Drive motor K-201`
                                        act = ls_motor-text ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_motor-level ).
    cl_abap_unit_assert=>assert_true( ls_motor-included ).
    DATA(ls_cartridge) = lt_row[ pos = `0051` ].
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_cartridge-level ).
    cl_abap_unit_assert=>assert_equals( exp = `· Separator cartridge`
                                        act = ls_cartridge-component ).

  ENDMETHOD.

  METHOD tags_of_texts.

    cl_abap_unit_assert=>assert_equals( exp = `K-201`
                                        act = zcerp_cl_pm_str_app=>tag_of( `Screw compressor K-201` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `M-102`
                                        act = zcerp_cl_pm_str_app=>tag_of( `Electric motor M-102 5.5 kW` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_str_app=>tag_of( `Belt conveyor` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_str_app=>tag_of( `` ) ).

  ENDMETHOD.

  METHOD parts_left_out.

    DATA(lt_row) = rows( ).
    lt_row[ pos = `0050` ]-included = abap_false.
    cl_abap_unit_assert=>assert_false( zcerp_cl_pm_str_app=>is_included( rows = lt_row
                                                                         pos  = `0050` ) ).
    " the cartridge belongs to the separator: left out with it
    cl_abap_unit_assert=>assert_false( zcerp_cl_pm_str_app=>is_included( rows = lt_row
                                                                         pos  = `0051` ) ).
    cl_abap_unit_assert=>assert_true( zcerp_cl_pm_str_app=>is_included( rows = lt_row
                                                                        pos  = `0010` ) ).

  ENDMETHOD.

  METHOD nodes_of_tree.

    DATA(lt_row) = rows( ).
    lt_row[ pos = `0040` ]-included = abap_false.
    lt_row[ pos = `0010` ]-equipment = `10000109`.
    DATA(lt_node) = zcerp_cl_pm_str_app=>nodes_map( is_head = VALUE #( equipment = `10000105`
                                                                       text      = `Screw compressor K-201`
                                                                       type      = `COMPR` )
                                                    rows    = lt_row ).

    " the head and five of the six components
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_node ) ).
    DATA(ls_head) = lt_node[ key = zcerp_cl_pm_str_app=>c_head_key ].
    cl_abap_unit_assert=>assert_initial( ls_head-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `CO`
                                        act = ls_head-initials ).
    DATA(ls_motor) = lt_node[ key = `0010` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_str_app=>c_head_key
                                        act = ls_motor-parent ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_org_chart=>cs_state-success
                                        act = ls_motor-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Equipment 10000109`
                                        act = ls_motor-title ).
    cl_abap_unit_assert=>assert_equals( exp = `0050`
                                        act = lt_node[ key = `0051` ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_org_chart=>cs_state-information
                                        act = lt_node[ key = `0051` ]-state ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_node[ key = `0040` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
