"! The reads of the process "Physical inventory count" for one roundtrip:
"! the items of a bin are asked of the backend once and then answered from
"! the instance. The process creates one per instance and hands it to its
"! bin step, so step and posting share what was read. Create it per
"! roundtrip - the buffer is only dropped on request and after a count.
CLASS zcerp_cl_ewm_mob_pi_reader DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! @parameter io_backend | the warehouse
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_pi_backend.

    "! The items that count a storage bin, whatever their status.
    "! @parameter iv_refresh  | abap_true: ask the backend even when the
    "!                          bin was read before - for the posting
    "! @raising z2ui5_cx_mob_error | the documents could not be read
    METHODS read_items
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
        iv_refresh    TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    "! Enters the count of one item; the next read_items( ) of its bin asks
    "! the backend again.
    "! @raising z2ui5_cx_mob_error | the count could not be attempted at all
    METHODS enter_count
      IMPORTING
        iv_warehouse  TYPE string
        is_item       TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_item
        is_count      TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_count
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_result
      RAISING
        z2ui5_cx_mob_error.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_bin,
        warehouse TYPE string,
        bin       TYPE string,
        t_item    TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item,
      END OF ty_s_bin.
    TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_pi_backend.
    DATA mt_bin     TYPE ty_t_bin.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_pi_reader IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.

  ENDMETHOD.

  METHOD read_items.

    DATA(lv_warehouse) = to_upper( condense( iv_warehouse ) ).
    DATA(lv_bin)       = to_upper( condense( iv_bin ) ).

    IF iv_refresh = abap_false.
      READ TABLE mt_bin INTO DATA(ls_bin) WITH KEY warehouse = lv_warehouse
                                                   bin       = lv_bin.
      IF sy-subrc = 0.
        result = ls_bin-t_item.
        RETURN.
      ENDIF.
    ENDIF.

    result = mo_backend->read_items( iv_warehouse = lv_warehouse
                                     iv_bin       = lv_bin ).
    DELETE mt_bin WHERE warehouse = lv_warehouse AND bin = lv_bin.
    INSERT VALUE #( warehouse = lv_warehouse
                    bin       = lv_bin
                    t_item    = result ) INTO TABLE mt_bin.

  ENDMETHOD.

  METHOD enter_count.

    DATA(lv_warehouse) = to_upper( condense( iv_warehouse ) ).
    DELETE mt_bin WHERE warehouse = lv_warehouse AND bin = to_upper( condense( is_item-bin ) ).
    result = mo_backend->enter_count( iv_warehouse = lv_warehouse
                                      is_item      = is_item
                                      is_count     = is_count ).

  ENDMETHOD.

ENDCLASS.
