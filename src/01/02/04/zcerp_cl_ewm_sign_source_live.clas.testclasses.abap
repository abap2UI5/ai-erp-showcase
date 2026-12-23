" What the live source does without a system: the range it builds from the
" deliveries the user entered, the keys as the user reads them and when the
" attachments of a delivery name a delivery note (ltcl_live). Reading runs
" against the mock of business-api (ltcl_mock): the same class, the same
" calls as on a system, answered by the sample warehouse W100. Attaching a
" note needs a system and is not run here - with the sample data the class
" keeps the note itself, and that is tested.

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS range_empty       FOR TESTING RAISING cx_static_check.
    METHODS range_number      FOR TESTING RAISING cx_static_check.
    METHODS range_pattern     FOR TESTING RAISING cx_static_check.
    METHODS signed_by_a_note  FOR TESTING RAISING cx_static_check.
    METHODS signer_of_the_note FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD range_empty.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_source_live=>delivery_range( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD range_number.

    DATA(lt_range) = zcerp_cl_ewm_sign_source_live=>delivery_range(
                         VALUE #( ( sign = `I` option = `EQ` low = ` 80004711 ` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_range ) ).
    cl_abap_unit_assert=>assert_equals( exp = `EQ`
                                        act = lt_range[ 1 ]-option ).
    " stored with leading zeros to 35 places
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = strlen( lt_range[ 1 ]-low ) ).
    cl_abap_unit_assert=>assert_equals( exp = `80004711`
                                        act = zabaputil_cl_util_util_context=>conv_alpha_out( lt_range[ 1 ]-low ) ).

  ENDMETHOD.

  METHOD range_pattern.

    DATA(lt_range) = zcerp_cl_ewm_sign_source_live=>delivery_range(
                         VALUE #( ( sign = `I` option = `EQ` low = `*4711` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `CP`
                                        act = lt_range[ 1 ]-option ).
    cl_abap_unit_assert=>assert_equals( exp = `*4711`
                                        act = lt_range[ 1 ]-low ).
    " a pattern of the select-options: upper case only, no leading zeros
    lt_range = zcerp_cl_ewm_sign_source_live=>delivery_range(
                   VALUE #( ( sign = `I` option = `CP` low = `*4711a` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `*4711A`
                                        act = lt_range[ 1 ]-low ).
    " an interval: both ends with their leading zeros
    lt_range = zcerp_cl_ewm_sign_source_live=>delivery_range(
                   VALUE #( ( sign = `I` option = `BT` low = `80004711` high = `80004712` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = strlen( lt_range[ 1 ]-high ) ).

  ENDMETHOD.

  METHOD signer_of_the_note.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_sign_source_live=>signer(
                                             VALUE #( ( file_name = `Photo.jpg` description = `Photo` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `K. Driver`
                                        act = zcerp_cl_ewm_sign_source_live=>signer(
                                                  VALUE #( ( file_name   = `Delivery_note_80004711.pdf`
                                                             description = `Delivery note 80004711, K. Driver` ) ) ) ).

  ENDMETHOD.

  METHOD signed_by_a_note.

    cl_abap_unit_assert=>assert_false( zcerp_cl_ewm_sign_source_live=>is_signed( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_ewm_sign_source_live=>is_signed(
                                           VALUE #( ( file_name = `Photo.jpg` description = `Photo` ) ) ) ).
    cl_abap_unit_assert=>assert_true( zcerp_cl_ewm_sign_source_live=>is_signed(
                                          VALUE #( ( file_name = `Photo.jpg` )
                                                   ( file_name = `Delivery_note_80004711.pdf` ) ) ) ).

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_sign_source.

    METHODS setup.

    "! The delivery of the sample warehouse with that number
    METHODS delivery
      IMPORTING
        number        TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_sign_source=>ty_s_delivery.

    METHODS all_of_the_warehouse FOR TESTING RAISING cx_static_check.
    METHODS warehouse_is_needed  FOR TESTING RAISING cx_static_check.
    METHODS by_number            FOR TESTING RAISING cx_static_check.
    METHODS by_pattern           FOR TESTING RAISING cx_static_check.
    METHODS other_warehouse      FOR TESTING RAISING cx_static_check.
    METHODS items_of_a_delivery  FOR TESTING RAISING cx_static_check.
    METHODS unknown_delivery     FOR TESTING RAISING cx_static_check.
    METHODS store_signs          FOR TESTING RAISING cx_static_check.
    METHODS store_needs_a_pdf    FOR TESTING RAISING cx_static_check.
    METHODS store_needs_a_key    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_sign_source_live( ).

  ENDMETHOD.

  METHOD delivery.

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `W100`
                                                                delivery  = VALUE #( ( sign = `I` option = `EQ` low = number ) ) )
                                IMPORTING deliveries = DATA(lt_delivery) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_delivery ) ).
    result = lt_delivery[ 1 ].

  ENDMETHOD.

  METHOD all_of_the_warehouse.

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `w100` )
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_delivery ) ).
    " the newest number first, as the user reads it, with the key of the system
    cl_abap_unit_assert=>assert_equals( exp = `80004714`
                                        act = lt_delivery[ 1 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `W100`
                                        act = lt_delivery[ 1 ]-warehouse ).
    cl_abap_unit_assert=>assert_equals( exp = 32
                                        act = strlen( lt_delivery[ 1 ]-doc_id ) ).
    " none of them is signed yet
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_delivery[ signed = abap_true ] ) ) ).

  ENDMETHOD.

  METHOD warehouse_is_needed.

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( delivery = VALUE #( ( sign = `I` option = `EQ` low = `80004712` ) ) )
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter a warehouse number.`
                                        act = lt_message[ 1 ] ).

  ENDMETHOD.

  METHOD by_number.

    " as typed, and with leading zeros
    cl_abap_unit_assert=>assert_equals( exp = `80004712`
                                        act = delivery( ` 80004712 ` )-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `80004712`
                                        act = delivery( `0080004712` )-delivery ).

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `W100`
                                                                delivery  = VALUE #( ( sign = `I` option = `EQ` low = `80009999` ) ) )
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD by_pattern.

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `W100`
                                                                delivery  = VALUE #( ( sign = `I` option = `CP` low = `*4712` ) ) )
                                IMPORTING deliveries = DATA(lt_delivery) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_delivery ) ).
    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `W100`
                                                                delivery  = VALUE #( ( sign = `I` option = `CP` low = `*471*` ) ) )
                                IMPORTING deliveries = lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_delivery ) ).
    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `W100`
                                                                delivery  = VALUE #( ( sign = `I` option = `CP` low = `*999` ) ) )
                                IMPORTING deliveries = lt_delivery ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).

  ENDMETHOD.

  METHOD other_warehouse.

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = `W200` )
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD items_of_a_delivery.

    mo_source->items_read( EXPORTING delivery = delivery( `80004711` )
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    " by item number, as the user reads it, with the text of the product
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_item[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_item[ 1 ]-product ).
    cl_abap_unit_assert=>assert_not_initial( lt_item[ 1 ]-description ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lt_item[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_item[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = lt_item[ 3 ]-batch ).
    cl_abap_unit_assert=>assert_equals( exp = '22.5'
                                        act = lt_item[ 3 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = lt_item[ 3 ]-unit ).

    " only its own items
    mo_source->items_read( EXPORTING delivery = delivery( `80004712` )
                           IMPORTING items    = lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `R-300`
                                        act = lt_item[ 1 ]-product ).

  ENDMETHOD.

  METHOD unknown_delivery.

    " a delivery without its key cannot be read
    mo_source->items_read( EXPORTING delivery = VALUE #( delivery = `1` )
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD store_signs.

    DATA(ls_delivery) = delivery( `80004712` ).
    cl_abap_unit_assert=>assert_false( ls_delivery-signed ).

    mo_source->note_store( EXPORTING delivery  = ls_delivery
                                     driver    = `K. Driver`
                                     file_name = `Delivery_note_80004712.pdf`
                                     pdf       = CONV xstring( `255044462D` )
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    " the note is attached to the delivery, in the mock of business-api
    DATA(lt_note) = zcerp_cl_ewm_sign_source_live=>attachments_read( ls_delivery-doc_id ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_note ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_note[ 1 ]-size ).
    cl_abap_unit_assert=>assert_equals( exp = `Delivery note 80004712, K. Driver`
                                        act = lt_note[ 1 ]-description ).

    " and signs its delivery, no other
    ls_delivery = delivery( `80004712` ).
    cl_abap_unit_assert=>assert_true( ls_delivery-signed ).
    cl_abap_unit_assert=>assert_equals( exp = `K. Driver`
                                        act = ls_delivery-signed_by ).
    cl_abap_unit_assert=>assert_false( delivery( `80004711` )-signed ).

  ENDMETHOD.

  METHOD store_needs_a_pdf.

    mo_source->note_store( EXPORTING delivery  = delivery( `80004712` )
                                     driver    = `K. Driver`
                                     file_name = `x.pdf`
                                     pdf       = VALUE #( )
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_false( delivery( `80004712` )-signed ).

  ENDMETHOD.

  METHOD store_needs_a_key.

    mo_source->note_store( EXPORTING delivery  = VALUE #( delivery = `80004712` )
                                     driver    = `K. Driver`
                                     file_name = `x.pdf`
                                     pdf       = CONV xstring( `255044462D` )
                           IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_false( delivery( `80004712` )-signed ).

  ENDMETHOD.

ENDCLASS.
