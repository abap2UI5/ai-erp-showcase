" The live source of the count under ABAP Unit, against the mock of
" business-api: the physical inventory documents of plant 1000 of the
" sample data - 0100000101 and 0100000103 in storage location 0001,
" 0100000102, 0100000104 (counted in part) and 0100000106 (counted) in
" 0002, 0100000105 posted.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    "! a range of one value, or of a pattern with *
    METHODS eq
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    DATA mo_source TYPE REF TO zcerp_if_im_cnt_source.
    DATA mv_year   TYPE string.

    METHODS setup.

    METHODS list_needs_plant      FOR TESTING RAISING cx_static_check.
    METHODS list_all              FOR TESTING RAISING cx_static_check.
    METHODS list_by_location      FOR TESTING RAISING cx_static_check.
    METHODS list_by_pattern       FOR TESTING RAISING cx_static_check.
    METHODS read_document         FOR TESTING RAISING cx_static_check.
    METHODS read_posted           FOR TESTING RAISING cx_static_check.
    METHODS read_unknown          FOR TESTING RAISING cx_static_check.
    METHODS count_items           FOR TESTING RAISING cx_static_check.
    METHODS count_unknown_item    FOR TESTING RAISING cx_static_check.
    METHODS count_serials         FOR TESTING RAISING cx_static_check.
    METHODS material_of_plant     FOR TESTING RAISING cx_static_check.
    METHODS add_not_possible      FOR TESTING RAISING cx_static_check.
    METHODS serial_not_known      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD eq.

    result = VALUE #( ( sign   = `I`
                        option = COND #( WHEN val CA `*` THEN `CP` ELSE `EQ` )
                        low    = val ) ).

  ENDMETHOD.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_cnt_source_live( ).
    " the documents of the sample data are of this year
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    mv_year = lv_today(4).

  ENDMETHOD.

  METHOD list_needs_plant.

    " without either every document would be read
    mo_source->documents_read( EXPORTING filter    = VALUE #( )
                               IMPORTING documents = DATA(lt_document)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD list_all.

    " the posted document is left out
    mo_source->documents_read( EXPORTING filter    = VALUE #( plant = eq( `1000` ) )
                               IMPORTING documents = DATA(lt_document) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_document ) ).
    " by storage location: the fourth one has one of two items counted
    cl_abap_unit_assert=>assert_equals( exp = `100000104`
                                        act = lt_document[ 4 ]-document ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_document[ 4 ]-items ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_document[ 4 ]-counted ).

  ENDMETHOD.

  METHOD list_by_location.

    mo_source->documents_read( EXPORTING filter    = VALUE #( plant = eq( `1000` ) location = eq( `0001` ) )
                               IMPORTING documents = DATA(lt_document) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_document ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_document[ 1 ]-items ).

  ENDMETHOD.

  METHOD list_by_pattern.

    mo_source->documents_read( EXPORTING filter    = VALUE #( document = eq( `*103` ) )
                               IMPORTING documents = DATA(lt_document) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_document ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = lt_document[ 1 ]-location ).

  ENDMETHOD.

  METHOD read_document.

    mo_source->document_read( EXPORTING document = `100000103`
                                        year     = mv_year
                              IMPORTING header   = DATA(ls_head)
                                        items    = DATA(lt_item)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = ls_head-location ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    " the measuring device has a serial number profile in the plant
    cl_abap_unit_assert=>assert_equals( exp = `M-700`
                                        act = lt_item[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `Measuring device, digital`
                                        act = lt_item[ 1 ]-description ).
    cl_abap_unit_assert=>assert_true( lt_item[ 1 ]-serial_required ).
    cl_abap_unit_assert=>assert_false( lt_item[ 2 ]-serial_required ).

  ENDMETHOD.

  METHOD read_posted.

    mo_source->document_read( EXPORTING document = `100000105`
                                        year     = mv_year
                              IMPORTING items    = DATA(lt_item)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*posted already*`
                                         act = lt_message[ 1 ] ).

  ENDMETHOD.

  METHOD read_unknown.

    mo_source->document_read( EXPORTING document = `999`
                                        year     = mv_year
                              IMPORTING items    = DATA(lt_item)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD count_items.

    mo_source->count_post( EXPORTING document = `100000101`
                                     year     = mv_year
                                     items    = VALUE #( ( item = `001` material = `P-100` quantity = 118 unit = `PC` )
                                                         ( item = `003` material = `C-200` batch = `B2024002`
                                                           zero = abap_true quantity = 7 unit = `KG` ) )
                           IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->document_read( EXPORTING document = `100000101`
                                        year     = mv_year
                              IMPORTING header   = DATA(ls_head)
                                        items    = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_head-counted ).
    cl_abap_unit_assert=>assert_equals( exp = 118
                                        act = lt_item[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_false( lt_item[ 2 ]-counted ).
    " a zero count is zero, whatever came with it
    cl_abap_unit_assert=>assert_true( lt_item[ 3 ]-zero ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_item[ 3 ]-quantity ).

  ENDMETHOD.

  METHOD count_unknown_item.

    mo_source->count_post( EXPORTING document = `100000101`
                                     year     = mv_year
                                     items    = VALUE #( ( item = `001` material = `P-100` quantity = 1 unit = `PC` )
                                                         ( item = `099` material = `P-100` quantity = 1 unit = `PC` ) )
                           IMPORTING is_error = DATA(lv_error)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " all or nothing: item 001 is still open
    mo_source->document_read( EXPORTING document = `100000101`
                                        year     = mv_year
                              IMPORTING items    = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_false( lt_item[ 1 ]-counted ).

  ENDMETHOD.

  METHOD count_serials.

    " two measuring devices need two serial numbers
    mo_source->count_post( EXPORTING document = `100000103`
                                     year     = mv_year
                                     items    = VALUE #( ( item = `001` material = `M-700` quantity = 2 unit = `PC`
                                                           serials = VALUE #( ( `SN-1001` ) ) ) )
                           IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->count_post( EXPORTING document = `100000103`
                                     year     = mv_year
                                     items    = VALUE #( ( item = `001` material = `M-700` quantity = 2 unit = `PC`
                                                           serials = VALUE #( ( `SN-1001` ) ( `SN-1002` ) ) ) )
                           IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->documents_read( EXPORTING filter    = VALUE #( document = eq( `100000103` ) )
                               IMPORTING documents = DATA(lt_document) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_document[ 1 ]-counted ).

  ENDMETHOD.

  METHOD material_of_plant.

    mo_source->material_read( EXPORTING material = `m-700`
                                        plant    = `1000`
                              IMPORTING result   = DATA(ls_material)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_material-unit ).
    cl_abap_unit_assert=>assert_true( ls_material-serial_required ).
    cl_abap_unit_assert=>assert_equals( exp = `Measuring device, digital`
                                        act = ls_material-description ).

    mo_source->material_read( EXPORTING material = `NO-SUCH`
                                        plant    = `1000`
                              IMPORTING result   = ls_material
                                        messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_material-material ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD add_not_possible.

    " business-api has no method that adds an item to a document
    mo_source->item_add( EXPORTING document = `100000101`
                                   year     = mv_year
                                   material = `S-400`
                         IMPORTING is_error = DATA(lv_error)
                                   messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD serial_not_known.

    " the serial numbers of the equipment are not in the sample data: the
    " app shows every one scanned as unknown, and counts it all the same
    mo_source->serial_check( EXPORTING material = `M-700`
                                       serial   = `SN-1003`
                             IMPORTING known    = DATA(lv_known) ).
    cl_abap_unit_assert=>assert_false( lv_known ).

  ENDMETHOD.

ENDCLASS.
