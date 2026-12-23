"! <p class="shorttext synchronized" lang="en">Internal orders - live source</p>
"!
"! Reads the internal orders of a controlling area through business-api
"! (zabaputil_if_bus_co_order: read_list, read for the dates and the
"! status of each, read_budget, read_costs - BPGE and COEP), the cost
"! centers and cost elements (zabaputil_if_bus_co_cctr), and creates an
"! order (zabaputil_if_bus_co_order=>create - BAPI_INTERNALORDER_CREATE,
"! as KO01 does). Not confirmed on a system.
CLASS zcerp_cl_co_order_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_co_order_source.

    CONSTANTS:
      "! The value types of COEP and BPGE the source reads
      BEGIN OF cs_value_type,
        plan       TYPE string VALUE `01`,
        actual     TYPE string VALUE `04`,
        commitment TYPE string VALUE `22`,
        budget     TYPE string VALUE `41`,
      END OF cs_value_type.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " The fields of a new order, named like those of BAPI2075_7
    TYPES:
      BEGIN OF ty_s_bapi_new,
        order_type       TYPE c LENGTH 4,
        order_name       TYPE c LENGTH 40,
        co_area          TYPE c LENGTH 4,
        comp_code        TYPE c LENGTH 4,
        respcctr         TYPE c LENGTH 10,
        date_work_begins TYPE d,
        date_work_ends   TYPE d,
        estimated_costs  TYPE p LENGTH 12 DECIMALS 4,
      END OF ty_s_bapi_new.

ENDCLASS.


