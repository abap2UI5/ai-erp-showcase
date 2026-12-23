" The backend of "Count inventory" against the mock of business-api: the
" inventory document 11 of the sample warehouse 100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `100`.

    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_pi_backend.

    METHODS setup.

    METHODS items_of_a_bin FOR TESTING.
    METHODS count_an_item FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_wm_mob_pi_backend( ).

  ENDMETHOD.

  METHOD items_of_a_bin.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_bin       = `02-01-03`
                            IMPORTING et_item      = DATA(lt_item)
                                      ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_item[ counted = abap_true ] ) ) ).

    " a bin without a document
    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_bin       = `01-01-01`
                            IMPORTING et_item      = lt_item ).
    cl_abap_unit_assert=>assert_initial( lt_item ).

  ENDMETHOD.

  METHOD count_an_item.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_bin       = `02-01-02`
                            IMPORTING et_item      = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    DATA(ls_item) = lt_item[ 1 ].

    mo_backend->count( EXPORTING iv_warehouse = c_warehouse
                                 is_count     = VALUE #( document = ls_item-document
                                                         item     = ls_item-item
                                                         material = ls_item-material
                                                         plant    = ls_item-plant
                                                         batch    = ls_item-batch
                                                         category = ls_item-category
                                                         su       = ls_item-su
                                                         quantity = 9
                                                         unit     = ls_item-unit )
                       IMPORTING ev_is_error  = DATA(lv_is_error)
                                 et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message sep = ` ` ) ).

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_bin       = `02-01-02`
                            IMPORTING et_item      = lt_item ).
    ls_item = lt_item[ 1 ].
    cl_abap_unit_assert=>assert_true( ls_item-counted ).

  ENDMETHOD.

ENDCLASS.
