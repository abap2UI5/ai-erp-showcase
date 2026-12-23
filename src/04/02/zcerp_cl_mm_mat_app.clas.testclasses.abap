" The lines of the basic data, the rows of plants, valuation and documents
" and the tree of the bill of material.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS facts      FOR TESTING RAISING cx_static_check.
    METHODS plants     FOR TESTING RAISING cx_static_check.
    METHODS valuations FOR TESTING RAISING cx_static_check.
    METHODS nodes      FOR TESTING RAISING cx_static_check.
    METHODS documents  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD facts.

    DATA(lt_fact) = zcerp_cl_mm_mat_app=>facts_of( VALUE #( material    = `A-1`
                                                             gross       = '12.5'
                                                             net         = 11
                                                             weight_unit = `KG`
                                                             created_on  = '20260315'
                                                             created_by  = `SAMPLE`
                                                             deleted     = abap_true ) ).

    cl_abap_unit_assert=>assert_equals( exp = `12,5 / 11 KG`
                                        act = lt_fact[ label = `Weight gross/net` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `15.03.2026 by SAMPLE`
                                        act = lt_fact[ label = `Created` ]-value ).
    cl_abap_unit_assert=>assert_initial( lt_fact[ label = `Changed` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `yes`
                                        act = lt_fact[ label = `Deletion flag` ]-value ).

  ENDMETHOD.

  METHOD plants.

    DATA(lt_plant) = zcerp_cl_mm_mat_app=>plants_of( VALUE #(
        ( plant = `1000` mrp_type = `PD` procurement = `F` lead_time = 14 safety_stock = 5 )
        ( plant = `2000` mrp_type = `ZZ` deleted = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `PD - MRP`
                                        act = lt_plant[ 1 ]-mrp_type ).
    cl_abap_unit_assert=>assert_equals( exp = `14 days`
                                        act = lt_plant[ 1 ]-lead_time ).
    cl_abap_unit_assert=>assert_equals( exp = `ZZ`
                                        act = lt_plant[ 2 ]-mrp_type ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_plant[ 2 ]-state ).

  ENDMETHOD.

  METHOD valuations.

    DATA(lt_valuation) = zcerp_cl_mm_mat_app=>valuations_of( VALUE #(
        ( area = `1000` price_control = `S` standard_price = '2450' moving_price = 1 price_unit = 1 currency = `EUR` )
        ( area = `2000` price_control = `V` standard_price = 1 moving_price = '7.8' price_unit = 100 currency = `EUR` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `2.450,00 EUR`
                                        act = lt_valuation[ 1 ]-price ).
    cl_abap_unit_assert=>assert_equals( exp = `7,80 EUR`
                                        act = lt_valuation[ 2 ]-price ).
    cl_abap_unit_assert=>assert_equals( exp = `100`
                                        act = lt_valuation[ 2 ]-price_unit ).

  ENDMETHOD.

  METHOD nodes.

    DATA(lt_node) = zcerp_cl_mm_mat_app=>nodes_of(
        basic      = VALUE #( material = `A-1` text = `Assembly` )
        bom        = VALUE #( base_qty = 1 base_unit = `PC` )
        components = VALUE #( ( item = `0010` component = `B-2` text = `Part` quantity = 2 unit = `PC` )
                              ( item = `0020` component = `C-3` quantity = '0.5' unit = `KG` )
                              ( item = `0030` component = `B-2` quantity = 1 unit = `PC` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_node ) ).
    cl_abap_unit_assert=>assert_initial( lt_node[ 1 ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `Base quantity 1 PC`
                                        act = lt_node[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `A-1`
                                        act = lt_node[ key = `C-3` ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `Item 0020: 0,5 KG`
                                        act = lt_node[ key = `C-3` ]-unit ).

  ENDMETHOD.

  METHOD documents.

    DATA(lt_row) = zcerp_cl_mm_mat_app=>documents_of( VALUE #(
        ( order = `5500000001` category = `L` vendor = `100020` delivered = abap_false )
        ( order = `4500000101` category = `F` vendor = `100010` vendor_name = `Supplier A` delivered = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `Scheduling agreement`
                                        act = lt_row[ 1 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `100020`
                                        act = lt_row[ 1 ]-vendor_name ).
    cl_abap_unit_assert=>assert_equals( exp = `delivered`
                                        act = lt_row[ 2 ]-status ).

  ENDMETHOD.

ENDCLASS.
