" The live source of the transfer posting under ABAP Unit, against the mock
" of business-api: it reads and posts the stock of plant 1000 of the sample
" data - P-100 with 120 unrestricted, 10 in quality inspection in 0001 and
" 35 unrestricted, 5 blocked in 0002, the reservation 4711.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_move_source.

    METHODS setup.
    METHODS row
      IMPORTING
        plant         TYPE string DEFAULT `1000`
        location      TYPE string
        material      TYPE string DEFAULT `P-100`
      RETURNING
        VALUE(result) TYPE zcerp_if_im_move_source=>ty_s_stock.
    "! One value as the range of a select-option: I EQ value
    METHODS eq
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    METHODS read_needs_material  FOR TESTING RAISING cx_static_check.
    METHODS read_needs_plant     FOR TESTING RAISING cx_static_check.
    METHODS read_by_location     FOR TESTING RAISING cx_static_check.
    METHODS read_by_batch        FOR TESTING RAISING cx_static_check.
    METHODS locations_of_plant   FOR TESTING RAISING cx_static_check.
    METHODS movement_texts       FOR TESTING RAISING cx_static_check.
    METHODS post_location        FOR TESTING RAISING cx_static_check.
    METHODS post_plant_new_row   FOR TESTING RAISING cx_static_check.
    METHODS post_stock_type      FOR TESTING RAISING cx_static_check.
    METHODS post_issue           FOR TESTING RAISING cx_static_check.
    METHODS post_order           FOR TESTING RAISING cx_static_check.
    METHODS post_too_much        FOR TESTING RAISING cx_static_check.
    METHODS movement_set_up      FOR TESTING RAISING cx_static_check.
    METHODS post_posted_type     FOR TESTING RAISING cx_static_check.
    METHODS post_reservation     FOR TESTING RAISING cx_static_check.
    METHODS reservation_wrong    FOR TESTING RAISING cx_static_check.
    METHODS serials_not_posted   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_move_source_live( ).

  ENDMETHOD.

  METHOD row.

    mo_source->stock_read( EXPORTING material = eq( material )
                                     plant    = eq( plant )
                                     location = eq( location )
                           IMPORTING stock    = DATA(lt_stock) ).
    result = VALUE #( lt_stock[ 1 ] OPTIONAL ).

  ENDMETHOD.

  METHOD eq.

    result = VALUE #( ( sign = `I` option = `EQ` low = val ) ).

  ENDMETHOD.

  METHOD read_needs_material.

    mo_source->stock_read( EXPORTING material = VALUE #( )
                                     plant    = eq( `1000` )
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_stock ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD read_needs_plant.

    mo_source->stock_read( EXPORTING material = eq( `P-100` )
                                     plant    = VALUE #( )
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter a material and a plant.`
                                        act = VALUE #( lt_message[ 1 ] OPTIONAL ) ).

  ENDMETHOD.

  METHOD read_by_location.

    " typed in lower case; the plant's own stock only, plant 2000 left out
    mo_source->stock_read( EXPORTING material = eq( `p-100` )
                                     plant    = eq( `1000` )
                           IMPORTING stock    = DATA(lt_stock) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stock ) ).
    DATA(ls_row) = row( `0002` ).
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = ls_row-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_row-blocked ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_row-unit ).

  ENDMETHOD.

  METHOD read_by_batch.

    mo_source->stock_read( EXPORTING material = eq( `C-200` )
                                     plant    = eq( `1000` )
                                     batch    = eq( `B2024002` )
                           IMPORTING stock    = DATA(lt_stock) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_im_move_source=>ty_quantity( '40.25' )
                                        act = lt_stock[ 1 ]-inspection ).

  ENDMETHOD.

  METHOD locations_of_plant.

    mo_source->locations_read( EXPORTING plant     = `1000`
                               IMPORTING locations = DATA(lt_location) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_location ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Main warehouse`
                                        act = lt_location[ 1 ]-name ).
    mo_source->locations_read( EXPORTING plant     = `2000`
                               IMPORTING locations = lt_location ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_location ) ).

  ENDMETHOD.

  METHOD movement_texts.

    mo_source->movements_read( IMPORTING movements = DATA(lt_movement) ).
    " the eight kinds, nothing set up in their place
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lines( lt_movement ) ).
    cl_abap_unit_assert=>assert_not_initial( lt_movement[ movement_type = `311` ]-text ).

  ENDMETHOD.

  METHOD post_location.

    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `311` material = `P-100` plant = `1000`
                                                   location = `0001` quantity = 20 unit = `PC`
                                                   to_plant = `1000` to_location = `0002` )
                     IMPORTING document = DATA(lv_document)
                               year     = DATA(lv_year)
                               is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = strlen( lv_year ) ).
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = row( `0001` )-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = 55
                                        act = row( `0002` )-unrestricted ).

  ENDMETHOD.

  METHOD post_plant_new_row.

    " C-200 has no stock in plant 2000, storage location 0001 yet
    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `301` material = `C-200` plant = `1000`
                                                   location = `0001` batch = `B2024001` quantity = '12.5'
                                                   unit = `KG` to_plant = `2000` to_location = `0001` )
                     IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    DATA(ls_new) = row( material = `C-200`
                        plant    = `2000`
                        location = `0001` ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_im_move_source=>ty_quantity( '12.5' )
                                        act = ls_new-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_new-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = ls_new-batch ).

  ENDMETHOD.

  METHOD post_stock_type.

    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `321` material = `P-100` plant = `1000`
                                                   location = `0001` quantity = 10 unit = `PC` )
                     IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    DATA(ls_row) = row( `0001` ).
    cl_abap_unit_assert=>assert_equals( exp = 130
                                        act = ls_row-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_row-inspection ).

    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `344` material = `P-100` plant = `1000`
                                                   location = `0001` quantity = 30 unit = `PC` )
                     IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = row( `0001` )-blocked ).

  ENDMETHOD.

  METHOD post_issue.

    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `201` material = `P-100` plant = `1000`
                                                   location = `0002` quantity = 35 unit = `PC`
                                                   cost_center = `4711` )
                     IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    " the unrestricted stock is gone, the blocked stays: the row is still read
    DATA(ls_row) = row( `0002` ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_row-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_row-blocked ).

  ENDMETHOD.

  METHOD post_order.

    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `261` material = `P-100` plant = `1000`
                                                   location = `0001` quantity = 6 unit = `PC`
                                                   order_id = `1000123` )
                     IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 114
                                        act = row( `0001` )-unrestricted ).

  ENDMETHOD.

  METHOD post_too_much.

    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `343` material = `P-100` plant = `1000`
                                                   location = `0002` quantity = 6 unit = `PC` )
                     IMPORTING document = DATA(lv_document)
                               is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = row( `0002` )-blocked ).

  ENDMETHOD.

  METHOD movement_set_up.

    " the demo configuration is empty: every kind posts its own movement type
    mo_source->movement_sets_read( IMPORTING movement_sets = DATA(lt_set) ).
    cl_abap_unit_assert=>assert_equals( exp = `201`
                                        act = zcerp_cl_im_move_settings=>posted_of( sets          = lt_set
                                                                                    movement_type = `201` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `311`
                                        act = zcerp_cl_im_move_settings=>posted_of( sets          = lt_set
                                                                                    movement_type = `311` ) ).

  ENDMETHOD.

  METHOD post_posted_type.

    " a movement type of its own in place of 201 goes through the general
    " goods issue
    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `201` posted_type = `Z01`
                                                   material = `P-100` plant = `1000`
                                                   location = `0001` quantity = 20 unit = `PC`
                                                   cost_center = `4711` )
                     IMPORTING document = DATA(lv_document)
                               is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = row( `0001` )-unrestricted ).

  ENDMETHOD.

  METHOD post_reservation.

    " item 1: six P-100 for the order 1000123
    mo_source->post( EXPORTING posting  = VALUE #( movement_type    = zcerp_if_im_move_source=>cs_movement-reservation
                                                   material         = `P-100` plant = `1000` location = `0001`
                                                   quantity         = 4 unit = `PC`
                                                   reservation      = `0000004711`
                                                   reservation_item = `0001` )
                     IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 116
                                        act = row( `0001` )-unrestricted ).

    " two are still open
    mo_source->post( EXPORTING posting  = VALUE #( movement_type    = zcerp_if_im_move_source=>cs_movement-reservation
                                                   material         = `P-100` plant = `1000` location = `0001`
                                                   quantity         = 3 unit = `PC`
                                                   reservation      = `4711`
                                                   reservation_item = `1` )
                     IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 116
                                        act = row( `0001` )-unrestricted ).

  ENDMETHOD.

  METHOD reservation_wrong.

    " a reservation that does not exist
    mo_source->post( EXPORTING posting  = VALUE #( movement_type    = zcerp_if_im_move_source=>cs_movement-reservation
                                                   material         = `P-100` plant = `1000` location = `0001`
                                                   quantity         = 1 unit = `PC`
                                                   reservation      = `4712`
                                                   reservation_item = `1` )
                     IMPORTING is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " item 2 is C-200 in KG: a quantity in another unit is refused
    mo_source->post( EXPORTING posting  = VALUE #( movement_type    = zcerp_if_im_move_source=>cs_movement-reservation
                                                   material         = `C-200` plant = `1000` location = `0001`
                                                   batch            = `B2024001`
                                                   quantity         = 1 unit = `PC`
                                                   reservation      = `4711`
                                                   reservation_item = `2` )
                     IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD serials_not_posted.

    " business-api has no field for serial numbers in its postings yet
    mo_source->post( EXPORTING posting  = VALUE #( movement_type = `311` material = `P-100` plant = `1000`
                                                   location = `0001` quantity = 2 unit = `PC`
                                                   to_plant = `1000` to_location = `0002`
                                                   serials  = VALUE #( ( `SN-1` ) ( `SN-2` ) ) )
                     IMPORTING is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*Serial numbers*`
                                         act = lt_message[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = row( `0001` )-unrestricted ).

  ENDMETHOD.

ENDCLASS.
