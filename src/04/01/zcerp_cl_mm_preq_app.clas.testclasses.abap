" The grid of the purchase requisitions: rows, value and status after an
" edit, and the orders of the selected rows - pure logic, no source.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS vendors
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_preq_source=>ty_t_vendor.

    METHODS rows_by_view    FOR TESTING RAISING cx_static_check.
    METHODS refresh         FOR TESTING RAISING cx_static_check.
    METHODS orders_by_vendor FOR TESTING RAISING cx_static_check.
    METHODS columns         FOR TESTING RAISING cx_static_check.
    METHODS changed         FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD vendors.

    result = VALUE #( ( vendor = `100010` name = `Supplier 001` )
                      ( vendor = `100040` name = `Supplier 004` ) ).

  ENDMETHOD.

  METHOD rows_by_view.

    DATA(lt_requisition) = VALUE zcerp_if_mm_preq_source=>ty_t_requisition(
        ( requisition = `1` item = `10` quantity = 2 price = 10 to_release = abap_true )
        ( requisition = `2` item = `10` quantity = 1 price = 5 released = abap_true vendor = `100010` )
        ( requisition = `3` item = `10` released = abap_true order = `4500000109` )
        ( requisition = `4` item = `10` deleted = abap_true ) ).

    DATA(lt_row) = zcerp_cl_mm_preq_app=>rows_of( requisitions = lt_requisition
                                                  vendors      = vendors( )
                                                  view         = zcerp_cl_mm_preq_app=>cs_view-open ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `For release`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 001`
                                        act = lt_row[ 2 ]-vendor_name ).

    lt_row = zcerp_cl_mm_preq_app=>rows_of( requisitions = lt_requisition
                                            vendors      = vendors( )
                                            view         = zcerp_cl_mm_preq_app=>cs_view-release ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_row ) ).

    lt_row = zcerp_cl_mm_preq_app=>rows_of( requisitions = lt_requisition
                                            vendors      = vendors( )
                                            view         = zcerp_cl_mm_preq_app=>cs_view-all ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Ordered with 4500000109`
                                        act = lt_row[ 3 ]-status ).

  ENDMETHOD.

  METHOD refresh.

    DATA(lt_row) = VALUE zcerp_cl_mm_preq_app=>ty_t_row(
        ( quantity = '2.5' price = 4 vendor = `100040` released = abap_true )
        ( quantity = 1 price = 1 vendor = `999` released = abap_true ) ).

    zcerp_cl_mm_preq_app=>rows_refresh( EXPORTING vendors = vendors( )
                                        CHANGING  rows    = lt_row ).

    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 004`
                                        act = lt_row[ 1 ]-vendor_name ).
    cl_abap_unit_assert=>assert_equals( exp = `Released, orderable`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `unknown`
                                        act = lt_row[ 2 ]-vendor_name ).

  ENDMETHOD.

  METHOD orders_by_vendor.

    DATA(lt_row) = VALUE zcerp_cl_mm_preq_app=>ty_t_row(
        ( requisition = `1` item = `10` selected = abap_true released = abap_true vendor = `100010` quantity = 1 )
        ( requisition = `1` item = `20` selected = abap_true released = abap_true vendor = `100040` quantity = 2 )
        ( requisition = `2` item = `10` selected = abap_true released = abap_true vendor = `100010` quantity = 3 )
        ( requisition = `3` item = `10` selected = abap_true to_release = abap_true vendor = `100010` quantity = 1 )
        ( requisition = `4` item = `10` selected = abap_true released = abap_true quantity = 1 )
        ( requisition = `5` item = `10` released = abap_true vendor = `100010` quantity = 1 ) ).

    zcerp_cl_mm_preq_app=>orders_of( EXPORTING rows     = lt_row
                                     IMPORTING orders   = DATA(lt_order)
                                               messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_order[ vendor = `100010` ]-items ) ).
    " not released, no vendor
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).

  ENDMETHOD.

  METHOD columns.

    DATA(lt_column) = zcerp_cl_mm_preq_app=>columns_of( vendors( ) ).

    cl_abap_unit_assert=>assert_equals( exp = `100010,100040`
                                        act = lt_column[ field = `VENDOR` ]-options ).
    cl_abap_unit_assert=>assert_true( lt_column[ field = `QUANTITY` ]-editable ).

  ENDMETHOD.

  METHOD changed.

    DATA(lt_row) = VALUE zcerp_cl_mm_preq_app=>ty_t_row( ( requisition = `1` item = `10` )
                                                         ( requisition = `2` item = `10` )
                                                         ( ) ).
    DATA(lt_change) = VALUE z2ui5_cl_cci_data_grid=>ty_t_change( ( row = 1 field = `QUANTITY` old = `2` new = `3` )
                                                                ( row = 1 field = `PRICE` old = `10` new = `11` )
                                                                ( row = 2 field = `SELECTED` old = `` new = `X` )
                                                                ( row = 3 field = `QUANTITY` old = `` new = `5` )
                                                                ( row = 9 field = `PRICE` old = `1` new = `2` ) ).

    DATA(lt_changed) = zcerp_cl_mm_preq_app=>changed_of( changes = lt_change
                                                         rows    = lt_row ).

    " row 1 once; the selection and a pasted row without requisition are no change
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_changed ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_changed[ 1 ]-requisition ).

  ENDMETHOD.

ENDCLASS.
