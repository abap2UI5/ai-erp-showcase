" The delay, the rows of the grid and the entries of the timeline.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS sample
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_open_source=>ty_t_line.

    METHODS delay     FOR TESTING RAISING cx_static_check.
    METHODS rows      FOR TESTING RAISING cx_static_check.
    METHODS rows_late FOR TESTING RAISING cx_static_check.
    METHODS events    FOR TESTING RAISING cx_static_check.
    METHODS resources FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD sample.

    result = VALUE #(
        ( order = `4500000107` item = `10` vendor = `100050` vendor_name = `Customer 012`
          material = `C-200` ordered = 200 received = 50 price = '18.50' delivery = '20261130' )
        ( order = `4500000109` item = `10` vendor = `100040` vendor_name = `Supplier 004`
          material = `S-400` ordered = 4 price = 2450 delivery = '20261211' confirmation = `AB-1` )
        ( order = `4500000111` item = `10` vendor = `100020` vendor_name = `Supplier 002`
          material = `V-500` ordered = 20 price = 165 delivery = '20261201' blocked = abap_true
          block_text = `Release missing` ) ).

  ENDMETHOD.

  METHOD delay.

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = zcerp_cl_mm_open_app=>delay_of( delivery = '20261130'
                                                                              today    = '20261204' ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_mm_open_app=>delay_of( delivery = '20261210'
                                                                              today    = '20261204' ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_mm_open_app=>delay_of( delivery = '00000000'
                                                                              today    = '20261204' ) ).

  ENDMETHOD.

  METHOD rows.

    DATA(lt_row) = zcerp_cl_mm_open_app=>rows_of( lines = sample( )
                                                  today = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    DATA(ls_late) = lt_row[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `4500000107/10`
                                        act = ls_late-key ).
    cl_abap_unit_assert=>assert_equals( exp = 150
                                        act = ls_late-open ).
    cl_abap_unit_assert=>assert_equals( exp = '2775.00'
                                        act = ls_late-value ).
    cl_abap_unit_assert=>assert_equals( exp = `4 day(s) late`
                                        act = ls_late-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Confirmed (AB-1)`
                                        act = lt_row[ 2 ]-status ).
    " blocked comes before late
    cl_abap_unit_assert=>assert_equals( exp = `Release missing`
                                        act = lt_row[ 3 ]-status ).

  ENDMETHOD.

  METHOD rows_late.

    DATA(lt_row) = zcerp_cl_mm_open_app=>rows_of( lines     = sample( )
                                                  today     = '20261204'
                                                  min_delay = 4 ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4500000107`
                                        act = lt_row[ 1 ]-order ).

  ENDMETHOD.

  METHOD events.

    DATA(lt_event) = zcerp_cl_mm_open_app=>events_of( zcerp_cl_mm_open_app=>rows_of( lines = sample( )
                                                                                     today = '20261204' ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_event ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-error
                                        act = lt_event[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-11-30`
                                        act = lt_event[ 1 ]-start ).
    cl_abap_unit_assert=>assert_equals( exp = `100050`
                                        act = lt_event[ 1 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-success
                                        act = lt_event[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-warning
                                        act = lt_event[ 3 ]-state ).

  ENDMETHOD.

  METHOD resources.

    DATA(lt_row) = zcerp_cl_mm_open_app=>rows_of( lines = sample( )
                                                  today = '20261204' ).
    INSERT lt_row[ 1 ] INTO TABLE lt_row.

    DATA(lt_resource) = zcerp_cl_mm_open_app=>resources_of( lt_row ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_resource ) ).
    cl_abap_unit_assert=>assert_equals( exp = `100050`
                                        act = lt_resource[ 1 ]-key ).

  ENDMETHOD.

ENDCLASS.
