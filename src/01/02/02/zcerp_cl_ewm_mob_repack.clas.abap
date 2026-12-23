"! Process "Repack" - moves a quantity of a product from one handling unit
"! into another (replaces the packing station app). The worker scans the
"! source handling unit, the product, the quantity and the destination
"! handling unit.
"! <ul>
"! <li>the product is taken only when it is in the source handling unit
"! (zcerp_cl_ewm_mob_rp_step_prod)</li>
"! <li>the quantity proposed is the quantity of the product in the source
"! handling unit, with its unit; less is a partial repack and asked for,
"! more is refused</li>
"! <li>the handling units are read once per roundtrip
"! (zcerp_cl_ewm_mob_rp_stock) - the app creates the process anew every
"! roundtrip</li>
"! </ul>
"! The posting locks both handling units, reads the source handling unit
"! again from the database and repacks only when the quantity is still
"! there, so a posting that is repeated after the stock left does not
"! repack twice. Not covered: a repeated partial repack while the source
"! still holds enough - that needs a record of the posted attempt ids.
"! The backend is reached through zcerp_if_ewm_mob_rp_backend only. Nothing of
"! it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_repack DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.

    CONSTANTS:
      BEGIN OF c_step,
        source_hu TYPE string VALUE `SOURCE_HU`,
        product   TYPE string VALUE `PRODUCT`,
        quantity  TYPE string VALUE `QUANTITY`,
        dest_hu   TYPE string VALUE `DEST_HU`,
      END OF c_step.

    "! @parameter io_backend | the warehouse - not supplied:
    "!                         zcerp_cl_ewm_mob_rp_backend (business-api)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_rp_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " what the context holds for the posting
      BEGIN OF ty_s_work,
        warehouse TYPE string,
        source_hu TYPE string,
        product   TYPE string,
        quantity  TYPE zcerp_if_ewm_mob_rp_backend=>ty_quantity,
        unit      TYPE string,
        dest_hu   TYPE string,
      END OF ty_s_work.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_rp_backend.
    DATA mo_stock   TYPE REF TO zcerp_cl_ewm_mob_rp_stock.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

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

    " the posting while both handling units are locked
    METHODS post_locked
      IMPORTING
        is_work       TYPE ty_s_work
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    " the contents of a handling unit as display lines
    METHODS display_hu
      IMPORTING
        iv_warehouse  TYPE string
        iv_hu         TYPE string
        iv_group      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_repack IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_rp_backend( ).
    ENDIF.
    mo_stock = NEW #( mo_backend ).

    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_hu
                                            iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                            iv_instruction = `Scan the handling unit to take the stock from`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW zcerp_cl_ewm_mob_rp_step_prod( iv_id    = c_step-product
                                             io_stock = mo_stock ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter the quantity (&1 in the handling unit)`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_hu
                                            iv_object      = z2ui5_if_mob_types=>c_object-dest_hu
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                            iv_instruction = `Scan the handling unit to pack into`
                                            io_proposal    = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    " the quantity may be less than in the handling unit: a partial repack
    result = VALUE #( id                = `REPACK`
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Repack`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 50
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = z2ui5_if_mob_types=>c_object-source_hu
                                                         verify     = abap_true
                                                         changeable = abap_true )
                                                       ( object     = z2ui5_if_mob_types=>c_object-product
                                                         verify     = abap_true
                                                         changeable = abap_true )
                                                       ( object     = z2ui5_if_mob_types=>c_object-quantity
                                                         verify     = abap_true
                                                         changeable = abap_true )
                                                       ( object     = z2ui5_if_mob_types=>c_object-dest_hu
                                                         verify     = abap_true
                                                         changeable = abap_true ) ) ) ).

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
      " source and destination handling unit are captured; the product
      " has a step of its own
      RETURN.
    ENDIF.

    DATA(lv_hu) = value_get( is_context = is_context
                             iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value.
    DATA(lv_product) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    IF lv_hu IS INITIAL OR lv_product IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_item) = mo_stock->find_product( iv_warehouse = is_context-warehouse
                                            iv_hu        = lv_hu
                                            iv_product   = lv_product ).
    IF lines( lt_item ) <> 1.
      " the product step does not take such a product - nothing to propose
      RETURN.
    ENDIF.
    result-value = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = lt_item[ 1 ]-quantity sep_decimal = '.' ).
    result-unit  = lt_item[ 1 ]-unit.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_work) = work_get( is_context ).

    IF to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_work-source_hu ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_work-dest_hu ) ).
      result-is_error = abap_true.
      INSERT |Source and destination are the same handling unit { ls_work-source_hu } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->lock( EXPORTING iv_warehouse = ls_work-warehouse
                                iv_hu        = ls_work-source_hu
                      IMPORTING ev_is_error  = lv_is_error
                                et_message   = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error  = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    mo_backend->lock( EXPORTING iv_warehouse = ls_work-warehouse
                                iv_hu        = ls_work-dest_hu
                      IMPORTING ev_is_error  = lv_is_error
                                et_message   = lt_message ).
    IF lv_is_error = abap_true.
      mo_backend->unlock( iv_warehouse = ls_work-warehouse
                          iv_hu        = ls_work-source_hu ).
      result-is_error  = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    TRY.
        result = post_locked( ls_work ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        " the locks never outlive the posting
        mo_backend->unlock( iv_warehouse = ls_work-warehouse
                            iv_hu        = ls_work-dest_hu ).
        mo_backend->unlock( iv_warehouse = ls_work-warehouse
                            iv_hu        = ls_work-source_hu ).
        RAISE EXCEPTION lx_error.
    ENDTRY.

    mo_backend->unlock( iv_warehouse = ls_work-warehouse
                        iv_hu        = ls_work-dest_hu ).
    mo_backend->unlock( iv_warehouse = ls_work-warehouse
                        iv_hu        = ls_work-source_hu ).

    IF result-is_error = abap_false.
      " what both handling units hold now, read after the commit
      INSERT LINES OF display_hu( iv_warehouse = ls_work-warehouse
                                  iv_hu        = ls_work-source_hu
                                  iv_group     = |Source handling unit { ls_work-source_hu }| ) INTO TABLE result-t_display.
      INSERT LINES OF display_hu( iv_warehouse = ls_work-warehouse
                                  iv_hu        = ls_work-dest_hu
                                  iv_group     = |Destination handling unit { ls_work-dest_hu }| ) INTO TABLE result-t_display.
    ENDIF.

  ENDMETHOD.

  METHOD post_locked.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_quantity) = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = is_work-quantity sep_decimal = '.' ).

    " read again from the database: what an earlier attempt of the same
    " work repacked is gone from the source handling unit
    DATA(lt_item) = mo_stock->find_product( iv_warehouse = is_work-warehouse
                                            iv_hu        = is_work-source_hu
                                            iv_product   = is_work-product
                                            iv_fresh     = abap_true ).
    IF lt_item IS INITIAL.
      result-is_error = abap_true.
      INSERT |Product { is_work-product } is no longer in handling unit { is_work-source_hu } - | &&
             |the repack may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF lines( lt_item ) > 1.
      result-is_error = abap_true.
      INSERT |Product { is_work-product } is in handling unit { is_work-source_hu } in { lines( lt_item ) } stock items - | &&
             |this process cannot tell them apart. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    DATA(ls_item) = lt_item[ 1 ].
    DATA(lv_unit) = COND string( WHEN is_work-unit IS INITIAL THEN ls_item-unit ELSE is_work-unit ).
    IF to_upper( lv_unit ) <> to_upper( ls_item-unit ).
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the unit { ls_item-unit } of the stock - units are not converted. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_item-quantity < is_work-quantity.
      result-is_error = abap_true.
      INSERT |Only { zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_item-quantity sep_decimal = '.' ) } { ls_item-unit } of product { is_work-product } | &&
             |are left in handling unit { is_work-source_hu }, { lv_quantity } were to be repacked - | &&
             |the repack may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->repack( EXPORTING iv_warehouse  = is_work-warehouse
                                  iv_source_hu  = is_work-source_hu
                                  iv_dest_hu    = is_work-dest_hu
                                  iv_guid_stock = ls_item-guid_stock
                                  iv_quantity   = is_work-quantity
                                  iv_unit       = ls_item-unit
                        IMPORTING ev_is_error   = lv_is_error
                                  et_message    = lt_message ).
    result-is_error  = lv_is_error.
    result-t_message = lt_message.
    IF lv_is_error = abap_true.
      RETURN.
    ENDIF.

    INSERT |{ lv_quantity } { ls_item-unit } of product { is_work-product } repacked from { is_work-source_hu } to { is_work-dest_hu }|
           INTO TABLE result-t_message.

  ENDMETHOD.

  METHOD display_hu.

    TRY.
        DATA(lt_item) = mo_stock->get_items( iv_warehouse = iv_warehouse
                                             iv_hu        = iv_hu
                                             iv_fresh     = abap_true ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        " the posting is done - a failed read only costs the display
        INSERT VALUE #( group = iv_group
                        label = `Not readable`
                        value = lx_error->get_text( ) ) INTO TABLE result.
        RETURN.
    ENDTRY.

    IF lt_item IS INITIAL.
      INSERT VALUE #( group = iv_group
                      label = `Empty` ) INTO TABLE result.
      RETURN.
    ENDIF.
    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( group = iv_group
                      label = COND #( WHEN ls_item-batch IS INITIAL
                                      THEN ls_item-product
                                      ELSE |{ ls_item-product } batch { ls_item-batch }| )
                      value = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_item-quantity sep_decimal = '.' )
                      unit  = ls_item-unit ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD work_get.

    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    result = VALUE #( warehouse = is_context-warehouse
                      source_hu = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-source_hu )-value )
                      product   = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-product )-value )
                      unit      = to_upper( condense( ls_quantity-unit ) )
                      dest_hu   = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-dest_hu )-value ) ).

    IF result-source_hu IS INITIAL OR result-product IS INITIAL
        OR ls_quantity-value IS INITIAL OR result-dest_hu IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing posted`.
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

ENDCLASS.
