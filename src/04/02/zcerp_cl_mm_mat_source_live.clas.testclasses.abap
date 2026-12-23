" The live source of the material master against the mock of business-api:
" the pump P-100 in plant 1000 with its bill of material and orders.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_mat_source.

    METHODS setup.
    METHODS search          FOR TESTING RAISING cx_static_check.
    METHODS material      FOR TESTING RAISING cx_static_check.
    METHODS bom           FOR TESTING RAISING cx_static_check.
    METHODS bom_none      FOR TESTING RAISING cx_static_check.
    METHODS documents     FOR TESTING RAISING cx_static_check.
    METHODS weight        FOR TESTING RAISING cx_static_check.
    METHODS controller    FOR TESTING RAISING cx_static_check.
    METHODS deletion      FOR TESTING RAISING cx_static_check.
    METHODS filter        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_mat_source_live( ).

  ENDMETHOD.

  METHOD search.

    mo_source->materials_find( EXPORTING search    = `p-1`
                               IMPORTING materials = DATA(lt_material)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_material[ material = `P-100` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_material[ material = `V-500` ] ) ) ).

  ENDMETHOD.

  METHOD material.

    mo_source->material_read( EXPORTING material   = `P-100`
                              IMPORTING basic      = DATA(ls_basic)
                                        texts      = DATA(lt_text)
                                        units      = DATA(lt_unit)
                                        plants     = DATA(lt_plant)
                                        valuations = DATA(lt_valuation)
                                        messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_basic-unit ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_mm_mat_source=>ty_quantity( '38.5' )
                                        act = ls_basic-gross ).
    cl_abap_unit_assert=>assert_not_initial( lt_text ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_unit[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `001`
                                        act = lt_plant[ plant = `1000` ]-mrp_controller ).
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = lt_plant[ plant = `1000` ]-lead_time ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_mm_mat_source=>ty_amount( '185' )
                                        act = lt_valuation[ area = `1000` ]-standard_price ).

  ENDMETHOD.

  METHOD bom.

    mo_source->bom_read( EXPORTING material   = `P-100`
                                   plant      = `1000`
                         IMPORTING bom        = DATA(ls_bom)
                                   components = DATA(lt_component)
                                   messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump grey cast iron, assembly`
                                        act = ls_bom-text ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_component ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_mm_mat_source=>ty_quantity( '0.3' )
                                        act = lt_component[ component = `C-200` ]-quantity ).

  ENDMETHOD.

  METHOD bom_none.

    mo_source->bom_read( EXPORTING material   = `R-300`
                                   plant      = `1000`
                         IMPORTING components = DATA(lt_component) ).

    cl_abap_unit_assert=>assert_initial( lt_component ).

  ENDMETHOD.

  METHOD documents.

    mo_source->documents_read( EXPORTING material  = `P-100`
                               IMPORTING documents = DATA(lt_document)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    DATA(ls_document) = lt_document[ order = `4500000101` ].
    cl_abap_unit_assert=>assert_equals( exp = `F`
                                        act = ls_document-category ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 001`
                                        act = ls_document-vendor_name ).

  ENDMETHOD.

  METHOD weight.

    mo_source->weight_change( EXPORTING material    = `P-100`
                                        gross       = '40.000'
                                        net         = '37.000'
                                        weight_unit = `KG`
                              IMPORTING is_error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->material_read( EXPORTING material = `P-100`
                              IMPORTING basic    = DATA(ls_basic) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_mm_mat_source=>ty_quantity( 40 )
                                        act = ls_basic-gross ).

  ENDMETHOD.

  METHOD controller.

    mo_source->mrp_controller_change( EXPORTING material   = `P-100`
                                                plant      = `1000`
                                                controller = `002`
                                      IMPORTING is_error   = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->material_read( EXPORTING material = `P-100`
                              IMPORTING plants   = DATA(lt_plant) ).
    cl_abap_unit_assert=>assert_equals( exp = `002`
                                        act = lt_plant[ plant = `1000` ]-mrp_controller ).

  ENDMETHOD.

  METHOD deletion.

    mo_source->deletion_flag_set( EXPORTING material = `P-100`
                                            plant    = `1000`
                                            flag     = abap_true
                                  IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->material_read( EXPORTING material = `P-100`
                              IMPORTING basic    = DATA(ls_basic)
                                        plants   = DATA(lt_plant) ).
    cl_abap_unit_assert=>assert_true( lt_plant[ plant = `1000` ]-deleted ).
    cl_abap_unit_assert=>assert_false( ls_basic-deleted ).

  ENDMETHOD.

  METHOD filter.

    DATA(lt_material) = zcerp_cl_mm_mat_source_live=>materials_of(
        mara   = VALUE #( ( matnr = 'A-1' mtart = 'FERT' meins = 'PC' ) ( matnr = 'B-2' mtart = 'ROH' meins = 'KG' ) )
        makt   = VALUE #( ( matnr = 'A-1' maktx = 'Housing' ) ( matnr = 'B-2' maktx = 'Granulate' ) )
        search = `gran` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_material ) ).
    cl_abap_unit_assert=>assert_equals( exp = `B-2`
                                        act = lt_material[ 1 ]-material ).

  ENDMETHOD.

ENDCLASS.
