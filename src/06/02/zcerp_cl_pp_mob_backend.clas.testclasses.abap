" The backend of the PP scanner process under ABAP Unit, against the mock of
" business-api: the sample orders of plant 1000 (1000101 released, 1000102
" created, 1000105 completed technically) and, added by the test, handling
" units packed for them - the sample has none.

CLASS ltcl_backend DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_hu       TYPE string VALUE `340063810000009001`.
    CONSTANTS c_hu_inner TYPE string VALUE `340063810000009002`.
    CONSTANTS c_hu_plan  TYPE string VALUE `340063810000009003`.
    " a handling unit of the sample delivery 80012007
    CONSTANTS c_hu_dlv   TYPE string VALUE `112345678000000200`.

    DATA mo_cut     TYPE REF TO zcerp_cl_pp_mob_backend.
    DATA mo_backend TYPE REF TO z2ui5_if_mob_pp_backend.

    METHODS setup.
    METHODS hu_read            FOR TESTING RAISING cx_static_check.
    METHODS order_exists       FOR TESTING RAISING cx_static_check.
    METHODS confirm_and_receive FOR TESTING RAISING cx_static_check.
    METHODS posted_twice       FOR TESTING RAISING cx_static_check.
    METHODS refused            FOR TESTING RAISING cx_static_check.
    METHODS receipt_refused    FOR TESTING RAISING cx_static_check.
    METHODS lookup             FOR TESTING RAISING cx_static_check.

    " a handling unit packed for an order into the sample data
    METHODS hu_add
      IMPORTING
        iv_hu    TYPE string
        iv_venum TYPE string
        iv_aufnr TYPE string
        iv_uevel TYPE string OPTIONAL.

    METHODS confirmations
      IMPORTING
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE i.

ENDCLASS.


