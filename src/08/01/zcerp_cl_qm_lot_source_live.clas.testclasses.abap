" The source of the inspection lots against the mock of business-api: the
" sample lots of plant 1000.

CLASS ltcl_source DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_cut TYPE REF TO zcerp_if_qm_lot_source.

    METHODS setup.

    METHODS lots_open        FOR TESTING RAISING cx_static_check.
    METHODS lots_need_filter FOR TESTING RAISING cx_static_check.
    METHODS lot_decided      FOR TESTING RAISING cx_static_check.
    METHODS results          FOR TESTING RAISING cx_static_check.
    METHODS record_and_read  FOR TESTING RAISING cx_static_check.
    METHODS decide           FOR TESTING RAISING cx_static_check.
    METHODS decide_no_code   FOR TESTING RAISING cx_static_check.
    METHODS coded_chars      FOR TESTING RAISING cx_static_check.
    METHODS record_code      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_source IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW zcerp_cl_qm_lot_source_live( ).

  ENDMETHOD.

  METHOD lots_open.

    mo_cut->lots_read( EXPORTING filter   = VALUE #( plant     = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                     open_only = abap_true )
                       IMPORTING lots     = DATA(lt_lot)
                                 messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_lot ) ).
    " the newest first, without leading zeros
    cl_abap_unit_assert=>assert_equals( exp = `10000000202`
                                        act = lt_lot[ 1 ]-lot ).
    cl_abap_unit_assert=>assert_false( lt_lot[ 1 ]-decided ).

  ENDMETHOD.

  METHOD lots_need_filter.

    mo_cut->lots_read( EXPORTING filter   = VALUE #( )
                       IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD lot_decided.

    mo_cut->lot_read( EXPORTING lot      = `40000000106`
                      IMPORTING header   = DATA(ls_lot)
                                messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( ls_lot-decided ).
    cl_abap_unit_assert=>assert_equals( exp = `A2`
                                        act = ls_lot-ud_code ).
    cl_abap_unit_assert=>assert_equals( exp = `Accept with deviation`
                                        act = ls_lot-ud_text ).
    cl_abap_unit_assert=>assert_equals( exp = 495
                                        act = ls_lot-free ).

  ENDMETHOD.

  METHOD results.

    mo_cut->results_read( EXPORTING lots     = VALUE #( ( `40000000110` ) ( `40000000111` ) )
                          IMPORTING chars    = DATA(lt_char)
                                    results  = DATA(lt_result)
                                    messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_char ) ).
    " five samples of the one, three of the other, three characteristics each
    cl_abap_unit_assert=>assert_equals( exp = 24
                                        act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals( exp = `QM-D20`
                                        act = lt_char[ 1 ]-master ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_char[ 1 ]-decimals ).

  ENDMETHOD.

  METHOD record_and_read.

    mo_cut->results_record( EXPORTING lot       = `40000000112`
                                      operation = `00000001`
                                      results   = VALUE #( ( char = `0020` sample = 1 value = '120.05' )
                                                           ( char = `0020` sample = 2 value = '119.70' ) )
                            IMPORTING messages  = DATA(lt_message)
                                      is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_cut->results_read( EXPORTING lots    = VALUE #( ( `40000000112` ) )
                          IMPORTING results = DATA(lt_result) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_qm_lot_source=>c_valuation-rejected
                                        act = lt_result[ 2 ]-valuation ).

  ENDMETHOD.

  METHOD coded_chars.

    mo_cut->results_read( EXPORTING lots     = VALUE #( ( `10000000202` ) )
                          IMPORTING chars    = DATA(lt_char)
                                    messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    " two measured, two answered with a code of their selected set
    DATA(lt_coded) = lt_char.
    DELETE lt_coded WHERE coded = abap_false.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_coded ) ).
    cl_abap_unit_assert=>assert_equals( exp = `QM-VIS`
                                        act = lt_coded[ 1 ]-selected_set ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = lt_coded[ 1 ]-set_plant ).

    mo_cut->set_codes_read( EXPORTING chars    = lt_char
                            IMPORTING codes    = DATA(lt_code)
                                      messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " three codes of the visual check, two of the packaging
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_code ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_qm_lot_source=>c_valuation-rejected
                                        act = lt_code[ group = `QM-PACK` code = `02` ]-valuation ).

  ENDMETHOD.

  METHOD record_code.

    mo_cut->results_record( EXPORTING lot       = `10000000202`
                                      operation = `00000001`
                                      results   = VALUE #( sample = 1
                                                           ( char = `0030` code_group = `QM-VIS` code = `01` )
                                                           ( char = `0040` code_group = `QM-PACK` code = `02` ) )
                            IMPORTING messages  = DATA(lt_message)
                                      is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_cut->results_read( EXPORTING lots    = VALUE #( ( `10000000202` ) )
                          IMPORTING results = DATA(lt_result) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_result ) ).
    DATA(ls_pack) = lt_result[ char = `0040` ].
    cl_abap_unit_assert=>assert_equals( exp = `QM-PACK`
                                        act = ls_pack-code_group ).
    cl_abap_unit_assert=>assert_equals( exp = `02`
                                        act = ls_pack-code ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_qm_lot_source=>c_valuation-rejected
                                        act = ls_pack-valuation ).

  ENDMETHOD.

  METHOD decide.

    mo_cut->codes_read( IMPORTING codes = DATA(lt_code) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_code ) ).

    mo_cut->decide( EXPORTING lot      = `40000000110`
                              decision = VALUE #( group = `QM-UD` code = `R2` free = 300 blocked = 195 )
                    IMPORTING messages = DATA(lt_message)
                              is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_cut->lot_read( EXPORTING lot    = `40000000110`
                      IMPORTING header = DATA(ls_lot) ).
    cl_abap_unit_assert=>assert_true( ls_lot-decided ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_qm_lot_source=>c_valuation-rejected
                                        act = ls_lot-ud_valuation ).
    cl_abap_unit_assert=>assert_equals( exp = 195
                                        act = ls_lot-blocked ).

  ENDMETHOD.

  METHOD decide_no_code.

    mo_cut->decide( EXPORTING lot      = `40000000110`
                              decision = VALUE #( free = 495 )
                    IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
