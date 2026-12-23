" What the live source does without a system: the handling units and what
" they hold, made from rows shaped like VEKP and VEPO.

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_vekp,
        venum TYPE string,
        exidv TYPE string,
        vhilm TYPE string,
        uevel TYPE string,
      END OF ty_s_vekp,
      BEGIN OF ty_s_vepo,
        venum TYPE string,
        velin TYPE string,
        posnr TYPE string,
        matnr TYPE string,
        charg TYPE string,
        vemng TYPE p LENGTH 13 DECIMALS 3,
        vemeh TYPE string,
        unvel TYPE string,
      END OF ty_s_vepo.
    TYPES ty_t_vekp TYPE STANDARD TABLE OF ty_s_vekp WITH EMPTY KEY.
    TYPES ty_t_vepo TYPE STANDARD TABLE OF ty_s_vepo WITH EMPTY KEY.

    METHODS pallet_with_carton FOR TESTING RAISING cx_static_check.
    METHODS foreign_rows       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD pallet_with_carton.

    DATA(lt_vekp) = VALUE ty_t_vekp(
      ( venum = `0000000101` exidv = `00000000112345678000` vhilm = `000000000000000815` uevel = `0000000000` )
      ( venum = `0000000102` exidv = `00000000112345678001` vhilm = `BOX-L`    uevel = `0000000101` ) ).
    DATA(lt_vepo) = VALUE ty_t_vepo(
      ( venum = `0000000101` velin = `3` unvel = `0000000102` )
      ( venum = `0000000102` velin = `1` posnr = `000010` matnr = `000000000000004711`
        charg = `B1` vemng = '2.500' vemeh = `KG` ) ).

    zcerp_cl_sd_pack_source_live=>hus_map( EXPORTING vekp     = lt_vekp
                                                     vepo     = lt_vepo
                                           IMPORTING hus      = DATA(lt_hu)
                                                     contents = DATA(lt_content) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hu ) ).
    " numbers as the user reads them, the carton below the pallet
    cl_abap_unit_assert=>assert_equals( exp = `112345678000`
                                        act = lt_hu[ 1 ]-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `815`
                                        act = lt_hu[ 1 ]-packaging ).
    cl_abap_unit_assert=>assert_initial( lt_hu[ 1 ]-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `112345678000`
                                        act = lt_hu[ 2 ]-parent ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).
    DATA(ls_carton) = lt_content[ kind = zcerp_if_sd_pack_source=>cs_kind-hu ].
    cl_abap_unit_assert=>assert_equals( exp = `112345678000`
                                        act = ls_carton-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `112345678001`
                                        act = ls_carton-sub_hu ).
    DATA(ls_material) = lt_content[ kind = zcerp_if_sd_pack_source=>cs_kind-material ].
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = ls_material-item ).
    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = ls_material-material ).
    cl_abap_unit_assert=>assert_equals( exp = '2.5'
                                        act = ls_material-quantity ).

  ENDMETHOD.

  METHOD foreign_rows.

    " a row of another handling unit and a packaging row are left out
    DATA(lt_vekp) = VALUE ty_t_vekp( ( venum = `0000000101` exidv = `5001` ) ).
    DATA(lt_vepo) = VALUE ty_t_vepo(
      ( venum = `0000000999` velin = `1` posnr = `000010` matnr = `X` vemng = 1 )
      ( venum = `0000000101` velin = `2` matnr = `PACK` vemng = 1 ) ).

    zcerp_cl_sd_pack_source_live=>hus_map( EXPORTING vekp     = lt_vekp
                                                     vepo     = lt_vepo
                                           IMPORTING hus      = DATA(lt_hu)
                                                     contents = DATA(lt_content) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_hu ) ).
    cl_abap_unit_assert=>assert_initial( lt_content ).

  ENDMETHOD.

ENDCLASS.