CLASS ltcl_backend IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    hu_add( iv_hu    = c_hu
            iv_venum = `9900000001`
            iv_aufnr = `000001000101` ).
    hu_add( iv_hu    = c_hu_inner
            iv_venum = `9900000002`
            iv_aufnr = `000001000101`
            iv_uevel = `9900000001` ).
    hu_add( iv_hu    = c_hu_plan
            iv_venum = `9900000003`
            iv_aufnr = `000001000102` ).
    mo_cut = NEW zcerp_cl_pp_mob_backend( ).
    mo_backend = mo_cut.

  ENDMETHOD.

  METHOD hu_add.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    INSERT VALUE #( venum    = iv_venum
                    exidv    = iv_hu
                    werks    = `1000`
                    lgort    = `0001`
                    vhilm    = `PK-PALLET`
                    vpobj    = zcerp_cl_pp_mob_backend=>c_packing_object
                    vpobjkey = iv_aufnr
                    uevel    = iv_uevel ) INTO TABLE ls_sd-t_vekp.
    INSERT VALUE #( venum = iv_venum
                    vepos = 1
                    velin = `1`
                    matnr = `P-100`
                    vemng = 10
                    vemeh = `PC`
                    werks = `1000`
                    lgort = `0001` ) INTO TABLE ls_sd-t_vepo.
    zabaputil_cl_bus_mock=>sd_set( ls_sd ).

  ENDMETHOD.

  METHOD confirmations.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_afru INTO DATA(ls_afru) WHERE stokz IS INITIAL AND stzhl IS INITIAL.
      IF condense( ls_afru-ltxa1 ) = |HU { iv_hu }|.
        result = result + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD hu_read.

    DATA(ls_hu) = mo_backend->hu_read( c_hu ).
    cl_abap_unit_assert=>assert_equals( exp = c_hu
                                        act = ls_hu-hu ).
    cl_abap_unit_assert=>assert_true( ls_hu-top_level ).
    cl_abap_unit_assert=>assert_equals( exp = `1000101`
                                        act = ls_hu-order ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_hu-product ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = ls_hu-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_hu-unit ).
    cl_abap_unit_assert=>assert_false( ls_hu-confirmed ).
    cl_abap_unit_assert=>assert_false( ls_hu-received ).

    " with the leading zeros of the label
    cl_abap_unit_assert=>assert_equals( exp = c_hu
                                        act = mo_backend->hu_read( |00{ c_hu }| )-hu ).

    " packed into another one
    cl_abap_unit_assert=>assert_false( mo_backend->hu_read( c_hu_inner )-top_level ).

    " a handling unit of a delivery: no order
    ls_hu = mo_backend->hu_read( c_hu_dlv ).
    cl_abap_unit_assert=>assert_equals( exp = c_hu_dlv
                                        act = ls_hu-hu ).
    cl_abap_unit_assert=>assert_initial( ls_hu-order ).

    " not known
    cl_abap_unit_assert=>assert_initial( mo_backend->hu_read( `4711` ) ).

  ENDMETHOD.

  METHOD order_exists.

    cl_abap_unit_assert=>assert_true( mo_backend->order_exists( `1000101` ) ).
    " created, not released
    cl_abap_unit_assert=>assert_false( mo_backend->order_exists( `1000102` ) ).
    " completed technically
    cl_abap_unit_assert=>assert_false( mo_backend->order_exists( `1000105` ) ).
    cl_abap_unit_assert=>assert_false( mo_backend->order_exists( `4711` ) ).
    cl_abap_unit_assert=>assert_false( mo_backend->order_exists( `` ) ).

  ENDMETHOD.

  METHOD confirm_and_receive.

    DATA(lv_confirmation) = mo_backend->confirm( iv_hu      = c_hu
                                                 iv_attempt = `ATTEMPT-1` ).
    cl_abap_unit_assert=>assert_not_initial( lv_confirmation ).
    DATA(ls_hu) = mo_backend->hu_read( c_hu ).
    cl_abap_unit_assert=>assert_true( ls_hu-confirmed ).
    cl_abap_unit_assert=>assert_false( ls_hu-received ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = confirmations( c_hu ) ).

    DATA(lv_receipt) = mo_backend->goods_receipt( iv_hu      = c_hu
                                                  iv_attempt = `ATTEMPT-1` ).
    cl_abap_unit_assert=>assert_equals( exp = `to storage location 0001`
                                        act = lv_receipt ).
    ls_hu = mo_backend->hu_read( c_hu ).
    cl_abap_unit_assert=>assert_true( ls_hu-confirmed ).
    cl_abap_unit_assert=>assert_true( ls_hu-received ).
    " the order has received a third pallet
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zabaputil_cl_bus_mock=>pp_get( )-t_hu_rec ) ).

  ENDMETHOD.

  METHOD posted_twice.

    DATA(lv_confirmation) = mo_backend->confirm( iv_hu      = c_hu
                                                 iv_attempt = `ATTEMPT-1` ).
    DATA(lv_receipt) = mo_backend->goods_receipt( iv_hu      = c_hu
                                                  iv_attempt = `ATTEMPT-1` ).

    " the same attempt again - and another one: nothing is posted twice, the
    " postings answer with what is there
    cl_abap_unit_assert=>assert_equals( exp = lv_confirmation
                                        act = mo_backend->confirm( iv_hu      = c_hu
                                                                   iv_attempt = `ATTEMPT-1` ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_confirmation
                                        act = mo_backend->confirm( iv_hu      = c_hu
                                                                   iv_attempt = `ATTEMPT-2` ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_receipt
                                        act = mo_backend->goods_receipt( iv_hu      = c_hu
                                                                         iv_attempt = `ATTEMPT-1` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = confirmations( c_hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zabaputil_cl_bus_mock=>pp_get( )-t_hu_rec ) ).

  ENDMETHOD.

  METHOD refused.

    DATA(lt_hu) = VALUE string_table( ( `4711` ) ( c_hu_dlv ) ).
    LOOP AT lt_hu INTO DATA(lv_hu).
      TRY.
          mo_backend->confirm( iv_hu      = lv_hu
                               iv_attempt = `ATTEMPT-1` ).
          cl_abap_unit_assert=>fail( |{ lv_hu } is confirmed| ).
        CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
          cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
      ENDTRY.
      TRY.
          mo_backend->goods_receipt( iv_hu      = lv_hu
                                     iv_attempt = `ATTEMPT-1` ).
          cl_abap_unit_assert=>fail( |{ lv_hu } is received| ).
        CATCH z2ui5_cx_mob_error INTO lx_error.
          cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
      ENDTRY.
    ENDLOOP.

    " an order that is not released: the system refuses, nothing is posted
    TRY.
        mo_backend->confirm( iv_hu      = c_hu_plan
                             iv_attempt = `ATTEMPT-1` ).
        cl_abap_unit_assert=>fail( `an order that is not released is confirmed` ).
      CATCH z2ui5_cx_mob_error INTO lx_error.
        cl_abap_unit_assert=>assert_char_cp( exp = `*not released*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = confirmations( c_hu_plan ) ).

  ENDMETHOD.

  METHOD receipt_refused.

    " the goods receipt of an order that is not released fails - nothing
    " is received, the handling unit stays open
    TRY.
        mo_backend->goods_receipt( iv_hu      = c_hu_plan
                                   iv_attempt = `ATTEMPT-1` ).
        cl_abap_unit_assert=>fail( `an order that is not released receives` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_false( mo_backend->hu_read( c_hu_plan )-received ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( zabaputil_cl_bus_mock=>pp_get( )-t_hu_rec ) ).

  ENDMETHOD.

  METHOD lookup.

    DATA(lt_found) = mo_cut->find_hus( VALUE #( ( c_hu ) ( `4711` ) ( c_hu_dlv ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( c_hu ) ( c_hu_dlv ) )
                                        act = lt_found ).

    " packed for an order and not received - the outer ones only
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( c_hu ) ( c_hu_plan ) )
                                        act = mo_cut->find_order_hus( 5 ) ).
    mo_backend->confirm( iv_hu      = c_hu
                         iv_attempt = `ATTEMPT-1` ).
    mo_backend->goods_receipt( iv_hu      = c_hu
                               iv_attempt = `ATTEMPT-1` ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( c_hu_plan ) )
                                        act = mo_cut->find_order_hus( 5 ) ).

  ENDMETHOD.

ENDCLASS.
