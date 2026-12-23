" The live source of the free goods movement under ABAP Unit, against the
" mock of business-api: the same calls as on a system, answered by the
" sample data of plant 1000 - storage locations 0001 and 0002.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_gm_source.

    METHODS setup.
    "! The unrestricted stock of a material in a storage location of plant 1000
    METHODS labst
      IMPORTING
        material      TYPE string
        location      TYPE string
        batch         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE zcerp_if_im_gm_source=>ty_quantity.

    METHODS movement_texts   FOR TESTING RAISING cx_static_check.
    METHODS materials        FOR TESTING RAISING cx_static_check.
    METHODS locations        FOR TESTING RAISING cx_static_check.
    METHODS post_issue       FOR TESTING RAISING cx_static_check.
    METHODS post_receipt     FOR TESTING RAISING cx_static_check.
    METHODS post_transfer    FOR TESTING RAISING cx_static_check.
    METHODS post_error       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_gm_source_live( ).

  ENDMETHOD.

  METHOD labst.

    DATA(lt_stock) = zabaputil_cl_bus_mock=>mm_get( )-t_stock.
    LOOP AT lt_stock INTO DATA(ls_stock) WHERE matnr = material AND werks = `1000` AND lgort = location
                                           AND charg = batch AND sobkz IS INITIAL.
      result = result + ls_stock-labst.
    ENDLOOP.

  ENDMETHOD.

  METHOD movement_texts.

    mo_source->movements_read( EXPORTING movement_types = VALUE #( ( `201` ) ( `311` ) ( `999` ) )
                               IMPORTING movements      = DATA(lt_movement)
                                         messages       = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_movement ) ).
    cl_abap_unit_assert=>assert_not_initial( lt_movement[ 1 ]-text ).

  ENDMETHOD.

  METHOD materials.

    mo_source->materials_read( EXPORTING materials = VALUE #( ( `c-200` ) ( `V-500` ) ( `X-999` ) ( `` ) )
                               IMPORTING result    = DATA(lt_material)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_material ) ).
    DATA(ls_c200) = VALUE #( lt_material[ material = `C-200` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_true( ls_c200-batches ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_c200-unit ).
    cl_abap_unit_assert=>assert_not_initial( ls_c200-description ).
    cl_abap_unit_assert=>assert_false( VALUE #( lt_material[ material = `V-500` ]-batches OPTIONAL ) ).

  ENDMETHOD.

  METHOD locations.

    mo_source->locations_read( EXPORTING plants    = VALUE #( ( `1000` ) ( `1000` ) )
                               IMPORTING locations = DATA(lt_location) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_location[ plant = `1000` location = `0001` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_location[ plant = `1000` location = `0002` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_location[ plant = `2000` ] ) ) ).

  ENDMETHOD.

  METHOD post_issue.

    DATA(lv_before) = labst( material = `V-500`
                             location = `0001` ).

    mo_source->post( EXPORTING header   = VALUE #( movement_type = `201`
                                                   kind          = zcerp_if_im_gm_source=>cs_kind-issue
                                                   text          = `Workshop supplies` )
                               items    = VALUE #( ( material = `V-500` quantity = 4 unit = `PC` plant = `1000`
                                                     location = `0001` cost_center = `4200` text = `Replacement` ) )
                     IMPORTING document = DATA(lv_document)
                               year     = DATA(lv_year)
                               is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lv_year ).
    cl_abap_unit_assert=>assert_equals( exp = lv_before - 4
                                        act = labst( material = `V-500`
                                                     location = `0001` ) ).
    " the header text and the cost center are in the document
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(ls_mkpf) = VALUE #( ls_mm-t_mkpf[ mblnr = lv_document ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = `Workshop supplies`
                                        act = CONV string( ls_mkpf-bktxt ) ).
    DATA(ls_mseg) = VALUE #( ls_mm-t_mseg[ mblnr = lv_document ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = `0000004200`
                                        act = CONV string( ls_mseg-kostl ) ).

  ENDMETHOD.

  METHOD post_receipt.

    DATA(lv_before) = labst( material = `P-200`
                             location = `0002` ).

    mo_source->post( EXPORTING header   = VALUE #( movement_type = `501`
                                                   kind          = zcerp_if_im_gm_source=>cs_kind-receipt )
                               items    = VALUE #( ( material = `P-200` quantity = 20 unit = `PC` plant = `1000` location = `0002` ) )
                     IMPORTING is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_before + 20
                                        act = labst( material = `P-200`
                                                     location = `0002` ) ).

  ENDMETHOD.

  METHOD post_transfer.

    mo_source->post( EXPORTING header   = VALUE #( movement_type = `311`
                                                   kind          = zcerp_if_im_gm_source=>cs_kind-transfer )
                               items    = VALUE #( ( material = `P-100` quantity = 20 unit = `PC` plant = `1000`
                                                     location = `0001` to_location = `0002` ) )
                     IMPORTING is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = labst( material = `P-100`
                                                     location = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 55
                                        act = labst( material = `P-100`
                                                     location = `0002` ) ).

  ENDMETHOD.

  METHOD post_error.

    " more than there is
    mo_source->post( EXPORTING header   = VALUE #( movement_type = `201`
                                                   kind          = zcerp_if_im_gm_source=>cs_kind-issue )
                               items    = VALUE #( ( material = `V-500` quantity = 99999 unit = `PC` plant = `1000`
                                                     location = `0001` cost_center = `4200` ) )
                     IMPORTING document = DATA(lv_document)
                               is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
