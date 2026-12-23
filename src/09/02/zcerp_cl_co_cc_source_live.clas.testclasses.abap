" The live source of the plan and actual of a cost center against the mock
" of business-api: the sample controlling area 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.

    METHODS cost_centers     FOR TESTING RAISING cx_static_check.
    METHODS lines_of_4100    FOR TESTING RAISING cx_static_check.
    METHODS no_cost_center   FOR TESTING RAISING cx_static_check.
    METHODS plan_saved       FOR TESTING RAISING cx_static_check.
    METHODS lines_of_totals  FOR TESTING RAISING cx_static_check.

    METHODS source
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_cc_source.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD source.

    result = NEW zcerp_cl_co_cc_source_live( ).

  ENDMETHOD.

  METHOD cost_centers.

    source( )->cost_centers_read( EXPORTING area         = `1000`
                                  IMPORTING cost_centers = DATA(lt_cost_center)
                                            messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_cost_center ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4100`
                                        act = lt_cost_center[ 1 ]-cost_center ).

  ENDMETHOD.

  METHOD lines_of_4100.

    source( )->lines_read( EXPORTING area        = `1000`
                                     year        = `2026`
                                     cost_center = `4100`
                           IMPORTING lines       = DATA(lt_line)
                                     messages    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " every primary cost element, the secondary ones received
    cl_abap_unit_assert=>assert_true( lt_line[ cost_element = `403000` ]-primary ).
    cl_abap_unit_assert=>assert_false( lt_line[ cost_element = `940000` ]-primary ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( lt_line[ cost_element = `420000` ]-plan ) ).
    " the actual up to November
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = zcerp_cl_co_cc_app=>last_period( lt_line ) ).

  ENDMETHOD.

  METHOD no_cost_center.

    source( )->lines_read( EXPORTING area        = `1000`
                                     year        = `2026`
                                     cost_center = ``
                           IMPORTING lines       = DATA(lt_line)
                                     messages    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_line ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD plan_saved.

    source( )->lines_read( EXPORTING area        = `1000`
                                     year        = `2026`
                                     cost_center = `4300`
                           IMPORTING lines       = DATA(lt_line) ).
    DATA(lt_row) = zcerp_cl_co_cc_app=>rows_of( lt_line ).
    READ TABLE lt_row ASSIGNING FIELD-SYMBOL(<ls_row>) WITH KEY cost_element = `403000`.
    cl_abap_unit_assert=>assert_subrc( ).
    <ls_row>-m12 = 4321.

    source( )->plan_save( EXPORTING area        = `1000`
                                    year        = `2026`
                                    cost_center = `4300`
                                    lines       = zcerp_cl_co_cc_app=>lines_with_rows( lines = lt_line
                                                                                       rows  = lt_row )
                          IMPORTING messages    = DATA(lt_message)
                                    is_error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    source( )->lines_read( EXPORTING area        = `1000`
                                     year        = `2026`
                                     cost_center = `4300`
                           IMPORTING lines       = lt_line ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_co_cc_source=>ty_amount( 4321 )
                                        act = lt_line[ cost_element = `403000` ]-plan[ 12 ] ).

  ENDMETHOD.

  METHOD lines_of_totals.

    DATA(lt_line) = zcerp_cl_co_cc_source_live=>lines_of(
        totals   = VALUE #( ( objnr = 'KS10000000004100' wrttp = '01' kstar = '0000420000' wkg001 = 100 wkg002 = 100 )
                            ( objnr = 'KS10000000004100' wrttp = '04' kstar = '0000420000' wkg001 = 120 ) )
        elements = VALUE #( ( kstar = '0000420000' katyp = '01' ktext = 'Wages' )
                            ( kstar = '0000430000' katyp = '01' ktext = 'Salaries' )
                            ( kstar = '0000940000' katyp = '43' ktext = 'ILV IT' ) ) ).

    " the unplanned primary one too, the empty secondary one not
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_co_cc_source=>ty_amount( 120 )
                                        act = lt_line[ 1 ]-actual[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `Wages`
                                        act = lt_line[ 1 ]-text ).

  ENDMETHOD.

ENDCLASS.
