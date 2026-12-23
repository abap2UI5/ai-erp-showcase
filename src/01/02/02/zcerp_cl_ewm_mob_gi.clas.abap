"! Process "Goods issue" - the unplanned goods issue from a storage bin,
"! in four variants, each a process of its own in the menu:
"! <ul>
"! <li>GI_COST_CENTER: to a cost center - bin, product, quantity, cost center</li>
"! <li>GI_ORDER: to an order - bin, product, quantity, order</li>
"! <li>GI_SCRAP: scrapping - bin, product, quantity</li>
"! <li>GI_PRODUCTION: consumption for a manufacturing order - order,
"! component, quantity</li>
"! </ul>
"! The product is taken only when it is on the bin in exactly one stock
"! item; the quantity proposed is the quantity of that stock item, with
"! its unit - less is a partial issue and asked for, more is refused. The
"! cost center or order is captured as scanned or typed (kind ACCOUNT) and
"! checked by the posting.
"!
"! Set up per warehouse and process (z2ui5_if_mob_settings, on a system
"! the table zcerp_ewm_mob_par): ACCOUNT_CATEGORY, the account assignment
"! category of the posting - not set up: c_account_category; REASON, the
"! reason of the goods issue - not set up: none.
"!
"! The posting reads the stock of the bin again from the database and
"! issues only when the quantity is still there, so a posting that is
"! repeated after the stock left does not issue twice. Not covered: a
"! repeated partial issue while the bin still holds enough - that needs a
"! record of the posted attempt ids. Not covered either: serial numbers -
"! the posting refuses a serialized product, the stock report
"! (zcerp_cl_ewm_stk_app) issues it with its serial numbers.
"!
"! GI_PRODUCTION takes no bin: the manufacturing order is scanned first
"! (zcerp_cl_ewm_mob_gi_step_ord), its components are the items of its
"! production material requests, staged at the production supply area.
"! The product step takes a component that is staged and still to be
"! consumed - the first such item, when the order has several of the
"! product; the quantity proposed is the smaller of staged and still to be
"! consumed. The posting reads the components again and consumes for the
"! item of the production material request, from its bin.
"!
"! The backend is reached through zcerp_if_ewm_mob_gi_backend only; the
"! process is the product step itself (z2ui5_if_mob_step), as the step
"! needs the stock of the bin the process reads. Nothing of it has run on
"! an ERP system.
CLASS zcerp_cl_ewm_mob_gi DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step.

    CONSTANTS:
      "! the ids of the variants - each a process of its own
      BEGIN OF c_id,
        cost_center TYPE string VALUE `GI_COST_CENTER`,
        order       TYPE string VALUE `GI_ORDER`,
        scrap       TYPE string VALUE `GI_SCRAP`,
        production  TYPE string VALUE `GI_PRODUCTION`,
      END OF c_id.

    CONSTANTS:
      "! the account assignment category when none is set up. Cost center
      "! as the stock report posts it; order not confirmed on a system
      BEGIN OF c_account_category,
        cost_center TYPE string VALUE `CC`,
        order       TYPE string VALUE `OR`,
      END OF c_account_category.

    CONSTANTS:
      BEGIN OF c_step,
        source_bin TYPE string VALUE `SOURCE_BIN`,
        product    TYPE string VALUE `PRODUCT`,
        quantity   TYPE string VALUE `QUANTITY`,
        account    TYPE string VALUE `ACCOUNT`,
        order      TYPE string VALUE `ORDER`,
      END OF c_step.

    "! @parameter iv_id       | a value of c_id
    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_gi_backend (business-api)
    "! @parameter io_settings | where account assignment category and reason
    "!                          are set up - not supplied:
    "!                          zcerp_cl_ewm_mob_settings (the tables of the setup)
    METHODS constructor
      IMPORTING
        iv_id       TYPE string
        io_backend  TYPE REF TO zcerp_if_ewm_mob_gi_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

    "! GI_PRODUCTION: the components of a manufacturing order, read once
    "! per roundtrip.
    "! @parameter iv_fresh | abap_true: read again from the database
    "! @raising z2ui5_cx_mob_error | they could not be read
    METHODS components_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_order      TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_component
      RAISING
        z2ui5_cx_mob_error.

    "! The component a product is consumed from: the first item of the
    "! product that is staged and still to be consumed. Initial: none.
    CLASS-METHODS component_find
      IMPORTING
        it_component  TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_component
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gi_backend=>ty_s_component.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " what the context holds for the posting
      BEGIN OF ty_s_work,
        warehouse TYPE string,
        bin       TYPE string,
        product   TYPE string,
        quantity  TYPE zcerp_if_ewm_mob_gi_backend=>ty_quantity,
        unit      TYPE string,
        account   TYPE string,
      END OF ty_s_work.

    TYPES:
      " the stock items of a product on a bin, read once per roundtrip
      BEGIN OF ty_s_buffer,
        warehouse TYPE string,
        bin       TYPE string,
        product   TYPE string,
        t_item    TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_item,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    TYPES:
      " the components of a manufacturing order, read once per roundtrip
      BEGIN OF ty_s_order_buffer,
        warehouse   TYPE string,
        order       TYPE string,
        t_component TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_component,
      END OF ty_s_order_buffer.
    TYPES ty_t_order_buffer TYPE STANDARD TABLE OF ty_s_order_buffer WITH EMPTY KEY.

    DATA mv_id       TYPE string.
    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_gi_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer   TYPE ty_t_buffer.
    DATA mt_order    TYPE ty_t_order_buffer.

    " GI_PRODUCTION: the component of the product of the context - initial
    " when there is none
    METHODS component_of_context
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gi_backend=>ty_s_component
      RAISING
        z2ui5_cx_mob_error.

    METHODS product_on_token
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_production
      IMPORTING
        is_work       TYPE ty_s_work
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    " the stock items of a product on a bin; raises when they cannot be read
    METHODS items_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
        iv_product    TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    " the collected values; raises when one is missing or not a quantity
    METHODS work_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE ty_s_work
      RAISING
        z2ui5_cx_mob_error.

    " the collected value of an object - initial when there is none
    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    " the account assignment category of the posting
    METHODS account_category
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE string.

    " what the posting is to, for the worker
    METHODS target_text
      IMPORTING
        iv_account    TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_ewm_mob_gi_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_gi IMPLEMENTATION.

  METHOD constructor.

    mv_id = to_upper( iv_id ).
    IF mv_id <> c_id-cost_center AND mv_id <> c_id-order AND mv_id <> c_id-scrap AND mv_id <> c_id-production.
      mv_id = c_id-scrap.
    ENDIF.
    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_gi_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    IF mv_id = c_id-production.
      INSERT NEW zcerp_cl_ewm_mob_gi_step_ord( iv_id      = c_step-order
                                               io_process = me ) INTO TABLE mt_step.
      INSERT me INTO TABLE mt_step.
      INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                              iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                              it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                              iv_instruction = `Enter the quantity (&1 to consume)`
                                              io_proposal    = me ) INTO TABLE mt_step.
      RETURN.
    ENDIF.

    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_bin
                                            iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                            iv_instruction = `Scan the bin to take the stock from`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT me INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter the quantity (&1 on the bin)`
                                            io_proposal    = me ) INTO TABLE mt_step.
    CASE mv_id.
      WHEN c_id-cost_center.
        INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-account
                                                iv_object      = z2ui5_if_mob_types=>c_object-account
                                                it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-account ) )
                                                iv_instruction = `Scan or enter the cost center`
                                                iv_label       = `Cost center`
                                                io_proposal    = me ) INTO TABLE mt_step.
      WHEN c_id-order.
        INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-account
                                                iv_object      = z2ui5_if_mob_types=>c_object-account
                                                it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-account ) )
                                                iv_instruction = `Scan or enter the order`
                                                iv_label       = `Order`
                                                io_proposal    = me ) INTO TABLE mt_step.
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    DATA(lt_object) = VALUE z2ui5_if_mob_types=>ty_t_profile_object(
        ( object     = z2ui5_if_mob_types=>c_object-source_bin
          verify     = abap_true
          changeable = abap_true )
        ( object     = z2ui5_if_mob_types=>c_object-product
          verify     = abap_true
          changeable = abap_true )
        ( object     = z2ui5_if_mob_types=>c_object-quantity
          verify     = abap_true
          changeable = abap_true ) ).
    IF mv_id = c_id-production.
      DELETE lt_object WHERE object = z2ui5_if_mob_types=>c_object-source_bin.
    ENDIF.
    IF mv_id <> c_id-scrap.
      INSERT VALUE #( object     = z2ui5_if_mob_types=>c_object-account
                      verify     = abap_true
                      changeable = abap_true ) INTO TABLE lt_object.
    ENDIF.

    " the quantity may be less than on the bin: a partial issue
    result = VALUE #( id                = mv_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = SWITCH #( mv_id
                                                    WHEN c_id-cost_center THEN `Goods issue to cost center`
                                                    WHEN c_id-order       THEN `Goods issue to order`
                                                    WHEN c_id-production  THEN `Consumption for manufacturing order`
                                                    ELSE                       `Scrap` )
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = SWITCH #( mv_id
                                                    WHEN c_id-cost_center THEN 60
                                                    WHEN c_id-order       THEN 61
                                                    WHEN c_id-production  THEN 63
                                                    ELSE                       62 )
                      s_default_profile = VALUE #( t_object = lt_object ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: there is nothing to fetch, the worker brings it
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF iv_object <> z2ui5_if_mob_types=>c_object-quantity.
      " bin and account are captured; the product is the step of the process
      RETURN.
    ENDIF.

    IF mv_id = c_id-production.
      DATA(ls_component) = component_of_context( is_context ).
      IF ls_component IS NOT INITIAL.
        result-value = quantity_text( COND #( WHEN ls_component-staged < ls_component-open
                                              THEN ls_component-staged
                                              ELSE ls_component-open ) ).
        result-unit  = ls_component-unit.
      ENDIF.
      RETURN.
    ENDIF.

    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    DATA(lv_product) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    IF lv_bin IS INITIAL OR lv_product IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_item) = items_get( iv_warehouse = is_context-warehouse
                               iv_bin       = lv_bin
                               iv_product   = lv_product ).
    IF lines( lt_item ) <> 1.
      " the product step does not take such a product - nothing to propose
      RETURN.
    ENDIF.
    result-value = quantity_text( lt_item[ 1 ]-quantity ).
    result-unit  = lt_item[ 1 ]-unit.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    " no backend call: the flow asks on every scan
    result = VALUE #( id          = c_step-product
                      object      = z2ui5_if_mob_types=>c_object-product
                      instruction = `Scan the product`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    " DONE with the product number as the warehouse shows it when the
    " product is on the bin in exactly one stock item; ERROR when the bin
    " is not scanned yet, the product is not on it, or it is there in
    " several stock items (handling units, batches - this process has no
    " step to tell them apart)

    DATA(lv_product) = condense( is_token-value ).
    IF lv_product IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    IF mv_id = c_id-production.
      result = product_on_token( is_context = is_context
                                 iv_product = lv_product ).
      RETURN.
    ENDIF.

    DATA(lv_bin) = value_get( is_context = is_context
                              iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value.
    IF lv_bin IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Scan the bin first`.
      RETURN.
    ENDIF.

    DATA(lt_item) = items_get( iv_warehouse = is_context-warehouse
                               iv_bin       = lv_bin
                               iv_product   = lv_product ).
    CASE lines( lt_item ).
      WHEN 0.
        result-status  = z2ui5_if_mob_types=>c_step_status-error.
        result-message = |Product { lv_product } is not on bin { lv_bin }|.
      WHEN 1.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lt_item[ 1 ]-product.
      WHEN OTHERS.
        result-status  = z2ui5_if_mob_types=>c_step_status-error.
        result-message = |Product { lv_product } is on bin { lv_bin } in { lines( lt_item ) } stock items | &&
                         |(handling units or batches) - this process cannot tell them apart|.
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_document TYPE string.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_work) = work_get( is_context ).
    IF mv_id = c_id-production.
      result = post_production( ls_work ).
      RETURN.
    ENDIF.
    DATA(lv_quantity) = quantity_text( ls_work-quantity ).

    " read again from the database: what an earlier attempt of the same
    " work issued is gone from the bin
    DATA(lt_item) = items_get( iv_warehouse = ls_work-warehouse
                               iv_bin       = ls_work-bin
                               iv_product   = ls_work-product
                               iv_fresh     = abap_true ).
    IF lt_item IS INITIAL.
      result-is_error = abap_true.
      INSERT |Product { ls_work-product } is no longer on bin { ls_work-bin } - | &&
             |the goods issue may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF lines( lt_item ) > 1.
      result-is_error = abap_true.
      INSERT |Product { ls_work-product } is on bin { ls_work-bin } in { lines( lt_item ) } stock items - | &&
             |this process cannot tell them apart. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_item) = lt_item[ 1 ].
    DATA(lv_unit) = COND string( WHEN ls_work-unit IS INITIAL THEN ls_item-unit ELSE ls_work-unit ).
    IF to_upper( lv_unit ) <> to_upper( ls_item-unit ).
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the unit { ls_item-unit } of the stock - units are not converted. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_item-quantity < ls_work-quantity.
      result-is_error = abap_true.
      INSERT |Only { quantity_text( ls_item-quantity ) } { ls_item-unit } of product { ls_work-product } | &&
             |are left on bin { ls_work-bin }, { lv_quantity } were to be issued - | &&
             |the goods issue may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->issue( EXPORTING iv_warehouse = ls_work-warehouse
                                 iv_product   = ls_work-product
                                 is_issue     = VALUE #(
                                     guid_stock       = ls_item-guid_stock
                                     quantity         = ls_work-quantity
                                     unit             = ls_item-unit
                                     account_category = account_category( ls_work-warehouse )
                                     account          = ls_work-account
                                     reason           = mo_settings->get_parameter(
                                                            iv_warehouse = ls_work-warehouse
                                                            iv_process   = mv_id
                                                            iv_name      = z2ui5_if_mob_settings=>c_parameter-reason ) )
                       IMPORTING ev_document  = lv_document
                                 ev_is_error  = lv_is_error
                                 et_message   = lt_message ).
    result-is_error  = lv_is_error.
    result-t_message = lt_message.
    IF lv_is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |{ lv_quantity } { ls_item-unit } of product { ls_work-product } issued from bin { ls_work-bin }: | &&
           |{ target_text( ls_work-account ) } (warehouse document { lv_document })| INTO TABLE result-t_message.

    DATA(lv_group) = |Product { ls_work-product }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `From bin`
                                  value = ls_work-bin )
                                ( group = lv_group
                                  label = `Issued`
                                  value = lv_quantity
                                  unit  = ls_item-unit )
                                ( group = lv_group
                                  label = `To`
                                  value = target_text( ls_work-account ) )
                                ( group = lv_group
                                  label = `Warehouse document`
                                  value = lv_document ) ).

    " what is left on the bin, read after the commit
    TRY.
        DATA(lv_left) = REDUCE zcerp_if_ewm_mob_gi_backend=>ty_quantity(
                            INIT sum = CONV zcerp_if_ewm_mob_gi_backend=>ty_quantity( 0 )
                            FOR ls_left IN items_get( iv_warehouse = ls_work-warehouse
                                                      iv_bin       = ls_work-bin
                                                      iv_product   = ls_work-product
                                                      iv_fresh     = abap_true )
                            NEXT sum = sum + ls_left-quantity ).
        INSERT VALUE #( group = lv_group
                        label = `Left on bin`
                        value = quantity_text( lv_left )
                        unit  = ls_item-unit ) INTO TABLE result-t_display.
      CATCH z2ui5_cx_mob_error.
        " the posting is done - a failed read only costs the display
        RETURN.
    ENDTRY.

  ENDMETHOD.

  METHOD components_get.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_order) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( condense( iv_order ) ) ).

    IF iv_fresh = abap_false.
      READ TABLE mt_order INTO DATA(ls_buffer)
           WITH KEY warehouse = iv_warehouse
                    order     = lv_order.
      IF sy-subrc = 0.
        result = ls_buffer-t_component.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_components( EXPORTING iv_warehouse = iv_warehouse
                                           iv_order     = lv_order
                                 IMPORTING et_component = result
                                           ev_is_error  = lv_is_error
                                           et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |The components of order { lv_order } could not be read| ).
    ENDIF.

    DELETE mt_order WHERE warehouse = iv_warehouse AND order = lv_order.
    INSERT VALUE #( warehouse   = iv_warehouse
                    order       = lv_order
                    t_component = result ) INTO TABLE mt_order.

  ENDMETHOD.

  METHOD component_find.

    DATA(lv_product) = to_upper( condense( iv_product ) ).
    LOOP AT it_component INTO DATA(ls_component) WHERE product = lv_product.
      IF ls_component-staged > 0 AND ls_component-open > 0.
        result = ls_component.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD component_of_context.

    DATA(lv_order) = value_get( is_context = is_context
                                iv_object  = z2ui5_if_mob_types=>c_object-account )-value.
    DATA(lv_product) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    IF lv_order IS INITIAL OR lv_product IS INITIAL.
      RETURN.
    ENDIF.
    result = component_find( it_component = components_get( iv_warehouse = is_context-warehouse
                                                            iv_order     = lv_order )
                             iv_product   = lv_product ).

  ENDMETHOD.

  METHOD product_on_token.

    " DONE with the product number as the warehouse shows it when a
    " component of the product is staged and still to be consumed; ERROR
    " when the order is not scanned yet, has no such component, nothing of
    " it is staged or it is consumed completely

    DATA(lv_product) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_product ) ).
    DATA(lv_order) = value_get( is_context = is_context
                                iv_object  = z2ui5_if_mob_types=>c_object-account )-value.
    IF lv_order IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Scan the manufacturing order first`.
      RETURN.
    ENDIF.

    DATA(lt_component) = components_get( iv_warehouse = is_context-warehouse
                                         iv_order     = lv_order ).
    IF NOT line_exists( lt_component[ product = lv_product ] ).
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Product { lv_product } is no component of order { lv_order }|.
      RETURN.
    ENDIF.
    DATA(ls_component) = component_find( it_component = lt_component
                                         iv_product   = lv_product ).
    IF ls_component IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Component { lv_product } of order { lv_order } is not staged or consumed completely|.
      RETURN.
    ENDIF.

    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = ls_component-product.

  ENDMETHOD.

  METHOD post_production.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_quantity) = quantity_text( is_work-quantity ).

    " read again: what an earlier attempt consumed is no longer staged
    DATA(ls_component) = component_find( it_component = components_get( iv_warehouse = is_work-warehouse
                                                                        iv_order     = is_work-account
                                                                        iv_fresh     = abap_true )
                                         iv_product   = is_work-product ).
    IF ls_component IS INITIAL.
      result-is_error = abap_true.
      INSERT |Component { is_work-product } of order { is_work-account } is no longer staged or to be consumed - | &&
             |the consumption may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_unit) = COND string( WHEN is_work-unit IS INITIAL THEN ls_component-unit ELSE is_work-unit ).
    IF to_upper( lv_unit ) <> to_upper( ls_component-unit ).
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the unit { ls_component-unit } of the component - units are not converted. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_most) = COND zcerp_if_ewm_mob_gi_backend=>ty_quantity( WHEN ls_component-staged < ls_component-open
                                                                   THEN ls_component-staged
                                                                   ELSE ls_component-open ).
    IF is_work-quantity > lv_most.
      result-is_error = abap_true.
      INSERT |Only { quantity_text( lv_most ) } { ls_component-unit } of component { is_work-product } | &&
             |can be consumed, { lv_quantity } were to be - the consumption may be posted already. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->consume( EXPORTING iv_warehouse = is_work-warehouse
                                   is_component = ls_component
                                   iv_quantity  = is_work-quantity
                         IMPORTING ev_is_error  = lv_is_error
                                   et_message   = lt_message ).
    result-is_error  = lv_is_error.
    result-t_message = lt_message.
    IF lv_is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |{ lv_quantity } { ls_component-unit } of component { is_work-product } consumed from bin { ls_component-bin }: | &&
           |{ target_text( ls_component-order ) } (production material request { ls_component-request }, | &&
           |item { ls_component-item })| INTO TABLE result-t_message.

    DATA(lv_group) = |Order { ls_component-order }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Component`
                                  value = |{ ls_component-product } - item { ls_component-item }| )
                                ( group = lv_group
                                  label = `From bin`
                                  value = ls_component-bin )
                                ( group = lv_group
                                  label = `Consumed`
                                  value = lv_quantity
                                  unit  = ls_component-unit )
                                ( group = lv_group
                                  label = `Still to consume`
                                  value = quantity_text( ls_component-open - is_work-quantity )
                                  unit  = ls_component-unit )
                                ( group = lv_group
                                  label = `Left staged`
                                  value = quantity_text( ls_component-staged - is_work-quantity )
                                  unit  = ls_component-unit ) ).

  ENDMETHOD.

  METHOD items_get.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_bin)     = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_bin ) ).
    DATA(lv_product) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_product ) ).

    IF iv_fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer)
           WITH KEY warehouse = iv_warehouse
                    bin       = lv_bin
                    product   = lv_product.
      IF sy-subrc = 0.
        result = ls_buffer-t_item.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_items( EXPORTING iv_warehouse = iv_warehouse
                                      iv_bin       = iv_bin
                                      iv_product   = iv_product
                            IMPORTING et_item      = result
                                      ev_is_error  = lv_is_error
                                      et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |The stock of product { iv_product } on bin { iv_bin } could not be read| ).
    ENDIF.

    DELETE mt_buffer WHERE warehouse = iv_warehouse AND bin = lv_bin AND product = lv_product.
    INSERT VALUE #( warehouse = iv_warehouse
                    bin       = lv_bin
                    product   = lv_product
                    t_item    = result ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD work_get.

    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    result = VALUE #( warehouse = is_context-warehouse
                      bin       = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value )
                      product   = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-product )-value )
                      unit      = to_upper( condense( ls_quantity-unit ) )
                      account   = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-account )-value ) ).

    IF ( result-bin IS INITIAL AND mv_id <> c_id-production ) OR result-product IS INITIAL OR ls_quantity-value IS INITIAL
        OR ( mv_id <> c_id-scrap AND result-account IS INITIAL ).
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing posted`.
    ENDIF.
    IF mv_id = c_id-scrap.
      CLEAR result-account.
    ENDIF.

    TRY.
        result-quantity = condense( ls_quantity-value ).
      CATCH cx_sy_conversion_error INTO DATA(lx_conversion).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ ls_quantity-value } is not a quantity - nothing posted|
            previous = lx_conversion.
    ENDTRY.
    IF result-quantity <= 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |The quantity must be greater than zero - nothing posted|.
    ENDIF.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD account_category.

    IF mv_id = c_id-scrap.
      RETURN.
    ENDIF.
    result = to_upper( condense( mo_settings->get_parameter(
                                     iv_warehouse = iv_warehouse
                                     iv_process   = mv_id
                                     iv_name      = z2ui5_if_mob_settings=>c_parameter-account_category ) ) ).
    IF result IS INITIAL.
      result = COND #( WHEN mv_id = c_id-order
                       THEN c_account_category-order
                       ELSE c_account_category-cost_center ).
    ENDIF.

  ENDMETHOD.

  METHOD target_text.

    result = SWITCH #( mv_id
                       WHEN c_id-cost_center THEN |cost center { iv_account }|
                       WHEN c_id-order       THEN |order { iv_account }|
                       WHEN c_id-production  THEN |manufacturing order { iv_account }|
                       ELSE                       `scrapped` ).

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = iv_quantity
                                                                          sep_decimal = '.' ).

  ENDMETHOD.

ENDCLASS.
