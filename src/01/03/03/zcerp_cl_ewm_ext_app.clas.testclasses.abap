" The page of the external warehouse under ABAP Unit: the tabs, the items
" and what the user changed in them.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows_by_direction   FOR TESTING RAISING cx_static_check.
    METHODS items_editable      FOR TESTING RAISING cx_static_check.
    METHODS picks_only_changed  FOR TESTING RAISING cx_static_check.
    METHODS picks_not_a_number  FOR TESTING RAISING cx_static_check.

    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ext_source=>ty_t_item.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD items.

    result = VALUE #( unit = `ST`
                      ( item = `10` material = `P-100` quantity = 2 picked = 2 )
                      ( item = `20` material = `P-200` quantity = 50 picked = 40 ) ).

  ENDMETHOD.

  METHOD rows_by_direction.

    DATA(lt_delivery) = VALUE zcerp_if_ewm_ext_source=>ty_t_delivery(
        ( delivery = `80013004` direction = `OUT` delivery_type = `LO` partner = `300021`
          partner_name = `Construction site North` date = '20261205' gi_status = `A` )
        ( delivery = `80013009` direction = `OUT` delivery_type = `LO` date = '20261201' gi_status = `C` )
        ( delivery = `18000001` direction = `IN` delivery_type = `EL` partner = `500100` date = '20261206' ) ).

    DATA(lt_out) = zcerp_cl_ewm_ext_app=>rows_of( deliveries = lt_delivery
                                                  direction  = zcerp_if_ewm_ext_source=>cs_direction-outbound ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_out ) ).
    cl_abap_unit_assert=>assert_equals( exp = `05.12.2026`
                                        act = lt_out[ 1 ]-date ).
    cl_abap_unit_assert=>assert_equals( exp = `Construction site North (300021)`
                                        act = lt_out[ 1 ]-partner ).
    cl_abap_unit_assert=>assert_equals( exp = `open`
                                        act = lt_out[ 1 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Goods issue posted`
                                        act = lt_out[ 2 ]-status-text ).

    DATA(lt_in) = zcerp_cl_ewm_ext_app=>rows_of( deliveries = lt_delivery
                                                 direction  = zcerp_if_ewm_ext_source=>cs_direction-inbound ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_in ) ).

  ENDMETHOD.

  METHOD items_editable.

    DATA(lt_row) = zcerp_cl_ewm_ext_app=>item_rows_of( items    = items( )
                                                       editable = abap_true ).

    cl_abap_unit_assert=>assert_equals( exp = `40`
                                        act = lt_row[ 2 ]-picked ).
    " picked short: marked
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-state ).
    cl_abap_unit_assert=>assert_true( lt_row[ 1 ]-editable ).

  ENDMETHOD.

  METHOD picks_only_changed.

    DATA(lt_row) = zcerp_cl_ewm_ext_app=>item_rows_of( items    = items( )
                                                       editable = abap_true ).
    lt_row[ 2 ]-picked = `50`.

    zcerp_cl_ewm_ext_app=>picks_changed( EXPORTING items   = items( )
                                                   rows    = lt_row
                                         IMPORTING picks   = DATA(lt_pick)
                                                   invalid = DATA(lt_invalid) ).

    cl_abap_unit_assert=>assert_initial( lt_invalid ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_pick ) ).
    cl_abap_unit_assert=>assert_equals( exp = `20`
                                        act = lt_pick[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = lt_pick[ 1 ]-picked ).

  ENDMETHOD.

  METHOD picks_not_a_number.

    DATA(lt_row) = zcerp_cl_ewm_ext_app=>item_rows_of( items    = items( )
                                                       editable = abap_true ).
    lt_row[ 1 ]-picked = `two`.
    lt_row[ 2 ]-picked = `45,5`.

    zcerp_cl_ewm_ext_app=>picks_changed( EXPORTING items   = items( )
                                                   rows    = lt_row
                                         IMPORTING picks   = DATA(lt_pick)
                                                   invalid = DATA(lt_invalid) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `10` ) )
                                        act = lt_invalid ).
    DATA(lv_expected) = CONV zcerp_if_ewm_ext_source=>ty_quantity( '45.5' ).
    cl_abap_unit_assert=>assert_equals( exp = lv_expected
                                        act = lt_pick[ 1 ]-picked ).

  ENDMETHOD.

ENDCLASS.
