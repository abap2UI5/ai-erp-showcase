"! <p class="shorttext synchronized" lang="en">Storage bins - the system</p>
"!
"! Reads and maintains the storage bins of an EWM warehouse through
"! business-api:
"! <ul>
"! <li>the bins: /SCWM/LAGP by storage type, aisle and bin
"! (zabaputil_if_bus_ewm_bin=>read_list, the rows in its type ty_t_lagp) -
"! the putaway block is SKZUE, an empty bin has KZLER set</li>
"! <li>the storage types: those the bins of the warehouse have, with their
"! text (zabaputil_if_bus_ewm_cust=>read_storage_type_text) - business-api
"! has no list of the storage types of a warehouse</li>
"! <li>create and change: /SCWM/LAGP_MAINTAIN with /SCWM/TO_POST
"! (zabaputil_if_bus_ewm_bin=>maintain), all bins or none; the rows are
"! ty_s_maintain, named like the fields of /SCWM/S_LAGP_MAINTAIN</li>
"! <li>the putaway block as the warehouse monitor sets it
"! (zabaputil_if_bus_ewm_bin=>set_putaway_block)</li>
"! </ul>
"! With <em>source=demo</em> business-api answers with its mock: the bins
"! of the sample warehouse W100, which it creates, changes and blocks as well.
"! Not confirmed on a system - above all the values of the actions, see
"! c_action.
CLASS zcerp_cl_ewm_bin_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_bin_source.

    CONSTANTS:
      "! The actions of /SCWM/LAGP_MAINTAIN (type group WMEGC, WMEGC_BIN_*):
      "! the values are to be confirmed on a system
      BEGIN OF c_action,
        create TYPE c LENGTH 1 VALUE 'I',
        change TYPE c LENGTH 1 VALUE 'U',
      END OF c_action.

    "! At most that many bins are read at once
    CONSTANTS c_max_rows TYPE i VALUE 5000.

    "! A row of /SCWM/LAGP as a bin of the app
    CLASS-METHODS bin_of_row
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_bin_source=>ty_s_bin.

  PROTECTED SECTION.
    METHODS maintain
      IMPORTING
        warehouse TYPE string
        bins      TYPE zcerp_if_ewm_bin_source=>ty_t_bin
        action    TYPE clike
      EXPORTING
        messages  TYPE string_table
        is_error  TYPE abap_bool.

  PRIVATE SECTION.

    " a row of /SCWM/TT_LAGP_MAINTAIN, as far as this class fills it;
    " business-api moves it by field name
    TYPES:
      BEGIN OF ty_s_maintain,
        lgnum  TYPE c LENGTH 4,
        lgpla  TYPE c LENGTH 18,
        lgtyp  TYPE c LENGTH 4,
        lgber  TYPE c LENGTH 4,
        aisle  TYPE c LENGTH 18,
        x_cord TYPE p LENGTH 13 DECIMALS 3,
        y_cord TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_maintain.
    TYPES ty_t_maintain TYPE STANDARD TABLE OF ty_s_maintain WITH EMPTY KEY.
ENDCLASS.


