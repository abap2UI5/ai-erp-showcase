" The live source of the vertical lifts under ABAP Unit: the whole class
" against the mock of business-api - the same calls as on a system, answered
" by the vertical lifts 0030 of the sample warehouse W100; the own tables are
" the rows of sample_tables( ), registered with the mock.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_lift_source.

    METHODS setup.

    METHODS lifts_of_the_warehouse FOR TESTING RAISING cx_static_check.
    METHODS compartments_and_stock FOR TESTING RAISING cx_static_check.
    METHODS no_lifts               FOR TESTING RAISING cx_static_check.
    METHODS tasks_of_the_lifts     FOR TESTING RAISING cx_static_check.
    METHODS confirm_a_pick         FOR TESTING RAISING cx_static_check.
    METHODS confirm_too_much       FOR TESTING RAISING cx_static_check.
    METHODS putaway_from_receipt   FOR TESTING RAISING cx_static_check.
    METHODS product_weight         FOR TESTING RAISING cx_static_check.
    METHODS trays_saved            FOR TESTING RAISING cx_static_check.
    METHODS templates_saved        FOR TESTING RAISING cx_static_check.
    METHODS kinds                  FOR TESTING RAISING cx_static_check.

    METHODS task
      IMPORTING
        id            TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_s_task.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_lift_source_live( ).

  ENDMETHOD.

  METHOD task.

    mo_source->tasks_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING tasks        = DATA(lt_task) ).
    result = VALUE #( lt_task[ task = id ] OPTIONAL ).

  ENDMETHOD.

  METHOD lifts_of_the_warehouse.

    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING title        = DATA(lv_title)
                                     trays        = DATA(lt_tray)
                                     workplaces   = DATA(lt_workplace)
                                     messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `Vertical lifts`
                                        act = lv_title ).
    " two lifts of twelve trays - the openings are no trays
    cl_abap_unit_assert=>assert_equals( exp = 24
                                        act = lines( lt_tray ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( zcerp_cl_ewm_lift_model=>lifts( lt_tray ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-01`
                                        act = lt_tray[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = lt_tray[ 1 ]-lift ).
    cl_abap_unit_assert=>assert_equals( exp = `01`
                                        act = lt_tray[ 1 ]-column ).
    " the height from the own table
    cl_abap_unit_assert=>assert_equals( exp = 75
                                        act = lt_tray[ 1 ]-height ).
    cl_abap_unit_assert=>assert_equals( exp = `HALF`
                                        act = lt_tray[ 1 ]-template ).
    cl_abap_unit_assert=>assert_equals( exp = 250
                                        act = lt_tray[ 1 ]-max_weight ).

    " a work center at the opening of each lift
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_workplace ) ).
    cl_abap_unit_assert=>assert_equals( exp = `LFT1`
                                        act = lt_workplace[ 1 ]-workplace ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = lt_workplace[ 1 ]-lift ).
    cl_abap_unit_assert=>assert_equals( exp = `L1-OPEN`
                                        act = lt_workplace[ 1 ]-opening ).

  ENDMETHOD.

  METHOD compartments_and_stock.

    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING compartments = DATA(lt_cmp)
                                     stock        = DATA(lt_stock) ).

    cl_abap_unit_assert=>assert_equals( exp = `K-110`
                                        act = lt_cmp[ bin = `L1-01-01` id = `A01` ]-product ).
    cl_abap_unit_assert=>assert_true( lt_cmp[ bin = `L1-01-01` id = `A02` ]-locked ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lines( VALUE zcerp_if_ewm_lift_source=>ty_t_compartment(
                                                         FOR c IN lt_cmp WHERE ( bin = `L1-01-04` ) ( c ) ) ) ).

    " only the stock on the trays, loose
    LOOP AT lt_stock INTO DATA(ls_stock).
      cl_abap_unit_assert=>assert_equals( exp = `L`
                                          act = substring( val = ls_stock-bin
                                                                len = 1 ) ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = lt_stock[ bin = `L1-01-01` product = `K-110` ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `L2301`
                                        act = lt_stock[ bin = `L1-01-01` product = `K-120` ]-batch ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = lt_stock[ bin = `L1-02-01` ]-age ).

  ENDMETHOD.

  METHOD no_lifts.

    " the goods receipt is no lift: its bins are no trays
    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `9010`
                           IMPORTING trays        = DATA(lt_tray)
                                     messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_tray ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->lifts_read( EXPORTING warehouse    = ``
                                     storage_type = `0030`
                           IMPORTING messages     = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD tasks_of_the_lifts.

    mo_source->tasks_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING tasks        = DATA(lt_task)
                                     messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " six picks of three orders and a replenishment
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_task ) ).
    " the oldest first: the replenishment of 70 minutes
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_lift_source_live=>cs_kind-move
                                        act = lt_task[ 1 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK-02`
                                        act = lt_task[ 1 ]-dest_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-03`
                                        act = lt_task[ 1 ]-tray ).

    DATA(ls_task) = lt_task[ task = `100000004001` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_lift_source_live=>cs_kind-pick
                                        act = ls_task-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `2000000401`
                                        act = ls_task-warehouse_order ).
    cl_abap_unit_assert=>assert_equals( exp = `K-110`
                                        act = ls_task-product ).
    cl_abap_unit_assert=>assert_equals( exp = `Ball bearing 6204`
                                        act = ls_task-description ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_task-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `800201`
                                        act = ls_task-dest_hu ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = ls_task-lift ).

    " the stops of lift 1: the tray L1-01-01 serves two orders at once
    DATA(lt_stop) = zcerp_cl_ewm_lift_model=>stops( tasks = lt_task
                                                    lift  = `L1` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stop[ tray = `L1-01-01` ]-tasks ) ).

  ENDMETHOD.

  METHOD confirm_a_pick.

    DATA(ls_task) = task( `100000004001` ).
    cl_abap_unit_assert=>assert_not_initial( ls_task ).

    mo_source->task_confirm( EXPORTING warehouse = `W100`
                                       task      = ls_task
                                       quantity  = ls_task-quantity
                             IMPORTING messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " no longer open, the stock on the tray is less
    cl_abap_unit_assert=>assert_initial( task( `100000004001` ) ).
    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING stock        = DATA(lt_stock) ).
    cl_abap_unit_assert=>assert_equals( exp = 36
                                        act = lt_stock[ bin = `L1-01-01` product = `K-110` ]-quantity ).

    " less than planned: the difference is posted
    ls_task = task( `100000004003` ).
    mo_source->task_confirm( EXPORTING warehouse = `W100`
                                       task      = ls_task
                                       quantity  = 5
                             IMPORTING messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( task( `100000004003` ) ).

  ENDMETHOD.

  METHOD confirm_too_much.

    DATA(ls_task) = task( `100000004001` ).
    mo_source->task_confirm( EXPORTING warehouse = `W100`
                                       task      = ls_task
                                       quantity  = ls_task-quantity + 1
                             IMPORTING messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( task( `100000004001` ) ).

  ENDMETHOD.

  METHOD putaway_from_receipt.

    " the goods of the label wait at the goods receipt
    mo_source->waiting_read( EXPORTING warehouse    = `W100`
                                       storage_type = `9010`
                                       product      = `K-120`
                                       batch        = `L2301`
                             IMPORTING stock        = DATA(lt_waiting)
                                       messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_waiting ) ).
    cl_abap_unit_assert=>assert_equals( exp = `GR-02`
                                        act = lt_waiting[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lt_waiting[ 1 ]-quantity ).

    mo_source->putaway( EXPORTING warehouse = `W100`
                                  product   = `K-120`
                                  batch     = `L2301`
                                  quantity  = 12
                                  unit      = `PC`
                                  from_bin  = `GR-02`
                                  to_bin    = `L1-01-01`
                        IMPORTING task      = DATA(lv_task)
                                  messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lv_task ).

    " on the tray, gone from the goods receipt
    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING stock        = DATA(lt_stock) ).
    cl_abap_unit_assert=>assert_equals( exp = 37
                                        act = lt_stock[ bin = `L1-01-01` product = `K-120` ]-quantity ).
    mo_source->waiting_read( EXPORTING warehouse    = `W100`
                                       storage_type = `9010`
                                       product      = `K-120`
                             IMPORTING stock        = lt_waiting ).
    cl_abap_unit_assert=>assert_initial( lt_waiting ).

    " nothing to put away
    mo_source->putaway( EXPORTING warehouse = `W100`
                                  product   = `K-120`
                                  quantity  = 0
                                  unit      = `PC`
                                  from_bin  = `GR-02`
                                  to_bin    = `L1-01-01`
                        IMPORTING messages  = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD product_weight.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `K-110`
                             IMPORTING result    = DATA(ls_product)
                                       messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = '0.11'
                                        act = ls_product-weight ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_product-weight_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `Ball bearing 6204`
                                        act = ls_product-description ).

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `NO-SUCH-PRODUCT`
                             IMPORTING messages  = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD trays_saved.

    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING trays        = DATA(lt_tray)
                                     compartments = DATA(lt_cmp) ).
    DATA(ls_tray) = lt_tray[ bin = `L1-01-03` ].
    ls_tray-height   = 225.
    ls_tray-template = `HALF`.

    " the one compartment becomes two halves
    mo_source->trays_save( EXPORTING warehouse    = `W100`
                                     trays        = VALUE #( ( ls_tray ) )
                                     compartments = VALUE #( bin = `L1-01-03` depth = 4 width = 6
                                                             ( id = `A01` x = 0 product = `P-200` )
                                                             ( id = `A02` x = 6 ) )
                           IMPORTING messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    mo_source->lifts_read( EXPORTING warehouse    = `W100`
                                     storage_type = `0030`
                           IMPORTING trays        = lt_tray
                                     compartments = DATA(lt_saved) ).
    cl_abap_unit_assert=>assert_equals( exp = 225
                                        act = lt_tray[ bin = `L1-01-03` ]-height ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( VALUE zcerp_if_ewm_lift_source=>ty_t_compartment(
                                                         FOR c IN lt_saved WHERE ( bin = `L1-01-03` ) ( c ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lt_saved[ bin = `L1-01-03` id = `A02` ]-x ).
    " the other trays as they were
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_cmp ) + 1
                                        act = lines( lt_saved ) ).

  ENDMETHOD.

  METHOD templates_saved.

    mo_source->templates_read( IMPORTING templates = DATA(lt_template)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = lines( lt_template ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Two halves`
                                        act = lt_template[ template = `HALF` ]-text ).

    " a new template
    mo_source->template_save( EXPORTING template     = `thirds`
                                        compartments = VALUE #( text = `Three thirds` depth = 4 width = 4
                                                                ( id = `A01` x = 0 )
                                                                ( id = `A02` x = 4 )
                                                                ( id = `A03` x = 8 ) )
                              IMPORTING messages     = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " and one replaced
    mo_source->template_save( EXPORTING template     = `HALF`
                                        compartments = VALUE #( ( id = `A01` x = 0 width = 12 depth = 4 text = `Whole` ) )
                              IMPORTING messages     = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    mo_source->templates_read( IMPORTING templates = lt_template ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( VALUE zcerp_if_ewm_lift_source=>ty_t_template(
                                                         FOR t IN lt_template WHERE ( template = `THIRDS` ) ( t ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( VALUE zcerp_if_ewm_lift_source=>ty_t_template(
                                                         FOR t IN lt_template WHERE ( template = `HALF` ) ( t ) ) ) ).

    mo_source->template_save( EXPORTING template     = ``
                                        compartments = VALUE #( )
                              IMPORTING messages     = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD kinds.

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_lift_source_live=>cs_kind-putaway
                                        act = zcerp_cl_ewm_lift_source_live=>kind_of( `1` ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_lift_source_live=>cs_kind-pick
                                        act = zcerp_cl_ewm_lift_source_live=>kind_of( `2` ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_lift_source_live=>cs_kind-move
                                        act = zcerp_cl_ewm_lift_source_live=>kind_of( `3` ) ).

  ENDMETHOD.

ENDCLASS.
