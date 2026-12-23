" The live source of the rework under ABAP Unit, against the mock of
" business-api: the sample order 1000101 of plant 1000, rework posted as a
" confirmation with the rework quantity, the list of the plant and done.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_rew_source.

    METHODS setup.
    METHODS order_read      FOR TESTING RAISING cx_static_check.
    METHODS record_and_done FOR TESTING RAISING cx_static_check.
    METHODS record_refused  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_rew_source_live( ).

  ENDMETHOD.

  METHOD order_read.

    mo_source->order_read( EXPORTING order        = `1000101`
                           IMPORTING header       = DATA(ls_header)
                                     operations   = DATA(lt_operation)
                                     reasons      = DATA(lt_reason)
                                     work_centers = DATA(lt_work_center)
                                     messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_header-material ).
    cl_abap_unit_assert=>assert_true( ls_header-released ).
    cl_abap_unit_assert=>assert_false( ls_header-completed ).
    cl_abap_unit_assert=>assert_initial( ls_header-rework ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_operation ) ).
    cl_abap_unit_assert=>assert_equals( exp = `TEST-01`
                                        act = lt_operation[ 3 ]-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_reason ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_work_center ) ).

  ENDMETHOD.

  METHOD record_and_done.

    " the sample list first: two open rework rows of plant 1000
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_source->rework_list( `1000` ) ) ).

    mo_source->rework_record( EXPORTING entry    = VALUE #( order = `1000101` operation = `0030` quantity = 3 unit = `PC`
                                                            reason = `0001` text = `Recut the thread`
                                                            work_center = `TURN-01` )
                              IMPORTING id       = DATA(lv_id)
                                        is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `4713/4`
                                        act = lv_id ).

    " posted: the order shows the rework, the list has it on top
    mo_source->order_read( EXPORTING order  = `1000101`
                           IMPORTING header = DATA(ls_header) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_header-rework ).
    DATA(lt_rework) = mo_source->rework_list( `1000` ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_rework ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_id
                                        act = lt_rework[ 1 ]-id ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_rework[ 1 ]-material ).

    mo_source->rework_done( EXPORTING id       = lv_id
                            IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_source->rework_list( `1000` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( mo_source->rework_list( plant     = `1000`
                                                                             open_only = abap_false ) ) ).
    " done once only
    mo_source->rework_done( EXPORTING id       = lv_id
                            IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD record_refused.

    " 1000102 is not released
    mo_source->rework_record( EXPORTING entry    = VALUE #( order = `1000102` operation = `0010` quantity = 1 unit = `PC`
                                                            reason = `0001` text = `x` work_center = `TURN-01` )
                              IMPORTING id       = DATA(lv_id)
                                        messages = DATA(lt_message)
                                        is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_id ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_source->rework_list( `1000` ) ) ).

  ENDMETHOD.

ENDCLASS.