CLASS zcerp_cl_ewm_bin_source_live IMPLEMENTATION.

  METHOD bin_of_row.

    result = VALUE #( bin           = condense( CONV string( row-lgpla ) )
                      storage_type  = condense( CONV string( row-lgtyp ) )
                      section       = condense( CONV string( row-lgber ) )
                      aisle         = condense( CONV string( row-aisle ) )
                      x             = row-x_cord
                      y             = row-y_cord
                      putaway_block = xsdbool( row-skzue IS NOT INITIAL )
                      removal_block = xsdbool( row-skzua IS NOT INITIAL )
                      occupied      = xsdbool( row-kzler IS INITIAL ) ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_bin_source~bins_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_lgpla   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.

    CLEAR: bins, messages.
    IF warehouse IS INITIAL.
      RETURN.
    ENDIF.

    " a value of the bin with * or + is a pattern
    LOOP AT filter-bin INTO DATA(ls_bin_line).
      IF ls_bin_line-option = `EQ` AND ls_bin_line-low CA `*+`.
        ls_bin_line-option = `CP`.
      ENDIF.
      INSERT ls_bin_line INTO TABLE lt_lgpla.
    ENDLOOP.
    IF filter-aisle IS NOT INITIAL.
      lt_selopt = VALUE #( ( name = `AISLE` t_range = filter-aisle ) ).
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list( EXPORTING iv_lgnum    = warehouse
                                                               it_lgpla    = lt_lgpla
                                                               it_lgtyp    = filter-storage_type
                                                               it_selopt   = lt_selopt
                                                               iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_lagp)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_lagp INTO DATA(ls_lagp).
      INSERT bin_of_row( ls_lagp ) INTO TABLE bins.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_bin_source~types_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: types, messages.

    " the storage types the bins of the warehouse have
    zcerp_if_ewm_bin_source~bins_read( EXPORTING warehouse = warehouse
                                       IMPORTING bins      = DATA(lt_bin)
                                                 messages  = messages ).
    IF messages IS NOT INITIAL.
      RETURN.
    ENDIF.
    SORT lt_bin BY storage_type.
    DELETE ADJACENT DUPLICATES FROM lt_bin COMPARING storage_type.

    DATA(li_cust) = zabaputil_cl_bus_factory=>ewm_cust( ).
    LOOP AT lt_bin INTO DATA(ls_bin).
      DATA(ls_type) = VALUE zcerp_if_ewm_bin_source=>ty_s_type( storage_type = ls_bin-storage_type ).
      " without a text the storage type stands for itself
      li_cust->read_storage_type_text( EXPORTING iv_lgnum    = warehouse
                                                 iv_lgtyp    = ls_bin-storage_type
                                       IMPORTING es_text     = DATA(ls_text)
                                                 ev_is_error = lv_error
                                                 et_bapiret  = lt_bapiret ).
      IF lv_error = abap_false.
        ls_type-text = condense( CONV string( ls_text-ltypt ) ).
      ENDIF.
      INSERT ls_type INTO TABLE types.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_bin_source~bins_create.

    maintain( EXPORTING warehouse = warehouse
                        bins      = bins
                        action    = c_action-create
              IMPORTING messages  = messages
                        is_error  = is_error ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_bin_source~bins_change.

    maintain( EXPORTING warehouse = warehouse
                        bins      = bins
                        action    = c_action-change
              IMPORTING messages  = messages
                        is_error  = is_error ).

  ENDMETHOD.

  METHOD maintain.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_rows    TYPE ty_t_maintain.

    CLEAR: messages, is_error.

    LOOP AT bins INTO DATA(ls_bin).
      INSERT VALUE #( lgnum  = warehouse
                      lgpla  = ls_bin-bin
                      lgtyp  = ls_bin-storage_type
                      lgber  = ls_bin-section
                      aisle  = ls_bin-aisle
                      x_cord = ls_bin-x
                      y_cord = ls_bin-y ) INTO TABLE lt_rows.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ewm_bin( )->maintain( EXPORTING iv_lgnum    = warehouse
                                                              it_bins     = lt_rows
                                                              iv_action   = action
                                                              iv_complete = abap_true
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_is_error = is_error
                                                              et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      INSERT |{ lines( bins ) } storage bins { COND #( WHEN action = c_action-create THEN `created` ELSE `changed` ) }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_bin_source~block_set.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>ewm_bin( )->set_putaway_block( EXPORTING iv_lgnum    = warehouse
                                                                       it_lgpla    = bins
                                                                       iv_block    = block
                                                                       iv_commit   = abap_true
                                                             IMPORTING ev_is_error = is_error
                                                                       et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      INSERT |{ lines( bins ) } storage bins { COND #( WHEN block = abap_true THEN `blocked` ELSE `unblocked` ) }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
