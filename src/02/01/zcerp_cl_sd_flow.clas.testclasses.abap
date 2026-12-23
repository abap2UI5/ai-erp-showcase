" The nodes and arrows of a flow, on links made up here.

CLASS ltcl_flow DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS shipped_and_billed FOR TESTING RAISING cx_static_check.
    METHODS open_delivery      FOR TESTING RAISING cx_static_check.
    METHODS reversed           FOR TESTING RAISING cx_static_check.
    METHODS keys               FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_flow IMPLEMENTATION.

  METHOD shipped_and_billed.

    zcerp_cl_sd_flow=>graph( EXPORTING links = VALUE #( ( document = `4711` category = `C` )
                                                        ( predecessor = `4711` document = `8001` category = `J` )
                                                        ( predecessor = `8001` document = `HU1` category = `X` text = `PALLET` )
                                                        ( predecessor = `8001` document = `HU2` category = `X` )
                                                        ( predecessor = `8001` document = `4901` category = `R` )
                                                        ( predecessor = `8001` document = `9001` category = `M` ) )
                             IMPORTING nodes = DATA(lt_node)
                                       edges = DATA(lt_edge) ).

    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_node ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_node[ key = `J:8001` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `PALLET`
                                        act = lt_node[ key = `X:HU1` ]-subtitle ).
    " order -> delivery -> each handling unit -> goods issue -> invoice
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_edge[ from = `C:4711` to = `J:8001` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_edge[ from = `J:8001` to = `X:HU1` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_edge[ from = `X:HU1` to = `R:4901` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_edge[ from = `X:HU2` to = `R:4901` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_edge[ from = `R:4901` to = `M:9001` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_edge[ from = `J:8001` to = `R:4901` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_edge ) ).

  ENDMETHOD.

  METHOD open_delivery.

    zcerp_cl_sd_flow=>graph( EXPORTING links = VALUE #( ( document = `4712` category = `C` )
                                                        ( predecessor = `4712` document = `8007` category = `J` ) )
                             IMPORTING nodes = DATA(lt_node)
                                       edges = DATA(lt_edge) ).

    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_node[ key = `J:8007` ]-state ).
    " the goods issue to come, pale behind a dashed arrow
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_node[ key = `GI_PLAN:8007` ]-disabled ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_edge[ from = `J:8007` to = `GI_PLAN:8007` ]-dashed ).

  ENDMETHOD.

  METHOD reversed.

    zcerp_cl_sd_flow=>graph( EXPORTING links = VALUE #( ( document = `8004` category = `J` )
                                                        ( predecessor = `8004` document = `4902` category = `R` )
                                                        ( predecessor = `8004` document = `4903` category = `h` ) )
                             IMPORTING nodes = DATA(lt_node)
                                       edges = DATA(lt_edge) ).

    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_node[ key = `J:8004` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_node[ key = `h:4903` ]-state ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_edge[ from = `J:8004` to = `h:4903` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_node[ key = `GI_PLAN:8004` ] ) ) ).

  ENDMETHOD.

  METHOD keys.

    zcerp_cl_sd_flow=>key_split( EXPORTING key      = zcerp_cl_sd_flow=>key_of( category = `J`
                                                                                 document = `80012001` )
                                 IMPORTING category = DATA(lv_category)
                                           document = DATA(lv_document) ).
    cl_abap_unit_assert=>assert_equals( exp = `J`
                                        act = lv_category ).
    cl_abap_unit_assert=>assert_equals( exp = `80012001`
                                        act = lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = `Invoice`
                                        act = zcerp_cl_sd_flow=>category_text( `M` ) ).

  ENDMETHOD.

ENDCLASS.
