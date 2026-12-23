" What the inspection lots show of a lot, under ABAP Unit: the list, the
" grid of the result entry, what it records and the certificate. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS chars
      RETURNING
        VALUE(result) TYPE zcerp_if_qm_lot_source=>ty_t_char.

    " the measured characteristics and two coded ones
    METHODS coded
      RETURNING
        VALUE(result) TYPE zcerp_if_qm_lot_source=>ty_t_char.

    METHODS set_codes
      RETURNING
        VALUE(result) TYPE zcerp_if_qm_lot_source=>ty_t_set_code.

    METHODS rows_of_lots      FOR TESTING RAISING cx_static_check.
    METHODS grid_of_lot       FOR TESTING RAISING cx_static_check.
    METHODS grid_to_results   FOR TESTING RAISING cx_static_check.
    METHODS grid_not_a_number FOR TESTING RAISING cx_static_check.
    METHODS char_rows_words   FOR TESTING RAISING cx_static_check.
    METHODS certificate       FOR TESTING RAISING cx_static_check.
    METHODS checklist_of_lot  FOR TESTING RAISING cx_static_check.
    METHODS checklist_none    FOR TESTING RAISING cx_static_check.
    METHODS checklist_answers FOR TESTING RAISING cx_static_check.
    METHODS answers_to_codes  FOR TESTING RAISING cx_static_check.
    METHODS answer_not_in_set FOR TESTING RAISING cx_static_check.
    METHODS coded_in_words    FOR TESTING RAISING cx_static_check.
    METHODS grid_without_coded FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD chars.

    result = VALUE #( lot = `7` operation = `00000001` sample_size = 3
                      ( char = `0010` text = `Diameter` unit = `MM` decimals = 3
                        target = '19.994' lower = '19.987' upper = '20.000' )
                      ( char = `0020` text = `Length` unit = `MM` decimals = 2
                        target = 120 lower = '119.8' upper = '120.2' ) ).

  ENDMETHOD.

  METHOD coded.

    result = chars( ).
    INSERT LINES OF VALUE zcerp_if_qm_lot_source=>ty_t_char(
        lot = `7` sample_size = 1 coded = abap_true set_plant = `1000` catalog_type = `1`
        ( operation = `00000001` char = `0030` text = `Visual check` selected_set = `QM-VIS` )
        ( operation = `00000002` char = `0040` text = `Packaging` selected_set = `QM-PACK` ) ) INTO TABLE result.

  ENDMETHOD.

  METHOD set_codes.

    result = VALUE #( set_plant = `1000`
                      ( selected_set = `QM-VIS` group = `QM-VIS` code = `01` text = `No defects` valuation = `A` )
                      ( selected_set = `QM-VIS` group = `QM-VIS` code = `02` text = `Scratches` valuation = `R` )
                      ( selected_set = `QM-PACK` group = `QM-PACK` code = `01` text = `Intact` valuation = `A` )
                      ( selected_set = `QM-PACK` group = `QM-PACK` code = `02` text = `Damaged` valuation = `R` ) ).

  ENDMETHOD.

  METHOD checklist_of_lot.

    DATA(lv_json) = zcerp_cl_qm_lot_app=>checklist_json( lot   = `7`
                                                         chars = coded( )
                                                         codes = set_codes( ) ).

    " a required radio group per coded characteristic, its codes the choices
    cl_abap_unit_assert=>assert_equals(
        exp = `{"showQuestionNumbers":"off","completeText":"Save checklist","showCompletedPage":false,"elements":[`
           && `{"type":"radiogroup","name":"C0030","title":"Visual check","isRequired":true,"choices":[`
           && `{"value":"QM-VIS/01","text":"No defects"},{"value":"QM-VIS/02","text":"Scratches"}]},`
           && `{"type":"radiogroup","name":"C0040","title":"Packaging","isRequired":true,"choices":[`
           && `{"value":"QM-PACK/01","text":"Intact"},{"value":"QM-PACK/02","text":"Damaged"}]}]}`
        act = lv_json ).

  ENDMETHOD.

  METHOD checklist_none.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_qm_lot_app=>checklist_json( lot   = `7`
                                                                              chars = chars( )
                                                                              codes = set_codes( ) ) ).

  ENDMETHOD.

  METHOD checklist_answers.

    DATA(lv_json) = zcerp_cl_qm_lot_app=>checklist_data(
        lot     = `7`
        chars   = coded( )
        results = VALUE #( lot = `7` sample = 1
                           ( char = `0010` value = '19.995' )
                           ( char = `0040` code_group = `QM-PACK` code = `02` valuation = `R` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `{"C0040":"QM-PACK/02"}`
                                        act = lv_json ).

  ENDMETHOD.

  METHOD answers_to_codes.

    zcerp_cl_qm_lot_app=>checklist_results( EXPORTING lot      = `7`
                                                      chars    = coded( )
                                                      codes    = set_codes( )
                                                      answers  = VALUE #( ( name = `C0030` value = `QM-VIS/02` )
                                                                          ( name = `C0040` value = `"QM-PACK/01"` ) )
                                            IMPORTING results  = DATA(lt_result)
                                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_qm_lot_source=>ty_t_result(
                                                  lot = `7` sample = 1
                                                  ( operation = `00000001` char = `0030` code_group = `QM-VIS` code = `02` )
                                                  ( operation = `00000002` char = `0040` code_group = `QM-PACK` code = `01` ) )
                                        act = lt_result ).

  ENDMETHOD.

  METHOD answer_not_in_set.

    zcerp_cl_qm_lot_app=>checklist_results( EXPORTING lot      = `7`
                                                      chars    = coded( )
                                                      codes    = set_codes( )
                                                      answers  = VALUE #( ( name = `C0030` value = `QM-VIS/01` )
                                                                          ( name = `C0040` value = `QM-VIS/02` ) )
                                            IMPORTING results  = DATA(lt_result)
                                                      messages = DATA(lt_message) ).

    " nothing is taken when one answer is wrong
    cl_abap_unit_assert=>assert_initial( lt_result ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).

  ENDMETHOD.

  METHOD coded_in_words.

    DATA(lt_row) = zcerp_cl_qm_lot_app=>coded_rows(
        lot     = `7`
        chars   = coded( )
        codes   = set_codes( )
        results = VALUE #( ( lot = `7` char = `0030` sample = 1 code_group = `QM-VIS` code = `02` valuation = `R` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Scratches`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `not inspected`
                                        act = lt_row[ 2 ]-status ).

  ENDMETHOD.

  METHOD grid_without_coded.

    zcerp_cl_qm_lot_app=>grid_build( EXPORTING lot      = `7`
                                               chars    = coded( )
                                               results  = VALUE #( )
                                               editable = abap_true
                                     IMPORTING columns  = DATA(lt_column)
                                               fields   = DATA(lt_field) ).

    " the sample and the two measured characteristics
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_field ) ).

  ENDMETHOD.

  METHOD rows_of_lots.

    DATA(lt_row) = zcerp_cl_qm_lot_app=>rows_map( VALUE #(
        ( lot = `40000000110` material = `SHAFT-20` origin = `04` quantity = 500 unit = `ST` created_on = '20261109' )
        ( lot = `40000000101` origin = `01` decided = abap_true ud_valuation = `R` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `Production`
                                        act = lt_row[ 1 ]-origin ).
    cl_abap_unit_assert=>assert_equals( exp = `09.11.2026`
                                        act = lt_row[ 1 ]-created ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 2 ]-status-state ).

  ENDMETHOD.

  METHOD grid_of_lot.

    zcerp_cl_qm_lot_app=>grid_build( EXPORTING lot      = `7`
                                               chars    = chars( )
                                               results  = VALUE #( ( lot = `7` char = `0010` sample = 1 value = '19.995' )
                                                                   ( lot = `7` char = `0020` sample = 4 value = 120 ) )
                                               editable = abap_true
                                     IMPORTING columns  = DATA(lt_column)
                                               samples  = DATA(lt_sample)
                                               fields   = DATA(lt_field) ).

    " the sample, then one column per characteristic
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Diameter (MM)`
                                        act = lt_column[ 2 ]-title ).
    cl_abap_unit_assert=>assert_true( lt_column[ 2 ]-editable ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_column[ 2 ]-decimals ).
    " three planned, a fourth measured
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_sample ) ).
    cl_abap_unit_assert=>assert_equals( exp = `19.9950`
                                        act = lt_sample[ 1 ]-v1 ).
    cl_abap_unit_assert=>assert_initial( lt_sample[ 2 ]-v1 ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = lt_field[ 2 ]-char ).

  ENDMETHOD.

  METHOD grid_to_results.

    zcerp_cl_qm_lot_app=>grid_results(
      EXPORTING lot      = `7`
                samples  = VALUE #( ( sample = 1 v1 = `19.996` v2 = `0` )
                                    ( sample = 2 v1 = `` ) )
                cells    = VALUE #( ( row = 1 field = `V1` )
                                    ( row = 1 field = `V2` )
                                    ( row = 2 field = `V1` ) )
                fields   = VALUE #( ( field = `V1` char = `0010` operation = `00000001` )
                                    ( field = `V2` char = `0020` operation = `00000001` ) )
      IMPORTING results  = DATA(lt_result)
                messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " an emptied cell records nothing, a zero does
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals( exp = '19.996'
                                        act = lt_result[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = lt_result[ 2 ]-char ).

  ENDMETHOD.

  METHOD grid_not_a_number.

    zcerp_cl_qm_lot_app=>grid_results(
      EXPORTING lot      = `7`
                samples  = VALUE #( ( sample = 1 v1 = `abc` v2 = `1` ) )
                cells    = VALUE #( ( row = 1 field = `V1` ) ( row = 1 field = `V2` ) )
                fields   = VALUE #( ( field = `V1` char = `0010` ) ( field = `V2` char = `0020` ) )
      IMPORTING results  = DATA(lt_result)
                messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_initial( lt_result ).

  ENDMETHOD.

  METHOD char_rows_words.

    DATA(lt_row) = zcerp_cl_qm_lot_app=>char_rows( VALUE #(
        ( text = `D` unit = `MM` decimals = 3 target = '19.994' lower = '19.987' upper = '20.000'
          planned = 5 count = 5 mean = '19.9952' minimum = '19.993' maximum = '20.001' rejected = 1 )
        ( text = `L` unit = `MM` decimals = 2 planned = 5 count = 3 )
        ( text = `R` unit = `UM` decimals = 2 planned = 5 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `19,994`
                                        act = lt_row[ 1 ]-target ).
    cl_abap_unit_assert=>assert_equals( exp = `19,987 - 20,000`
                                        act = lt_row[ 1 ]-tolerance ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `incomplete`
                                        act = lt_row[ 2 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `not measured`
                                        act = lt_row[ 3 ]-status ).

  ENDMETHOD.

  METHOD certificate.

    DATA(lo_cert) = zcerp_cl_qm_lot_app=>cert_fill(
        lot     = VALUE #( lot = `40000000101` material = `SHAFT-20` quantity = 500 unit = `ST`
                           decided = abap_true ud_code = `A1` ud_text = `Accept` ud_by = `INSPECTOR` ud_on = '20261109' )
        summary = VALUE #( ( char = `0010` text = `D` unit = `MM` decimals = 3 count = 5 mean = '19.9944'
                             minimum = '19.993' maximum = '19.996' lower = '19.987' upper = '20' ) )
        today   = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = `A1 - Accept`
                                        act = lo_cert->decision ).
    cl_abap_unit_assert=>assert_initial( lo_cert->provisional ).
    cl_abap_unit_assert=>assert_equals( exp = `OK`
                                        act = lo_cert->t_chars[ 1 ]-valuation ).
    cl_abap_unit_assert=>assert_equals( exp = `19,9944`
                                        act = lo_cert->t_chars[ 1 ]-mean ).

    " it prints
    CONSTANTS lc_pdf TYPE x LENGTH 4 VALUE '25504446'.
    DATA lv_head TYPE x LENGTH 4.
    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_cert ).
    lv_head = lv_pdf.
    " %PDF
    cl_abap_unit_assert=>assert_equals( exp = lc_pdf
                                        act = lv_head ).

  ENDMETHOD.

ENDCLASS.
