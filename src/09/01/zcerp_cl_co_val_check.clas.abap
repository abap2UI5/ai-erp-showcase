"! <p class="shorttext synchronized" lang="en">Goods issue valuation - the check</p>
"!
"! What a goods issue would post, worked out before it is posted
"! (zcerp_cl_co_val_app):
"! <ul>
"! <li>the price that counts: the moving average price for price control V,
"! the standard price otherwise, per price unit - the value is quantity x
"! price / price unit</li>
"! <li>a material the plant does not valuate posts no value; a price of
"! zero posts a value of zero - both are warnings</li>
"! <li>a moving average price far off the standard price
"! (c_price_tolerance) and a quantity above the unrestricted stock are
"! warnings</li>
"! <li>the stock of a sales order item that is valuated on its own (rented
"! equipment, made to order) is issued at its own price: the difference to
"! the value at the price of the plant is the deviation that has to be
"! settled - a warning with the amount</li>
"! </ul>
"! An error (no quantity, a movement type that is no goods issue) leaves the
"! value at zero. <em>formula</em> writes the rule that counted, with the
"! numbers of the material, as TeX.
CLASS zcerp_cl_co_val_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_quantity TYPE zcerp_if_co_val_source=>ty_quantity.
    TYPES ty_amount TYPE zcerp_if_co_val_source=>ty_amount.

    "! A moving average price that is off the standard price by more than
    "! that many percent is a warning
    CONSTANTS c_price_tolerance TYPE i VALUE 10.

    " The severity of a message - as the state of UI5
    CONSTANTS:
      BEGIN OF c_state,
        success TYPE string VALUE `Success`,
        warning TYPE string VALUE `Warning`,
        error   TYPE string VALUE `Error`,
      END OF c_state.

    " A goods issue the app valuates, with the account assignment it needs
    TYPES:
      BEGIN OF ty_s_movement,
        movement_type TYPE string,
        text          TYPE string,
        " the account assignment the posting needs, as text
        assignment    TYPE string,
      END OF ty_s_movement.
    TYPES ty_t_movement TYPE STANDARD TABLE OF ty_s_movement WITH EMPTY KEY.

    " What is checked
    TYPES:
      BEGIN OF ty_s_input,
        material      TYPE string,
        plant         TYPE string,
        quantity      TYPE ty_quantity,
        unit          TYPE string,
        movement_type TYPE string,
        valuation     TYPE zcerp_if_co_val_source=>ty_s_valuation,
        " the unrestricted stock of the plant
        unrestricted  TYPE ty_quantity,
        " filled: issued from the stock of this sales order item
        sales_order   TYPE string,
        so_item       TYPE string,
        so_valuation  TYPE zcerp_if_co_val_source=>ty_s_so_valuation,
      END OF ty_s_input.

    TYPES:
      BEGIN OF ty_s_message,
        " c_state
        state TYPE string,
        text  TYPE string,
      END OF ty_s_message.
    TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

    " What the goods issue would post
    TYPES:
      BEGIN OF ty_s_result,
        " the price of the plant that counts, per price unit
        price        TYPE ty_amount,
        price_unit   TYPE i,
        " quantity at the price of the plant
        plant_value  TYPE ty_amount,
        " the price of the sales order stock, when it is valuated on its own
        so_price     TYPE ty_amount,
        " the value the goods issue posts
        value        TYPE ty_amount,
        " value minus plant_value - what has to be settled
        deviation    TYPE ty_amount,
        " the unrestricted stock before and after, valuated at the price of the plant
        stock_before TYPE ty_amount,
        stock_after  TYPE ty_amount,
        " the worst of the messages - c_state
        state        TYPE string,
        messages     TYPE ty_t_message,
      END OF ty_s_result.

    "! The goods issues the app valuates
    CLASS-METHODS movement_types
      RETURNING
        VALUE(result) TYPE ty_t_movement.

    "! The value the goods issue would post and what is wrong with it
    CLASS-METHODS check
      IMPORTING
        input         TYPE ty_s_input
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! The price of a valuation that counts: V the moving average, else the standard price
    CLASS-METHODS price_of
      IMPORTING
        price_control  TYPE string
        standard_price TYPE ty_amount
        moving_price   TYPE ty_amount
      RETURNING
        VALUE(result)  TYPE ty_amount.

    "! The rule the value follows as TeX, with the numbers filled in:
    "! value = quantity x price / price unit, the price the moving average or
    "! the standard price - of the sales order stock when it is valuated on its
    "! own. Initial when nothing is valuated (an error, no valuation)
    "! @parameter input | what was checked
    "! @parameter check | what check( ) returned for it
    CLASS-METHODS formula
      IMPORTING
        input         TYPE ty_s_input
        check         TYPE ty_s_result
      RETURNING
        VALUE(result) TYPE string.

    "! An amount as German text with two decimals
    CLASS-METHODS amount_text
      IMPORTING
        val           TYPE ty_amount
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    CLASS-METHODS message_add
      IMPORTING
        state  TYPE string
        text   TYPE string
      CHANGING
        result TYPE ty_s_result.

