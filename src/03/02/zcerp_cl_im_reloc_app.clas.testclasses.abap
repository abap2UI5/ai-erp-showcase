" What the relocation with a purchase requisition checks before it posts,
" under ABAP Unit. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS request
      RETURNING
        VALUE(result) TYPE zcerp_if_im_reloc_source=>ty_s_request.
    METHODS material
      RETURNING
        VALUE(result) TYPE zcerp_if_im_reloc_source=>ty_s_material.
    METHODS stock
      RETURNING
        VALUE(result) TYPE zcerp_if_im_reloc_source=>ty_t_stock.
    METHODS locations
      RETURNING
        VALUE(result) TYPE zcerp_if_im_reloc_source=>ty_t_location.
    METHODS check
      IMPORTING
        request       TYPE zcerp_if_im_reloc_source=>ty_s_request
        material      TYPE zcerp_if_im_reloc_source=>ty_s_material OPTIONAL
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS ok                FOR TESTING RAISING cx_static_check.
    METHODS too_much          FOR TESTING RAISING cx_static_check.
    METHODS same_place        FOR TESTING RAISING cx_static_check.
    METHODS unknown_location  FOR TESTING RAISING cx_static_check.
    METHODS missing_fields    FOR TESTING RAISING cx_static_check.
    METHODS batch_needed      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD request.

    result = VALUE #( material = `P-100` quantity = 5 unit = `PC`
                      from_plant = `1000` from_location = `0001` to_plant = `2000` to_location = `0001`
                      cost_center = `4200` requester = `WORKSHOP` replenish = abap_true ).

  ENDMETHOD.

  METHOD material.

    result = VALUE #( material = `P-100` description = `Pump` unit = `PC` ).

  ENDMETHOD.

  METHOD stock.

    result = VALUE #( ( plant = `1000` location = `0001` unrestricted = 120 unit = `PC` )
                      ( plant = `1000` location = `0002` unrestricted = 35 unit = `PC` ) ).

  ENDMETHOD.

  METHOD locations.

    result = VALUE #( ( plant = `1000` location = `0001` )
                      ( plant = `1000` location = `0002` )
                      ( plant = `2000` location = `0001` ) ).

  ENDMETHOD.

  METHOD check.

    result = zcerp_cl_im_reloc_app=>request_check( request   = request
                                                   material  = COND #( WHEN material IS SUPPLIED THEN material ELSE material( ) )
                                                   stock     = stock( )
                                                   locations = locations( ) ).

  ENDMETHOD.

  METHOD ok.

    cl_abap_unit_assert=>assert_initial( check( request( ) ) ).
    " within the plant
    DATA(ls_request) = request( ).
    ls_request-to_plant    = `1000`.
    ls_request-to_location = `0002`.
    cl_abap_unit_assert=>assert_initial( check( ls_request ) ).

  ENDMETHOD.

  METHOD too_much.

    DATA(ls_request) = request( ).
    ls_request-from_location = `0002`.
    ls_request-quantity      = 36.
    DATA(lt_message) = check( ls_request ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_message[ 1 ]
                                         exp = `*only 35 PC unrestricted*` ).

  ENDMETHOD.

  METHOD same_place.

    DATA(ls_request) = request( ).
    ls_request-to_plant = `1000`.
    DATA(lt_message) = check( ls_request ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_message[ 1 ]
                                         exp = `*the same*` ).

  ENDMETHOD.

  METHOD unknown_location.

    DATA(ls_request) = request( ).
    ls_request-to_location = `0009`.
    DATA(lt_message) = check( ls_request ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_message[ 1 ]
                                         exp = `*2000/0009 does not exist*` ).

  ENDMETHOD.

  METHOD missing_fields.

    DATA(lt_message) = check( request  = VALUE #( material = `X-999` )
                              material = VALUE #( ) ).
    " material, quantity, from, to, cost center, requester
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_message[ 1 ]
                                         exp = `*X-999 does not exist*` ).

  ENDMETHOD.

  METHOD batch_needed.

    DATA(ls_material) = material( ).
    ls_material-batches = abap_true.
    DATA(lt_message) = check( request  = request( )
                              material = ls_material ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_message[ table_line = `Batch missing.` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
