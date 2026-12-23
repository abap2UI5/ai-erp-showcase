" The check of incoming lines against the plan, the cards and the upload.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS planned
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_edi_source=>ty_t_planned.

    METHODS checks FOR TESTING RAISING cx_static_check.
    METHODS cards  FOR TESTING RAISING cx_static_check.
    METHODS upload FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD planned.

    result = VALUE #( agreement = `5500000001` item = `10` material = `V-500` unit = `PC`
                      ( sched_line = `1` delivery = '20261120' quantity = 60 received = 60 )
                      ( sched_line = `2` delivery = '20261211' quantity = 50 )
                      ( sched_line = `3` delivery = '20261225' quantity = 50 ) ).

  ENDMETHOD.

  METHOD checks.

    DATA(lt_check) = zcerp_cl_mm_edi_app=>checks_of(
        inbound = VALUE #( agreement = `5500000001` unit = `PC`
                           ( id = `A` item = `10` delivery = '20261213' quantity = 50 )
                           ( id = `B` item = `10` delivery = '20261225' quantity = 50 )
                           ( id = `C` item = `10` delivery = '20261224' quantity = 40 )
                           ( id = `D` item = `10` delivery = '20270120' quantity = 50 )
                           ( id = `E` item = `90` delivery = '20261213' quantity = 50 )
                           ( id = `F` item = `10` delivery = '20261121' quantity = 60 ) )
        planned = planned( ) ).

    DATA(ls_a) = lt_check[ id = `A` ].
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = ls_a-sched_line ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_a-days ).
    cl_abap_unit_assert=>assert_equals( exp = `Date +2 day(s)`
                                        act = ls_a-text ).
    cl_abap_unit_assert=>assert_true( lt_check[ id = `B` ]-as_planned ).
    DATA(ls_c) = lt_check[ id = `C` ].
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = ls_c-sched_line ).
    cl_abap_unit_assert=>assert_equals( exp = `Date -1 day(s), Quantity -10 PC`
                                        act = ls_c-text ).
    " no planned line near: a new one
    cl_abap_unit_assert=>assert_initial( lt_check[ id = `D` ]-sched_line ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-information
                                        act = lt_check[ id = `D` ]-state ).
    cl_abap_unit_assert=>assert_true( lt_check[ id = `E` ]-is_error ).
    " the received line is not held against
    cl_abap_unit_assert=>assert_initial( lt_check[ id = `F` ]-sched_line ).

  ENDMETHOD.

  METHOD cards.

    DATA(lt_inbound) = VALUE zcerp_if_mm_edi_source=>ty_t_inbound(
        ( id = `A` agreement = `5500000001` item = `10` delivery = '20261213' quantity = 50 unit = `PC`
          reference = `DELFOR-1` status = zcerp_if_mm_edi_source=>cs_status-new )
        ( id = `B` agreement = `5500000001` item = `10` delivery = '20261225' quantity = 50 unit = `PC`
          status = zcerp_if_mm_edi_source=>cs_status-taken note = `as planned` ) ).

    DATA(lt_card) = zcerp_cl_mm_edi_app=>cards_of(
        inbound = lt_inbound
        checks  = zcerp_cl_mm_edi_app=>checks_of( inbound = lt_inbound
                                                  planned = planned( ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_card ) ).
    DATA(ls_card) = lt_card[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_mm_edi_source=>cs_status-new
                                        act = ls_card-column ).
    cl_abap_unit_assert=>assert_equals( exp = `5500000001 / 10 V-500`
                                        act = ls_card-title ).
    cl_abap_unit_assert=>assert_equals( exp = `50 PC for 13.12.2026`
                                        act = ls_card-subtitle ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-warning
                                        act = ls_card-state ).
    cl_abap_unit_assert=>assert_equals( exp = `As planned - as planned`
                                        act = lt_card[ 2 ]-text ).

  ENDMETHOD.

  METHOD upload.

    zcerp_cl_mm_edi_app=>inbound_of(
      EXPORTING rows     = VALUE #( ( agreement = `5500000001` item = `10` delivery = `15.01.2027` quantity = `60`
                                      unit = `pc` reference = `R1` )
                                    ( agreement = `5500000001` item = `20` delivery = `2027-01-22` quantity = `1.500,5`
                                      unit = `M` )
                                    ( agreement = `5500000002` item = `10` delivery = `46402` quantity = `5000` )
                                    ( agreement = `5500000002` item = `10` delivery = `tomorrow` quantity = `5000` )
                                    ( ) )
      IMPORTING inbound  = DATA(lt_inbound)
                messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_inbound ) ).
    cl_abap_unit_assert=>assert_equals( exp = '20270115'
                                        act = lt_inbound[ 1 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_inbound[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = '20270122'
                                        act = lt_inbound[ 2 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = '1500.5'
                                        act = lt_inbound[ 2 ]-quantity ).
    " a date of spreadsheet
    cl_abap_unit_assert=>assert_equals( exp = '20270115'
                                        act = lt_inbound[ 3 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).

  ENDMETHOD.

ENDCLASS.
