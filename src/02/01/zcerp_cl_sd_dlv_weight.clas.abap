"! <p class="shorttext synchronized" lang="en">Delivery rework - the weight of a delivery</p>
"!
"! What a delivery weighs, worked out from what it is made of: the goods
"! of its items (quantity times the gross weight of one unit, from the
"! material master) and the packaging of its handling units (their tare).
"! The net weight is the goods alone, the gross weight goods and packaging.
"! Both are set against the weights the delivery header carries.
"!
"! All weights come in one unit - the source converts them to the weight
"! unit of the delivery. The class only calculates; it reads nothing.
CLASS zcerp_cl_sd_dlv_weight DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_result,
        " the goods of all items - the net weight worked out
        goods          TYPE zcerp_if_sd_dlv_source=>ty_weight,
        " the tare of all handling units
        packaging      TYPE zcerp_if_sd_dlv_source=>ty_weight,
        " goods and packaging - the gross weight worked out
        gross          TYPE zcerp_if_sd_dlv_source=>ty_weight,
        net            TYPE zcerp_if_sd_dlv_source=>ty_weight,
        " the items whose material has no weight for their unit: their
        " goods are missing in the sum
        unknown        TYPE i,
        " what the header of the delivery carries
        delivery_gross TYPE zcerp_if_sd_dlv_source=>ty_weight,
        delivery_net   TYPE zcerp_if_sd_dlv_source=>ty_weight,
        " gross worked out less the gross of the header
        difference     TYPE zcerp_if_sd_dlv_source=>ty_weight,
        " abap_true: the header carries the weights worked out, within the tolerance
        matches        TYPE abap_bool,
      END OF ty_s_result.

    "! The weight of a delivery
    "! @parameter items          | the items with the weight of one unit
    "! @parameter hus            | the handling units with their tare
    "! @parameter delivery_gross | the gross weight in the header
    "! @parameter delivery_net   | the net weight in the header
    "! @parameter tolerance      | how far the header may lie off, either way
    CLASS-METHODS calculate
      IMPORTING
        items          TYPE zcerp_if_sd_dlv_source=>ty_t_weight_item
        hus            TYPE zcerp_if_sd_dlv_source=>ty_t_hu OPTIONAL
        delivery_gross TYPE zcerp_if_sd_dlv_source=>ty_weight DEFAULT 0
        delivery_net   TYPE zcerp_if_sd_dlv_source=>ty_weight DEFAULT 0
        tolerance      TYPE zcerp_if_sd_dlv_source=>ty_weight DEFAULT '0.001'
      RETURNING
        VALUE(result)  TYPE ty_s_result.

    "! The goods of one item: its quantity times the weight of one unit,
    "! to three places - 0 for an item whose weight is not known
    CLASS-METHODS item_weight
      IMPORTING
        item          TYPE zcerp_if_sd_dlv_source=>ty_s_weight_item
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_dlv_source=>ty_weight.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_dlv_weight IMPLEMENTATION.

  METHOD calculate.

    LOOP AT items INTO DATA(ls_item).
      IF ls_item-known = abap_false.
        result-unknown = result-unknown + 1.
        CONTINUE.
      ENDIF.
      result-goods = result-goods + item_weight( ls_item ).
    ENDLOOP.

    LOOP AT hus INTO DATA(ls_hu).
      result-packaging = result-packaging + ls_hu-tare.
    ENDLOOP.

    result-net            = result-goods.
    result-gross          = result-goods + result-packaging.
    result-delivery_gross = delivery_gross.
    result-delivery_net   = delivery_net.
    result-difference     = result-gross - delivery_gross.

    result-matches = xsdbool( abs( result-difference ) <= tolerance
                              AND abs( result-net - delivery_net ) <= tolerance ).

  ENDMETHOD.

  METHOD item_weight.

    IF item-known = abap_false.
      RETURN.
    ENDIF.
    " the packed type rounds to three places
    result = item-quantity * item-per_unit.

  ENDMETHOD.

ENDCLASS.
