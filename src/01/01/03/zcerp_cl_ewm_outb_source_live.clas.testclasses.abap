" The outbound monitor against the mock of business-api: the deliveries of
" the sample warehouse W100 with their status, waves and tasks.

CLASS ltcl_live DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_cut TYPE REF TO zcerp_if_ewm_outb_source.

    METHODS setup.
    METHODS deliveries_with_status FOR TESTING.
    METHODS details_of_a_delivery FOR TESTING.
    METHODS no_warehouse FOR TESTING.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW zcerp_cl_ewm_outb_source_live( ).

  ENDMETHOD.

  METHOD deliveries_with_status.

    DATA lt_delivery TYPE zcerp_if_ewm_outb_source=>ty_t_delivery.
    DATA lt_message  TYPE string_table.

    mo_cut->deliveries_read( EXPORTING warehouse  = `w100`
                             IMPORTING deliveries = lt_delivery
                                       messages   = lt_message ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_delivery ) ).
    DATA(ls_picked) = lt_delivery[ delivery = `80004711` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_outb_source=>c_status-completed
                                        act = ls_picked-picking ).
    cl_abap_unit_assert=>assert_equals( exp = `4710`
                                        act = ls_picked-wave ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_picked-items ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_picked-tasks ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_picked-open_tasks ).
    DATA(ls_picking) = lt_delivery[ delivery = `80004712` ].
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_picking-open_tasks ).
    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = ls_picking-wave ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-posted
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ delivery = `80004709` ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-open
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ delivery = `80004713` ] ) ).

  ENDMETHOD.

  METHOD details_of_a_delivery.

    DATA lt_item    TYPE zcerp_if_ewm_outb_source=>ty_t_item.
    DATA lt_task    TYPE zcerp_if_ewm_outb_source=>ty_t_task.
    DATA lt_message TYPE string_table.

    mo_cut->details_read( EXPORTING warehouse = `W100`
                                    delivery  = `80004712`
                          IMPORTING items     = lt_item
                                    tasks     = lt_task
                                    messages  = lt_message ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `R-300`
                                        act = lt_item[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_task ) ).
    " the open one first
    cl_abap_unit_assert=>assert_true( lt_task[ 1 ]-is_open ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK-08`
                                        act = lt_task[ 1 ]-source_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `112345678000000321`
                                        act = lt_task[ 2 ]-dest_hu ).

  ENDMETHOD.

  METHOD no_warehouse.

    DATA lt_delivery TYPE zcerp_if_ewm_outb_source=>ty_t_delivery.
    DATA lt_message  TYPE string_table.

    mo_cut->deliveries_read( EXPORTING warehouse  = ``
                             IMPORTING deliveries = lt_delivery
                                       messages   = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_cut->deliveries_read( EXPORTING warehouse  = `W200`
                             IMPORTING deliveries = lt_delivery
                                       messages   = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_message[ 1 ]
                                         exp = `No outbound deliveries*` ).

  ENDMETHOD.

ENDCLASS.