CLASS zcerp_cl_co_order_source_live IMPLEMENTATION.

  METHOD zcerp_if_co_order_source~orders_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: orders, messages.

    DATA(lo_order) = zabaputil_cl_bus_factory=>co_order( ).
    lo_order->read_list(
        EXPORTING it_kokrs    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = area ) )
                  it_autyp    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = `01` ) )
        IMPORTING et_aufk     = DATA(lt_aufk)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_aufk IS INITIAL.
      RETURN.
    ENDIF.

    " the dates of the work and the status are in the master data of each
    LOOP AT lt_aufk INTO DATA(ls_aufk).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_aufk-aufnr ) INTO TABLE lt_aufnr.
      lo_order->read( EXPORTING iv_aufnr         = ls_aufk-aufnr
                      IMPORTING es_master_data   = DATA(ls_master)
                                et_system_status = DATA(lt_status)
                                ev_is_error      = lv_error
                                et_bapiret       = lt_bapiret ).
      IF lv_error = abap_true.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      " the last status of the life of the order says where it stands
      DATA(ls_status) = VALUE #( lt_status[ lines( lt_status ) ] OPTIONAL ).
      INSERT VALUE #( order           = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                      order_type      = condense( ls_aufk-auart )
                      text            = condense( ls_aufk-ktext )
                      cost_center     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-kostv )
                      status          = condense( ls_status-sy_st_text )
                      status_text     = condense( ls_status-sy_st_dscr )
                      entered         = ls_aufk-erdat
                      release_plan    = ls_aufk-pdat1
                      release         = ls_aufk-idat1
                      work_begin      = ls_master-date_work_begins
                      work_end        = ls_master-date_work_ends
                      completion_plan = ls_aufk-pdat2
                      completion      = ls_aufk-idat2
                      close_plan      = ls_aufk-pdat3
                      close           = ls_aufk-idat3
                      currency        = condense( ls_aufk-waers ) ) INTO TABLE orders.
    ENDLOOP.

    lo_order->read_budget( EXPORTING it_aufnr    = lt_aufnr
                           IMPORTING et_bpge     = DATA(lt_bpge)
                                     ev_is_error = lv_error
                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_order->read_costs(
        EXPORTING it_aufnr    = lt_aufnr
                  it_wrttp    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                    sign = `I` option = `EQ` ( low = cs_value_type-plan )
                                                             ( low = cs_value_type-actual )
                                                             ( low = cs_value_type-commitment ) )
        IMPORTING et_coep     = DATA(lt_coep)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
      DATA(lv_objnr) = |OR{ zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = <ls_order>-order
                                                                           iv_length = 12 ) }|.
      LOOP AT lt_bpge INTO DATA(ls_bpge) WHERE objnr = lv_objnr AND wrttp = cs_value_type-budget.
        <ls_order>-budget = <ls_order>-budget + ls_bpge-wtges.
      ENDLOOP.
      LOOP AT lt_coep INTO DATA(ls_coep) WHERE objnr = lv_objnr.
        CASE ls_coep-wrttp.
          WHEN cs_value_type-plan.
            <ls_order>-plan = <ls_order>-plan + ls_coep-wkgbtr.
          WHEN cs_value_type-actual.
            <ls_order>-actual = <ls_order>-actual + ls_coep-wkgbtr.
          WHEN cs_value_type-commitment.
            <ls_order>-commitment = <ls_order>-commitment + ls_coep-wkgbtr.
        ENDCASE.
      ENDLOOP.
    ENDLOOP.
    SORT orders BY order.

  ENDMETHOD.

  METHOD zcerp_if_co_order_source~costs_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: costs, messages.

    zabaputil_cl_bus_factory=>co_order( )->read_costs(
        EXPORTING it_aufnr    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                    ( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in(
                                                                         iv_value  = order
                                                                         iv_length = 12 ) ) )
                  it_wrttp    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                    sign = `I` option = `EQ` ( low = cs_value_type-actual )
                                                             ( low = cs_value_type-commitment ) )
        IMPORTING et_coep     = DATA(lt_coep)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the names of the cost elements - without them the numbers only
    zabaputil_cl_bus_factory=>co_cctr( )->read_cost_elements_list( EXPORTING iv_kokrs    = area
                                                                   IMPORTING et_csku     = DATA(lt_csku)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      CLEAR lt_csku.
    ENDIF.

    LOOP AT lt_coep INTO DATA(ls_coep).
      DATA(lv_kstar) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_coep-kstar ).
      DATA(lv_element) = ``.
      LOOP AT lt_csku INTO DATA(ls_csku).
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_csku-kstar ) = lv_kstar.
          lv_element = condense( ls_csku-ktext ).
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( date         = ls_coep-budat
                      commitment   = xsdbool( ls_coep-wrttp = cs_value_type-commitment )
                      cost_element = lv_kstar
                      element_text = lv_element
                      text         = condense( ls_coep-sgtxt )
                      value        = ls_coep-wkgbtr ) INTO TABLE costs.
    ENDLOOP.
    SORT costs BY date commitment.

  ENDMETHOD.

  METHOD zcerp_if_co_order_source~cost_centers_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: cost_centers, messages.

    zabaputil_cl_bus_factory=>co_cctr( )->read_list(
        EXPORTING it_kokrs    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = area ) )
        IMPORTING et_csks     = DATA(lt_csks)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_csks INTO DATA(ls_csks).
      INSERT VALUE #( cost_center = zabaputil_cl_util_util_context=>conv_alpha_out( ls_csks-kostl )
                      text        = condense( ls_csks-ktext ) ) INTO TABLE cost_centers.
    ENDLOOP.
    SORT cost_centers BY cost_center.

  ENDMETHOD.

  METHOD zcerp_if_co_order_source~create.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_aufnr   TYPE string.

    CLEAR: order, messages, is_error.

    DATA(ls_new) = VALUE ty_s_bapi_new(
        order_type       = to_upper( condense( new-order_type ) )
        order_name       = new-text
        co_area          = to_upper( condense( area ) )
        comp_code        = to_upper( condense( new-company_code ) )
        respcctr         = COND #( WHEN new-cost_center IS NOT INITIAL
                                   THEN zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( condense( new-cost_center ) ) ) )
        date_work_begins = new-work_begin
        date_work_ends   = new-work_end
        estimated_costs  = new-estimated ).

    zabaputil_cl_bus_factory=>co_order( )->create( EXPORTING is_master_data = ls_new
                                                             iv_testrun     = testrun
                                                             iv_commit      = abap_true
                                                   IMPORTING ev_aufnr       = lv_aufnr
                                                             ev_is_error    = is_error
                                                             et_bapiret     = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_t( lt_bapiret ).
    IF is_error = abap_false AND lv_aufnr IS NOT INITIAL.
      order = zabaputil_cl_util_util_context=>conv_alpha_out( lv_aufnr ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
