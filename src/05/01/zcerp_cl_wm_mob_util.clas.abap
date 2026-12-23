"! What every WM process needs of LE-WM beside its own backend: where a
"! scanned bin is (LE-WM addresses a bin by storage type and bin, the worker
"! scans the bin only), the database form of a storage unit number, a typed
"! quantity and its plain text. Reaches LE-WM through business-api
"! (zabaputil_if_bus_wm_stock=>read_bins_list) and keeps nothing.
CLASS zcerp_cl_wm_mob_util DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! a quantity: up to 15 digits before and 6 after the decimal point
    TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

    TYPES:
      "! a storage bin of the warehouse
      BEGIN OF ty_s_bin,
        "! storage type
        type TYPE string,
        "! storage bin
        bin  TYPE string,
      END OF ty_s_bin.

    "! The storage type of a scanned bin. The bin is scanned alone
    "! (`02-01-04`) or with its storage type (`002/02-01-04`); a bin name
    "! that more than one storage type knows needs the storage type.
    "! @parameter iv_warehouse | the warehouse number
    "! @parameter iv_bin       | the bin as scanned
    "! @parameter result       | storage type and bin, upper case
    "! @raising z2ui5_cx_mob_error | no such bin, or more than one
    CLASS-METHODS bin_find
      IMPORTING
        iv_warehouse  TYPE string
        iv_bin        TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_bin
      RAISING
        z2ui5_cx_mob_error.

    "! The storage unit number as the database has it: 20 places with
    "! leading zeros.
    CLASS-METHODS su_number
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! A typed quantity of a scanned or tipped value (`12.5`, `12,5`).
    "! @raising z2ui5_cx_mob_error | not a quantity
    CLASS-METHODS quantity
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE ty_quantity
      RAISING
        z2ui5_cx_mob_error.

    "! A quantity as plain text without trailing zeros: `12.5`, `80`.
    CLASS-METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE numeric
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_wm_mob_util IMPLEMENTATION.

  METHOD bin_find.

    DATA lt_lgtyp TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_type  TYPE string.
    DATA lv_bin   TYPE string.

    DATA(lv_value) = to_upper( condense( iv_bin ) ).
    IF lv_value CS `/`.
      SPLIT lv_value AT `/` INTO lv_type lv_bin.
      lv_type = condense( lv_type ).
      lv_bin  = condense( lv_bin ).
      INSERT VALUE #( sign = 'I' option = 'EQ' low = lv_type ) INTO TABLE lt_lgtyp.
    ELSE.
      lv_bin = lv_value.
    ENDIF.
    IF lv_bin IS INITIAL OR strlen( lv_bin ) > 10 OR strlen( lv_type ) > 3.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_bin } is not a storage bin|.
    ENDIF.

    zabaputil_cl_bus_factory=>wm_stock( )->read_bins_list(
      EXPORTING it_lgnum    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = iv_warehouse ) )
                it_lgtyp    = lt_lgtyp
                it_lgpla    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = lv_bin ) )
      IMPORTING et_lagp     = DATA(lt_lagp)
                ev_is_error = DATA(lv_is_error)
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret )
                                  sep   = ` ` ).
    ENDIF.

    CASE lines( lt_lagp ).
      WHEN 0.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Storage bin { lv_value } does not exist in warehouse number { iv_warehouse }|.
      WHEN 1.
        result = VALUE #( type = condense( lt_lagp[ 1 ]-lgtyp )
                          bin  = condense( lt_lagp[ 1 ]-lgpla ) ).
      WHEN OTHERS.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Storage bin { lv_bin } exists in several storage types - scan with the storage type (type/bin)|.
    ENDCASE.

  ENDMETHOD.

  METHOD su_number.

    result = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( iv_value )
                                                            iv_length = 20 ).

  ENDMETHOD.

  METHOD quantity.

    DATA(lv_value) = condense( iv_value ).
    REPLACE ALL OCCURRENCES OF `,` IN lv_value WITH `.`.
    IF lv_value IS INITIAL OR lv_value CN `0123456789.`.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_value } is not a quantity|.
    ENDIF.
    TRY.
        result = lv_value.
      CATCH cx_sy_conversion_error INTO DATA(lx_error).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ iv_value } is not a quantity|
            previous = lx_error.
    ENDTRY.

  ENDMETHOD.

  METHOD quantity_text.

    DATA lv_quantity TYPE ty_quantity.

    lv_quantity = iv_quantity.
    result = condense( |{ lv_quantity }| ).
    IF result CS `.`.
      SHIFT result RIGHT DELETING TRAILING `0`.
      SHIFT result RIGHT DELETING TRAILING `.`.
      result = condense( result ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
