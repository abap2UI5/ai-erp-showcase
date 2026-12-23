" The live source of the batch assignment under ABAP Unit, against the mock
" of business-api: the components of the sample order 1000104, the batches
" of the sealant C-200 and a batch split posted.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_bat_source.

    METHODS setup.
    METHODS order_and_batches FOR TESTING RAISING cx_static_check.
    METHODS split_posted      FOR TESTING RAISING cx_static_check.
    METHODS withdrawn_refused FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_bat_source_live( ).

  ENDMETHOD.

  METHOD order_and_batches.

    mo_source->order_read( EXPORTING order      = `1000104`
                           IMPORTING header     = DATA(ls_header)
                                     components = DATA(lt_component)
                                     messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = ls_header-plant ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_component ) ).
    DATA(ls_sealant) = lt_component[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `1004/2`
                                        act = ls_sealant-item ).
    cl_abap_unit_assert=>assert_true( ls_sealant-changeable ).

    mo_source->batches_read( EXPORTING plant     = `1000`
                                       materials = VALUE #( ( `C-200` ) ( `R-300` ) )
                             IMPORTING batches   = DATA(lt_batch)
                                       messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_batch ) ).
    cl_abap_unit_assert=>assert_equals( exp = 80
                                        act = lt_batch[ storage_location = `0001` batch = `B2024002` ]-unrestricted ).

  ENDMETHOD.

  METHOD split_posted.

    mo_source->order_read( EXPORTING order      = `1000104`
                           IMPORTING components = DATA(lt_component) ).
    mo_source->batches_assign( EXPORTING order     = `1000104`
                                         component = lt_component[ 2 ]
                                         splits    = VALUE #( ( batch = `B2024001` quantity = 20 )
                                                              ( batch = `B2024002` quantity = 10 ) )
                               IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->order_read( EXPORTING order      = `1000104`
                           IMPORTING components = lt_component ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_component ) ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = lt_component[ item = `1004/2` ]-batch ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lt_component[ item = `1004/3` ]-quantity ).

  ENDMETHOD.

  METHOD withdrawn_refused.

    mo_source->order_read( EXPORTING order      = `1000101`
                           IMPORTING components = DATA(lt_component) ).
    cl_abap_unit_assert=>assert_false( lt_component[ 2 ]-changeable ).
    mo_source->batches_assign( EXPORTING order     = `1000101`
                                         component = lt_component[ 2 ]
                                         splits    = VALUE #( ( batch = `B2024002` quantity = '12.5' ) )
                               IMPORTING messages  = DATA(lt_message)
                                         is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
