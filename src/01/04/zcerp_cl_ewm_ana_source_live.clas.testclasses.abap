" The live source of the warehouse analysis against the mock of business-api:
" the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    CLASS-METHODS class_setup.

    METHODS sample_warehouse FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse     FOR TESTING RAISING cx_static_check.
    METHODS accesses         FOR TESTING RAISING cx_static_check.
    METHODS moves            FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD class_setup.

    " the sample hall is built once for the class, not for every test
    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD sample_warehouse.

    CAST zcerp_if_ewm_ana_source( NEW zcerp_cl_ewm_ana_source_live( ) )->analysis_read(
        EXPORTING warehouse = `W100`
                  days      = 28
        IMPORTING quants    = DATA(lt_quant)
                  bins      = DATA(lt_bin)
                  accesses  = DATA(lt_access)
                  moves     = DATA(lt_move)
                  messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_move ).
    cl_abap_unit_assert=>assert_not_initial( lt_quant ).
    cl_abap_unit_assert=>assert_not_initial( lt_bin ).
    cl_abap_unit_assert=>assert_not_initial( lt_access ).
    " the stock lies on bins of the warehouse
    cl_abap_unit_assert=>assert_not_initial( lt_quant[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_not_initial( lt_quant[ 1 ]-storage_type ).

  ENDMETHOD.

  METHOD no_warehouse.

    CAST zcerp_if_ewm_ana_source( NEW zcerp_cl_ewm_ana_source_live( ) )->analysis_read(
        EXPORTING warehouse = ``
                  days      = 28
        IMPORTING quants    = DATA(lt_quant)
                  messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_quant ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD accesses.

    DATA(lt_access) = zcerp_cl_ewm_ana_source_live=>accesses_of( VALUE #(
        ( vltyp = '0010' vlpla = '01-01-01' nltyp = '9020' nlpla = 'GI-01' )
        ( vltyp = '0010' vlpla = '01-01-01' nltyp = '9020' nlpla = 'GI-02' )
        ( vltyp = '0010' vlpla = '01-01-02' ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_access ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_ewm_ana_source=>ty_s_access( bin          = `01-01-01`
                                                                                         storage_type = `0010`
                                                                                         tasks        = 2 )
                                        act = lt_access[ 1 ] ).

  ENDMETHOD.

  METHOD moves.

    " 4 December 2026 14:35:10 - a task without a confirmation is no move
    DATA(lt_move) = zcerp_cl_ewm_ana_source_live=>moves_of( VALUE #(
        ( vlpla = '01-01-01' confirmed_at = '20261204143510' )
        ( vlpla = '01-01-02' ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_move ) ).
    " in the time zone of the user
    DATA lv_stamp TYPE timestampl VALUE '20261204143510'.
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_util_context=>time_get_time_by_stampl( lv_stamp ) DIV 3600
                                        act = lt_move[ 1 ]-confirmed_hour ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_util_context=>time_get_date_by_stampl( lv_stamp )
                                        act = lt_move[ 1 ]-confirmed_on ).

  ENDMETHOD.

ENDCLASS.
