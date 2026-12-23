" How serial numbers are read from a text and checked against a quantity.

CLASS ltcl_serial DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS split_by_lines_and_commas FOR TESTING.
    METHODS fits_the_quantity FOR TESTING.
    METHODS too_few_and_twice FOR TESTING.
    METHODS only_those_of_the_stock FOR TESTING.

ENDCLASS.


CLASS ltcl_serial IMPLEMENTATION.

  METHOD split_by_lines_and_commas.

    DATA(lt_serial) = zcerp_cl_99_serial_popup=>split( |sn-1\n SN-2 ,sn-3;\n\nsn-4| ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `SN-1` ) ( `SN-2` ) ( `SN-3` ) ( `SN-4` ) )
                                        act = lt_serial ).

  ENDMETHOD.

  METHOD fits_the_quantity.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_serial_popup=>check( serials  = VALUE #( ( `A` ) ( `B` ) )
                                                                          quantity = 2 ) ).

  ENDMETHOD.

  METHOD too_few_and_twice.

    DATA(lt_message) = zcerp_cl_99_serial_popup=>check( serials  = VALUE #( ( `A` ) ( `A` ) )
                                                        quantity = 3 ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).

  ENDMETHOD.

  METHOD only_those_of_the_stock.

    DATA(lt_message) = zcerp_cl_99_serial_popup=>check( serials  = VALUE #( ( `A` ) ( `X` ) )
                                                        quantity = 2
                                                        known    = VALUE #( ( `A` ) ( `B` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*X*`
                                         act = lt_message[ 1 ] ).

  ENDMETHOD.

ENDCLASS.
