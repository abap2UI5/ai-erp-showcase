" The physical inventory desk under ABAP Unit: what it counts of the items
" and bins. The screen is run on the test backend.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS stats_counted        FOR TESTING RAISING cx_static_check.
    METHODS bins_not_counted     FOR TESTING RAISING cx_static_check.
    METHODS documents_open_first FOR TESTING RAISING cx_static_check.
    METHODS types_for_the_charts FOR TESTING RAISING cx_static_check.

    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_pi_source=>ty_t_item.
    METHODS bins
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_pi_source=>ty_t_bin.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD items.

    result = VALUE #( year = `2026`
                      ( document = `1` item = `1` status = `ACTI` storage_type = `0010` bin = `A-01` )
                      ( document = `1` item = `2` status = `COUN` storage_type = `0010` bin = `A-02` )
                      ( document = `2` item = `1` status = `POST` storage_type = `0020` bin = `B-01` )
                      ( document = `2` item = `2` status = `INAC` storage_type = `0020` bin = `B-02` ) ).

  ENDMETHOD.

  METHOD bins.

    result = VALUE #( ( bin = `A-01` storage_type = `0010` )
                      ( bin = `A-02` storage_type = `0010` )
                      ( bin = `A-03` storage_type = `0010` last_count = '20260315' )
                      ( bin = `B-01` storage_type = `0020` )
                      ( bin = `B-02` storage_type = `0020` last_count = '20251120' ) ).

  ENDMETHOD.

  METHOD stats_counted.

    DATA(ls_stats) = zcerp_cl_ewm_pi_app=>stats_of( items = items( )
                                                    bins  = bins( )
                                                    year  = `2026` ).

    " the inactive item does not count
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_stats-items ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_stats-counted ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_stats-documents ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_stats-open_docs ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_stats-bins ).

  ENDMETHOD.

  METHOD bins_not_counted.

    DATA(lt_without) = zcerp_cl_ewm_pi_app=>bins_without( items = items( )
                                                          bins  = bins( )
                                                          year  = `2026` ).

    " A-01 only active, B-02 counted last year: not counted this year;
    " A-02 and B-01 counted by an item, A-03 counted in March
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_without ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_without[ bin = `A-01` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_without[ bin = `B-02` ] ) ) ).

  ENDMETHOD.

  METHOD documents_open_first.

    DATA(lt_doc) = zcerp_cl_ewm_pi_app=>documents_of( items( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_doc ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1/2026`
                                        act = lt_doc[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `50`
                                        act = lt_doc[ 1 ]-progress-percentvalue ).
    cl_abap_unit_assert=>assert_equals( exp = `in counting`
                                        act = lt_doc[ 1 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `fully counted`
                                        act = lt_doc[ 2 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `B-01`
                                        act = lt_doc[ 2 ]-bins ).

  ENDMETHOD.

  METHOD types_for_the_charts.

    DATA(lt_type) = zcerp_cl_ewm_pi_app=>types_of( items = items( )
                                                   bins  = bins( )
                                                   year  = `2026` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_type ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_type[ storage_type = `0010` ]-open ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_type[ storage_type = `0010` ]-bins_counted ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_type[ storage_type = `0020` ]-bins_without ).
    cl_abap_unit_assert=>assert_equals( exp = `counted`
                                        act = zcerp_cl_ewm_pi_app=>status_text( `COUN` ) ).

  ENDMETHOD.

ENDCLASS.
