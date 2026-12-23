" Stages, board and charts of the order processing under ABAP Unit - on
" rows written here, without a source.

CLASS ltcl_pipe DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS stages      FOR TESTING RAISING cx_static_check.
    METHODS values      FOR TESTING RAISING cx_static_check.
    METHODS board       FOR TESTING RAISING cx_static_check.
    METHODS moves       FOR TESTING RAISING cx_static_check.
    METHODS charts      FOR TESTING RAISING cx_static_check.
    METHODS quotations  FOR TESTING RAISING cx_static_check.

    METHODS documents
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_pipe_source=>ty_t_document.
    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_pipe_source=>ty_t_item.

ENDCLASS.


CLASS ltcl_pipe IMPLEMENTATION.

  METHOD documents.

    result = VALUE #( currency = `EUR` doc_type = `TA`
                      ( document = `1` kind = `C` customer_name = `Customer A` net_value = 1000 created_on = '20261201' )
                      ( document = `2` kind = `C` customer_name = `Customer B` net_value = 300  created_on = '20261120'
                        reference = `20` )
                      ( document = `3` kind = `C` customer_name = `Customer A` net_value = 200  created_on = '20261203' )
                      ( document = `4` kind = `C` customer_name = `Customer C` net_value = 100  created_on = '20261202' )
                      ( document = `20` kind = `B` customer_name = `Customer B` net_value = 400 status = `C` )
                      ( document = `21` kind = `B` customer_name = `Customer C` net_value = 900 status = `A` ) ).

  ENDMETHOD.

  METHOD items.

    " 1 invoiced, 2 delivered in part without goods issue, 3 open, 4 issued
    result = VALUE #( unit = `ST`
                      ( document = `1` item = `10` quantity = 10 net_value = 1000 delivered = 10 issued = 10 invoiced = 10 )
                      ( document = `2` item = `10` quantity = 4  net_value = 200  delivered = 4 )
                      ( document = `2` item = `20` quantity = 2  net_value = 100 )
                      ( document = `3` item = `10` quantity = 1  net_value = 200 )
                      ( document = `4` item = `10` quantity = 5  net_value = 100  delivered = 5 issued = 5 ) ).

  ENDMETHOD.

  METHOD stages.

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-billed
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `1` items = items( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-picking
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `2` items = items( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-open
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `3` items = items( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-shipped
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `4` items = items( ) ) ).

  ENDMETHOD.

  METHOD values.

    DATA(ls_values) = zcerp_cl_sd_pipe=>values_of( items( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1600
                                        act = ls_values-ordered ).
    cl_abap_unit_assert=>assert_equals( exp = 1000
                                        act = ls_values-invoiced ).
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = ls_values-shipped ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = ls_values-picking ).
    cl_abap_unit_assert=>assert_equals( exp = 300
                                        act = ls_values-open ).
    " the bridge ends where the invoiced value is
    DATA(lt_step) = zcerp_cl_sd_pipe=>bridge_steps( ls_values ).
    DATA(lv_end) = ls_values-ordered.
    LOOP AT lt_step INTO DATA(ls_step).
      lv_end = lv_end + ls_step-value.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = ls_values-invoiced
                                        act = lv_end ).

  ENDMETHOD.

  METHOD board.

    DATA(lt_card) = zcerp_cl_sd_pipe=>cards( documents  = documents( )
                                             items      = items( )
                                             deliveries = VALUE #( ( document = `1` delivery = `80` goods_issue = abap_true
                                                                     invoice = `90` ) )
                                             today      = '20261204' ).
    " the orders only, the oldest first
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_card ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_card[ 1 ]-key ).
    " order 2 is in picking for 14 days: late
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-warning
                                        act = lt_card[ key = `2` ]-state ).
    cl_abap_unit_assert=>assert_true( lt_card[ key = `1` ]-disabled ).
    cl_abap_unit_assert=>assert_true( xsdbool( lt_card[ key = `1` ]-text CS `Inv. 90` ) ).

    DATA(lt_column) = zcerp_cl_sd_pipe=>columns( cards     = lt_card
                                                 documents = documents( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1 order, 1.000,00 EUR`
                                        act = lt_column[ key = zcerp_cl_sd_pipe=>cs_stage-billed ]-info ).

  ENDMETHOD.

  METHOD moves.

    cl_abap_unit_assert=>assert_equals( exp = `DELIVERY`
                                        act = zcerp_cl_sd_pipe=>move_action( from = zcerp_cl_sd_pipe=>cs_stage-open
                                                                             to   = zcerp_cl_sd_pipe=>cs_stage-picking ) ).
    cl_abap_unit_assert=>assert_equals( exp = `GOODS_ISSUE`
                                        act = zcerp_cl_sd_pipe=>move_action( from = zcerp_cl_sd_pipe=>cs_stage-picking
                                                                             to   = zcerp_cl_sd_pipe=>cs_stage-shipped ) ).
    cl_abap_unit_assert=>assert_equals( exp = `INVOICE`
                                        act = zcerp_cl_sd_pipe=>move_action( from = zcerp_cl_sd_pipe=>cs_stage-shipped
                                                                             to   = zcerp_cl_sd_pipe=>cs_stage-billed ) ).
    zcerp_cl_sd_pipe=>move_action( EXPORTING from    = zcerp_cl_sd_pipe=>cs_stage-picking
                                             to      = zcerp_cl_sd_pipe=>cs_stage-billed
                                   IMPORTING message = DATA(lv_message)
                                   RECEIVING result  = DATA(lv_action) ).
    cl_abap_unit_assert=>assert_initial( lv_action ).
    cl_abap_unit_assert=>assert_not_initial( lv_message ).
    zcerp_cl_sd_pipe=>move_action( EXPORTING from    = zcerp_cl_sd_pipe=>cs_stage-shipped
                                             to      = zcerp_cl_sd_pipe=>cs_stage-picking
                                   IMPORTING message = lv_message
                                   RECEIVING result  = lv_action ).
    cl_abap_unit_assert=>assert_initial( lv_action ).
    cl_abap_unit_assert=>assert_not_initial( lv_message ).

  ENDMETHOD.

  METHOD charts.

    DATA(lt_funnel) = zcerp_cl_sd_pipe=>funnel_steps( documents = documents( )
                                                      values    = zcerp_cl_sd_pipe=>values_of( items( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_funnel ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1300
                                        act = lt_funnel[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 1100
                                        act = lt_funnel[ 3 ]-value ).

    DATA(lt_customer) = zcerp_cl_sd_pipe=>by_customer( documents( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_customer ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer A`
                                        act = lt_customer[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = 1200
                                        act = lt_customer[ 1 ]-value ).

    DATA(lt_material) = zcerp_cl_sd_pipe=>by_material( items( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_material ) ).

  ENDMETHOD.

  METHOD quotations.

    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = zcerp_cl_sd_pipe=>quote_rate( documents( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12.480,50`
                                        act = zcerp_cl_sd_pipe=>amount_text( '12480.5' ) ).

  ENDMETHOD.

ENDCLASS.
