" The rules of the outbound monitor: the stage of a delivery, the funnel,
" the bars per wave, the cards and columns of the board. No source, no
" business-api.

CLASS ltcl_outb DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS deliveries
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_outb_source=>ty_t_delivery.

    METHODS stage_by_status FOR TESTING.
    METHODS funnel_narrows FOR TESTING.
    METHODS bars_per_wave FOR TESTING.
    METHODS cards_and_columns FOR TESTING.

ENDCLASS.


CLASS ltcl_outb IMPLEMENTATION.

  METHOD deliveries.

    result = VALUE #(
        ( delivery = `1` picking = `1` loading = `1` goods_issue = `1` )
        ( delivery = `2` picking = `2` loading = `1` goods_issue = `1` wave = `4711` tasks = 2 open_tasks = 1 items = 1 )
        ( delivery = `3` picking = `9` loading = `1` goods_issue = `1` wave = `4710` tasks = 3 items = 3 )
        ( delivery = `4` picking = `9` loading = `2` goods_issue = `1` wave = `4710` tasks = 2 items = 2 )
        ( delivery = `5` picking = `9` loading = `9` goods_issue = `9` wave = `4709` tasks = 1 items = 1 ) ).

  ENDMETHOD.

  METHOD stage_by_status.

    DATA(lt_delivery) = deliveries( ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-open
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ 1 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-picking
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ 2 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-picked
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ 3 ] ) ).
    " loading started is loaded
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-loaded
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ 4 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-posted
                                        act = zcerp_cl_ewm_outb_app=>stage_of( lt_delivery[ 5 ] ) ).
    " a task without the status says picking
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-picking
                                        act = zcerp_cl_ewm_outb_app=>stage_of( VALUE #( tasks = 1 ) ) ).

  ENDMETHOD.

  METHOD funnel_narrows.

    DATA(lt_step) = zcerp_cl_ewm_outb_app=>funnel_steps( deliveries( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_step ) ).
    cl_abap_unit_assert=>assert_equals( exp = `All`
                                        act = lt_step[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_step[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lt_step[ 2 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_step[ 3 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_step[ 4 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_step[ 5 ]-value ).

  ENDMETHOD.

  METHOD bars_per_wave.

    DATA(ls_chart) = zcerp_cl_ewm_outb_app=>wave_chart( deliveries( ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Wave 4709` ) ( `Wave 4710` ) ( `Wave 4711` ) ( `without wave` ) )
                                        act = ls_chart-data-labels ).
    " one part per stage
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( ls_chart-data-datasets ) ).
    " wave 4710: one picked, one loaded
    DATA(ls_picked) = ls_chart-data-datasets[ 3 ].
    cl_abap_unit_assert=>assert_equals( exp = `Picked`
                                        act = ls_picked-label ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_picked-data[ 2 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = ls_picked-data[ 1 ] ).

  ENDMETHOD.

  METHOD cards_and_columns.

    DATA(lt_card) = zcerp_cl_ewm_outb_app=>cards_map( deliveries( ) ).
    DATA(lt_column) = zcerp_cl_ewm_outb_app=>columns_build( deliveries( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_card ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_outb_app=>c_stage-picking
                                        act = lt_card[ 2 ]-column ).
    cl_abap_unit_assert=>assert_equals( exp = `1 of 2 tasks open`
                                        act = lt_card[ 2 ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = `Wave 4710,partially loaded`
                                        act = lt_card[ 4 ]-tags ).
    " the board only shows
    cl_abap_unit_assert=>assert_true( lt_card[ 1 ]-disabled ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1 delivery, 1 task open`
                                        act = lt_column[ 2 ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = `1 delivery`
                                        act = lt_column[ 5 ]-info ).

  ENDMETHOD.

ENDCLASS.
