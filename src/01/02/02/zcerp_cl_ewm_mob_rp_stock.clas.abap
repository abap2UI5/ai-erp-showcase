"! The contents of handling units for the process "Repack", read through
"! zcerp_if_ewm_mob_rp_backend and kept in the instance: the flow asks the
"! steps on every scan, and a handling unit is read once per roundtrip
"! however often it is asked. Create the instance per roundtrip - the
"! process does, and the app creates the process anew every roundtrip.
CLASS zcerp_cl_ewm_mob_rp_stock DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! @parameter io_backend | the warehouse
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_rp_backend.

    "! The stock items of a handling unit - read once, then from the instance.
    "! @parameter iv_fresh    | abap_true: read from the database again (the
    "!                          handling unit buffer is dropped) and keep
    "!                          that - only when no LUW is open
    "! @parameter result      | empty for an empty handling unit
    "! @raising z2ui5_cx_mob_error | the handling unit does not exist or could
    "!                          not be read - not kept, the next call asks again
    METHODS get_items
      IMPORTING
        iv_warehouse  TYPE string
        iv_hu         TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_rp_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    "! The stock items of one product in a handling unit.
    "! @parameter iv_product  | the product number as scanned; leading zeros
    "!                          of a numeric number and the case do not matter
    "! @parameter result      | empty: the product is not in the handling unit
    "! @raising z2ui5_cx_mob_error | see get_items( )
    METHODS find_product
      IMPORTING
        iv_warehouse  TYPE string
        iv_hu         TYPE string
        iv_product    TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_rp_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_hu,
        warehouse TYPE string,
        hu        TYPE string,
        t_item    TYPE zcerp_if_ewm_mob_rp_backend=>ty_t_item,
      END OF ty_s_hu.
    TYPES ty_t_hu TYPE SORTED TABLE OF ty_s_hu WITH UNIQUE KEY warehouse hu.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_rp_backend.
    DATA mt_hu      TYPE ty_t_hu.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_rp_stock IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.

  ENDMETHOD.

  METHOD get_items.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_hu) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_hu ) ).
    IF iv_fresh = abap_false.
      READ TABLE mt_hu INTO DATA(ls_hu) WITH TABLE KEY warehouse = iv_warehouse
                                                       hu        = lv_hu.
      IF sy-subrc = 0.
        result = ls_hu-t_item.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_items( EXPORTING iv_warehouse = iv_warehouse
                                      iv_hu        = iv_hu
                                      iv_fresh     = iv_fresh
                            IMPORTING et_item      = result
                                      ev_is_error  = lv_is_error
                                      et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS INITIAL
                         THEN |Handling unit { iv_hu } could not be read|
                         ELSE concat_lines_of( table = lt_message
                                                        sep   = ` ` ) ).
    ENDIF.

    DELETE mt_hu WHERE warehouse = iv_warehouse AND hu = lv_hu.
    INSERT VALUE #( warehouse = iv_warehouse
                    hu        = lv_hu
                    t_item    = result ) INTO TABLE mt_hu.

  ENDMETHOD.

  METHOD find_product.

    DATA(lv_product) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_product ) ).
    LOOP AT get_items( iv_warehouse = iv_warehouse
                       iv_hu        = iv_hu
                       iv_fresh     = iv_fresh ) INTO DATA(ls_item).
      IF to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-product ) ) = lv_product.
        INSERT ls_item INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
