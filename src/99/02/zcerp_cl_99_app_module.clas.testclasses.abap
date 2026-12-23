" The tiles of a module under ABAP Unit. The screen itself is run on the
" test backend, not here.

CLASS ltcl_module DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS built_and_planned FOR TESTING RAISING cx_static_check.
    METHODS topics_in_order   FOR TESTING RAISING cx_static_check.
    METHODS unknown_module    FOR TESTING RAISING cx_static_check.
    METHODS menu_hides_orders FOR TESTING RAISING cx_static_check.
    METHODS process_as_text   FOR TESTING RAISING cx_static_check.
    METHODS process_of_sd     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_module IMPLEMENTATION.

  METHOD built_and_planned.

    " every app of cloud-im is built: each tile starts its app
    DATA(lt_tile) = zcerp_cl_99_app_module=>tiles_map( `IM` ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lines( lt_tile ) ).
    LOOP AT lt_tile INTO DATA(ls_tile).
      cl_abap_unit_assert=>assert_equals( exp = `Loaded`
                                          act = ls_tile-state ).
      cl_abap_unit_assert=>assert_initial( ls_tile-footer ).
    ENDLOOP.
    " the id is the position in the catalogue of the module
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = lt_tile[ 3 ]-id ).

    " the tiles follow the catalogue of a module: a built app is loaded, a
    " planned one greyed out (no module has planned apps at the moment)
    DATA(lt_app) = zcerp_cl_99_app_catalog=>apps( `MM` ).
    lt_tile = zcerp_cl_99_app_module=>tiles_map( `MM` ).
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_app )
                                        act = lines( lt_tile ) ).
    LOOP AT lt_tile INTO ls_tile.
      IF lt_app[ sy-tabix ]-class IS INITIAL.
        cl_abap_unit_assert=>assert_equals( exp = `Disabled`
                                            act = ls_tile-state ).
        cl_abap_unit_assert=>assert_equals( exp = `planned`
                                            act = ls_tile-footer ).
      ELSE.
        cl_abap_unit_assert=>assert_equals( exp = `Loaded`
                                            act = ls_tile-state ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD topics_in_order.

    DATA(lt_topic) = zcerp_cl_99_app_module=>topics_of( VALUE #( ( topic = `B` )
                                                             ( topic = `A` )
                                                             ( topic = `B` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `B` ) ( `A` ) )
                                        act = lt_topic ).

  ENDMETHOD.

  METHOD unknown_module.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_app_module=>tiles_map( `NO_SUCH_MODULE` ) ).

  ENDMETHOD.

  METHOD menu_hides_orders.

    DATA(lt_app) = zcerp_cl_99_app_catalog=>apps( `IM` ).
    DATA(lt_all) = zcerp_cl_99_app_module=>tiles_map( `IM` ).
    " the second app a favourite, the first one hidden
    DATA(lt_tile) = zcerp_cl_99_app_module=>tiles_map(
        module = `IM`
        menu   = VALUE #( ( item = zcerp_cl_99_menu_app=>item_of( lt_app[ 1 ] ) hidden = abap_true )
                          ( item = zcerp_cl_99_menu_app=>item_of( lt_app[ 2 ] ) favorite = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = lines( lt_all ) - 1
                                        act = lines( lt_tile ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Favorites`
                                        act = lt_tile[ 1 ]-topic ).
    " the id stays the place in the catalogue
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_tile[ 1 ]-id ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_tile[ id = `1` ] ) ) ).

  ENDMETHOD.

  METHOD process_as_text.

    " physical inventory in cloud-im: the document (8th app) is counted (7th)
    " and its differences are posted - the node ids are the ids of the tiles
    cl_abap_unit_assert=>assert_equals(
        exp = concat_lines_of( table = VALUE string_table( ( `flowchart LR` )
                                                           ( `  app8["Create and post inventory document"]` )
                                                           ( `  app7["Count physical inventory"]` )
                                                           ( `  app8 -->|count| app7` )
                                                           ( `  app7 -->|post differences| app8` ) )
                               sep   = cl_abap_char_utilities=>newline )
        act = zcerp_cl_99_app_module=>process_mermaid( `IM` ) ).

    " no process: no diagram
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_app_module=>process_mermaid( `UTIL` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_app_module=>process_mermaid( `NO_SUCH_MODULE` ) ).

  ENDMETHOD.

  METHOD process_of_sd.

    DATA(lt_line) = VALUE string_table( ).
    SPLIT zcerp_cl_99_app_module=>process_mermaid( `SD` ) AT cl_abap_char_utilities=>newline INTO TABLE lt_line.
    DATA(lt_tile) = zcerp_cl_99_app_module=>tiles_map( `SD` ).

    " every app of a step once, with the title of its tile, every step one arrow
    DATA(lt_flow) = zcerp_cl_99_app_catalog=>process( `SD` ).
    DATA(lv_nodes) = 0.
    DATA(lv_arrows) = 0.
    LOOP AT lt_line INTO DATA(lv_line) FROM 2.
      IF lv_line CS `-->`.
        lv_arrows = lv_arrows + 1.
      ELSE.
        lv_nodes = lv_nodes + 1.
        DATA(lv_id) = substring_before( val = substring_after( val = lv_line
                                                               sub = `app` )
                                        sub = `[` ).
        cl_abap_unit_assert=>assert_equals( exp = |  app{ lv_id }["{ lt_tile[ id = lv_id ]-title }"]|
                                            act = lv_line ).
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_flow )
                                        act = lv_arrows ).
    " order, delivery, packing, shipment, carriers, loading, invoice
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lv_nodes ).
    " the first step starts at the sales order
    cl_abap_unit_assert=>assert_equals( exp = |  app1["Sales order overview"]|
                                        act = lt_line[ 2 ] ).

  ENDMETHOD.

ENDCLASS.
