" The live source of the inbound monitor against the mock of business-api:
" the same class, the same calls as on a system - only the factory of
" business-api returns its mock, the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_inb_source.

    METHODS setup.

    METHODS deliveries_of_the_warehouse FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse                FOR TESTING RAISING cx_static_check.
    METHODS tasks_of_a_delivery         FOR TESTING RAISING cx_static_check.
    METHODS minutes_and_text            FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_inb_source_live( ).

  ENDMETHOD.

  METHOD deliveries_of_the_warehouse.

    mo_source->deliveries_read( EXPORTING warehouse  = `W100`
                                IMPORTING deliveries = DATA(lt_delivery)
                                          items      = DATA(lt_item)
                                          messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_delivery ) ).
    " by planned delivery: the oldest first, put away completely
    cl_abap_unit_assert=>assert_equals( exp = `180000100`
                                        act = lt_delivery[ 1 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-done
                                        act = zcerp_cl_ewm_inb_app=>stage_of( lt_delivery[ 1 ] ) ).
    cl_abap_unit_assert=>assert_true( lt_delivery[ 1 ]-arrived ).
    cl_abap_unit_assert=>assert_not_initial( lt_delivery[ 1 ]-supplier ).
    cl_abap_unit_assert=>assert_not_initial( lt_delivery[ 1 ]-planned_text ).

    READ TABLE lt_delivery INTO DATA(ls_delivery) WITH KEY delivery = `180000103`.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-arrived
                                        act = zcerp_cl_ewm_inb_app=>stage_of( ls_delivery ) ).
    cl_abap_unit_assert=>assert_equals( exp = `GR-02`
                                        act = ls_delivery-stage_bin ).

    " not arrived, planned 75 minutes ago
    READ TABLE lt_delivery INTO ls_delivery WITH KEY delivery = `180000107`.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_false( ls_delivery-arrived ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_delivery-planned_minutes < -60 ) ).

    READ TABLE lt_item INTO DATA(ls_item) WITH KEY delivery = `180000103`
                                                   item     = `30`.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = ls_item-product ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024003`
                                        act = ls_item-batch ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = ls_item-quantity ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->deliveries_read( EXPORTING warehouse  = ``
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " a warehouse without inbound deliveries
    mo_source->deliveries_read( EXPORTING warehouse  = `W200`
                                IMPORTING deliveries = lt_delivery
                                          messages   = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD tasks_of_a_delivery.

    mo_source->tasks_read( EXPORTING warehouse = `W100`
                                     delivery  = `180000104`
                           IMPORTING tasks     = DATA(lt_task)
                                     messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_task ) ).
    cl_abap_unit_assert=>assert_equals( exp = `100000001001`
                                        act = lt_task[ 1 ]-task ).
    cl_abap_unit_assert=>assert_equals( exp = `GR-01`
                                        act = lt_task[ 1 ]-source_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_task[ 1 ]-product ).

    " nothing received: no task
    mo_source->tasks_read( EXPORTING warehouse = `W100`
                                     delivery  = `180000103`
                           IMPORTING tasks     = lt_task ).
    cl_abap_unit_assert=>assert_initial( lt_task ).

  ENDMETHOD.

  METHOD minutes_and_text.

    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    DATA(lv_later) = zabaputil_cl_util_util_context=>time_add_seconds( time    = lv_now
                                                                      seconds = 3600 ).

    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = zcerp_cl_ewm_inb_source_live=>minutes_from_now( stamp = lv_later
                                                                                             now   = lv_now ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_ewm_inb_source_live=>minutes_from_now( stamp = 0
                                                                                             now   = lv_now ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_inb_source_live=>stamp_text( 0 ) ).
    cl_abap_unit_assert=>assert_char_cp( act = zcerp_cl_ewm_inb_source_live=>stamp_text( 20261204093000 )
                                         exp = `04.12. *:30` ).

  ENDMETHOD.

ENDCLASS.
