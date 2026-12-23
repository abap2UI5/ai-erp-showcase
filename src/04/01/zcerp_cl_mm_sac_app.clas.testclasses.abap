" The schedule lines of the copy, the timeline and what is created.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS lines_shifted FOR TESTING RAISING cx_static_check.
    METHODS events        FOR TESTING RAISING cx_static_check.
    METHODS items         FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD lines_shifted.

    DATA(lt_line) = zcerp_cl_mm_sac_app=>lines_of(
        schedules = VALUE #( ( item = `10` sched_line = `1` delivery = '20260901' quantity = 60 )
                             ( item = `10` sched_line = `2` delivery = '20261215' quantity = 50 )
                             ( item = `20` sched_line = `1` delivery = '20261110' quantity = 400 ) )
        old_from  = '20260901'
        new_from  = '20261201'
        today     = '20261204' ).

    " moved by 91 days; the first line falls before today
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    cl_abap_unit_assert=>assert_equals( exp = '20270209'
                                        act = lt_line[ 1 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `20/1`
                                        act = lt_line[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = '20270316'
                                        act = lt_line[ 2 ]-delivery ).

  ENDMETHOD.

  METHOD events.

    DATA(lt_event) = zcerp_cl_mm_sac_app=>events_of(
        lines = VALUE #( ( key = `10/1` item = `10` delivery = '20261210' quantity = 60 )
                         ( key = `20/1` item = `20` delivery = '20261211' quantity = 400 ) )
        rows  = VALUE #( ( item = `10` selected = abap_true unit = `PC` material = `V-500` )
                         ( item = `20` selected = abap_false ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_event ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_event[ 1 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-12-10`
                                        act = lt_event[ 1 ]-start ).
    cl_abap_unit_assert=>assert_equals( exp = `60 PC`
                                        act = lt_event[ 1 ]-title ).

  ENDMETHOD.

  METHOD items.

    zcerp_cl_mm_sac_app=>items_of(
      EXPORTING rows      = VALUE #( ( item = `10` selected = abap_true target_qty = 600 )
                                     ( item = `20` selected = abap_false target_qty = 4000 )
                                     ( item = `30` selected = abap_true ) )
                lines     = VALUE #( ( key = `10/1` item = `10` delivery = '20261210' quantity = 60 )
                                     ( key = `10/2` item = `10` delivery = '20261224' quantity = 50 )
                                     ( key = `20/1` item = `20` delivery = '20261211' quantity = 400 ) )
      IMPORTING items     = DATA(lt_item)
                schedules = DATA(lt_schedule)
                messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_schedule ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).

  ENDMETHOD.

ENDCLASS.