ENDCLASS.


CLASS zcerp_cl_co_val_check IMPLEMENTATION.

  METHOD movement_types.

    result = VALUE #( ( movement_type = `201` text = `Consumption for cost center`  assignment = `Cost center` )
                      ( movement_type = `221` text = `Consumption for project`      assignment = `WBS element` )
                      ( movement_type = `231` text = `Consumption for sales order`  assignment = `Sales order` )
                      ( movement_type = `241` text = `Consumption for asset`        assignment = `Asset` )
                      ( movement_type = `261` text = `Consumption for order`        assignment = `Order` )
                      ( movement_type = `551` text = `Scrapping`                    assignment = `Cost center` )
                      ( movement_type = `601` text = `Goods issue for delivery`     assignment = `Delivery` ) ).

  ENDMETHOD.

  METHOD check.

    DATA lv_dev_pc TYPE p LENGTH 9 DECIMALS 1.

    result-state = c_state-success.

    DATA(lt_movement) = movement_types( ).
    IF NOT line_exists( lt_movement[ movement_type = condense( input-movement_type ) ] ).
      message_add( EXPORTING state  = c_state-error
                             text   = |Movement type { input-movement_type } is no goods issue this app values.|
                   CHANGING  result = result ).
    ENDIF.
    IF input-quantity <= 0.
      message_add( EXPORTING state  = c_state-error
                             text   = `Please enter a quantity greater than zero.`
                   CHANGING  result = result ).
    ENDIF.
    IF result-state = c_state-error.
      RETURN.
    ENDIF.

    IF input-valuation-is_valuated = abap_false.
      message_add( EXPORTING state  = c_state-warning
                             text   = |Material { input-material } is not valuated in plant { input-plant }: the goods issue posts no value.|
                   CHANGING  result = result ).
    ELSE.
      result-price_unit = nmax( val1 = input-valuation-price_unit
                                val2 = 1 ).
      result-price      = price_of( price_control  = input-valuation-price_control
                                    standard_price = input-valuation-standard_price
                                    moving_price   = input-valuation-moving_price ).
      result-plant_value  = input-quantity * result-price / result-price_unit.
      result-stock_before = input-unrestricted * result-price / result-price_unit.
      IF result-price = 0.
        message_add( EXPORTING state  = c_state-warning
                               text   = |The price of material { input-material } is zero: the goods issue would have no value.|
                     CHANGING  result = result ).
      ENDIF.
      " a moving average price that ran away from the standard price
      IF input-valuation-price_control = zcerp_if_co_val_source=>c_price_control-moving
          AND input-valuation-standard_price > 0.
        lv_dev_pc = ( input-valuation-moving_price - input-valuation-standard_price ) * 100
                    / input-valuation-standard_price.
        IF abs( lv_dev_pc ) > c_price_tolerance.
          message_add( EXPORTING state  = c_state-warning
                                 text   = |The moving average price differs by { zabaputil_cl_util_util_context=>conv_number_to_string(
                                                                                          val         = lv_dev_pc
                                                                                          decimals    = 1
                                                                                          sep_decimal = ',' ) } % from the standard price.|
                       CHANGING  result = result ).
        ENDIF.
      ENDIF.
    ENDIF.
    result-value = result-plant_value.

    IF input-quantity > input-unrestricted.
      message_add( EXPORTING state  = c_state-warning
                             text   = |The quantity is greater than the unrestricted stock in the plant ({ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                                                                    input-unrestricted ) } { input-unit }).|
                   CHANGING  result = result ).
    ENDIF.

    " the stock of a sales order item valuated on its own is issued at its price -
    " the rule of the rented equipment: the deviation to the plant is settled
    IF input-sales_order IS NOT INITIAL.
      IF input-so_valuation-is_valuated = abap_false.
        message_add( EXPORTING state  = c_state-warning
                               text   = |Sales order { input-sales_order }/{ input-so_item } has no separately valuated stock: it is valuated at the price of the plant.|
                     CHANGING  result = result ).
      ELSE.
        result-so_price = price_of( price_control  = input-so_valuation-price_control
                                    standard_price = input-so_valuation-standard_price
                                    moving_price   = input-so_valuation-moving_price ).
        result-value = input-quantity * result-so_price / nmax( val1 = input-so_valuation-price_unit
                                                                 val2 = 1 ).
        result-deviation = result-value - result-plant_value.
        IF result-deviation <> 0.
          message_add( EXPORTING state  = c_state-warning
                                 text   = |The sales order stock is valuated differently from the plant: deviation { amount_text( result-deviation ) } { input-valuation-currency }, | &&
                                          |to be transferred to the deviation cost center.|
                       CHANGING  result = result ).
        ENDIF.
        IF input-quantity > input-so_valuation-stock.
          message_add( EXPORTING state  = c_state-warning
                                 text   = |The quantity is greater than the stock of the sales order ({ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                                                                         input-so_valuation-stock ) } { input-unit }).|
                       CHANGING  result = result ).
        ENDIF.
      ENDIF.
    ENDIF.

    result-stock_after = result-stock_before - result-plant_value.
    IF result-state = c_state-success.
      message_add( EXPORTING state  = c_state-success
                             text   = |The goods issue posts { amount_text( result-value ) } { input-valuation-currency }.|
                   CHANGING  result = result ).
    ENDIF.

  ENDMETHOD.

  METHOD price_of.

    result = COND #( WHEN price_control = zcerp_if_co_val_source=>c_price_control-moving
                     THEN moving_price
                     ELSE standard_price ).

  ENDMETHOD.

  METHOD formula.

    IF check-state = c_state-error OR input-valuation-is_valuated = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_so) = xsdbool( input-sales_order IS NOT INITIAL AND input-so_valuation-is_valuated = abap_true ).
    DATA(lv_control) = COND string( WHEN lv_so = abap_true
                                    THEN input-so_valuation-price_control
                                    ELSE input-valuation-price_control ).
    DATA(lv_name) = COND string( WHEN lv_control = zcerp_if_co_val_source=>c_price_control-moving
                                 THEN `moving average price`
                                 ELSE `standard price` ).
    IF lv_so = abap_true.
      lv_name = |{ lv_name } of the sales order stock|.
    ENDIF.
    DATA(lv_price) = COND ty_amount( WHEN lv_so = abap_true THEN check-so_price ELSE check-price ).
    DATA(lv_unit) = COND i( WHEN lv_so = abap_true
                            THEN nmax( val1 = input-so_valuation-price_unit
                                       val2 = 1 )
                            ELSE check-price_unit ).
    DATA(lv_currency) = COND string( WHEN input-valuation-currency IS NOT INITIAL
                                     THEN `\ \text{` && input-valuation-currency && `}` ).

    " a decimal comma in TeX is {,} - a bare one is followed by a space
    result = `\text{value} = \frac{\text{quantity} \times \text{` && lv_name && `}}{\text{price unit}} = \frac{` &&
             replace( val  = zabaputil_cl_util_util_context=>conv_number_to_string_short( input-quantity )
                      sub  = `,`
                      with = `{,}`
                      occ  = 0 ) &&
             ` \times ` &&
             replace( val  = amount_text( lv_price )
                      sub  = `,`
                      with = `{,}`
                      occ  = 0 ) &&
             `}{` && |{ lv_unit }| && `} = ` &&
             replace( val  = amount_text( check-value )
                      sub  = `,`
                      with = `{,}`
                      occ  = 0 ) &&
             lv_currency.

  ENDMETHOD.

  METHOD amount_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = val
                                                                    decimals      = 2
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

  METHOD message_add.

    INSERT VALUE #( state = state
                    text  = text ) INTO TABLE result-messages.
    IF state = c_state-error
        OR ( state = c_state-warning AND result-state <> c_state-error ).
      result-state = state.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