" Reading and packing against business-api in mock mode: the sample deliveries
" of plant 1000 (zabaputil_cl_bus_mock, area SD), each test from the start.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_sd_pack_source.

    METHODS setup.

    METHODS read_partly_packed   FOR TESTING RAISING cx_static_check.
    METHODS read_unknown         FOR TESTING RAISING cx_static_check.
    METHODS create_and_pack      FOR TESTING RAISING cx_static_check.
    METHODS pack_refused         FOR TESTING RAISING cx_static_check.
    METHODS unpack_part          FOR TESTING RAISING cx_static_check.
    METHODS carton_on_pallet     FOR TESTING RAISING cx_static_check.
    METHODS delete_empty_only    FOR TESTING RAISING cx_static_check.
    METHODS nothing_after_gi     FOR TESTING RAISING cx_static_check.
    METHODS packagings           FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_pack_source_live( ).

  ENDMETHOD.

  METHOD read_partly_packed.

    mo_source->delivery_read( EXPORTING delivery = `0080012008`
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_item)
                                        hus      = DATA(lt_hu)
                                        contents = DATA(lt_content)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `80012008`
                                        act = ls_header-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Carton M - 40 x 30 x 25 cm`
                                        act = lt_hu[ 1 ]-description ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = zcerp_cl_sd_pack_rules=>open_quantity( items    = lt_item
                                                                                    contents = lt_content
                                                                                    item     = `10` ) ).

  ENDMETHOD.

  METHOD read_unknown.

    mo_source->delivery_read( EXPORTING delivery = `4711`
                              IMPORTING header   = DATA(ls_header)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( ls_header ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD create_and_pack.

    mo_source->hu_create( EXPORTING delivery      = `80012007`
                                    packaging     = `pk-box-m`
                          IMPORTING handling_unit = DATA(lv_hu)
                                    error         = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_hu ).

    mo_source->material_pack( EXPORTING delivery      = `80012007`
                                        handling_unit = lv_hu
                                        item          = `20`
                                        quantity      = 400
                              IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    " a second quantity of the same item adds up in the same row
    mo_source->material_pack( EXPORTING delivery      = `80012007`
                                        handling_unit = lv_hu
                                        item          = `20`
                                        quantity      = 10
                              IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->delivery_read( EXPORTING delivery = `80012007`
                              IMPORTING items    = DATA(lt_item)
                                        hus      = DATA(lt_hu)
                                        contents = DATA(lt_content) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_content ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_sd_pack_rules=>open_quantity( items    = lt_item
                                                                                    contents = lt_content
                                                                                    item     = `20` ) ).
    " the next one gets a number of its own
    mo_source->hu_create( EXPORTING delivery      = `80012007`
                                    packaging     = `PK-PALLET`
                          IMPORTING handling_unit = DATA(lv_next) ).
    cl_abap_unit_assert=>assert_differs( exp = lv_hu
                                         act = lv_next ).

  ENDMETHOD.

  METHOD pack_refused.

    mo_source->material_pack( EXPORTING delivery      = `80012008`
                                        handling_unit = `112345678000000217`
                                        item          = `10`
                                        quantity      = 2
                              IMPORTING messages      = DATA(lt_message)
                                        error         = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_message[ 1 ]-type ).

    mo_source->hu_create( EXPORTING delivery  = `80012008`
                                    packaging = `NO-SUCH`
                          IMPORTING error     = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD unpack_part.

    mo_source->material_unpack( EXPORTING delivery      = `80012008`
                                          handling_unit = `112345678000000224`
                                          item          = `20`
                                          quantity      = 4
                                IMPORTING error         = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING contents = DATA(lt_content) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = zcerp_cl_sd_pack_rules=>packed_quantity( contents = lt_content
                                                                                      item     = `20` ) ).

    " the rest goes, and the row with it
    mo_source->material_unpack( EXPORTING delivery      = `80012008`
                                          handling_unit = `112345678000000224`
                                          item          = `20`
                                          quantity      = 6
                                IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING contents = lt_content ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_content ) ).

  ENDMETHOD.

  METHOD carton_on_pallet.

    mo_source->hu_create( EXPORTING delivery      = `80012008`
                                    packaging     = `PK-PALLET`
                          IMPORTING handling_unit = DATA(lv_pallet) ).
    mo_source->hu_pack( EXPORTING delivery      = `80012008`
                                  handling_unit = lv_pallet
                                  sub_hu        = `112345678000000217`
                        IMPORTING error         = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING hus      = DATA(lt_hu)
                                        contents = DATA(lt_content) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_pallet
                                        act = lt_hu[ handling_unit = `112345678000000217` ]-parent ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_content[ handling_unit = lv_pallet
                                                                        sub_hu        = `112345678000000217` ] ) ) ).

    " the pallet onto its own carton is refused
    mo_source->hu_pack( EXPORTING delivery      = `80012008`
                                  handling_unit = `112345678000000217`
                                  sub_hu        = lv_pallet
                        IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    " and off again
    mo_source->hu_unpack( EXPORTING delivery      = `80012008`
                                    handling_unit = lv_pallet
                                    sub_hu        = `112345678000000217`
                          IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING hus      = lt_hu
                                        contents = lt_content ).
    cl_abap_unit_assert=>assert_initial( lt_hu[ handling_unit = `112345678000000217` ]-parent ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_content[ handling_unit = lv_pallet ] ) ) ).

  ENDMETHOD.

  METHOD delete_empty_only.

    mo_source->hu_delete( EXPORTING delivery      = `80012008`
                                    handling_unit = `112345678000000217`
                          IMPORTING error         = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->hu_delete( EXPORTING delivery      = `80012007`
                                    handling_unit = `112345678000000200`
                          IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012007`
                              IMPORTING hus      = DATA(lt_hu) ).
    cl_abap_unit_assert=>assert_initial( lt_hu ).

  ENDMETHOD.

  METHOD nothing_after_gi.

    mo_source->hu_create( EXPORTING delivery  = `80012001`
                                    packaging = `PK-PALLET`
                          IMPORTING messages  = DATA(lt_message)
                                    error     = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*goods issue*`
                                         act = lt_message[ 1 ]-text ).
    mo_source->material_unpack( EXPORTING delivery      = `80012001`
                                          handling_unit = `112345678000000248`
                                          item          = `10`
                                          quantity      = 1
                                IMPORTING error         = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD packagings.

    mo_source->packagings_read( IMPORTING packagings = DATA(lt_packaging) ).
    " the packaging materials of the sample warehouse, with their texts
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_packaging ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Pallet 1200 x 800 mm`
                                        act = lt_packaging[ material = `PK-PALLET` ]-description ).

  ENDMETHOD.

ENDCLASS.
