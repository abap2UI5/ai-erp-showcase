" What the analysis makes of stock, bins and accesses, under ABAP Unit. The
" screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS ages         FOR TESTING RAISING cx_static_check.
    METHODS old_stock    FOR TESTING RAISING cx_static_check.
    METHODS empty_bins   FOR TESTING RAISING cx_static_check.
    METHODS charts       FOR TESTING RAISING cx_static_check.
    METHODS proposals    FOR TESTING RAISING cx_static_check.
    METHODS week_load    FOR TESTING RAISING cx_static_check.

    METHODS quants
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ana_source=>ty_t_quant.
    METHODS accesses
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ana_source=>ty_t_access.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD quants.

    result = VALUE #( storage_type = `0010` unit = `ST`
                      ( bin = `01-01-01` product = `P-100` quantity = 10 received = '20261120' age_days = 14 )
                      ( bin = `01-01-02` product = `P-100` quantity = 5  received = '20260801' age_days = 125 )
                      ( bin = `01-02-01` product = `P-109` quantity = 2  received = '20260101' age_days = 337 ) ).

  ENDMETHOD.

  METHOD accesses.

    result = VALUE #( ( bin = `01-01-01` storage_type = `0010` tasks = 7 )
                      ( bin = `GI-01`    storage_type = `9020` tasks = 9 )
                      ( bin = `01-02-01` storage_type = `0010` tasks = 1 ) ).

  ENDMETHOD.

  METHOD ages.

    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = zcerp_cl_ewm_ana_app=>age_state( age   = 89
                                                                               limit = 90 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = zcerp_cl_ewm_ana_app=>age_state( age   = 90
                                                                               limit = 90 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = zcerp_cl_ewm_ana_app=>age_state( age   = 180
                                                                               limit = 90 ) ).

  ENDMETHOD.

  METHOD old_stock.

    DATA(lt_old) = zcerp_cl_ewm_ana_app=>old_rows( quants = quants( )
                                                   limit  = 90 ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_old ) ).
    " the oldest first
    cl_abap_unit_assert=>assert_equals( exp = `01-02-01`
                                        act = lt_old[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_old[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `01.08.2026`
                                        act = lt_old[ 2 ]-received ).

  ENDMETHOD.

  METHOD empty_bins.

    DATA(lt_type) = zcerp_cl_ewm_ana_app=>type_rows(
        bins  = VALUE #( ( bin = `A` storage_type = `0010` )
                         ( bin = `B` storage_type = `0010` empty = abap_true )
                         ( bin = `C` storage_type = `0010` )
                         ( bin = `D` storage_type = `0010` )
                         ( bin = `E` storage_type = `0020` ) )
        bands = VALUE #( ( upto = 85  state = `Success` )
                         ( upto = 95  state = `Warning` )
                         ( upto = 100 state = `Error` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_type ) ).
    cl_abap_unit_assert=>assert_equals( exp = 75
                                        act = lt_type[ 1 ]-fill ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_type[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `1 of 4 bins empty`
                                        act = lt_type[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_type[ 2 ]-state ).

  ENDMETHOD.

  METHOD charts.

    DATA(ls_age) = zcerp_cl_ewm_ana_app=>age_chart( quants = quants( )
                                                    limit  = 90 ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs=>cs_type-treemap
                                        act = ls_age-type ).

    DATA(ls_received) = zcerp_cl_ewm_ana_app=>received_chart( quants( ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs=>cs_type-matrix
                                        act = ls_received-type ).

    DATA(ls_access) = zcerp_cl_ewm_ana_app=>access_chart( accesses( ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs=>cs_type-treemap
                                        act = ls_access-type ).

  ENDMETHOD.

  METHOD week_load.

    " 7 December 2026 is a Monday, 9 December a Wednesday
    DATA(ls_load) = zcerp_cl_ewm_ana_app=>week_load_of( VALUE #( ( confirmed_on = '20261207' confirmed_hour = 8 )
                                                                ( confirmed_on = '20261207' confirmed_hour = 8 )
                                                                ( confirmed_on = '20261209' confirmed_hour = 11 ) ) ).

    " every weekday a row, the hours from the first to the last a column
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( ls_load-rows ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Mon`
                                        act = ls_load-rows[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( ls_load-columns ) ).
    cl_abap_unit_assert=>assert_equals( exp = `08`
                                        act = ls_load-columns[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_load-cells ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_heatmap=>ty_value( 2 )
                                        act = ls_load-cells[ row = `1` column = `8` ]-value ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_load-cells[ row = `3` column = `11` ] ) ) ).

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_ana_app=>week_load_of( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD proposals.

    DATA(lt_proposal) = zcerp_cl_ewm_ana_app=>proposals_of( quants   = quants( )
                                                            accesses = accesses( )
                                                            limit    = 90 ).

    " 01-01-01 is touched often; GI-01 holds no stock; 01-01-02 is old and
    " untouched; 01-02-01 is old but touched
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_proposal ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Fast mover`
                                        act = lt_proposal[ bin = `01-01-01` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `Slow mover`
                                        act = lt_proposal[ bin = `01-01-02` ]-kind ).

  ENDMETHOD.

ENDCLASS.
