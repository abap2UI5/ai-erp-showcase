CLASS ltcl_exc_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS queue_that_hangs_comes_first FOR TESTING.
    METHODS queue_at_the_limit_runs FOR TESTING.
    METHODS tile_is_good_without_any FOR TESTING.
    METHODS photo_and_its_marks FOR TESTING.

ENDCLASS.


CLASS ltcl_exc_app IMPLEMENTATION.

  METHOD queue_that_hangs_comes_first.

    DATA(lt_state) = zcerp_cl_ewm_exc_app=>queues_judge(
        tasks   = VALUE #( ( task = `1` queue = `PICK` age = 30 )
                           ( task = `2` queue = `PICK` age = 50 )
                           ( task = `3` queue = `REPLEN` age = 300 )
                           ( task = `4` queue = `` age = 10 ) )
        minutes = 120 ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_state ) ).
    cl_abap_unit_assert=>assert_equals( exp = `REPLEN`
                                        act = lt_state[ 1 ]-queue ).
    cl_abap_unit_assert=>assert_true( lt_state[ 1 ]-stuck ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_state[ queue = `PICK` ]-tasks ).
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = lt_state[ queue = `PICK` ]-oldest ).
    cl_abap_unit_assert=>assert_false( lt_state[ queue = `PICK` ]-stuck ).

  ENDMETHOD.

  METHOD queue_at_the_limit_runs.

    DATA(lt_state) = zcerp_cl_ewm_exc_app=>queues_judge(
        tasks   = VALUE #( ( task = `1` queue = `PICK` age = 120 ) )
        minutes = 120 ).

    cl_abap_unit_assert=>assert_false( lt_state[ 1 ]-stuck ).

  ENDMETHOD.

  METHOD tile_is_good_without_any.

    cl_abap_unit_assert=>assert_equals(
        exp = `Good`
        act = zcerp_cl_ewm_exc_app=>tile_of( key = `X` title = `X` count = 0 footer = `` )-color ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Error`
        act = zcerp_cl_ewm_exc_app=>tile_of( key = `X` title = `X` count = 2 footer = `` )-color ).

  ENDMETHOD.

  METHOD photo_and_its_marks.

    " the photo of the sample data (the mock of business-api) is a PNG data
    " URL: the crop takes it like a photo taken
    DATA(lv_photo) = zabaputil_cl_bus_mock=>sample_start( `EWM_EXCEPTION_PHOTO` ).
    cl_abap_unit_assert=>assert_char_cp( exp = `data:image/png;base64,*`
                                         act = lv_photo ).

    " a photo cut and made small: its size; removed: no size
    cl_abap_unit_assert=>assert_equals( exp = `Photo removed.`
                                        act = zcerp_cl_ewm_exc_app=>photo_text( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Photo of 6 kB taken - now mark what is damaged.`
                                        act = zcerp_cl_ewm_exc_app=>photo_text( |data:image/jpeg;base64,{ repeat( val = `A`
                                                                                                                occ = 8192 ) }| ) ).

    cl_abap_unit_assert=>assert_equals( exp = `No marking.`
                                        act = zcerp_cl_ewm_exc_app=>markup_text( `` ) ).
    " 4096 characters of base64 are 3 kB
    cl_abap_unit_assert=>assert_equals( exp = `3 kB PNG with markings`
                                        act = zcerp_cl_ewm_exc_app=>markup_text( repeat( val = `A`
                                                                                         occ = 4096 ) ) ).

  ENDMETHOD.

ENDCLASS.
